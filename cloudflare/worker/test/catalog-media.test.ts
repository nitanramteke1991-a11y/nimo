import { describe, expect, it, vi } from "vitest";
import { uploadCatalogMedia, CatalogMediaError } from "../src/catalog_media";

const admin = { uid: "admin-1", roles: ["admin"] } as never;
const manager = { uid: "manager-1", roles: ["manager_operator"] } as never;

function pngBytes(): ArrayBuffer {
  return new Uint8Array([0x89, 0x50, 0x4e, 0x47, 0x0d, 0x0a, 0x1a, 0x0a]).buffer;
}

function setup(found = true) {
  const put = vi.fn(async () => ({}));
  const remove = vi.fn(async () => undefined);
  const first = vi.fn(async () => found ? { id: "svc-1" } : null);
  const run = vi.fn(async () => ({ meta: { changes: 1 } }));
  const db = { prepare: vi.fn(() => ({ bind: vi.fn(() => ({ first, run })) })) } as never;
  const bucket = { put, delete: remove } as never;
  return { db, bucket, put, remove, first, run };
}

describe("catalog media upload", () => {
  it("stores valid image bytes in private R2 and audits the upload", async () => {
    const f = setup();
    const result = await uploadCatalogMedia(f.db, f.bucket, admin, "services", "svc-1", "image/png", pngBytes());
    expect(result.storageKey).toMatch(/^catalog\/services\/svc-1\/.+\.png$/);
    expect(f.put).toHaveBeenCalledTimes(1);
    expect(f.run).toHaveBeenCalledTimes(1);
  });

  it("denies Manager/Operator", async () => {
    const f = setup();
    await expect(uploadCatalogMedia(f.db, f.bucket, manager, "services", "svc-1", "image/png", pngBytes()))
      .rejects.toMatchObject({ status: 403 });
    expect(f.put).not.toHaveBeenCalled();
  });

  it("rejects mismatched file signatures", async () => {
    const f = setup();
    await expect(uploadCatalogMedia(f.db, f.bucket, admin, "services", "svc-1", "image/png", new Uint8Array([1,2,3]).buffer))
      .rejects.toBeInstanceOf(CatalogMediaError);
    expect(f.put).not.toHaveBeenCalled();
  });

  it("rejects unknown catalog records", async () => {
    const f = setup(false);
    await expect(uploadCatalogMedia(f.db, f.bucket, admin, "services", "missing", "image/png", pngBytes()))
      .rejects.toMatchObject({ status: 404 });
    expect(f.put).not.toHaveBeenCalled();
  });
});
