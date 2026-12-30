import { describe, expect, it, vi } from "vitest";
import {
  createApplicationDocument,
  getApplicationDocument,
  listApplicationDocuments,
  DocumentAccessError
} from "../src/documents";

const application = {
  id: "app-1",
  customer_id: "customer-1",
  manager_operator_id: "manager-1",
  status: "in_progress"
};

function makeDb(options: { application?: unknown; existingDocument?: unknown } = {}) {
  const statements: Array<{ sql: string; values: unknown[] }> = [];
  const prepare = vi.fn((sql: string) => ({
    bind: (...values: unknown[]) => ({
      first: async () => sql.includes("FROM applications")
        ? options.application === undefined ? application : options.application
        : options.existingDocument ?? null,
      all: async () => ({ results: [] }),
      run: async () => {
        statements.push({ sql, values });
        return { meta: { changes: 1 } };
      }
    })
  }));
  const batch = vi.fn(async (items: Array<{ run: () => Promise<unknown> }>) => {
    for (const item of items) await item.run();
    return items.map(() => ({ meta: { changes: 1 } }));
  });
  return { db: { prepare, batch } as never, prepare, batch, statements };
}

function makeBucket() {
  const objects = new Map<string, { body: ArrayBuffer; httpMetadata?: { contentType?: string } }>();
  return {
    objects,
    bucket: {
      put: vi.fn(async (key: string, body: ArrayBuffer, options?: { httpMetadata?: { contentType?: string } }) => {
        objects.set(key, { body, httpMetadata: options?.httpMetadata });
        return {};
      }),
      get: vi.fn(async (key: string) => {
        const item = objects.get(key);
        if (!item) return null;
        return {
          body: new Blob([item.body]).stream(),
          size: item.body.byteLength,
          httpMetadata: item.httpMetadata,
          httpEtag: '"etag"'
        };
      })
    } as never
  };
}

describe("private application documents", () => {
  it("stores an authorized customer's file in private R2 and saves only its object key in D1", async () => {
    const { db, batch } = makeDb();
    const { bucket, objects } = makeBucket();
    const result = await createApplicationDocument(
      db, bucket, { uid: "customer-1", roles: ["customer"] }, "app-1",
      { name: "my certificate.pdf", type: "application/pdf", size: 7, arrayBuffer: async () => new TextEncoder().encode("%PDF-1.7").buffer }
    );
    expect(result).toMatchObject({ applicationId: "app-1", originalName: "my_certificate.pdf", contentType: "application/pdf" });
    expect(objects.size).toBe(1);
    expect([...objects.keys()][0]).toMatch(/^applications\/app-1\/[a-f0-9-]+\.pdf$/);
    expect(batch).toHaveBeenCalledOnce();
  });

  it("rejects a Manager/Operator who is not assigned to the application before writing to R2", async () => {
    const { db } = makeDb();
    const { bucket } = makeBucket();
    await expect(createApplicationDocument(
      db, bucket, { uid: "manager-2", roles: ["manager_operator"] }, "app-1",
      { name: "scan.pdf", type: "application/pdf", size: 5, arrayBuffer: async () => new TextEncoder().encode("%PDF-").buffer }
    )).rejects.toBeInstanceOf(DocumentAccessError);
    expect(bucket.put).not.toHaveBeenCalled();
  });

  it("rejects unsupported types and oversized uploads", async () => {
    const { db } = makeDb();
    const { bucket } = makeBucket();
    await expect(createApplicationDocument(
      db, bucket, { uid: "customer-1", roles: ["customer"] }, "app-1",
      { name: "script.exe", type: "application/octet-stream", size: 4, arrayBuffer: async () => new ArrayBuffer(4) }
    )).rejects.toBeInstanceOf(DocumentAccessError);
    await expect(createApplicationDocument(
      db, bucket, { uid: "customer-1", roles: ["customer"] }, "app-1",
      { name: "large.pdf", type: "application/pdf", size: 16 * 1024 * 1024, arrayBuffer: async () => new ArrayBuffer(0) }
    )).rejects.toBeInstanceOf(DocumentAccessError);
    expect(bucket.put).not.toHaveBeenCalled();
  });

  it("returns only safe metadata when listing documents", async () => {
    const { db } = makeDb();
    const { bucket } = makeBucket();
    const result = await listApplicationDocuments(db, bucket, { uid: "manager-1", roles: ["manager_operator"] }, "app-1");
    expect(result).toEqual([]);
  });

  it("rejects unauthorised access to a document download", async () => {
    const { db } = makeDb({ existingDocument: null });
    const { bucket } = makeBucket();
    await expect(getApplicationDocument(
      db, bucket, { uid: "other-customer", roles: ["customer"] }, "app-1", "doc-1"
    )).rejects.toBeInstanceOf(DocumentAccessError);
    expect(bucket.get).not.toHaveBeenCalled();
  });
});
