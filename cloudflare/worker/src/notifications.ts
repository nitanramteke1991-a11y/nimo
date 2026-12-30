import type { AuthContext } from "./auth";

export interface NotificationRecord {
  id: string;
  applicationId: string | null;
  title: string | null;
  body: string | null;
  kind: string | null;
  readAt: string | null;
  createdAt: string;
  payload: Record<string, unknown>;
}

export class NotificationAccessError extends Error {
  constructor(
    message: string,
    readonly status: number,
    readonly code: string
  ) {
    super(message);
    this.name = "NotificationAccessError";
  }
}

interface NotificationRow {
  id: string;
  application_id: string | null;
  title: string | null;
  body: string | null;
  kind: string | null;
  read_at: string | null;
  created_at: string;
  payload_json: string;
}

function toNotification(row: NotificationRow): NotificationRecord {
  let payload: Record<string, unknown> = {};
  try {
    const parsed: unknown = JSON.parse(row.payload_json || "{}");
    if (parsed && typeof parsed === "object" && !Array.isArray(parsed)) {
      payload = parsed as Record<string, unknown>;
    }
  } catch {
    payload = {};
  }
  return {
    id: row.id,
    applicationId: row.application_id,
    title: row.title,
    body: row.body,
    kind: row.kind,
    readAt: row.read_at,
    createdAt: row.created_at,
    payload
  };
}

export async function listNotifications(
  db: D1Database,
  identity: AuthContext,
  requestedLimit = 50
): Promise<NotificationRecord[]> {
  const limit = Math.min(100, Math.max(1, Math.trunc(requestedLimit) || 50));
  const result = await db.prepare(
    `SELECT id, application_id, title, body, kind, read_at, created_at, payload_json
     FROM notifications
     WHERE user_id = ?
     ORDER BY created_at DESC
     LIMIT ?`
  ).bind(identity.uid, limit).all<NotificationRow>();
  return (result.results ?? []).map(toNotification);
}

export async function markNotificationRead(
  db: D1Database,
  identity: AuthContext,
  notificationId: string
): Promise<{ id: string; read: true; readAt: string }> {
  const now = new Date().toISOString();
  await db.prepare(
    `UPDATE notifications
     SET read_at = COALESCE(read_at, ?)
     WHERE id = ? AND user_id = ?`
  ).bind(now, notificationId, identity.uid).run();

  const row = await db.prepare(
    `SELECT id, read_at FROM notifications
     WHERE id = ? AND user_id = ?
     LIMIT 1`
  ).bind(notificationId, identity.uid).first<{ id: string; read_at: string | null }>();

  if (!row) {
    throw new NotificationAccessError("Notification not found", 404, "NOT_FOUND");
  }
  return { id: row.id, read: true, readAt: row.read_at ?? now };
}
