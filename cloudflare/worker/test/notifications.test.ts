import { afterEach, describe, expect, it, vi } from "vitest";
import worker from "../src/index";
import { makeFirebaseTestToken } from "./firebase-token";

function makeEnv(role: string) {
  const rows = [{
    id: "notice-1", application_id: "app-1", title: "काम पूर्ण झाले",
    body: "तुमचे प्रमाणपत्र उपलब्ध आहे.", kind: "application_completed",
    read_at: null, created_at: "2026-12-30T10:00:00.000Z", payload_json: "{}"
  }];
  const statements: string[] = [];
  const prepare = vi.fn((sql: string) => {
    statements.push(sql);
    return {
      bind: (...values: unknown[]) => ({
        all: async () => sql.includes("FROM user_roles")
          ? { results: [{ role }] }
          : { results: rows },
        first: async () => sql.includes("SELECT id, read_at")
          && values[1] === "customer-1"
          ? { id: "notice-1", read_at: null }
          : null,
        run: async () => ({ meta: { changes: 1 } })
      })
    };
  });
  return {
    env: {
      DB: { prepare } as never,
      FIREBASE_PROJECT_ID: "bwi-nimo",
      FIREBASE_WEB_API_KEY: "test-key"
    },
    statements,
    prepare
  };
}

function authFetch(uid: string) {
  return vi.fn().mockResolvedValue(
    new Response(JSON.stringify({ users: [{ localId: uid }] }), { status: 200 })
  );
}

afterEach(() => vi.unstubAllGlobals());

describe("in-app notification API", () => {
  it("returns notifications only through the authenticated user's own recipient scope", async () => {
    const { env, statements } = makeEnv("customer");
    vi.stubGlobal("fetch", authFetch("customer-1"));
    const response = await worker.fetch(new Request(
      "https://nimo-staging-api.example.workers.dev/api/v1/notifications",
      { headers: { authorization: `Bearer ${makeFirebaseTestToken("customer-1")}` } }
    ), env);
    expect(response.status).toBe(200);
    await expect(response.json()).resolves.toMatchObject({
      data: [{ id: "notice-1", title: "काम पूर्ण झाले", readAt: null }]
    });
    expect(statements.some((sql) => /WHERE user_id = \?/i.test(sql))).toBe(true);
  });

  it("marks a notification read only for its authenticated recipient", async () => {
    const { env, statements } = makeEnv("customer");
    vi.stubGlobal("fetch", authFetch("customer-1"));
    const response = await worker.fetch(new Request(
      "https://nimo-staging-api.example.workers.dev/api/v1/notifications/notice-1/read",
      { method: "PATCH", headers: { authorization: `Bearer ${makeFirebaseTestToken("customer-1")}` } }
    ), env);
    expect(response.status).toBe(200);
    await expect(response.json()).resolves.toMatchObject({
      data: { id: "notice-1", read: true }
    });
    expect(statements.some((sql) => /UPDATE notifications[\s\S]*WHERE id = \? AND user_id = \?/i.test(sql))).toBe(true);
  });

  it("does not let another user mark someone else's notification as read", async () => {
    const { env } = makeEnv("customer");
    vi.stubGlobal("fetch", authFetch("customer-2"));
    const response = await worker.fetch(new Request(
      "https://nimo-staging-api.example.workers.dev/api/v1/notifications/notice-1/read",
      { method: "PATCH", headers: { authorization: `Bearer ${makeFirebaseTestToken("customer-2")}` } }
    ), env);
    expect(response.status).toBe(404);
  });
});

