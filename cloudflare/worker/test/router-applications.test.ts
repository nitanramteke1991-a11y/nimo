import { afterEach, describe, expect, it, vi } from "vitest";
import worker from "../src/index";
import { makeFirebaseTestToken } from "./firebase-token";

const app = {
  id: "app-customer-1",
  application_number: 101,
  customer_id: "customer-1",
  manager_operator_id: "manager-1",
  status: "assigned",
  payment_status: "pending",
  created_at: "2026-12-30T00:00:00Z",
  updated_at: "2026-12-30T00:00:00Z"
};

function makeEnv(role: string, row = app) {
  const prepare = vi.fn((sql: string) => ({
    bind: (..._values: unknown[]) => ({
      all: async () => ({
        results: sql.includes("user_roles") ? [{ role }] : [row]
      }),
      first: async () => row,
      run: async () => ({ success: true })
    }),
    all: async () => ({ results: [row] })
  }));
  return {
    DB: { prepare } as never,
    FIREBASE_PROJECT_ID: "bwi-nimo",
    FIREBASE_WEB_API_KEY: "test-key",
    ENVIRONMENT: "staging"
  };
}

afterEach(() => vi.unstubAllGlobals());

describe("application API routes", () => {
  it("returns a customer-scoped application list", async () => {
    const env = makeEnv("customer");
    const fetchMock = vi.fn().mockResolvedValue(
      new Response(JSON.stringify({ users: [{ localId: "customer-1" }] }), { status: 200 })
    );
    vi.stubGlobal("fetch", fetchMock);

    const response = await worker.fetch(
      new Request("https://nimo-staging-api.example.workers.dev/applications", {
        headers: { authorization: `Bearer ${makeFirebaseTestToken("customer-1")}` }
      }),
      env
    );

    expect(response.status).toBe(200);
    await expect(response.json()).resolves.toEqual({ data: [app] });
  });

  it("hides another customer's application as not found", async () => {
    const env = makeEnv("customer", { ...app, customer_id: "customer-2" });
    vi.stubGlobal("fetch", vi.fn().mockResolvedValue(
      new Response(JSON.stringify({ users: [{ localId: "customer-1" }] }), { status: 200 })
    ));

    const response = await worker.fetch(
      new Request("https://nimo-staging-api.example.workers.dev/applications/app-customer-1", {
        headers: { authorization: `Bearer ${makeFirebaseTestToken("customer-1")}` }
      }),
      env
    );

    expect(response.status).toBe(404);
    await expect(response.json()).resolves.toEqual({
      error: { code: "NOT_FOUND", message: "Application not found" }
    });
  });

  it("denies retailer access until retailer ownership is defined", async () => {
    const env = makeEnv("retailer");
    vi.stubGlobal("fetch", vi.fn().mockResolvedValue(
      new Response(JSON.stringify({ users: [{ localId: "retailer-1" }] }), { status: 200 })
    ));

    const response = await worker.fetch(
      new Request("https://nimo-staging-api.example.workers.dev/applications", {
        headers: { authorization: `Bearer ${makeFirebaseTestToken("retailer-1")}` }
      }),
      env
    );

    expect(response.status).toBe(403);
  });
});