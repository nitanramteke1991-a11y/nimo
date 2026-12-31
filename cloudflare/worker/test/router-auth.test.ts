import { afterEach, describe, expect, it, vi } from "vitest";
import worker from "../src/index";
import { makeFirebaseTestToken } from "./firebase-token";

afterEach(() => vi.unstubAllGlobals());

describe("authenticated identity route", () => {
  it("requires a Firebase Bearer token", async () => {
    const response = await worker.fetch(
      new Request("https://nimo-staging-api.example.workers.dev/me"),
      {} as never
    );

    expect(response.status).toBe(401);
    await expect(response.json()).resolves.toEqual({
      error: { code: "UNAUTHORIZED", message: "Authentication required" }
    });
  });

  it("returns the verified UID and active roles", async () => {
    const all = vi.fn().mockResolvedValue({
      results: [{ role: "admin" }]
    });
    const run = vi.fn().mockResolvedValue({ success: true });
    const bind = vi.fn().mockReturnValue({ all, run });
    const prepare = vi.fn().mockReturnValue({ bind });
    vi.stubGlobal("fetch", vi.fn().mockResolvedValue(
      new Response(JSON.stringify({ users: [{ localId: "admin-uid" }] }), { status: 200 })
    ));

    const response = await worker.fetch(
      new Request("https://nimo-staging-api.example.workers.dev/me", {
        headers: { authorization: `Bearer ${makeFirebaseTestToken("admin-uid")}` }
      }),
      {
        DB: { prepare } as never,
        FIREBASE_PROJECT_ID: "bwi-nimo",
        FIREBASE_WEB_API_KEY: "test-key",
        ENVIRONMENT: "staging"
      }
    );

    expect(response.status).toBe(200);
    await expect(response.json()).resolves.toEqual({
      data: { uid: "admin-uid", roles: ["admin"] }
    });
  });
});