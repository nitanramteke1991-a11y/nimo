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
  status: "pending",
  payment_status: "pending"
};

function makeDb(options: { application?: unknown; existingDocument?: unknown; documents?: unknown[] } = {}) {
  const prepare = vi.fn((sql: string) => ({
    bind: (..._values: unknown[]) => ({
      first: async () => sql.includes("FROM applications")
        ? options.application === undefined ? application : options.application
        : options.existingDocument ?? null,
      all: async () => ({ results: options.documents ?? [] }),
      run: async () => ({ meta: { changes: 1 } })
    })
  }));
  const batch = vi.fn(async (items: Array<{ run: () => Promise<unknown> }>) => {
    for (const item of items) await item.run();
    return items.map(() => ({ meta: { changes: 1 } }));
  });
  return { db: { prepare, batch } as never, prepare, batch };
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
      }),
      delete: vi.fn(async (_key: string) => undefined)
    } as unknown as R2Bucket
  };
}

describe("private application documents", () => {
  it("stores an authorized customer's file in private R2 and saves only its object key in D1", async () => {
    const { db, batch } = makeDb();
    const { bucket, objects } = makeBucket();
    const pdf = new TextEncoder().encode("%PDF-1.7");
    const result = await createApplicationDocument(
      db, bucket, { uid: "customer-1", roles: ["customer"] }, "app-1",
      { name: "my certificate.pdf", type: "application/pdf", size: pdf.byteLength, arrayBuffer: async () => pdf.buffer }
    );
    expect(result).toMatchObject({ applicationId: "app-1", originalName: "my_certificate.pdf", contentType: "application/pdf" });
    expect(objects.size).toBe(1);
    expect([...objects.keys()][0]).toMatch(/^applications\/app-1\/[a-f0-9-]+\.pdf$/);
    expect(batch).toHaveBeenCalledOnce();
  });

  it("rejects a Manager/Operator who is not assigned to the application before writing to R2", async () => {
    const { db } = makeDb();
    const { bucket } = makeBucket();
    const pdf = new TextEncoder().encode("%PDF-");
    await expect(createApplicationDocument(
      db, bucket, { uid: "manager-2", roles: ["manager_operator"] }, "app-1",
      { name: "scan.pdf", type: "application/pdf", size: pdf.byteLength, arrayBuffer: async () => pdf.buffer }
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

  it("rejects a file whose bytes do not match the declared MIME type", async () => {
    const { db } = makeDb();
    const { bucket } = makeBucket();
    const fakePdf = new TextEncoder().encode("<html>not a PDF</html>");
    await expect(createApplicationDocument(
      db, bucket, { uid: "customer-1", roles: ["customer"] }, "app-1",
      { name: "fake.pdf", type: "application/pdf", size: fakePdf.byteLength, arrayBuffer: async () => fakePdf.buffer }
    )).rejects.toMatchObject({ code: "FILE_CONTENT_INVALID", status: 415 });
    expect(bucket.put).not.toHaveBeenCalled();
  });

  it("returns only safe metadata when listing documents", async () => {
    const { db } = makeDb();
    const { bucket } = makeBucket();
    const result = await listApplicationDocuments(db, bucket, { uid: "manager-1", roles: ["manager_operator"] }, "app-1");
    expect(result).toEqual([]);
  });

  it("rejects unauthorised access to a document download", async () => {
    const { db } = makeDb({ application: { ...application, customer_id: "someone-else" } });
    const { bucket } = makeBucket();
    await expect(getApplicationDocument(
      db, bucket, { uid: "other-customer", roles: ["customer"] }, "app-1", "doc-1"
    )).rejects.toBeInstanceOf(DocumentAccessError);
    expect(bucket.get).not.toHaveBeenCalled();
  });


  it("hides Manager/Operator and Admin attachments from the customer document list", async () => {
    const { db } = makeDb({ documents: [
      { id: "customer-doc", application_id: "app-1", uploaded_by: "customer-1", document_kind: "customer_upload", original_name: "id.pdf", content_type: "application/pdf", file_size_bytes: 5, is_deleted: 0, r2_object_key: "private/customer.pdf", created_at: "2026-12-30T00:00:00.000Z" },
      { id: "manager-doc", application_id: "app-1", uploaded_by: "manager-1", document_kind: "manager_attachment", original_name: "internal.pdf", content_type: "application/pdf", file_size_bytes: 5, is_deleted: 0, r2_object_key: "private/internal.pdf", created_at: "2026-12-30T00:00:01.000Z" },
      { id: "admin-doc", application_id: "app-1", uploaded_by: "admin-1", document_kind: "admin_attachment", original_name: "admin.pdf", content_type: "application/pdf", file_size_bytes: 5, is_deleted: 0, r2_object_key: "private/admin.pdf", created_at: "2026-12-30T00:00:02.000Z" },
      { id: "output-doc", application_id: "app-1", uploaded_by: "manager-1", document_kind: "generated_output", original_name: "result.pdf", content_type: "application/pdf", file_size_bytes: 5, is_deleted: 0, r2_object_key: "private/result.pdf", created_at: "2026-12-30T00:00:03.000Z" }
    ] });
    const { bucket } = makeBucket();
    const result = await listApplicationDocuments(db, bucket, { uid: "customer-1", roles: ["customer"] }, "app-1");
    expect(result.map((item) => item.id)).toEqual(["customer-doc"]);
  });

  it("prevents customers from downloading internal Manager/Operator or Admin attachments", async () => {
    const document = {
      id: "doc-internal", application_id: "app-1", uploaded_by: "manager-1",
      document_kind: "manager_attachment", original_name: "internal.pdf",
      content_type: "application/pdf", file_size_bytes: 5, is_deleted: 0,
      r2_object_key: "applications/app-1/internal.pdf", created_at: "2026-12-30T00:00:00.000Z"
    };
    const { db } = makeDb({ existingDocument: document });
    const { bucket } = makeBucket();
    await expect(getApplicationDocument(
      db, bucket, { uid: "customer-1", roles: ["customer"] }, "app-1", "doc-internal"
    )).rejects.toMatchObject({ code: "DOCUMENT_ACCESS_DENIED", status: 403 });
    expect(bucket.get).not.toHaveBeenCalled();
  });

  it("blocks a customer from downloading a generated output until payment is verified", async () => {
    const document = {
      id: "doc-1", application_id: "app-1", uploaded_by: "manager-1",
      document_kind: "generated_output", original_name: "certificate.pdf",
      content_type: "application/pdf", file_size_bytes: 5, is_deleted: 0,
      r2_object_key: "applications/app-1/doc-1.pdf", created_at: "2026-12-30T00:00:00.000Z"
    };
    const { db } = makeDb({ existingDocument: document });
    const { bucket } = makeBucket();
    await expect(getApplicationDocument(
      db, bucket, { uid: "customer-1", roles: ["customer"] }, "app-1", "doc-1"
    )).rejects.toMatchObject({ code: "PAYMENT_REQUIRED", status: 402 });
    expect(bucket.get).not.toHaveBeenCalled();
  });
});
