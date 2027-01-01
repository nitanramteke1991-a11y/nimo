import { afterEach, describe, expect, it, vi } from "vitest";
import worker from "../src/index";
import { makeFirebaseTestToken } from "./firebase-token";

function makeEnv(role: string, published = true) {
  const payload = {
    title: "GR PDF", isPublished: published,
    privateMedia: { storageKey: "content/governmentResolutions/gr-1/secure.pdf", fileName: "gr.pdf" }
  };
  const prepare = vi.fn((sql: string) => ({
    bind: (..._values: unknown[]) => ({
      all: async () => ({ results: sql.includes("user_roles") ? [{ role }] : [] }),
      first: async () => sql.includes("legacy_content") ? { payload_json: JSON.stringify(payload) } : null,
      run: async () => ({ meta: { changes: 1 } })
    })
  }));
  const bucket = {
    get: vi.fn(async () => ({
      body: new ReadableStream(),
      httpMetadata: { contentType: "application/pdf" }
    })),
    put: vi.fn(async () => ({})),
    delete: vi.fn(async () => undefined)
  };
  return { DB: { prepare, batch: vi.fn(async () => [{ meta: { changes: 1 } }, { meta: { changes: 1 } }]) } as never, DOCUMENTS: bucket as never, FIREBASE_PROJECT_ID: "nimo-staging", FIREBASE_WEB_API_KEY: "test-key", ENVIRONMENT: "staging" };
}

function authFetch(uid: string) {
  return vi.fn().mockResolvedValue(new Response(JSON.stringify({ users: [{ localId: uid }] }), { status: 200 }));
}

afterEach(() => vi.unstubAllGlobals());

describe("private content PDF routes", () => {
  it("serves a published PDF only through an authenticated customer route", async () => {
    vi.stubGlobal("fetch", authFetch("customer-1"));
    const env = makeEnv("customer");
    const response = await worker.fetch(new Request(
      "https://nimo-staging-api.example.workers.dev/api/v1/content/governmentResolutions/gr-1/pdf",
      { headers: { authorization: `Bearer ${makeFirebaseTestToken("customer-1")}` } }
    ), env);
    expect(response.status).toBe(200);
    expect(response.headers.get("content-type")).toBe("application/pdf");
    expect(response.headers.get("cache-control")).toBe("private, no-store");
  });

  it("denies non-customer roles from private PDF downloads", async () => {
    vi.stubGlobal("fetch", authFetch("manager-1"));
    const response = await worker.fetch(new Request(
      "https://nimo-staging-api.example.workers.dev/api/v1/content/governmentResolutions/gr-1/pdf",
      { headers: { authorization: `Bearer ${makeFirebaseTestToken("manager-1")}` } }
    ), makeEnv("manager_operator"));
    expect(response.status).toBe(403);
  });

  it("does not serve a draft PDF", async () => {
    vi.stubGlobal("fetch", authFetch("customer-1"));
    const response = await worker.fetch(new Request(
      "https://nimo-staging-api.example.workers.dev/api/v1/content/governmentResolutions/gr-1/pdf",
      { headers: { authorization: `Bearer ${makeFirebaseTestToken("customer-1")}` } }
    ), makeEnv("customer", false));
    expect(response.status).toBe(404);
  });
});
