import { describe, expect, it, vi } from "vitest";
import { uploadContentPdf, downloadCustomerContentPdf, ContentMediaError } from "../src/content_media";

const admin = { uid: "admin-1", roles: ["admin"] } as never;
const customer = { uid: "customer-1", roles: ["customer"] } as never;
const manager = { uid: "manager-1", roles: ["manager_operator"] } as never;
const pdf = () => new TextEncoder().encode("%PDF-1.7\nbody").buffer;

function setup(payload: Record<string, unknown> = { title: "GR", isPublished: true }) {
  const first = vi.fn(async () => ({ payload_json: JSON.stringify(payload), updated_at: "2027-01-01" }));
  const run = vi.fn(async () => ({ meta: { changes: 1 } }));
  const batch = vi.fn(async () => [{ meta: { changes: 1 } }, { meta: { changes: 1 } }]);
  const prepare = vi.fn(() => ({ bind: vi.fn(() => ({ first, run })) }));
  const get = vi.fn(async (key: string) => key.endsWith(".pdf") ? ({
    body: new ReadableStream(), httpMetadata: { contentType: "application/pdf" },
    writeHttpMetadata: vi.fn(), size: 12, etag: "etag", httpEtag: '"etag"', checksums: {}, uploaded: new Date()
  }) : null);
  const put = vi.fn(async () => ({}));
  const del = vi.fn(async () => undefined);
  return { db: { prepare, batch } as never, bucket: { get, put, delete: del } as never, first, run, batch, get, put, del };
}

describe("private GR/offline PDF media", () => {
  it("stores PDF bytes privately for Admin and records an audit event", async () => {
    const f = setup();
    const result = await uploadContentPdf(f.db, f.bucket, admin, "governmentResolutions", "gr-1", pdf());
    expect(result).toMatchObject({ contentType: "application/pdf", sizeBytes: pdf().byteLength });
    expect(f.put).toHaveBeenCalledWith(expect.stringMatching(/^content\/governmentResolutions\/gr-1\/.+\.pdf$/), expect.anything(), expect.anything());
    expect(f.batch).toHaveBeenCalledTimes(1);
  });

  it("denies Manager/Operator uploads and non-PDF bytes", async () => {
    const f = setup();
    await expect(uploadContentPdf(f.db, f.bucket, manager, "offlineForms", "form-1", pdf())).rejects.toMatchObject({ status: 403 });
    await expect(uploadContentPdf(f.db, f.bucket, admin, "offlineForms", "form-1", new TextEncoder().encode("not pdf").buffer)).rejects.toBeInstanceOf(ContentMediaError);
    expect(f.put).not.toHaveBeenCalled();
  });

  it("serves a private PDF only to a customer when its record is published", async () => {
    const f = setup({ title: "GR", isPublished: true, privateMedia: { storageKey: "content/governmentResolutions/gr-1/abc.pdf", fileName: "gr.pdf" } });
    const result = await downloadCustomerContentPdf(f.db, f.bucket, customer, "governmentResolutions", "gr-1");
    expect(result.contentType).toBe("application/pdf");
    expect(f.get).toHaveBeenCalledWith("content/governmentResolutions/gr-1/abc.pdf");
  });

  it("rejects drafts and prevents private media access to non-customers", async () => {
    const draft = setup({ title: "Draft", isPublished: false, privateMedia: { storageKey: "content/offlineForms/form-1/a.pdf", fileName: "a.pdf" } });
    await expect(downloadCustomerContentPdf(draft.db, draft.bucket, customer, "offlineForms", "form-1")).rejects.toMatchObject({ status: 404 });
    const denied = setup();
    await expect(downloadCustomerContentPdf(denied.db, denied.bucket, manager, "offlineForms", "form-1")).rejects.toMatchObject({ status: 403 });
  });
});
