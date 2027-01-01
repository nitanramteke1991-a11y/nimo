import type { AuthContext } from "./auth";

export type AdminContentCollection =
  | "news"
  | "newsBanners"
  | "banners"
  | "bannerCategories"
  | "homeHeading"
  | "app_config"
  | "homeSections"
  | "liveChannels"
  | "governmentResolutions"
  | "offlineForms"
  | "shortVideos"
  | "officialWebsites"
  | "subscriptionPlans"
  | "supportPages"
  | "referralSettings";

const ALLOWED: ReadonlySet<string> = new Set([
  "news", "newsBanners", "banners", "bannerCategories", "homeHeading", "app_config", "homeSections", "liveChannels", "governmentResolutions", "offlineForms", "shortVideos", "officialWebsites", "subscriptionPlans", "supportPages", "referralSettings"
]);

export class AdminContentError extends Error {
  readonly status: number;
  readonly code: string;
  constructor(message: string, status = 400, code = "BAD_REQUEST") {
    super(message);
    this.name = "AdminContentError";
    this.status = status;
    this.code = code;
  }
}

function assertAdmin(identity: AuthContext): void {
  if (!identity.roles.includes("admin") && !identity.roles.includes("super_admin")) {
    throw new AdminContentError("Only Admin can manage content", 403, "FORBIDDEN");
  }
}

function validateCollection(collection: string): asserts collection is AdminContentCollection {
  if (!ALLOWED.has(collection)) throw new AdminContentError("Unsupported content collection", 404, "NOT_FOUND");
}

function validateId(id: string): void {
  if (!/^[a-zA-Z0-9_-]{1,120}$/.test(id)) {
    throw new AdminContentError("Invalid content record ID", 400, "BAD_REQUEST");
  }
}

function parsePayload(raw: string): Record<string, unknown> {
  try {
    const value: unknown = JSON.parse(raw);
    return value && typeof value === "object" && !Array.isArray(value)
      ? value as Record<string, unknown>
      : {};
  } catch {
    return {};
  }
}

export async function listAdminContent(
  db: D1Database,
  identity: AuthContext,
  collection: string
): Promise<Array<{ id: string; payload: Record<string, unknown>; updatedAt: string | null }>> {
  assertAdmin(identity);
  validateCollection(collection);
  const rows = await db.prepare(
    "SELECT document_id, payload_json, updated_at FROM legacy_content WHERE collection_name = ? ORDER BY updated_at DESC, document_id ASC LIMIT 500"
  ).bind(collection).all<{ document_id: string; payload_json: string; updated_at: string | null }>();
  return (rows.results ?? []).map(row => ({
    id: row.document_id,
    payload: parsePayload(row.payload_json),
    updatedAt: row.updated_at
  }));
}

export async function getAdminContent(
  db: D1Database,
  identity: AuthContext,
  collection: string,
  id: string
): Promise<{ id: string; payload: Record<string, unknown>; updatedAt: string | null } | null> {
  assertAdmin(identity);
  validateCollection(collection);
  validateId(id);
  const row = await db.prepare(
    "SELECT payload_json, updated_at FROM legacy_content WHERE collection_name = ? AND document_id = ? LIMIT 1"
  ).bind(collection, id).first<{ payload_json: string; updated_at: string | null }>();
  return row ? { id, payload: parsePayload(row.payload_json), updatedAt: row.updated_at } : null;
}

export async function saveAdminContent(
  db: D1Database,
  identity: AuthContext,
  collection: string,
  id: string,
  input: Record<string, unknown>
): Promise<{ id: string; updatedAt: string }> {
  assertAdmin(identity);
  validateCollection(collection);
  validateId(id);
  const payload = input.payload;
  if (!payload || typeof payload !== "object" || Array.isArray(payload)) {
    throw new AdminContentError("A content payload object is required", 400, "BAD_REQUEST");
  }
  const payloadJson = JSON.stringify(payload);
  if (payloadJson.length > 200_000) {
    throw new AdminContentError("Content payload is too large", 413, "PAYLOAD_TOO_LARGE");
  }
  const now = new Date().toISOString();
  const statements = [
    db.prepare(
      "INSERT INTO legacy_content (collection_name, document_id, payload_json, updated_at) VALUES (?, ?, ?, ?) ON CONFLICT(collection_name, document_id) DO UPDATE SET payload_json = excluded.payload_json, updated_at = excluded.updated_at"
    ).bind(collection, id, payloadJson, now),
    db.prepare(
      "INSERT INTO audit_events (id, actor_user_id, action, entity_type, entity_id, details_json, created_at) VALUES (?, ?, 'admin.content_saved', ?, ?, ?, ?)"
    ).bind(crypto.randomUUID(), identity.uid, collection, id, JSON.stringify({ payloadBytes: payloadJson.length }), now)
  ];
  const results = await db.batch(statements);
  if (!results[0] || (results[0].meta?.changes ?? 0) < 1) throw new Error("Content record was not saved");
  return { id, updatedAt: now };
}
