import type { AuthContext } from "./auth";
import { ApplicationMutationError } from "./assignments";

type RequestStatus = "requested" | "submitted";

export interface ResubmissionRequest {
  id: string;
  applicationId: string;
  requestedBy: string;
  missingItems: string[];
  note: string | null;
  status: RequestStatus;
  createdAt: string;
  submittedAt: string | null;
  responseText: string | null;
}

interface ApplicationRow {
  id: string;
  customer_id: string;
  manager_operator_id: string | null;
  status: string;
}

interface RequestRow {
  id: string;
  application_id: string;
  requested_by: string;
  missing_items_json: string;
  note: string | null;
  status: RequestStatus;
  created_at: string;
  submitted_at: string | null;
  response_text: string | null;
}

function toRecord(row: RequestRow): ResubmissionRequest {
  let missingItems: string[] = [];
  try {
    const parsed: unknown = JSON.parse(row.missing_items_json);
    if (Array.isArray(parsed)) missingItems = parsed.filter((item): item is string => typeof item === "string");
  } catch { /* malformed legacy payload is returned as an empty list */ }
  return {
    id: row.id,
    applicationId: row.application_id,
    requestedBy: row.requested_by,
    missingItems,
    note: row.note,
    status: row.status,
    createdAt: row.created_at,
    submittedAt: row.submitted_at,
    responseText: row.response_text
  };
}

async function loadApplication(db: D1Database, applicationId: string): Promise<ApplicationRow> {
  const row = await db.prepare(
    "SELECT id, customer_id, manager_operator_id, status FROM applications WHERE id = ? LIMIT 1"
  ).bind(applicationId).first<ApplicationRow>();
  if (!row) throw new ApplicationMutationError("Application not found", 404, "NOT_FOUND");
  return row;
}

export async function listResubmissionRequests(
  db: D1Database,
  identity: AuthContext,
  applicationId: string
): Promise<ResubmissionRequest[]> {
  const app = await loadApplication(db, applicationId);
  const admin = identity.roles.includes("admin") || identity.roles.includes("super_admin");
  const allowed = admin
    || (identity.roles.includes("customer") && app.customer_id === identity.uid)
    || (identity.roles.includes("manager_operator") && app.manager_operator_id === identity.uid);
  if (!allowed) throw new ApplicationMutationError("Application access denied", 403, "FORBIDDEN");
  const result = await db.prepare(
    `SELECT id, application_id, requested_by, missing_items_json, note, status, created_at, submitted_at, response_text
     FROM application_resubmission_requests WHERE application_id = ?
     ORDER BY created_at DESC`
  ).bind(applicationId).all<RequestRow>();
  return (result.results ?? []).map(toRecord);
}

export async function requestApplicationResubmission(
  db: D1Database,
  identity: AuthContext,
  applicationId: string,
  missingItemsInput: unknown,
  noteInput?: unknown
): Promise<ResubmissionRequest> {
  if (!identity.roles.includes("manager_operator")) {
    throw new ApplicationMutationError("Only the assigned Manager/Operator can request corrections", 403, "FORBIDDEN");
  }
  if (!Array.isArray(missingItemsInput) || missingItemsInput.length < 1 || missingItemsInput.length > 20
    || missingItemsInput.some((item) => typeof item !== "string" || !item.trim() || item.trim().length > 160)) {
    throw new ApplicationMutationError("List 1 to 20 missing documents or details (each up to 160 characters)", 400, "INVALID_MISSING_ITEMS");
  }
  const missingItems = [...new Set(missingItemsInput.map((item: string) => item.trim()))];
  const note = noteInput === undefined || noteInput === null ? null : String(noteInput).trim();
  if (note !== null && note.length > 500) {
    throw new ApplicationMutationError("Note must be 500 characters or fewer", 400, "INVALID_NOTE");
  }

  const app = await loadApplication(db, applicationId);
  if (app.manager_operator_id !== identity.uid) {
    throw new ApplicationMutationError("Application is not assigned to this Manager/Operator", 403, "FORBIDDEN");
  }
  if (!["assigned", "in_progress"].includes(app.status)) {
    throw new ApplicationMutationError("Corrections can be requested only for assigned or in-progress applications", 409, "INVALID_STATUS");
  }

  const id = crypto.randomUUID();
  const now = new Date().toISOString();
  const auditId = crypto.randomUUID();
  const statusEventId = crypto.randomUUID();
  const details = JSON.stringify({ requestId: id, missingItems, note });
  const result = await db.batch([
    db.prepare(
      `INSERT INTO application_resubmission_requests
       (id, application_id, requested_by, missing_items_json, note, status, created_at, submitted_at)
       VALUES (?, ?, ?, ?, ?, 'requested', ?, NULL)`
    ).bind(id, applicationId, identity.uid, JSON.stringify(missingItems), note, now),
    db.prepare(
      `UPDATE applications SET status = 'correction_required', updated_at = ?
       WHERE id = ? AND manager_operator_id = ? AND status = ?`
    ).bind(now, applicationId, identity.uid, app.status),
    db.prepare(
      `INSERT INTO application_status_events
       (id, application_id, actor_user_id, old_status, new_status, note, created_at)
       VALUES (?, ?, ?, ?, 'correction_required', ?, ?)`
    ).bind(statusEventId, applicationId, identity.uid, app.status, note ?? missingItems.join("; "), now),
    db.prepare(
      `INSERT INTO audit_events
       (id, actor_user_id, action, entity_type, entity_id, details_json, created_at)
       VALUES (?, ?, 'application.resubmission_requested', 'application', ?, ?, ?)`
    ).bind(auditId, identity.uid, applicationId, details, now),
    db.prepare(
      `INSERT INTO notifications
       (id, user_id, application_id, title, body, kind, payload_json, created_at)
       VALUES (?, ?, ?, ?, ?, ?, ?, ?)`
    ).bind(crypto.randomUUID(), app.customer_id, applicationId, "कागदपत्रे / माहिती पुन्हा पाठवा",
      "तुमच्या अर्जासाठी काही माहिती किंवा कागदपत्रे अपुरी आहेत. कृपया अर्ज उघडून पुन्हा पाठवा.",
      "application_resubmission_requested", JSON.stringify({ requestId: id, missingItems }), now)
  ]);
  if ((result[1]?.meta?.changes ?? 0) !== 1) {
    throw new ApplicationMutationError("Application changed; refresh and try again", 409, "CONFLICT");
  }
  return {
    id, applicationId, requestedBy: identity.uid, missingItems, note,
    status: "requested", createdAt: now, submittedAt: null, responseText: null
  };
}

