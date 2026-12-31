import type { AuthContext } from "./auth";

export type CatalogKind = "services" | "categories";

export class CatalogAccessError extends Error {
  readonly status: number;
  readonly code: string;

  constructor(message: string, status = 403, code = "FORBIDDEN") {
    super(message);
    this.name = "CatalogAccessError";
    this.status = status;
    this.code = code;
  }
}

function isAdmin(identity: AuthContext): boolean {
  return identity.roles.includes("admin") || identity.roles.includes("super_admin");
}

function assertAdmin(identity: AuthContext): void {
  if (!isAdmin(identity)) {
    throw new CatalogAccessError("Only Admin can manage catalog records");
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

export async function listCatalog(
  db: D1Database,
  identity: AuthContext,
  kind: CatalogKind
): Promise<Array<Record<string, unknown>>> {
  assertAdmin(identity);
  const table = kind === "services" ? "services" : "categories";
  const rows = await db.prepare(
    `SELECT id, name, active, payload_json, updated_at FROM ${table}
     ORDER BY lower(COALESCE(name, id)) ASC LIMIT 500`
  ).all<{
    id: string;
    name: string | null;
    active: number;
    payload_json: string;
    updated_at: string | null;
  }>();

  return (rows.results ?? []).map((row) => ({
    id: row.id,
    name: row.name,
    active: row.active === 1,
    payload: parsePayload(row.payload_json),
    updatedAt: row.updated_at
  }));
}

export async function saveCatalogRecord(
  db: D1Database,
  identity: AuthContext,
  kind: CatalogKind,
  id: string,
  input: Record<string, unknown>
): Promise<{ id: string; name: string; active: boolean }> {
  assertAdmin(identity);
  if (!/^[a-zA-Z0-9_-]{1,100}$/.test(id)) {
    throw new CatalogAccessError("Invalid catalog record ID", 400, "BAD_REQUEST");
  }

  const name = typeof input.name === "string" ? input.name.trim() : "";
  if (!name || name.length > 160) {
    throw new CatalogAccessError("Name is required and must be 160 characters or fewer", 400, "BAD_REQUEST");
  }
  if (typeof input.active !== "boolean") {
    throw new CatalogAccessError("Active status must be true or false", 400, "BAD_REQUEST");
  }
  const payload = input.payload;
  if (!payload || typeof payload !== "object" || Array.isArray(payload)) {
    throw new CatalogAccessError("A catalog payload object is required", 400, "BAD_REQUEST");
  }

  const normalizedPayload = {
    ...(payload as Record<string, unknown>),
    id,
    name,
    active: input.active
  };
  const payloadJson = JSON.stringify(normalizedPayload);
  if (payloadJson.length > 200_000) {
    throw new CatalogAccessError("Catalog payload is too large", 413, "PAYLOAD_TOO_LARGE");
  }

  const now = new Date().toISOString();
  const auditId = crypto.randomUUID();
  const table = kind === "services" ? "services" : "categories";
  const statements = kind === "services"
    ? [
        db.prepare(
          `INSERT INTO services (id, name, active, payload_json, updated_at)
           VALUES (?, ?, ?, ?, ?)
           ON CONFLICT(id) DO UPDATE SET
             name = excluded.name,
             active = excluded.active,
             payload_json = excluded.payload_json,
             updated_at = excluded.updated_at`
        ).bind(id, name, input.active ? 1 : 0, payloadJson, now),
        db.prepare(
          `INSERT INTO audit_events
           (id, actor_user_id, action, entity_type, entity_id, details_json, created_at)
           VALUES (?, ?, ?, 'service', ?, ?, ?)`
        ).bind(auditId, identity.uid, "catalog.service.saved", id,
          JSON.stringify({ name, active: input.active }), now)
      ]
    : [
        db.prepare(
          `INSERT INTO categories (id, name, active, payload_json, updated_at)
           VALUES (?, ?, ?, ?, ?)
           ON CONFLICT(id) DO UPDATE SET
             name = excluded.name,
             active = excluded.active,
             payload_json = excluded.payload_json,
             updated_at = excluded.updated_at`
        ).bind(id, name, input.active ? 1 : 0, payloadJson, now),
        db.prepare(
          `INSERT INTO audit_events
           (id, actor_user_id, action, entity_type, entity_id, details_json, created_at)
           VALUES (?, ?, ?, 'category', ?, ?, ?)`
        ).bind(auditId, identity.uid, "catalog.category.saved", id,
          JSON.stringify({ name, active: input.active }), now)
      ];

  const result = await db.batch(statements);
  if (!result[0] || (result[0].meta?.changes ?? 0) < 1) {
    throw new Error("Catalog record was not saved");
  }
  return { id, name, active: input.active };
}
