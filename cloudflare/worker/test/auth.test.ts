import { afterEach, describe, expect, it, vi } from "vitest";
import { authenticate, AuthServiceUnavailableError } from "../src/auth";

function makeEnv(roleRows: Array<{ role: string }> = []) {
  const all = vi.fn().mockResolvedValue({ results: roleRows });
  const bind = vi.fn().mockReturnValue({ all });
  const prepare = vi.fn().mockReturnValue({ bind });
  return {
    env: {
      DB: { prepare } as never,
      FIREBASE_PROJECT_ID: "bwi-nimo",
      FIREBASE_WEB_API_KEY: "test-web-api-key"
    },
    prepare,
    bind,
    all
  };
}

afterEach(() => {
  vi.unstubAllGlobals();
});

describe("Firebase ID token authentication", () => {
  it("rejects requests without a Bearer token without calling Firebase", async () => {
    const { env } = makeEnv();
    const fetchMock = vi.fn();
    vi.stubGlobal("fetch", fetchMock);

    await expect(
      authenticate(new Request("https://example.test/me"), env)
    ).resolves.toBeNull();
    expect(fetchMock).not.toHaveBeenCalled();
  });

  it("rejects an invalid Firebase ID token", async () => {
    const { env } = makeEnv();
    vi.stubGlobal("fetch", vi.fn().mockResolvedValue(
      new Response(JSON.stringify({ error: { message: "INVALID_ID_TOKEN" } }), { status: 400 })
    ));

    await expect(
      authenticate(new Request("https://example.test/me", {
        headers: { authorization: "Bearer invalid-token" }
      }), env)
    ).resolves.toBeNull();
  });

  it("returns the verified Firebase UID and only active D1 roles", async () => {
    const { env, prepare, bind } = makeEnv([
      { role: "manager_operator" },
      { role: "customer" }
    ]);
    const fetchMock = vi.fn().mockResolvedValue(
      new Response(JSON.stringify({ users: [{ localId: "firebase-user-123" }] }), { status: 200 })
    );
    vi.stubGlobal("fetch", fetchMock);

    await expect(
      authenticate(new Request("https://example.test/me", {
        headers: { authorization: "Bearer valid-firebase-token" }
      }), env)
    ).resolves.toEqual({
      uid: "firebase-user-123",
      roles: ["manager_operator", "customer"]
    });

    expect(fetchMock).toHaveBeenCalledOnce();
    expect(String(fetchMock.mock.calls[0][0])).toContain("accounts:lookup");
    expect(bind).toHaveBeenCalledWith("firebase-user-123");
    expect(prepare.mock.calls[0][0]).toContain("is_deactivated = 0");
  });

  it("fails closed with a service-unavailable error when Firebase cannot be reached", async () => {
    const { env } = makeEnv();
    vi.stubGlobal("fetch", vi.fn().mockRejectedValue(new Error("network down")));

    await expect(
      authenticate(new Request("https://example.test/me", {
        headers: { authorization: "Bearer valid-firebase-token" }
      }), env)
    ).rejects.toBeInstanceOf(AuthServiceUnavailableError);
  });
});