export async function submitApplicationResubmission(
  db: D1Database,
  identity: AuthContext,
  applicationId: string,
  requestId: string,
  responseTextInput?: unknown
): Promise<{ id: string; status: "submitted"; submittedAt: string }> {
  if (!identity.roles.includes("customer")) {
    throw new ApplicationMutationError("Customer account required", 403, "FORBIDDEN");
  }
  const app = await loadApplication(db, applicationId);
  if (app.customer_id !== identity.uid) {
    throw new ApplicationMutationError("Application not found", 404, "NOT_FOUND");
  }
  if (app.status !== "correction_required" || !app.manager_operator_id) {
    throw new ApplicationMutationError("This application is not waiting for customer corrections", 409, "INVALID_STATUS");
  }
  const request = await db.prepare(
    `SELECT id, created_at FROM application_resubmission_requests
     WHERE id = ? AND application_id = ? AND status = 'requested' LIMIT 1`
  ).bind(requestId, applicationId).first<{ id: string; created_at: string }>();
  if (!request) throw new ApplicationMutationError("Open resubmission request not found", 404, "NOT_FOUND");

  const responseText = typeof responseTextInput === "string" ? responseTextInput.trim() : "";
  if (responseText.length > 5000) throw new ApplicationMutationError("Response text must be 5000 characters or fewer", 400, "INVALID_RESPONSE");
  const uploaded = await db.prepare(
    `SELECT id FROM application_documents
     WHERE application_id = ? AND uploaded_by = ? AND document_kind = 'customer_upload'
       AND is_deleted = 0 AND created_at > ? LIMIT 1`
  ).bind(applicationId, identity.uid, request.created_at).first<{ id: string }>();
  if (!uploaded && !responseText) {
    throw new ApplicationMutationError("Please upload the requested information or documents before submitting", 400, "RESUBMISSION_EMPTY");
  }

  const now = new Date().toISOString();
  const statusEventId = crypto.randomUUID();
  const auditId = crypto.randomUUID();
  const result = await db.batch([
    db.prepare(
      `UPDATE application_resubmission_requests SET status = 'submitted', submitted_at = ?, response_text = ?
       WHERE id = ? AND application_id = ? AND status = 'requested'`
    ).bind(now, responseText || null, requestId, applicationId),
    db.prepare(
      `UPDATE applications SET status = 'assigned', updated_at = ?
       WHERE id = ? AND customer_id = ? AND status = 'correction_required'`
    ).bind(now, applicationId, identity.uid),
    db.prepare(
      `INSERT INTO application_status_events
       (id, application_id, actor_user_id, old_status, new_status, note, created_at)
       VALUES (?, ?, ?, 'correction_required', 'assigned', 'ग्राहकाने मागितलेली माहिती / कागदपत्रे पुन्हा पाठवली', ?)`
    ).bind(statusEventId, applicationId, identity.uid, now),
    db.prepare(
      `INSERT INTO audit_events
       (id, actor_user_id, action, entity_type, entity_id, details_json, created_at)
       VALUES (?, ?, 'application.resubmission_submitted', 'application', ?, ?, ?)`
    ).bind(auditId, identity.uid, applicationId, JSON.stringify({ requestId, documentId: uploaded?.id ?? null, responseText: responseText || null }), now),
    db.prepare(
      `INSERT INTO notifications
       (id, user_id, application_id, title, body, kind, payload_json, created_at)
       VALUES (?, ?, ?, ?, ?, ?, ?, ?)`
    ).bind(crypto.randomUUID(), app.manager_operator_id, applicationId, "ग्राहकाने कागदपत्रे पुन्हा पाठवली",
      "ग्राहकाने मागितलेली माहिती / कागदपत्रे पुन्हा पाठवली आहेत. कृपया अर्ज तपासा.",
      "application_resubmission_submitted", JSON.stringify({ requestId }), now)
  ]);
  if ((result[0]?.meta?.changes ?? 0) !== 1 || (result[1]?.meta?.changes ?? 0) !== 1) {
    throw new ApplicationMutationError("Application changed; refresh and try again", 409, "CONFLICT");
  }
  return { id: requestId, status: "submitted", submittedAt: now };
}
