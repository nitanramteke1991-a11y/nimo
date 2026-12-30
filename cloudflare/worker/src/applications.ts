import type { AuthContext } from "./auth";

export interface ApplicationRow {
  id: string;
  application_number: number | null;
  customer_id: string;
  manager_operator_id: string | null;
  status: string;
  payment_status: string;
  created_at: string | null;
  updated_at: string | null;
}

type RawApplicationRow = Record<string, unknown>;

export class ApplicationAccessError extends Error {
  constructor() {
    super("Application access denied");
    this.name = "ApplicationAccessError";
  }
}

const SAFE_COLUMNS = `
  id,
  application_number,
  customer_id,
  manager_operator_id,
  status,
  payment_status,
  created_at,
  updated_at
`;

function safeApplication(row: RawApplicationRow): ApplicationRow {
  return {
    id: String(row.id),
    application_number: typeof row.application_number === "number" ? row.application_number : null,
    customer_id: String(row.customer_id),
    manager_operator_id: typeof row.manager_operator_id === "string" ? row.manager_operator_id : null,
    status: String(row.status),
    payment_status: String(row.payment_status),
    created_at: typeof row.created_at === "string" ? row.created_at : null,
    updated_at: typeof row.updated_at === "string" ? row.updated_at : null
  };
}

function primaryRole(identity: AuthContext): "admin" | "manager_operator" | "customer" {
  if (identity.roles.includes("admin") || identity.roles.includes("super_admin")) {
    return "admin";
  }
  if (identity.roles.includes("manager_operator")) return "manager_operator";
  if (identity.roles.includes("customer")) return "customer";
  throw new ApplicationAccessError();
}

export async function listApplications(
  db: D1Database,
  identity: AuthContext
): Promise<ApplicationRow[]> {
  const role = primaryRole(identity);
  let statement = `SELECT ${SAFE_COLUMNS} FROM applications ORDER BY created_at DESC`;

  if (role === "customer") {
    statement = `SELECT ${SAFE_COLUMNS} FROM applications WHERE customer_id = ? ORDER BY created_at DESC`;
  } else if (role === "manager_operator") {
    statement = `SELECT ${SAFE_COLUMNS} FROM applications WHERE manager_operator_id = ? ORDER BY created_at DESC`;
  }

  const query = db.prepare(statement);
  const result = role === "admin"
    ? await query.all<RawApplicationRow>()
    : await query.bind(identity.uid).all<RawApplicationRow>();

  return (result.results ?? []).map(safeApplication);
}

export async function getApplication(
  db: D1Database,
  identity: AuthContext,
  applicationId: string
): Promise<ApplicationRow | null> {
  const role = primaryRole(identity);
  const row = await db
    .prepare(`SELECT ${SAFE_COLUMNS} FROM applications WHERE id = ? LIMIT 1`)
    .bind(applicationId)
    .first<RawApplicationRow>();

  if (!row) return null;

  if (role === "customer" && row.customer_id !== identity.uid) return null;
  if (role === "manager_operator" && row.manager_operator_id !== identity.uid) return null;

  return safeApplication(row);
}
