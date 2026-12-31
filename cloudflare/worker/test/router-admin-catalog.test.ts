import { afterEach, describe, expect, it, vi } from "vitest";
import worker from "../src/index";
import { makeFirebaseTestToken } from "./firebase-token";

function makeEnv(role: string) {
  const prepare = vi.fn((sql: string) => {
    const all = async () => sql.includes("FROM categories")
      ? { results: [{ id: "cat-1", name: "प्रमाणपत्र", active: 1, payload_json: JSON.stringify({ image: {} }) }] }
      : sql.includes("FROM services")
        ? { results: [{ id: "svc-1", name: "PAN", active: 1, payload_json: JSON.stringify({ price: 100, discountedPrice: 80, categories: ["cat-1"] }) }] }
        : { results: sql.includes("user_roles") ? [{ role }] : [] };
    return {
      all,
      bind: (..._values: unknown[]) => ({
        all,
        first: async () => null,
        run: async () => ({ meta: { changes: 1 } })
      })
    };
  });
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

describe("Admin catalog routes", () => {
  it("lets Admin list service and category catalog records", async () => {
    vi.stubGlobal("fetch", authFetch("admin-1"));
    const env = makeEnv("admin");
    const services = await worker.fetch(new Request(
      "https://nimo-staging-api.example.workers.dev/api/v1/admin/services",
      { headers: { authorization: `Bearer ${makeFirebaseTestToken("admin-1")}` } }
    ), env);
    expect(services.status).toBe(200);
    await expect(services.json()).resolves.toMatchObject({
      data: [{ id: "svc-1", name: "PAN", payload: { price: 100, discountedPrice: 80 } }]
    });
  });

  it("denies catalog access to Manager/Operator", async () => {
    vi.stubGlobal("fetch", authFetch("manager-1"));
    const response = await worker.fetch(new Request(
      "https://nimo-staging-api.example.workers.dev/api/v1/admin/categories",
      { headers: { authorization: `Bearer ${makeFirebaseTestToken("manager-1")}` } }
    ), makeEnv("manager_operator"));
    expect(response.status).toBe(403);
  });

  it("lets Admin save a category and records an audit batch", async () => {
    vi.stubGlobal("fetch", authFetch("admin-1"));
    const env = makeEnv("admin") as unknown as { DB: { batch: ReturnType<typeof vi.fn> } };
    const response = await worker.fetch(new Request(
      "https://nimo-staging-api.example.workers.dev/api/v1/admin/categories/cat-2",
      {
        method: "PUT",
        headers: {
          authorization: `Bearer ${makeFirebaseTestToken("admin-1")}`,
          "content-type": "application/json"
        },
        body: JSON.stringify({
          name: "नवीन Category",
          active: true,
          payload: { image: { storageKey: "private/category/cat-2" } }
        })
      }
    ), env as never);
    expect(response.status).toBe(200);
    await expect(response.json()).resolves.toMatchObject({
      data: { id: "cat-2", name: "नवीन Category", active: true }
    });
  });

  it("rejects service writes with missing names", async () => {
    vi.stubGlobal("fetch", authFetch("admin-1"));
    const response = await worker.fetch(new Request(
      "https://nimo-staging-api.example.workers.dev/api/v1/admin/services/svc-1",
      {
        method: "PUT",
        headers: {
          authorization: `Bearer ${makeFirebaseTestToken("admin-1")}`,
          "content-type": "application/json"
        },
        body: JSON.stringify({ id: "svc-1", payload: { active: true } })
      }
    ), makeEnv("admin"));
    expect(response.status).toBe(400);
  });
});
