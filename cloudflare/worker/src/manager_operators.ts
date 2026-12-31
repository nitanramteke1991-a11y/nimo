import type { AuthContext } from "./auth";

export interface ManagerOperatorRecord {
  id: string;
  name: string | null;
  email: string | null;
  phone: string | null;
}

export class ManagerDirectoryAccessError extends Error {
  readonly status = 403;
  readonly code = "FORBIDDEN";

  constructor() {
    super("Only Admin can view the Manager/Operator directory");
    this.name = "ManagerDirectoryAccessError";
  }
}

function isAdmin(identity: AuthContext): boolean {
  return identity.roles.includes("admin") || identity.roles.includes("super_admin");
}

export async function listManagerOperators(
  db: D1Database,
  identity: AuthContext
): Promise<ManagerOperatorRecord[]> {
  if (!isAdmin(identity)) throw new ManagerDirectoryAccessError();

  const result = await db.prepare(
    `SELECT users.id, users.name, users.email, users.phone_e164
     FROM users
     INNER JOIN user_roles ON user_roles.user_id = users.id
     WHERE users.is_deactivated = 0
       AND user_roles.role = 'manager_operator'
       AND user_roles.is_active = 1
     ORDER BY lower(COALESCE(users.name, users.id)) ASC`
  ).all<{
    id: string;
    name: string | null;
    email: string | null;
    phone_e164: string | null;
  }>();

  return (result.results ?? []).map((row) => ({
    id: row.id,
    name: row.name,
    email: row.email,
    phone: row.phone_e164
  }));
}
