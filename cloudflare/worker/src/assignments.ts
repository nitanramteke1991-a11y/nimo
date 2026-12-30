import type { AuthContext } from "./auth";

export class ApplicationMutationError extends Error {
  readonly status: number;
  readonly code: string;

  constructor(message: string, status = 400, code = "INVALID_APPLICATION_CHANGE") {
    super(message);
    this.name = "ApplicationMutationError";
    this.status = status;
    this.code = code;
  }
}

function isAdmin(identity: AuthContext): boolean {
  return identity.roles.includes("admin") || identity.roles.includes("super_admin");
}

export async function assignApplication(
  db: D1Database,
  identity: AuthContext,
  applicationId: string,
  managerOperatorId: string
): Promise<{ id: string; manager_operator_id: string; status: "assigned" }> {
  if (!isAdmin(identity)) {
    throw new ApplicationMutationError("Only Admin can assign applications", 403, "FORBIDDEN");
  }
  if (!applicationId || !managerOperatorId) {
    throw new ApplicationMutationError("Application and Manager/Operator are required");
  }

  const application = await db
    .prepare("SELECT id, status, manager_operator_id FROM applications WHERE id = ? LIMIT 1")
    .bind(applicationId)
    .first<{ id: string; status: string; manager_operator_id: string | null }>();

  if (!application) {
    throw new ApplicationMutationError("Application not found", 404, "NOT_FOUND");
  }
  if (!["under_review", "assigned"].includes(application.status)) {
    throw new ApplicationMutationError("Application must be reviewed before assignment", 409, "INVALID_STATUS");
  }

  const manager = await db
    .prepare(
      `SELECT users.id
       FROM users
       INNER JOIN user_roles ON user_roles.user_id = users.id
       WHERE users.id = ?
         AND users.is_deactivated = 0
         AND user_roles.role = 'manager_operator'
         AND user_roles.is_active = 1
       LIMIT 1`
    )
    .bind(managerOperatorId)
    .first<{ id: string }>();

  if (!manager) {
    throw new ApplicationMutationError("Active Manager/Operator account not found", 400, "INVALID_ASSIGNEE");
  }

  const now = new Date().toISOString();
  const auditId = crypto.randomUUID();
  const details = JSON.stringify({
    previousManagerOperatorId: application.manager_operator_id,
    managerOperatorId
  });

  const results = await db.batch([
    db.prepare(
      `UPDATE applications
       SET manager_operator_id = ?, status = 'assigned', updated_at = ?
       WHERE id = ? AND status = ? AND manager_operator_id IS ?`
    ).bind(managerOperatorId, now, applicationId, application.status, application.manager_operator_id),
    db.prepare(
      `INSERT INTO audit_events
       (id, actor_user_id, action, entity_type, entity_id, details_json, created_at)
       SELECT ?, ?, 'application.assigned', 'application', ?, ?, ?
       WHERE EXISTS (
         SELECT 1 FROM applications
         WHERE id = ? AND manager_operator_id = ? AND status = 'assigned' AND updated_at = ?
       )`
    ).bind(auditId, identity.uid, applicationId, details, now, applicationId, managerOperatorId, now)
  ]);

  if (!results[0] || (results[0].meta?.changes ?? 0) !== 1) {
    throw new ApplicationMutationError("Application changed; refresh and try again", 409, "CONFLICT");
  }

  return { id: applicationId, manager_operator_id: managerOperatorId, status: "assigned" };
}
