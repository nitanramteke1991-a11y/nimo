import { afterEach, describe, expect, it, vi } from "vitest";
import worker from "../src/index";
import { makeFirebaseTestToken } from "./firebase-token";

function makeEnv(role: string, application: Record<string, unknown>) {
  const run = vi.fn().mockResolvedValue({ meta: { changes: 1 } });
  const first = vi.fn((sql: string) => Promise.resolve(
    sql.includes("FROM applications")
      ? application
      : sql.includes("FROM users")
        ? { id: "manager-1" }
        : null
  ));
  const prepare = vi.fn((sql: string) => ({
    bind: (..._values: unknown[]) => ({
      all: async () => ({ results: sql.includes("user_roles") ? [{ role }] : [] }),
      first: () => first(sql),
      run
    }),
    all: async () => ({ results: [] }),
    first: () => first(sql),
    run
  }));
  const batch = vi.fn(async (_statements: unknown[]) => [
    { meta: { changes: 1 } },
    { meta: { changes: 1 } },
    { meta: { changes: 1 } }
  ]);
  return {
    env: {
      DB: { prepare, batch } as never,
      FIREBASE_PROJECT_ID: "bwi-nimo",
      FIREBASE_WEB_API_KEY: "test-key",
      ENVIRONMENT: "staging"
    },
    prepare,
    batch
  };
}

function authFetch(uid: string) {
  return vi.fn().mockResolvedValue(
    new Response(JSON.stringify({ users: [{ localId: uid }] }), { status: 200 })
  );
}

afterEach(() => vi.unstubAllGlobals());

describe("protected application mutation routes", () => {
  it("lets Admin assign a reviewed application to a Manager/Operator", async () => {
    const { env, batch } = makeEnv("admin", {
      id: "app-1", status: "under_review", manager_operator_id: null
    });
    vi.stubGlobal("fetch", authFetch("admin-1"));

    const response = await worker.fetch(new Request(
      "https://nimo-staging-api.example.workers.dev/api/v1/applications/app-1",
      {
        method: "PUT",
        headers: { authorization: `Bearer ${makeFirebaseTestToken("admin-1")}`, "content-type": "application/json" },
        body: JSON.stringify({ managerOperatorId: "manager-1" })
      }
    ), env);

    expect(response.status).toBe(200);
    await expect(response.json()).resolves.toEqual({
      data: { id: "app-1", manager_operator_id: "manager-1", status: "assigned" }
    });
    expect(batch).toHaveBeenCalledOnce();
  });

  it("blocks a Manager/Operator from assigning applications", async () => {
    const { env, batch } = makeEnv("manager_operator", {
      id: "app-1", status: "under_review", manager_operator_id: null
    });
    vi.stubGlobal("fetch", authFetch("manager-1"));

    const response = await worker.fetch(new Request(
      "https://nimo-staging-api.example.workers.dev/applications/app-1",
      {
        method: "PUT",
        headers: { authorization: `Bearer ${makeFirebaseTestToken("manager-1")}`, "content-type": "application/json" },
        body: JSON.stringify({ managerOperatorId: "manager-2" })
      }
    ), env);

    expect(response.status).toBe(403);
    expect(batch).not.toHaveBeenCalled();
  });

  it("lets only the assigned Manager/Operator start work", async () => {
    const { env, batch } = makeEnv("manager_operator", {
      id: "app-1", status: "assigned", manager_operator_id: "manager-1"
    });
    vi.stubGlobal("fetch", authFetch("manager-1"));

    const response = await worker.fetch(new Request(
      "https://nimo-staging-api.example.workers.dev/api/v1/applications/app-1",
      {
        method: "PATCH",
        headers: { authorization: `Bearer ${makeFirebaseTestToken("manager-1")}`, "content-type": "application/json" },
        body: JSON.stringify({ status: "in_progress" })
      }
    ), env);

    expect(response.status).toBe(200);
    await expect(response.json()).resolves.toEqual({
      data: { id: "app-1", status: "in_progress" }
    });
    expect(batch).toHaveBeenCalledOnce();
  });

  it("prevents Manager/Operator from marking an application Completed", async () => {
    const { env, batch } = makeEnv("manager_operator", {
      id: "app-1", status: "work_submitted", manager_operator_id: "manager-1"
    });
    vi.stubGlobal("fetch", authFetch("manager-1"));

    const response = await worker.fetch(new Request(
      "https://nimo-staging-api.example.workers.dev/applications/app-1",
      {
        method: "PATCH",
        headers: { authorization: `Bearer ${makeFirebaseTestToken("manager-1")}`, "content-type": "application/json" },
        body: JSON.stringify({ status: "completed" })
      }
    ), env);

    expect(response.status).toBe(403);
    expect(batch).not.toHaveBeenCalled();
  });
});
