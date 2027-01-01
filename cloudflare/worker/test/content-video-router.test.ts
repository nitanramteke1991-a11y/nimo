import { afterEach, describe, expect, it, vi } from "vitest";
import worker from "../src/index";
import { makeFirebaseTestToken } from "./firebase-token";

function makeEnv(role: string) {
  const payload = { title: "Scheme clip", isPublished: true, privateMedia: { videoStorageKey: "content/shortVideos/clip-1/secure.mp4", videoFileName: "clip.mp4" } };
  const prepare = vi.fn((sql: string) => ({
    bind: (..._values: unknown[]) => ({
      all: async () => ({ results: sql.includes("user_roles") ? [{ role }] : [] }),
      first: async () => sql.includes("legacy_content") ? { payload_json: JSON.stringify(payload) } : null,
      run: async () => ({ meta: { changes: 1 } })
    })
  }));
  const object = { body: new ReadableStream<Uint8Array>(), size: 16, httpMetadata: { contentType: "video/mp4" } };
  const bucket = {
    head: vi.fn(async () => ({ size: 16, httpMetadata: { contentType: "video/mp4" } })),
    get: vi.fn(async () => object),
    put: vi.fn(async () => ({})),
    delete: vi.fn(async () => undefined)
  };
  return {
    DB: { prepare, batch: vi.fn(async () => [{ meta: { changes: 1 } }, { meta: { changes: 1 } }]) } as never,
    DOCUMENTS: bucket as never,
    FIREBASE_PROJECT_ID: "bwi-nimo",
    FIREBASE_WEB_API_KEY: "test-key",
    ENVIRONMENT: "staging"
  };
}

function authFetch(uid: string) {
  return vi.fn().mockResolvedValue(new Response(JSON.stringify({ users: [{ localId: uid }] }), { status: 200 }));
}

afterEach(() => vi.unstubAllGlobals());

describe("Play private video route", () => {
  it("streams an authenticated customer's published MP4 with byte-range headers", async () => {
    vi.stubGlobal("fetch", authFetch("customer-1"));
    const response = await worker.fetch(new Request(
      "https://nimo-staging-api.example.workers.dev/api/v1/content/shortVideos/clip-1/video",
      { headers: { authorization: `Bearer ${makeFirebaseTestToken("customer-1")}`, range: "bytes=0-7" } }
    ), makeEnv("customer"));
    expect(response.status).toBe(206);
    expect(response.headers.get("content-type")).toBe("video/mp4");
    expect(response.headers.get("content-range")).toBe("bytes 0-7/16");
    expect(response.headers.get("accept-ranges")).toBe("bytes");
    expect(response.headers.get("cache-control")).toBe("private, no-store");
  });

  it("does not expose private video to Manager/Operator", async () => {
    vi.stubGlobal("fetch", authFetch("manager-1"));
    const response = await worker.fetch(new Request(
      "https://nimo-staging-api.example.workers.dev/api/v1/content/shortVideos/clip-1/video",
      { headers: { authorization: `Bearer ${makeFirebaseTestToken("manager-1")}` } }
    ), makeEnv("manager_operator"));
    expect(response.status).toBe(403);
  });
});
