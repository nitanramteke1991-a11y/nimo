import { describe, expect, it, vi } from "vitest";
import { cleanupExpiredApplicationDocuments } from "../src/retention";

describe("seven-day document retention", () => {
  it("deletes only temporary/source files for completed applications whose retention date has passed", async () => {
    const deletedKeys: string[] = [];
    const sqlSeen: string[] = [];
    const prepare = vi.fn((sql: string) => {
      sqlSeen.push(sql);
      return {
        bind: (...values: unknown[]) => ({
          all: async () => sql.includes("SELECT id FROM applications")
            ? { results: [{ id: "app-1" }] }
            : sql.includes("FROM application_documents")
              ? { results: [{ id: "doc-1", r2_object_key: "private/app-1/source.pdf", document_kind: "customer_upload" }] }
              : { results: [] },
          first: async () => {
            if (sql.includes("COUNT(*)")) return { count: 0 };
            if (sql.includes("FROM application_documents")) return { id: values[0], r2_object_key: "private/app-1/source.pdf" };
            return { id: "app-1" };
          },
          run: async () => ({ meta: { changes: 1 } })
        })
      };
    });
    const batch = vi.fn(async (items: Array<{ run: () => Promise<unknown> }>) => {
      for (const item of items) await item.run();
      return items.map(() => ({ meta: { changes: 1 } }));
    });
    const bucket = {
      delete: vi.fn(async (key: string) => { deletedKeys.push(key); })
    } as unknown as R2Bucket;

    const result = await cleanupExpiredApplicationDocuments(
      { prepare, batch } as never, bucket, "2027-01-10T02:00:00.000Z"
    );

    expect(result).toEqual({ applicationsChecked: 1, documentsDeleted: 1, applicationsCompleted: 1 });
    expect(deletedKeys).toEqual(["private/app-1/source.pdf"]);
    expect(sqlSeen.join(" ")).toContain("document_kind != 'generated_output'");
    expect(sqlSeen.join(" ")).toContain("status = 'completed'");
  });

  it("does not delete files if the application was reopened before cleanup starts", async () => {
    const prepare = vi.fn((sql: string) => ({
      bind: () => ({
        all: async () => sql.includes("SELECT id FROM applications") ? { results: [{ id: "app-1" }] } : { results: [] },
        first: async () => null,
        run: async () => ({ meta: { changes: 0 } })
      })
    }));
    const bucket = { delete: vi.fn(async () => undefined) } as unknown as R2Bucket;
    const result = await cleanupExpiredApplicationDocuments(
      { prepare, batch: vi.fn() } as never, bucket, "2027-01-10T02:00:00.000Z"
    );
    expect(result.documentsDeleted).toBe(0);
    expect(bucket.delete).not.toHaveBeenCalled();
  });

  it("does not query or delete generated certificate outputs", async () => {
    const sqlSeen: string[] = [];
    const prepare = vi.fn((sql: string) => {
      sqlSeen.push(sql);
      return {
        bind: () => ({
          all: async () => sql.includes("SELECT id FROM applications") ? { results: [{ id: "app-1" }] } : { results: [] },
          first: async () => ({ id: "app-1" }),
          run: async () => ({ meta: { changes: 1 } })
        })
      };
    });
    const bucket = { delete: vi.fn(async () => undefined) } as unknown as R2Bucket;
    await cleanupExpiredApplicationDocuments(
      { prepare, batch: vi.fn() } as never, bucket, "2027-01-10T02:00:00.000Z"
    );
    expect(sqlSeen.join(" ")).toContain("document_kind != 'generated_output'");
    expect(bucket.delete).not.toHaveBeenCalled();
  });
});
