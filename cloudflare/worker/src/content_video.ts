import type { AuthContext } from "./auth";

const VIDEO_MAX_BYTES = 50 * 1024 * 1024;

export class ContentVideoError extends Error {
  readonly status: number;
  readonly code: string;
  constructor(message: string, status = 400, code = "BAD_REQUEST") {
    super(message);
    this.name = "ContentVideoError";
    this.status = status;
    this.code = code;
  }
}

function assertAdmin(identity: AuthContext): void {
  if (!identity.roles.includes("admin") && !identity.roles.includes("super_admin")) {
    throw new ContentVideoError("Only Admin can upload Play videos", 403, "FORBIDDEN");
  }
}

function assertCustomer(identity: AuthContext): void {
  if (!identity.roles.includes("customer")) {
    throw new ContentVideoError("Customer account required", 403, "FORBIDDEN");
  }
}

function validateId(id: string): void {
  if (!/^[a-zA-Z0-9_-]{1,120}$/.test(id)) throw new ContentVideoError("Invalid video record ID");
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
  return safe.toLowerCase().endsWith(".mp4") ? safe : fallback;
}

export async function uploadContentVideo(
  db: D1Database,
  bucket: R2Bucket,
  identity: AuthContext,
  recordId: string,
  bytes: ArrayBuffer,
  fileName = "video.mp4"
): Promise<{ fileName: string; contentType: "video/mp4"; sizeBytes: number; hasVideo: true }> {
  assertAdmin(identity);
  validateId(recordId);
  if (bytes.byteLength < 12 || bytes.byteLength > VIDEO_MAX_BYTES) {
    throw new ContentVideoError("MP4 video must be between 12 bytes and 50 MB", 413, "FILE_SIZE_INVALID");
  }
  const signature = new Uint8Array(bytes, 4, 4);
  if (String.fromCharCode(...signature) !== "ftyp") {
    throw new ContentVideoError("File content is not a valid MP4 video", 415, "FILE_CONTENT_INVALID");
  }

  const row = await db.prepare(
    "SELECT payload_json FROM legacy_content WHERE collection_name = 'shortVideos' AND document_id = ? LIMIT 1"
  ).bind(recordId).first<{ payload_json: string }>();
  if (!row) throw new ContentVideoError("Video content record not found", 404, "NOT_FOUND");

  const payload = parsePayload(row.payload_json);
  const previous = payload.privateMedia && typeof payload.privateMedia === "object"
    ? payload.privateMedia as Record<string, unknown> : {};
  const oldKey = typeof previous.videoStorageKey === "string" ? previous.videoStorageKey : "";
  const id = crypto.randomUUID();
  const storageKey = `content/shortVideos/${recordId}/${id}.mp4`;
  const safeName = safeFileName(fileName, `${recordId}.mp4`);
  const now = new Date().toISOString();

  await bucket.put(storageKey, bytes, {
    httpMetadata: { contentType: "video/mp4", cacheControl: "private, no-store" },
    customMetadata: { collection: "shortVideos", recordId, uploadedBy: identity.uid, fileName: safeName }
  });

  const updatedPayload = {
    ...payload,
    privateMedia: { ...previous, videoStorageKey: storageKey, videoFileName: safeName, videoContentType: "video/mp4", videoSizeBytes: bytes.byteLength, videoUploadedAt: now },
    hasVideo: true
  };
  try {
    const results = await db.batch([
      db.prepare("UPDATE legacy_content SET payload_json = ?, updated_at = ? WHERE collection_name = 'shortVideos' AND document_id = ?")
        .bind(JSON.stringify(updatedPayload), now, recordId),
      db.prepare("INSERT INTO audit_events (id, actor_user_id, action, entity_type, entity_id, details_json, created_at) VALUES (?, ?, 'content.video_uploaded', 'shortVideos', ?, ?, ?)")
        .bind(crypto.randomUUID(), identity.uid, recordId, JSON.stringify({ fileName: safeName, sizeBytes: bytes.byteLength }), now)
    ]);
    if (!results[0] || (results[0].meta?.changes ?? 0) < 1) throw new Error("Video metadata was not saved");
  } catch {
    await bucket.delete(storageKey);
    throw new ContentVideoError("Video metadata could not be saved", 503, "METADATA_SAVE_FAILED");
  }

  if (oldKey.startsWith(`content/shortVideos/${recordId}/`) && oldKey !== storageKey) {
    await bucket.delete(oldKey).catch(() => undefined);
  }
  return { fileName: safeName, contentType: "video/mp4", sizeBytes: bytes.byteLength, hasVideo: true };
}

export async function downloadCustomerContentVideo(
  db: D1Database,
  bucket: R2Bucket,
  identity: AuthContext,
  recordId: string,
  rangeHeader?: string | null
): Promise<{
  object: R2ObjectBody;
  status: 200 | 206;
  contentRange?: string;
  contentLength: number;
  fileName: string;
}> {
  assertCustomer(identity);
  validateId(recordId);
  const row = await db.prepare(
    "SELECT payload_json FROM legacy_content WHERE collection_name = 'shortVideos' AND document_id = ? LIMIT 1"
  ).bind(recordId).first<{ payload_json: string }>();
  if (!row) throw new ContentVideoError("Published video not found", 404, "NOT_FOUND");
  const payload = parsePayload(row.payload_json);
  if (!isPublished(payload)) throw new ContentVideoError("Published video not found", 404, "NOT_FOUND");
  const media = payload.privateMedia && typeof payload.privateMedia === "object"
    ? payload.privateMedia as Record<string, unknown> : {};
  const storageKey = typeof media.videoStorageKey === "string" ? media.videoStorageKey : "";
  const prefix = `content/shortVideos/${recordId}/`;
  if (!storageKey.startsWith(prefix) || storageKey.includes("..") || storageKey.includes("\\")) {
    throw new ContentVideoError("Published video not found", 404, "NOT_FOUND");
  }

  const metadata = await bucket.head(storageKey);
  if (!metadata || metadata.httpMetadata?.contentType !== "video/mp4") {
    throw new ContentVideoError("Published video not found", 404, "NOT_FOUND");
  }
  const fileName = safeFileName(media.videoFileName, `${recordId}.mp4`);
  if (rangeHeader) {
    const match = /^bytes=(\d+)-(\d*)$/.exec(rangeHeader.trim());
    if (!match) throw new ContentVideoError("Only one valid byte range is supported", 416, "RANGE_NOT_SATISFIABLE");
    const start = Number(match[1]);
    const end = match[2] ? Math.min(Number(match[2]), metadata.size - 1) : metadata.size - 1;
    if (!Number.isSafeInteger(start) || !Number.isSafeInteger(end) || start >= metadata.size || end < start) {
      throw new ContentVideoError("Requested byte range is not satisfiable", 416, "RANGE_NOT_SATISFIABLE");
    }
    const length = end - start + 1;
    const object = await bucket.get(storageKey, { range: { offset: start, length } });
    if (!object) throw new ContentVideoError("Published video not found", 404, "NOT_FOUND");
    return { object, status: 206, contentRange: `bytes ${start}-${end}/${metadata.size}`, contentLength: length, fileName };
  }
  const object = await bucket.get(storageKey);
  if (!object) throw new ContentVideoError("Published video not found", 404, "NOT_FOUND");
  return { object, status: 200, contentLength: metadata.size, fileName };
}
