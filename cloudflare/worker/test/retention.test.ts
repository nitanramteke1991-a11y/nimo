import { describe, expect, it, vi } from "vitest";
import { cleanupExpiredApplicationDocuments } from "../src/retention";

const NOW = "2027-01-10T02:00:00.000Z";

function makeDb(options: { reopened?: boolean; docs?: Array<Record<string, unknown>> } = {}) {
  const app = {
    id: "app-1",
    status: options.reopened ? "under_review" : "completed",
    documents_delete_after: "2027-01-09T00:00:00.000Z",
    documents_deleted_at: null as string | null
  };
  const docs = options.docs ?? [
    { id: "doc-1", r2_object_key: "private/app-1/source.pdf", document_kind: "customer_upload", is_deleted: 0, deleted_at: null },
    { id: "doc-output", r2_object_key: "private/app-1/certificate.pdf", document_kind: "generated_output", is_deleted: 0, deleted_at: null }
  ];
  const prepare = vi.fn((sql: string) => ({
    bind: (...values: unknown[]) => ({
      all: async () => {
        if (sql.includes("SELECT id FROM applications")) {
          return { results: app.status === "completed" ? [{ id: app.id }] : [] };
        }
        if (sql.includes("FROM application_documents")) {
          return { results: docs.filter((doc) =>
            doc.document_kind !== "generated_output"
            && (doc.is_deleted === 0 || doc.deleted_at === null)
          ).map((doc) => ({ ...doc })) };
        }
        return { results: [] };
      },
      first: async () => {
        if (sql.includes("COUNT(*)")) {
          return { count: docs.filter((doc) =>
            doc.document_kind !== "generated_output"
            && (doc.is_deleted === 0 || doc.deleted_at === null)
          ).length };
        }
        if (sql.includes("FROM applications")) {
          return app.status === "completed" && !app.documents_deleted_at ? { id: app.id } : null;
        }
        return null;
      },
      run: async () => {
        if (sql.includes("UPDATE application_documents") && sql.includes("SET is_deleted = 1")) {
          const doc = docs.find((item) => item.id === values[0]);
          if (!doc || doc.is_deleted !== 0 || app.status !== "completed") return { meta: { changes: 0 } };
          doc.is_deleted = 1;
          doc.deleted_at = null;
          return { meta: { changes: 1 } };
        }
        if (sql.includes("UPDATE application_documents") && sql.includes("SET deleted_at = ?")) {
          const doc = docs.find((item) => item.id === values[1]);
          if (!doc || doc.is_deleted !== 1 || doc.deleted_at !== null) return { meta: { changes: 0 } };
          doc.deleted_at = values[0];
          return { meta: { changes: 1 } };
        }
        if (sql.includes("INSERT INTO audit_events")) return { meta: { changes: 1 } };
        if (sql.includes("UPDATE applications SET documents_deleted_at")) {
          const pending = docs.some((doc) => doc.document_kind !== "generated_output"
            && (doc.is_deleted === 0 || doc.deleted_at === null));
          if (app.status !== "completed" || pending) return { meta: { changes: 0 } };
          app.documents_deleted_at = String(values[0]);
          return { meta: { changes: 1 } };
        }
        return { meta: { changes: 0 } };
      }
    })
  }));
  const batch = async (statements: Array<{ run: () => Promise<{ meta?: { changes?: number } }> }>) => {
    const results = [];
    for (const statement of statements) results.push(await statement.run());
    return results;
  };
  return { db: { prepare, batch } as never, prepare, app, docs };
}

describe("seven-day document retention", () => {
  it("claims then deletes only source files and retains generated certificate outputs", async () => {
    const { db, docs } = makeDb();
    const deletedKeys: string[] = [];
    const bucket = { delete: vi.fn(async (key: string) => { deletedKeys.push(key); }) } as unknown as R2Bucket;

    const result = await cleanupExpiredApplicationDocuments(db, bucket, NOW);

    expect(result).toEqual({ applicationsChecked: 1, documentsDeleted: 1, applicationsCompleted: 1 });
    expect(deletedKeys).toEqual(["private/app-1/source.pdf"]);
    expect(docs[0].is_deleted).toBe(1);
    expect(docs[0].deleted_at).toEqual(expect.any(String));
    expect(docs[1].is_deleted).toBe(0);
  });

  it("does not delete files if the application was reopened before the D1 claim", async () => {
    const { db } = makeDb({ reopened: true });
    const bucket = { delete: vi.fn(async () => undefined) } as unknown as R2Bucket;

    const result = await cleanupExpiredApplicationDocuments(db, bucket, NOW);

    expect(result.documentsDeleted).toBe(0);
    expect(bucket.delete).not.toHaveBeenCalled();
  });

  it("retries an interrupted R2 delete from its pending D1 claim", async () => {
    const { db, docs } = makeDb();
    const bucket = { delete: vi.fn()
      .mockRejectedValueOnce(new Error("temporary R2 failure"))
      .mockResolvedValueOnce(undefined)
    } as unknown as R2Bucket;

    await expect(cleanupExpiredApplicationDocuments(db, bucket, NOW)).rejects.toThrow("temporary R2 failure");
    expect(docs[0].is_deleted).toBe(1);
    expect(docs[0].deleted_at).toBeNull();

    const result = await cleanupExpiredApplicationDocuments(db, bucket, NOW);
    expect(result.documentsDeleted).toBe(1);
    expect(docs[0].deleted_at).toEqual(expect.any(String));
    expect(bucket.delete).toHaveBeenCalledTimes(2);
  });

  it("does not query or delete generated certificate outputs", async () => {
    const { db } = makeDb({ docs: [
      { id: "output", r2_object_key: "private/app-1/certificate.pdf", document_kind: "generated_output", is_deleted: 0, deleted_at: null }
    ] });
    const bucket = { delete: vi.fn(async () => undefined) } as unknown as R2Bucket;

    const result = await cleanupExpiredApplicationDocuments(db, bucket, NOW);

    expect(result.documentsDeleted).toBe(0);
    expect(bucket.delete).not.toHaveBeenCalled();
  });
});
