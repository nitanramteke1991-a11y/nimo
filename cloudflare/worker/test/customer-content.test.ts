import { describe, expect, it, vi } from "vitest";
import { CustomerContentError, listCustomerContent } from "../src/customer_content";

function makeDb(rows: Array<Record<string, unknown>>) {
  const prepare = vi.fn(() => ({
    bind: (..._values: unknown[]) => ({
      all: async () => ({ results: rows })
    })
  }));
  return { db: { prepare } as never, prepare };
}

describe("Customer published content", () => {
  it("returns only published records and removes private storage metadata", async () => {
    const { db } = makeDb([
      { document_id: "news-1", payload_json: JSON.stringify({ title: "Published", isPublished: true, privateMedia: { storageKey: "secret" }, nested: { r2ObjectKey: "secret-2", text: "ok" } }), updated_at: "2027-01-01" },
      { document_id: "news-2", payload_json: JSON.stringify({ title: "Draft", isPublished: false }), updated_at: "2027-01-02" },
      { document_id: "news-3", payload_json: JSON.stringify({ title: "Hidden", active: true, visible: false }), updated_at: "2027-01-03" }
    ]);

    await expect(listCustomerContent(
      db, { uid: "customer-1", roles: ["customer"] }, "news"
    )).resolves.toEqual([{
      id: "news-1",
      payload: { title: "Published", isPublished: true, nested: { text: "ok" } },
      updatedAt: "2027-01-01"
    }]);
  });

  it("signals a private PDF is available without exposing its R2 key", async () => {
    const { db } = makeDb([
      { document_id: "form-1", payload_json: JSON.stringify({ title: "Form", isPublished: true, privateMedia: { storageKey: "content/offlineForms/form-1/secret.pdf", fileName: "form.pdf" } }), updated_at: "2027-01-01" }
    ]);
    await expect(listCustomerContent(
      db, { uid: "customer-1", roles: ["customer"] }, "offlineForms"
    )).resolves.toEqual([{
      id: "form-1",
      payload: { title: "Form", isPublished: true, hasDocument: true },
      updatedAt: "2027-01-01"
    }]);
  });

  it("signals a private Play video is available without exposing its R2 key", async () => {
    const { db } = makeDb([
      { document_id: "clip-1", payload_json: JSON.stringify({ title: "Clip", isPublished: true, privateMedia: { videoStorageKey: "content/shortVideos/clip-1/private.mp4" } }), updated_at: "2027-01-01" }
    ]);
    await expect(listCustomerContent(
      db, { uid: "customer-1", roles: ["customer"] }, "shortVideos"
    )).resolves.toEqual([{
      id: "clip-1",
      payload: { title: "Clip", isPublished: true, hasVideo: true },
      updatedAt: "2027-01-01"
    }]);
  });

  it("rejects non-customer identities", async () => {
    const { db, prepare } = makeDb([]);
    await expect(listCustomerContent(
      db, { uid: "manager-1", roles: ["manager_operator"] }, "news"
    )).rejects.toBeInstanceOf(CustomerContentError);
    expect(prepare).not.toHaveBeenCalled();
  });

  it("rejects collections outside the customer content allowlist", async () => {
    const { db } = makeDb([]);
    await expect(listCustomerContent(
      db, { uid: "customer-1", roles: ["customer"] }, "payments"
    )).rejects.toMatchObject({ code: "NOT_FOUND", status: 404 });
  });
});
