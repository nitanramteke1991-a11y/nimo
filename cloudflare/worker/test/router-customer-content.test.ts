import { afterEach, describe, expect, it, vi } from "vitest";
import worker from "../src/index";
import { makeFirebaseTestToken } from "./firebase-token";

function makeEnv(role = "customer") {
  const prepare = vi.fn((sql: string) => ({
    bind: (..._values: unknown[]) => ({
      all: async () => ({
        results: sql.includes("FROM user_roles")
          ? [{ role }]
          : sql.includes("FROM legacy_content")
            ? [{ document_id: "section-1", payload_json: JSON.stringify({ title: "आता चालू असलेल्या योजना", isPublished: true }), updated_at: "2027-01-01" }]
            : []
      }),
      first: async () => null,
      run: async () => ({ success: true, meta: { changes: 1 } })
    }),
    all: async () => ({ results: [] })
  }));
  return {
    DB: { prepare, batch: vi.fn(async () => []) } as never,
    FIREBASE_PROJECT_ID: "nimo-staging",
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

describe("Customer content routes", () => {
  it("returns published content to an authenticated customer", async () => {
    vi.stubGlobal("fetch", authFetch("customer-1"));
    const response = await worker.fetch(new Request(
      "https://nimo-staging-api.example.workers.dev/api/v1/content/homeSections",
      { headers: { authorization: `Bearer ${makeFirebaseTestToken("customer-1")}` } }
    ), makeEnv());

    expect(response.status).toBe(200);
    await expect(response.json()).resolves.toMatchObject({
      data: [{ id: "section-1", payload: { title: "आता चालू असलेल्या योजना", isPublished: true } }]
    });
  });

  it("denies Admin and Manager/Operator roles from customer content routes", async () => {
    vi.stubGlobal("fetch", authFetch("manager-1"));
    const response = await worker.fetch(new Request(
      "https://nimo-staging-api.example.workers.dev/api/v1/content/homeSections",
      { headers: { authorization: `Bearer ${makeFirebaseTestToken("manager-1")}` } }
    ), makeEnv("manager_operator"));
    expect(response.status).toBe(403);
  });

  it("does not expose unsupported private collections", async () => {
    vi.stubGlobal("fetch", authFetch("customer-1"));
    const response = await worker.fetch(new Request(
      "https://nimo-staging-api.example.workers.dev/api/v1/content/payments",
      { headers: { authorization: `Bearer ${makeFirebaseTestToken("customer-1")}` } }
    ), makeEnv());
    expect(response.status).toBe(404);
  });
});
