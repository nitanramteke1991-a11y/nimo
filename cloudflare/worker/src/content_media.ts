import type { AuthContext } from "./auth";

const PDF_MAX_BYTES = 15 * 1024 * 1024;
const PDF_COLLECTIONS = new Set(["governmentResolutions", "offlineForms"]);

export class ContentMediaError extends Error {
  readonly status: number;
  readonly code: string;
  constructor(message: string, status = 400, code = "BAD_REQUEST") {
    super(message);
    this.name = "ContentMediaError";
    this.status = status;
    this.code = code;
  }
}

function assertAdmin(identity: AuthContext): void {
  if (!identity.roles.includes("admin") && !identity.roles.includes("super_admin")) {
    throw new ContentMediaError("Only Admin can upload PDFs", 403, "FORBIDDEN");
  }
}

function assertCustomer(identity: AuthContext): void {
  if (!identity.roles.includes("customer")) {
    throw new ContentMediaError("Customer account required", 403, "FORBIDDEN");
  }
}

function validateRecord(collection: string, id: string): void {
  if (!PDF_COLLECTIONS.has(collection)) throw new ContentMediaError("Unsupported PDF collection", 404, "NOT_FOUND");
  if (!/^[a-zA-Z0-9_-]{1,120}$/.test(id)) throw new ContentMediaError("Invalid content record ID");
}

function parsePayload(raw: string): Record<string, unknown> {
  try {
    const value: unknown = JSON.parse(raw);
    return value && typeof value === "object" && !Array.isArray(value) ? value as Record<string, unknown> : {};
  } catch { return {}; }
}

function isPublished(payload: Record<string, unknown>): boolean {
  if (payload.isPublished === false || payload.published === false || payload.active === false ||
      payload.isActive === false || payload.visible === false || payload.isVisible === false ||
      ["draft", "hidden", "archived"].includes(String(payload.status ?? "").toLowerCase())) return false;
  return payload.isPublished === true || payload.published === true || payload.active === true ||
    payload.isActive === true || payload.visible === true || payload.isVisible === true ||
    String(payload.status ?? "").toLowerCase() === "published";
}

function safeFileName(value: unknown, fallback: string): string {
  const name = typeof value === "string" ? value.trim() : "";
  const safe = name.replace(/[^a-zA-Z0-9._-]/g, "_").slice(0, 100);
  return safe.toLowerCase().endsWith(".pdf") ? safe : fallback;
}

export async function uploadContentPdf(
  db: D1Database,
  bucket: R2Bucket,
  identity: AuthContext,
  collection: string,
  recordId: string,
  bytes: ArrayBuffer,
  fileName = "document.pdf"
): Promise<{ fileName: string; contentType: "application/pdf"; sizeBytes: number; hasDocument: true }> {
  assertAdmin(identity);
  validateRecord(collection, recordId);
  if (bytes.byteLength < 5 || bytes.byteLength > PDF_MAX_BYTES) {
    throw new ContentMediaError("PDF must be between 5 bytes and 15 MB", 413, "FILE_SIZE_INVALID");
  }
  const signature = new TextDecoder().decode(new Uint8Array(bytes, 0, 5));
  if (signature !== "%PDF-") throw new ContentMediaError("File content is not a valid PDF", 415, "FILE_CONTENT_INVALID");

  const row = await db.prepare(
    "SELECT payload_json FROM legacy_content WHERE collection_name = ? AND document_id = ? LIMIT 1"
  ).bind(collection, recordId).first<{ payload_json: string }>();
  if (!row) throw new ContentMediaError("Content record not found", 404, "NOT_FOUND");

  const payload = parsePayload(row.payload_json);
  const previous = payload.privateMedia && typeof payload.privateMedia === "object"
    ? payload.privateMedia as Record<string, unknown> : {};
  const oldKey = typeof previous.storageKey === "string" ? previous.storageKey : "";
  const id = crypto.randomUUID();
  const storageKey = `content/${collection}/${recordId}/${id}.pdf`;
  const safeName = safeFileName(fileName, `${recordId}.pdf`);
  const now = new Date().toISOString();

  await bucket.put(storageKey, bytes, {
    httpMetadata: { contentType: "application/pdf", cacheControl: "private, no-store" },
    customMetadata: { collection, recordId, uploadedBy: identity.uid, fileName: safeName }
  });

  const updatedPayload = {
    ...payload,
    privateMedia: { storageKey, fileName: safeName, contentType: "application/pdf", sizeBytes: bytes.byteLength, uploadedAt: now },
    hasDocument: true
  };
  try {
    const results = await db.batch([
      db.prepare("UPDATE legacy_content SET payload_json = ?, updated_at = ? WHERE collection_name = ? AND document_id = ?")
        .bind(JSON.stringify(updatedPayload), now, collection, recordId),
      db.prepare("INSERT INTO audit_events (id, actor_user_id, action, entity_type, entity_id, details_json, created_at) VALUES (?, ?, 'content.pdf_uploaded', ?, ?, ?, ?)")
        .bind(crypto.randomUUID(), identity.uid, collection, recordId, JSON.stringify({ fileName: safeName, sizeBytes: bytes.byteLength }), now)
    ]);
    if (!results[0] || (results[0].meta?.changes ?? 0) < 1) throw new Error("PDF metadata was not saved");
  } catch {
    await bucket.delete(storageKey);
    throw new ContentMediaError("PDF metadata could not be saved", 503, "METADATA_SAVE_FAILED");
  }

  if (oldKey.startsWith(`content/${collection}/${recordId}/`) && oldKey !== storageKey) {
    await bucket.delete(oldKey).catch(() => undefined);
  }
  return { fileName: safeName, contentType: "application/pdf", sizeBytes: bytes.byteLength, hasDocument: true };
}

export async function downloadCustomerContentPdf(
  db: D1Database,
  bucket: R2Bucket,
  identity: AuthContext,
  collection: string,
  recordId: string
): Promise<{ object: R2ObjectBody; contentType: "application/pdf"; fileName: string }> {
  assertCustomer(identity);
  validateRecord(collection, recordId);
  const row = await db.prepare(
    "SELECT payload_json FROM legacy_content WHERE collection_name = ? AND document_id = ? LIMIT 1"
  ).bind(collection, recordId).first<{ payload_json: string }>();
  if (!row) throw new ContentMediaError("Published document not found", 404, "NOT_FOUND");
  const payload = parsePayload(row.payload_json);
  if (!isPublished(payload)) throw new ContentMediaError("Published document not found", 404, "NOT_FOUND");
  const media = payload.privateMedia && typeof payload.privateMedia === "object"
    ? payload.privateMedia as Record<string, unknown> : {};
  const storageKey = typeof media.storageKey === "string" ? media.storageKey : "";
  const prefix = `content/${collection}/${recordId}/`;
  if (!storageKey.startsWith(prefix) || storageKey.includes("..") || storageKey.includes("\\")) {
    throw new ContentMediaError("Published PDF not found", 404, "NOT_FOUND");
  }
  const object = await bucket.get(storageKey);
  if (!object) throw new ContentMediaError("Published PDF not found", 404, "NOT_FOUND");
  if (object.httpMetadata?.contentType !== "application/pdf") {
    throw new ContentMediaError("Stored document is not a PDF", 415, "FILE_TYPE_UNSUPPORTED");
  }
  const fileName = safeFileName(media.fileName, `${recordId}.pdf`);
  return { object, contentType: "application/pdf", fileName };
}
