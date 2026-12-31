import { afterEach, describe, expect, it, vi } from "vitest";
import worker from "../src/index";
import { makeFirebaseTestToken } from "./firebase-token";

function makeEnv(role: string) {
  const prepare = vi.fn((sql: string) => ({
    bind: (..._values: unknown[]) => ({
      run: async () => ({ success: true }),
      all: async () => {
        if (sql.includes("FROM user_roles") && sql.includes("INNER JOIN users")) {
          return { results: [{ role }] };
        }
        if (sql.includes("FROM users") && sql.includes("INNER JOIN user_roles")) {
          return {
            results: [{
              id: "manager-1",
              name: "Manager One",
              email: "manager@example.test",
              phone_e164: "+910000000000"
            }]
          };
        }
        return { results: [] };
      }
    })
  }));
  return {
    DB: { prepare } as never,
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

describe("Admin Manager/Operator directory route", () => {
  it("returns only active Manager/Operator directory fields to Admin", async () => {
    vi.stubGlobal("fetch", authFetch("admin-1"));
    const response = await worker.fetch(new Request(
      "https://nimo-staging-api.example.workers.dev/api/v1/manager-operators",
      { headers: { authorization: `Bearer ${makeFirebaseTestToken("admin-1")}` } }
    ), makeEnv("admin"));

    expect(response.status).toBe(200);
    await expect(response.json()).resolves.toEqual({
      data: [{
        id: "manager-1",
        name: "Manager One",
        email: "manager@example.test",
        phone: "+910000000000"
      }]
    });
  });

  it("denies the directory to Manager/Operator accounts", async () => {
    vi.stubGlobal("fetch", authFetch("manager-1"));
    const response = await worker.fetch(new Request(
      "https://nimo-staging-api.example.workers.dev/api/v1/manager-operators",
      { headers: { authorization: `Bearer ${makeFirebaseTestToken("manager-1")}` } }
    ), makeEnv("manager_operator"));

    expect(response.status).toBe(403);
    await expect(response.json()).resolves.toMatchObject({
      error: { code: "FORBIDDEN" }
    });
  });
});
