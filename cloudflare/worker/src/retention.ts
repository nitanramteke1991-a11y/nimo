interface DueApplicationRow { id: string; }
interface CleanupDocumentRow {
  id: string;
  r2_object_key: string;
  document_kind: string;
  is_deleted: number;
  deleted_at: string | null;
}

export interface CleanupResult {
  applicationsChecked: number;
  documentsDeleted: number;
  applicationsCompleted: number;
}

/**
 * Deletes temporary/source documents only after the Admin-completion retention window.
 * Generated outputs are deliberately retained so paid certificates remain available.
 *
 * D1 first marks a document as pending deletion (is_deleted=1, deleted_at=NULL).
 * Admin reopen is blocked while such a claim exists. Only then is the R2 object
 * deleted and deleted_at finalized. A failed/crashed R2 delete remains pending and
 * is retried by the next cron run; R2 delete is idempotent.
 */
export async function cleanupExpiredApplicationDocuments(
  db: D1Database,
  bucket: R2Bucket,
  now = new Date().toISOString(),
  applicationLimit = 25
): Promise<CleanupResult> {
  const due = await db.prepare(
    `SELECT id FROM applications
     WHERE status = 'completed'
       AND documents_delete_after IS NOT NULL
       AND documents_delete_after <= ?
       AND documents_deleted_at IS NULL
     ORDER BY documents_delete_after ASC
     LIMIT ?`
  ).bind(now, applicationLimit).all<DueApplicationRow>();

  const result: CleanupResult = {
    applicationsChecked: 0,
    documentsDeleted: 0,
    applicationsCompleted: 0
  };

  for (const item of due.results ?? []) {
    result.applicationsChecked += 1;
    const current = await db.prepare(
      `SELECT id FROM applications
       WHERE id = ? AND status = 'completed'
         AND documents_delete_after IS NOT NULL
         AND documents_delete_after <= ?
         AND documents_deleted_at IS NULL
       LIMIT 1`
    ).bind(item.id, now).first<DueApplicationRow>();
    if (!current) continue;

    // Include pending claims (is_deleted=1, deleted_at=NULL) so interrupted
    // deletions are retried instead of being silently treated as complete.
    const docs = await db.prepare(
      `SELECT id, r2_object_key, document_kind, is_deleted, deleted_at
       FROM application_documents
       WHERE application_id = ?
         AND document_kind != 'generated_output'
         AND (is_deleted = 0 OR deleted_at IS NULL)
       ORDER BY created_at ASC`
    ).bind(item.id).all<CleanupDocumentRow>();

    for (const doc of docs.results ?? []) {
      const stillDue = await db.prepare(
        `SELECT id FROM applications
         WHERE id = ? AND status = 'completed'
           AND documents_delete_after IS NOT NULL
           AND documents_delete_after <= ?
           AND documents_deleted_at IS NULL
         LIMIT 1`
      ).bind(item.id, now).first<DueApplicationRow>();
      if (!stillDue) break;

      if (doc.is_deleted === 0) {
        // This conditional D1 update is the serialization point against Admin reopen.
        const claim = await db.prepare(
          `UPDATE application_documents
           SET is_deleted = 1, deleted_at = NULL
           WHERE id = ? AND application_id = ? AND is_deleted = 0
             AND document_kind != 'generated_output'
             AND EXISTS (
               SELECT 1 FROM applications
               WHERE id = ? AND status = 'completed'
                 AND documents_delete_after IS NOT NULL
                 AND documents_delete_after <= ?
                 AND documents_deleted_at IS NULL
             )`
        ).bind(doc.id, item.id, item.id, now).run();
        if ((claim.meta?.changes ?? 0) !== 1) continue;
      } else if (doc.is_deleted !== 1 || doc.deleted_at !== null) {
        continue;
      }

      // If this fails or the Worker stops, the pending claim remains visible
      // and blocks reopening; the next scheduled run retries this idempotent delete.
      await bucket.delete(doc.r2_object_key);
      const deletedAt = new Date().toISOString();
      const finalized = await db.batch([
        db.prepare(
          `UPDATE application_documents
           SET deleted_at = ?
           WHERE id = ? AND application_id = ? AND is_deleted = 1
             AND deleted_at IS NULL
             AND document_kind != 'generated_output'`
        ).bind(deletedAt, doc.id, item.id),
        db.prepare(
          `INSERT INTO audit_events
           (id, actor_user_id, action, entity_type, entity_id, details_json, created_at)
           SELECT ?, NULL, 'application.document_auto_deleted', 'application', ?, ?, ?
           WHERE EXISTS (
             SELECT 1 FROM application_documents
             WHERE id = ? AND application_id = ? AND is_deleted = 1 AND deleted_at = ?
           )`
        ).bind(
          crypto.randomUUID(), item.id,
          JSON.stringify({ documentId: doc.id, reason: "completed_retention_period" }),
          deletedAt, doc.id, item.id, deletedAt
        )
      ]);
      if ((finalized[0]?.meta?.changes ?? 0) === 1) result.documentsDeleted += 1;
    }

    const remaining = await db.prepare(
      `SELECT COUNT(*) AS count FROM application_documents
       WHERE application_id = ? AND document_kind != 'generated_output'
         AND (is_deleted = 0 OR deleted_at IS NULL)`
    ).bind(item.id).first<{ count: number }>();

    if ((remaining?.count ?? 0) === 0) {
      const completedAt = new Date().toISOString();
      const update = await db.prepare(
        `UPDATE applications SET documents_deleted_at = ?
         WHERE id = ? AND status = 'completed'
           AND documents_delete_after IS NOT NULL
           AND documents_delete_after <= ?
           AND documents_deleted_at IS NULL
           AND NOT EXISTS (
             SELECT 1 FROM application_documents
             WHERE application_id = ? AND document_kind != 'generated_output'
               AND is_deleted = 1 AND deleted_at IS NULL
           )`
      ).bind(completedAt, item.id, now, item.id).run();
      if ((update.meta?.changes ?? 0) === 1) result.applicationsCompleted += 1;
    }
  }

  return result;
}
