import { describe, expect, it, vi } from "vitest";
import { uploadContentVideo, downloadCustomerContentVideo, ContentVideoError } from "../src/content_video";

const admin = { uid: "admin-1", roles: ["admin"] } as never;
const customer = { uid: "customer-1", roles: ["customer"] } as never;
const manager = { uid: "manager-1", roles: ["manager_operator"] } as never;
function mp4() {
  const bytes = new Uint8Array(16);
  bytes.set([0, 0, 0, 16, 0x66, 0x74, 0x79, 0x70, 0x69, 0x73, 0x6f, 0x6d]);
  return bytes.buffer;
}
function setup(payload: Record<string, unknown> = { title: "Scheme video", isPublished: true }) {
  const first = vi.fn(async () => ({ payload_json: JSON.stringify(payload), updated_at: "2027-01-01" }));
  const run = vi.fn(async () => ({ meta: { changes: 1 } }));
  const batch = vi.fn(async () => [{ meta: { changes: 1 } }, { meta: { changes: 1 } }]);
  const prepare = vi.fn(() => ({ bind: vi.fn(() => ({ first, run })) }));
  const body = new ReadableStream<Uint8Array>();
  const object = { body, size: 16, httpMetadata: { contentType: "video/mp4" }, etag: "etag" };
  const get = vi.fn(async (_key: string, _options?: unknown) => object);
  const head = vi.fn(async () => ({ size: 16, httpMetadata: { contentType: "video/mp4" } }));
  const put = vi.fn(async () => ({}));
  const del = vi.fn(async () => undefined);
  return { db: { prepare, batch } as never, bucket: { get, head, put, delete: del } as never, first, batch, get, head, put, del, object };
}

describe("private Play video media", () => {
  it("stores MP4 video privately for Admin and audits the upload", async () => {
    const f = setup();
    const result = await uploadContentVideo(f.db, f.bucket, admin, "video-1", mp4(), "scheme.mp4");
    expect(result).toMatchObject({ contentType: "video/mp4", sizeBytes: 16, hasVideo: true });
    expect(f.put).toHaveBeenCalledWith(expect.stringMatching(/^content\/shortVideos\/video-1\/.+\.mp4$/), expect.anything(), expect.anything());
    expect(f.batch).toHaveBeenCalledTimes(1);
  });

  it("rejects non-Admin uploads and invalid MP4 content", async () => {
    const f = setup();
    await expect(uploadContentVideo(f.db, f.bucket, manager, "video-1", mp4())).rejects.toMatchObject({ status: 403 });
    await expect(uploadContentVideo(f.db, f.bucket, admin, "video-1", new TextEncoder().encode("not a video").buffer)).rejects.toBeInstanceOf(ContentVideoError);
    expect(f.put).not.toHaveBeenCalled();
  });

  it("serves published videos only to customers and supports byte ranges", async () => {
    const f = setup({ title: "Video", isPublished: true, privateMedia: { videoStorageKey: "content/shortVideos/video-1/secure.mp4", videoFileName: "scheme.mp4" } });
    const result = await downloadCustomerContentVideo(f.db, f.bucket, customer, "video-1", "bytes=0-7");
    expect(result).toMatchObject({ status: 206, contentRange: "bytes 0-7/16", contentLength: 8 });
    expect(f.get).toHaveBeenCalledWith("content/shortVideos/video-1/secure.mp4", { range: { offset: 0, length: 8 } });
  });

  it("hides drafts and denies non-customers", async () => {
    const draft = setup({ title: "Draft", isPublished: false, privateMedia: { videoStorageKey: "content/shortVideos/video-1/a.mp4" } });
    await expect(downloadCustomerContentVideo(draft.db, draft.bucket, customer, "video-1")).rejects.toMatchObject({ status: 404 });
    const denied = setup();
    await expect(downloadCustomerContentVideo(denied.db, denied.bucket, manager, "video-1")).rejects.toMatchObject({ status: 403 });
  });
});
