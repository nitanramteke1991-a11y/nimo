import { afterEach, describe, expect, it, vi } from "vitest";
import worker from "../src/index";
import { makeFirebaseTestToken } from "./firebase-token";

function makeEnv(role = "customer") {
  const prepare = vi.fn((sql: string) => ({
    bind: (..._values: unknown[]) => ({
      all: async () => ({
        results: sql.includes("FROM user_roles")
          ? [{ role }]
          : sql.includes("FROM services")
            ? [{ id: "svc-pan", name: "PAN Card", active: 1, payload_json: JSON.stringify({ price: 100 }) }]
            : []
      }),
      first: async () => sql.includes("FROM services")
        ? { id: "svc-pan", name: "PAN Card", active: 1, payload_json: JSON.stringify({ price: 100 }) }
        : null,
      run: async () => ({ success: true, meta: { changes: 1 } })
    }),
    all: async () => ({ results: sql.includes("FROM services") ? [{ id: "svc-pan", name: "PAN Card", active: 1, payload_json: JSON.stringify({ price: 100 }) }] : [] })
  }));
  const batch = vi.fn(async () => [
    { success: true, meta: { changes: 1 } },
    { success: true, meta: { changes: 1 } },
    { success: true, meta: { changes: 1 } }
  ]);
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

describe("Customer API routes", () => {
  it("returns active customer services to a customer account", async () => {
    vi.stubGlobal("fetch", authFetch("customer-1"));
    const response = await worker.fetch(new Request(
      "https://nimo-staging-api.example.workers.dev/api/v1/catalog/services",
      { headers: { authorization: `Bearer ${makeFirebaseTestToken("customer-1")}` } }
    ), makeEnv());

    expect(response.status).toBe(200);
    await expect(response.json()).resolves.toMatchObject({
      data: [{ id: "svc-pan", name: "PAN Card", active: true, price: 100 }]
    });
  });

  it("denies Admin/Manager roles from Customer-only catalog routes", async () => {
    vi.stubGlobal("fetch", authFetch("manager-1"));
    const response = await worker.fetch(new Request(
      "https://nimo-staging-api.example.workers.dev/api/v1/catalog/services",
      { headers: { authorization: `Bearer ${makeFirebaseTestToken("manager-1")}` } }
    ), makeEnv("manager_operator"));

    expect(response.status).toBe(403);
  });

  it("creates a customer application without trusting a client-supplied customer ID", async () => {
    vi.stubGlobal("fetch", authFetch("customer-1"));
    const env = makeEnv();
    const response = await worker.fetch(new Request(
      "https://nimo-staging-api.example.workers.dev/api/v1/applications",
      {
        method: "POST",
        headers: {
          authorization: `Bearer ${makeFirebaseTestToken("customer-1")}`,
          "content-type": "application/json"
        },
        body: JSON.stringify({
          serviceId: "svc-pan",
          customerId: "attacker-uid",
          formData: [{ label: "Name", value: "Test" }]
        })
      }
    ), env);

    expect(response.status).toBe(201);
    await expect(response.json()).resolves.toMatchObject({
      data: { customer_id: "customer-1", status: "pending", payment_status: "pending" }
    });
    expect((env.DB as unknown as { batch: ReturnType<typeof vi.fn> }).batch).toHaveBeenCalledTimes(1);
  });
});
