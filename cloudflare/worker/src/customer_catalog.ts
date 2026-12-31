import type { AuthContext } from "./auth";

export type CustomerCatalogKind = "services" | "categories";

export class CustomerCatalogError extends Error {
  readonly status: number;
  readonly code: string;

  constructor(message: string, status = 403, code = "FORBIDDEN") {
    super(message);
    this.name = "CustomerCatalogError";
    this.status = status;
    this.code = code;
  }
}

function assertCustomer(identity: AuthContext): void {
  if (!identity.roles.includes("customer")) {
    throw new CustomerCatalogError("Customer account required");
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

/** Customer reads are restricted to active public catalog entries. */
export async function listCustomerCatalog(
  db: D1Database,
  identity: AuthContext,
  kind: CustomerCatalogKind
): Promise<Array<Record<string, unknown>>> {
  assertCustomer(identity);
  const table = kind === "services" ? "services" : "categories";
  const rows = await db.prepare(
    `SELECT id, name, active, payload_json
     FROM ${table}
     WHERE active = 1
     ORDER BY lower(COALESCE(name, id)) ASC
     LIMIT 500`
  ).all<{
    id: string;
    name: string | null;
    active: number;
    payload_json: string;
  }>();

  return (rows.results ?? []).map((row) => {
    const payload = parsePayload(row.payload_json);
    // Private R2 storage keys are never returned by customer-facing catalog reads.
    delete payload.privateMedia;
    return {
    ...payload,
    id: row.id,
    name: row.name,
    active: row.active === 1
  };
  });
}

export interface CreateCustomerApplicationInput {
  serviceId: string;
  formData: unknown[];
}

export async function createCustomerApplication(
  db: D1Database,
  identity: AuthContext,
  input: CreateCustomerApplicationInput
): Promise<{
  id: string;
  customer_id: string;
  status: "pending";
  payment_status: "pending";
}> {
  assertCustomer(identity);

  const serviceId = typeof input.serviceId === "string" ? input.serviceId.trim() : "";
  if (!/^[a-zA-Z0-9_-]{1,100}$/.test(serviceId)) {
    throw new CustomerCatalogError("Valid serviceId is required", 400, "BAD_REQUEST");
  }
  if (!Array.isArray(input.formData) || input.formData.length > 100) {
    throw new CustomerCatalogError("formData must be an array with at most 100 items", 400, "BAD_REQUEST");
  }

  const formDataJson = JSON.stringify(input.formData);
  if (formDataJson.length > 100_000) {
    throw new CustomerCatalogError("Application form data is too large", 413, "PAYLOAD_TOO_LARGE");
  }

  const service = await db.prepare(
    `SELECT id, name, active, payload_json
     FROM services
     WHERE id = ? AND active = 1
     LIMIT 1`
  ).bind(serviceId).first<{
    id: string;
    name: string | null;
    active: number;
    payload_json: string;
  }>();

  if (!service) {
    throw new CustomerCatalogError("Selected service is unavailable", 404, "SERVICE_NOT_AVAILABLE");
  }

  const id = crypto.randomUUID();
  const now = new Date().toISOString();
  const serviceSnapshot = JSON.stringify([{
    ...parsePayload(service.payload_json),
    id: service.id,
    name: service.name,
    active: true
  }]);
  const metadata = JSON.stringify({ source: "customer_app" });

  const results = await db.batch([
    db.prepare(
      `INSERT INTO applications
       (id, application_number, customer_id, status, service_snapshot_json,
        form_data_json, metadata_json, payment_status, created_at, updated_at)
       VALUES (?, NULL, ?, 'pending', ?, ?, ?, 'pending', ?, ?)`
    ).bind(id, identity.uid, serviceSnapshot, formDataJson, metadata, now, now),
    db.prepare(
      `INSERT INTO application_status_events
       (id, application_id, actor_user_id, old_status, new_status, note, created_at)
       VALUES (?, ?, ?, NULL, 'pending', NULL, ?)`
    ).bind(crypto.randomUUID(), id, identity.uid, now),
    db.prepare(
      `INSERT INTO audit_events
       (id, actor_user_id, action, entity_type, entity_id, details_json, created_at)
       VALUES (?, ?, 'application.created', 'application', ?, ?, ?)`
    ).bind(crypto.randomUUID(), identity.uid, id, JSON.stringify({ serviceId }), now)
  ]);

  if (!results[0] || (results[0].meta?.changes ?? 0) !== 1) {
    throw new Error("Customer application was not created");
  }

  return {
    id,
    customer_id: identity.uid,
    status: "pending",
    payment_status: "pending"
  };
}
