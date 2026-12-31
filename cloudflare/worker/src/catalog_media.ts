import type { AuthContext } from "./auth";

export class CatalogMediaError extends Error {
  readonly status: number;
  readonly code: string;

  constructor(message: string, status = 400, code = "BAD_REQUEST") {
    super(message);
    this.name = "CatalogMediaError";
    this.status = status;
    this.code = code;
  }
}

const MAX_MEDIA_SIZE = 10 * 1024 * 1024;
const TYPES: Record<string, { extension: string; signature: (bytes: Uint8Array) => boolean }> = {
  "application/pdf": {
    extension: ".pdf",
    signature: (b) => b.length >= 5 && new TextDecoder().decode(b.slice(0, 5)) === "%PDF-"
  },
  "image/jpeg": {
    extension: ".jpg",
    signature: (b) => b.length >= 3 && b[0] === 0xff && b[1] === 0xd8 && b[2] === 0xff
  },
  "image/png": {
    extension: ".png",
    signature: (b) => b.length >= 8 && b[0] === 0x89 && b[1] === 0x50 && b[2] === 0x4e
      && b[3] === 0x47 && b[4] === 0x0d && b[5] === 0x0a && b[6] === 0x1a && b[7] === 0x0a
  }
};

function assertAdmin(identity: AuthContext): void {
  if (!identity.roles.includes("admin") && !identity.roles.includes("super_admin")) {
    throw new CatalogMediaError("Only Admin can upload catalog media", 403, "FORBIDDEN");
  }
}

export async function uploadCatalogMedia(
  db: D1Database,
  bucket: R2Bucket,
  identity: AuthContext,
  kind: "services" | "categories",
  recordId: string,
  contentType: string,
  bytes: ArrayBuffer
): Promise<{ storageKey: string; contentType: string; sizeBytes: number }> {
  assertAdmin(identity);
  if (!/^[a-zA-Z0-9_-]{1,100}$/.test(recordId)) {
    throw new CatalogMediaError("Invalid catalog record ID");
  }
  const type = TYPES[contentType.toLowerCase().split(";")[0].trim()];
  if (!type) throw new CatalogMediaError("Only PDF, JPG and PNG files are allowed", 415, "FILE_TYPE_UNSUPPORTED");
  if (bytes.byteLength < 1 || bytes.byteLength > MAX_MEDIA_SIZE) {
    throw new CatalogMediaError("File must be between 1 byte and 10 MB", 413, "FILE_SIZE_INVALID");
  }
  const table = kind === "services" ? "services" : "categories";
  const record = await db.prepare(`SELECT id FROM ${table} WHERE id = ? LIMIT 1`)
    .bind(recordId).first<{ id: string }>();
  if (!record) throw new CatalogMediaError("Catalog record not found", 404, "NOT_FOUND");

  const body = new Uint8Array(bytes);
  if (!type.signature(body)) {
    throw new CatalogMediaError("File content does not match its declared type", 415, "FILE_CONTENT_INVALID");
  }

  const id = crypto.randomUUID();
  const storageKey = `catalog/${kind}/${recordId}/${id}${type.extension}`;
  const now = new Date().toISOString();
  await bucket.put(storageKey, bytes, {
    httpMetadata: { contentType: contentType.toLowerCase().split(";")[0].trim(), cacheControl: "private, no-store" },
    customMetadata: { catalogKind: kind, recordId, uploadedBy: identity.uid }
  });
  try {
    await db.prepare(
      `INSERT INTO audit_events (id, actor_user_id, action, entity_type, entity_id, details_json, created_at)
       VALUES (?, ?, 'catalog.media_uploaded', ?, ?, ?, ?)`
    ).bind(
      crypto.randomUUID(), identity.uid, kind === "services" ? "service" : "category",
      recordId, JSON.stringify({ storageKey, contentType, sizeBytes: bytes.byteLength }), now
    ).run();
  } catch {
    await bucket.delete(storageKey);
    throw new Error("Media audit record could not be saved");
  }
  return { storageKey, contentType: contentType.toLowerCase().split(";")[0].trim(), sizeBytes: bytes.byteLength };
}
