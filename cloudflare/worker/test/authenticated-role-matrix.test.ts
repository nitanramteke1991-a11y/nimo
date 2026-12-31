import { describe, expect, it, vi } from "vitest";
import { getApplicationDocument, listApplicationDocuments } from "../src/documents";

const application = {
  id: "app-test",
  customer_id: "customer-a",
  manager_operator_id: "manager-a",
  status: "completed",
  payment_status: "paid"
};

const documents = [
  {
    id: "customer-doc", application_id: "app-test", uploaded_by: "customer-a",
    document_kind: "customer_upload", original_name: "identity.pdf",
    content_type: "application/pdf", file_size_bytes: 5, is_deleted: 0,
    r2_object_key: "private/customer.pdf", created_at: "2026-12-30T00:00:00.000Z"
  },
  {
    id: "manager-doc", application_id: "app-test", uploaded_by: "manager-a",
    document_kind: "manager_attachment", original_name: "internal.pdf",
    content_type: "application/pdf", file_size_bytes: 5, is_deleted: 0,
    r2_object_key: "private/internal.pdf", created_at: "2026-12-30T00:00:01.000Z"
  },
  {
    id: "output-doc", application_id: "app-test", uploaded_by: "manager-a",
    document_kind: "generated_output", original_name: "certificate.pdf",
    content_type: "application/pdf", file_size_bytes: 5, is_deleted: 0,
    r2_object_key: "private/output.pdf", created_at: "2026-12-30T00:00:02.000Z"
  }
];

function makeDb(options: { paymentStatus?: string; managerId?: string } = {}) {
  const app = { ...application, payment_status: options.paymentStatus ?? "paid", manager_operator_id: options.managerId ?? "manager-a" };
  const prepare = vi.fn((sql: string) => ({
    bind: (...values: unknown[]) => ({
      first: async () => sql.includes("FROM applications") ? app : documents.find((item) => item.id === values[0]) ?? null,
      all: async () => ({ results: documents })
    })
  }));
  return { db: { prepare } as never };
}

function makeBucket() {
  const get = vi.fn(async () => ({
    body: new Blob(["test"]).stream(),
    size: 4,
    httpMetadata: { contentType: "application/pdf" },
    httpEtag: '"test-etag"'
  }));
  return { bucket: { get } as never, get };
}

describe("authenticated staging document role matrix", () => {
  it("allows the owning customer to download generated output only after payment is paid", async () => {
    const { db } = makeDb({ paymentStatus: "paid" });
    const { bucket, get } = makeBucket();

    const result = await getApplicationDocument(
      db, bucket, { uid: "customer-a", roles: ["customer"] }, "app-test", "output-doc"
    );

    expect(result.metadata.kind).toBe("generated_output");
    expect(get).toHaveBeenCalledWith("private/output.pdf");
  });

  it("blocks the owning customer from generated output when payment is not paid", async () => {
    const { db } = makeDb({ paymentStatus: "pending" });
    const { bucket, get } = makeBucket();

    await expect(getApplicationDocument(
      db, bucket, { uid: "customer-a", roles: ["customer"] }, "app-test", "output-doc"
    )).rejects.toMatchObject({ status: 402, code: "PAYMENT_REQUIRED" });

    expect(get).not.toHaveBeenCalled();
  });

  it("allows only the assigned Manager/Operator to access the application document", async () => {
    const { db } = makeDb();
    const { bucket, get } = makeBucket();

    await getApplicationDocument(
      db, bucket, { uid: "manager-a", roles: ["manager_operator"] }, "app-test", "manager-doc"
    );

    expect(get).toHaveBeenCalledWith("private/internal.pdf");
  });

  it("denies a different Manager/Operator before reading from private R2", async () => {
    const { db } = makeDb();
    const { bucket, get } = makeBucket();

    await expect(getApplicationDocument(
      db, bucket, { uid: "manager-b", roles: ["manager_operator"] }, "app-test", "manager-doc"
    )).rejects.toMatchObject({ status: 403, code: "DOCUMENT_ACCESS_DENIED" });

    expect(get).not.toHaveBeenCalled();
  });

  it("allows Admin to access internal documents while keeping storage keys out of metadata", async () => {
    const { db } = makeDb();
    const { bucket, get } = makeBucket();

    const result = await getApplicationDocument(
      db, bucket, { uid: "admin-a", roles: ["admin"] }, "app-test", "manager-doc"
    );

    expect(get).toHaveBeenCalledWith("private/internal.pdf");
    expect(result.metadata).not.toHaveProperty("r2_object_key");
  });

  it("shows a customer only customer uploads and paid generated outputs, never internal attachments", async () => {
    const { db } = makeDb({ paymentStatus: "paid" });
    const { bucket } = makeBucket();

    const result = await listApplicationDocuments(
      db, bucket, { uid: "customer-a", roles: ["customer"] }, "app-test"
    );

    expect(result.map((item) => item.id)).toEqual(["customer-doc", "output-doc"]);
  });

  it("does not expose another customer's application documents", async () => {
    const { db } = makeDb();
    const { bucket, get } = makeBucket();

    await expect(listApplicationDocuments(
      db, bucket, { uid: "customer-b", roles: ["customer"] }, "app-test"
    )).rejects.toMatchObject({ status: 403, code: "DOCUMENT_ACCESS_DENIED" });

    expect(get).not.toHaveBeenCalled();
  });
});
