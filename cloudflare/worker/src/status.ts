import type { AuthContext } from "./auth";
import { ApplicationMutationError } from "./assignments";

type ApplicationStatus =
  | "pending"
  | "under_review"
  | "correction_required"
  | "assigned"
  | "in_progress"
  | "work_submitted"
  | "completed"
  | "rejected";

interface CurrentApplication {
  id: string;
  status: ApplicationStatus;
  manager_operator_id: string | null;
}

const ADMIN_TRANSITIONS: Partial<Record<ApplicationStatus, ApplicationStatus[]>> = {
  pending: ["under_review"],
  under_review: ["correction_required", "rejected"],
  correction_required: ["under_review"],
  work_submitted: ["completed", "correction_required"],
  completed: ["under_review"]
};

const MANAGER_TRANSITIONS: Partial<Record<ApplicationStatus, ApplicationStatus[]>> = {
  assigned: ["in_progress"],
  in_progress: ["work_submitted"]
};

function actorCanTransition(
  identity: AuthContext,
  current: ApplicationStatus,
  next: ApplicationStatus,
  assignedManagerId: string | null
): boolean {
  const isAdmin = identity.roles.includes("admin") || identity.roles.includes("super_admin");
  if (isAdmin) return (ADMIN_TRANSITIONS[current] ?? []).includes(next);

  const isManager = identity.roles.includes("manager_operator");
  return isManager
    && assignedManagerId === identity.uid
    && (MANAGER_TRANSITIONS[current] ?? []).includes(next);
}

export async function transitionApplicationStatus(
  db: D1Database,
  identity: AuthContext,
  applicationId: string,
  nextStatus: string,
  note?: string
): Promise<{ id: string; status: ApplicationStatus }> {
  const validStatuses: ApplicationStatus[] = [
    "pending", "under_review", "correction_required", "assigned",
    "in_progress", "work_submitted", "completed", "rejected"
  ];
  if (!validStatuses.includes(nextStatus as ApplicationStatus)) {
    throw new ApplicationMutationError("Invalid application status");
  }
  if (note !== undefined && (typeof note !== "string" || note.length > 500)) {
    throw new ApplicationMutationError("Status note must be 500 characters or fewer");
  }

  const application = await db
    .prepare("SELECT id, status, manager_operator_id FROM applications WHERE id = ? LIMIT 1")
    .bind(applicationId)
    .first<CurrentApplication>();

  if (!application) {
    throw new ApplicationMutationError("Application not found", 404, "NOT_FOUND");
  }

  const next = nextStatus as ApplicationStatus;
  if (!actorCanTransition(identity, application.status, next, application.manager_operator_id)) {
    throw new ApplicationMutationError("This status change is not allowed", 403, "FORBIDDEN");
  }

  const now = new Date().toISOString();
  const isCompletion = next === "completed";
  const isReopen = application.status === "completed" && next === "under_review";
  const deleteAfter = isCompletion
    ? new Date(Date.now() + 7 * 24 * 60 * 60 * 1000).toISOString()
    : null;
  const statusEventId = crypto.randomUUID();
  const auditId = crypto.randomUUID();
  const details = JSON.stringify({ from: application.status, to: next, note: note ?? null });

  const results = await db.batch([
    db.prepare(
      `UPDATE applications
       SET status = ?,
           updated_at = ?,
           completion_marked_at = CASE WHEN ? = 1 THEN ? WHEN ? = 1 THEN NULL ELSE completion_marked_at END,
           documents_delete_after = CASE WHEN ? = 1 THEN ? WHEN ? = 1 THEN NULL ELSE documents_delete_after END,
           documents_deleted_at = CASE WHEN ? = 1 THEN NULL ELSE documents_deleted_at END
       WHERE id = ? AND status = ? AND manager_operator_id IS ?
         AND (? = 0 OR EXISTS (
           SELECT 1 FROM applications
           WHERE id = ? AND documents_deleted_at IS NOT NULL
         ) OR NOT EXISTS (
           SELECT 1 FROM application_documents
           WHERE application_id = ? AND is_deleted = 1
             AND document_kind != 'generated_output'
         ))`
    ).bind(
      next, now,
      isCompletion ? 1 : 0, now,
      isReopen ? 1 : 0,
      isCompletion ? 1 : 0, deleteAfter,
      isReopen ? 1 : 0,
      isCompletion ? 1 : 0,
      applicationId, application.status, application.manager_operator_id,
      isReopen ? 1 : 0, applicationId, applicationId
    ),
    db.prepare(
      `INSERT INTO application_status_events
       (id, application_id, actor_user_id, old_status, new_status, note, created_at)
       SELECT ?, ?, ?, ?, ?, ?, ?
       WHERE EXISTS (SELECT 1 FROM applications WHERE id = ? AND status = ? AND updated_at = ?)`
    ).bind(
      statusEventId, applicationId, identity.uid, application.status, next, note ?? null, now,
      applicationId, next, now
    ),
    db.prepare(
      `INSERT INTO audit_events
       (id, actor_user_id, action, entity_type, entity_id, details_json, created_at)
       SELECT ?, ?, 'application.status_changed', 'application', ?, ?, ?
       WHERE EXISTS (SELECT 1 FROM applications WHERE id = ? AND status = ? AND updated_at = ?)`
    ).bind(auditId, identity.uid, applicationId, details, now, applicationId, next, now)
  ]);

  if (!results[0] || (results[0].meta?.changes ?? 0) !== 1) {
    throw new ApplicationMutationError("Application changed; refresh and try again", 409, "CONFLICT");
  }

  return { id: applicationId, status: next };
}
