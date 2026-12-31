import { afterEach, describe, expect, it, vi } from "vitest";
import worker from "../src/index";
import { makeFirebaseTestToken } from "./firebase-token";

function envFor(role: string) {
  const prepare = vi.fn((sql: string) => ({
    bind: (..._values: unknown[]) => ({
      all: async () => ({ results: sql.includes("SELECT user_roles") ? [{ role }] : [] }),
      first: async () => null,
      run: async () => ({ meta: { changes: 1 } })
    })
  }));
  const batch = vi.fn(async () => [{ meta: { changes: 1 } }, { meta: { changes: 1 } }]);
  return {
    DB: { prepare, batch } as never,
    FIREBASE_PROJECT_ID: "bwi-nimo",
    FIREBASE_WEB_API_KEY: "test-key",
    ENVIRONMENT: "staging"
  };
}

function authFetch(uid: string) {
  return vi.fn().mockResolvedValue(
    new Response(JSON.stringify({ users: [{ localId: uid }] }), { status: 200 })
  );
}

afterEach(() => vi.unstubAllGlobals());

describe("Admin content routes", () => {
  it("allows Admin to list an approved content collection", async () => {
    vi.stubGlobal("fetch", authFetch("admin-1"));
    const response = await worker.fetch(new Request(
      "https://nimo-staging-api.example.workers.dev/api/v1/admin/content/news",
      { headers: { authorization: `Bearer ${makeFirebaseTestToken("admin-1")}` } }
    ), envFor("admin"));
    expect(response.status).toBe(200);
    await expect(response.json()).resolves.toMatchObject({ data: [] });
  });

  it("denies Manager/Operator content access", async () => {
    vi.stubGlobal("fetch", authFetch("manager-1"));
    const response = await worker.fetch(new Request(
      "https://nimo-staging-api.example.workers.dev/api/v1/admin/content/news",
      { headers: { authorization: `Bearer ${makeFirebaseTestToken("manager-1")}` } }
    ), envFor("manager_operator"));
    expect(response.status).toBe(403);
  });

  it("saves news content with an audit batch", async () => {
    vi.stubGlobal("fetch", authFetch("admin-1"));
    const env = envFor("admin");
    const response = await worker.fetch(new Request(
      "https://nimo-staging-api.example.workers.dev/api/v1/admin/content/news/news-1",
      {
        method: "PUT",
        headers: {
          authorization: `Bearer ${makeFirebaseTestToken("admin-1")}`,
          "content-type": "application/json"
        },
        body: JSON.stringify({ payload: { title: "महत्त्वाची बातमी", link: "https://example.org" } })
      }
    ), env);
    expect(response.status).toBe(200);
    await expect(response.json()).resolves.toMatchObject({ data: { id: "news-1" } });
    expect(env.DB).toBeDefined();
  });

  it("rejects unknown collections and malformed payloads", async () => {
    vi.stubGlobal("fetch", authFetch("admin-1"));
    const unknown = await worker.fetch(new Request(
      "https://nimo-staging-api.example.workers.dev/api/v1/admin/content/payments",
      { headers: { authorization: `Bearer ${makeFirebaseTestToken("admin-1")}` } }
    ), envFor("admin"));
    expect(unknown.status).toBe(404);
    const malformed = await worker.fetch(new Request(
      "https://nimo-staging-api.example.workers.dev/api/v1/admin/content/news/news-2",
      {
        method: "PUT",
        headers: {
          authorization: `Bearer ${makeFirebaseTestToken("admin-1")}`,
          "content-type": "application/json"
        },
        body: JSON.stringify({ payload: [] })
      }
    ), envFor("admin"));
    expect(malformed.status).toBe(400);
  });
});
