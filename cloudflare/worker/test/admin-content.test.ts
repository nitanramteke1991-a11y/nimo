import { describe, expect, it, vi } from "vitest";
import { AdminContentError, saveAdminContent } from "../src/admin_content";

function fakeDb() {
  return {
    prepare: vi.fn(() => ({ bind: vi.fn(() => ({})) })),
    batch: vi.fn(async () => [{ meta: { changes: 1 } }, { meta: { changes: 1 } }])
  } as never;
}

describe("Admin content service", () => {
  it("rejects malformed content payloads", async () => {
    await expect(saveAdminContent(
      fakeDb(),
      { uid: "admin-1", roles: ["admin"] },
      "news",
      "news-1",
      { payload: [] }
    )).rejects.toMatchObject({ name: "AdminContentError", status: 400 });
  });

  it("rejects Manager/Operator writes", async () => {
    await expect(saveAdminContent(
      fakeDb(),
      { uid: "manager-1", roles: ["manager_operator"] },
      "news",
      "news-1",
      { payload: { title: "बातमी" } }
    )).rejects.toMatchObject({ name: "AdminContentError", status: 403 });
  });

  it("rejects unsupported collections", async () => {
    await expect(saveAdminContent(
      fakeDb(),
      { uid: "admin-1", roles: ["admin"] },
      "payments",
      "payment-1",
      { payload: { status: "captured" } }
    )).rejects.toMatchObject({ name: "AdminContentError", status: 404 });
  });
});
