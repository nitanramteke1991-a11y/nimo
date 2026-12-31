import { afterEach, describe, expect, it, vi } from "vitest";
import { authenticate, AuthServiceUnavailableError } from "../src/auth";

const PROJECT_ID = "bwi-nimo";
const NOW = Math.floor(Date.now() / 1000);

function makeToken(overrides: Record<string, unknown> = {}) {
  const claims = {
    aud: PROJECT_ID,
    iss: `https://securetoken.google.com/${PROJECT_ID}`,
    sub: "firebase-user-123",
    exp: NOW + 3600,
    iat: NOW,
    auth_time: NOW,
    ...overrides
  };
  const payload = btoa(JSON.stringify(claims)).replace(/=/g, "").replace(/\+/g, "-").replace(/\//g, "_");
  return `e30.${payload}.signature`;
}

function makeEnv(roleRows: Array<{ role: string }> = []) {
  const all = vi.fn().mockResolvedValue({ results: roleRows });
  const run = vi.fn().mockResolvedValue({ success: true });
  const bind = vi.fn().mockReturnValue({ all, run });
  const prepare = vi.fn().mockReturnValue({ bind });
  return {
    env: {
      DB: { prepare } as never,
      FIREBASE_PROJECT_ID: PROJECT_ID,
      FIREBASE_WEB_API_KEY: "test-web-api-key"
    },
    prepare,
    bind,
    all,
    run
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

    await expect(authenticate(new Request("https://example.test/me"), env)).resolves.toBeNull();
    expect(fetchMock).not.toHaveBeenCalled();
  });

  it("rejects an invalid Firebase ID token", async () => {
    const { env } = makeEnv();
    vi.stubGlobal("fetch", vi.fn().mockResolvedValue(
      new Response(JSON.stringify({ error: { message: "INVALID_ID_TOKEN" } }), { status: 400 })
    ));

    await expect(authenticate(new Request("https://example.test/me", {
      headers: { authorization: "Bearer invalid-token" }
    }), env)).resolves.toBeNull();
  });

  it("returns the verified Firebase UID and only active D1 roles for the configured project", async () => {
    const { env, prepare, bind } = makeEnv([{ role: "manager_operator" }, { role: "customer" }]);
    const token = makeToken();
    const fetchMock = vi.fn().mockResolvedValue(
      new Response(JSON.stringify({ users: [{ localId: "firebase-user-123" }] }), { status: 200 })
    );
    vi.stubGlobal("fetch", fetchMock);

    await expect(authenticate(new Request("https://example.test/me", {
      headers: { authorization: `Bearer ${token}` }
    }), env)).resolves.toEqual({
      uid: "firebase-user-123",
      roles: ["manager_operator", "customer"]
    });

    expect(fetchMock).toHaveBeenCalledOnce();
    expect(String(fetchMock.mock.calls[0][0])).toContain("accounts:lookup");
    expect(bind).toHaveBeenCalledWith("firebase-user-123");
    expect(prepare.mock.calls[1][0]).toContain("is_deactivated = 0");
  });

  it("creates a D1 user profile from a verified Firebase account without granting a role", async () => {
    const run = vi.fn().mockResolvedValue({ success: true });
    const all = vi.fn().mockResolvedValue({ results: [] });
    const bind = vi.fn().mockReturnValue({ run, all });
    const prepare = vi.fn().mockReturnValue({ bind });
    const env = {
      DB: { prepare } as never,
      FIREBASE_PROJECT_ID: PROJECT_ID,
      FIREBASE_WEB_API_KEY: "test-web-api-key"
    };
    vi.stubGlobal("fetch", vi.fn().mockResolvedValue(
      new Response(JSON.stringify({
        users: [{
          localId: "firebase-user-123",
          phoneNumber: "+918698648634",
          displayName: "Test Customer",
          email: "customer@example.test"
        }]
      }), { status: 200 })
    ));

    await expect(authenticate(new Request("https://example.test/me", {
      headers: { authorization: `Bearer ${makeToken()}` }
    }), env)).resolves.toEqual({ uid: "firebase-user-123", roles: [] });

    expect(prepare.mock.calls[0][0]).toContain("INSERT INTO users");
    expect(bind).toHaveBeenCalledWith(
      "firebase-user-123",
      "+918698648634",
      "Test Customer",
      "customer@example.test"
    );
    expect(run).toHaveBeenCalledOnce();
    expect(prepare.mock.calls[1][0]).toContain("FROM user_roles");
  });

  it("assigns the customer role to a verified Google account that has never been assigned another role", async () => {
    const all = vi.fn().mockResolvedValue({ results: [{ role: "customer" }] });
    const first = vi.fn().mockResolvedValue(null);
    const run = vi.fn().mockResolvedValue({ success: true });
    const bind = vi.fn().mockReturnValue({ all, first, run });
    const prepare = vi.fn().mockReturnValue({ bind });
    const env = {
      DB: { prepare } as never,
      FIREBASE_PROJECT_ID: PROJECT_ID,
      FIREBASE_WEB_API_KEY: "test-web-api-key"
    };
    vi.stubGlobal("fetch", vi.fn().mockResolvedValue(
      new Response(JSON.stringify({
        users: [{
          localId: "firebase-user-123",
          displayName: "New Customer",
          email: "customer@example.test",
          emailVerified: true
        }]
      }), { status: 200 })
    ));

    await expect(authenticate(new Request("https://example.test/me", {
      headers: { authorization: `Bearer ${makeToken({ firebase: { sign_in_provider: "google.com" } })}` }
    }), env)).resolves.toEqual({ uid: "firebase-user-123", roles: ["customer"] });

    const customerRoleInsert = prepare.mock.calls.find(([sql]) =>
      String(sql).includes("INSERT INTO user_roles") && String(sql).includes("'customer'")
    );
    expect(customerRoleInsert).toBeDefined();
    expect(String(customerRoleInsert?.[0])).toContain("NOT EXISTS");
    expect(String(customerRoleInsert?.[0])).toContain("manager_operator_invites");
    expect(run).toHaveBeenCalled();
  });


  it("does not auto-assign Customer to a verified account signed in with a non-Google provider", async () => {
    const all = vi.fn().mockResolvedValue({ results: [] });
    const first = vi.fn().mockResolvedValue(null);
    const run = vi.fn().mockResolvedValue({ success: true });
    const bind = vi.fn().mockReturnValue({ all, first, run });
    const prepare = vi.fn().mockReturnValue({ bind });
    const env = {
      DB: { prepare } as never,
      FIREBASE_PROJECT_ID: PROJECT_ID,
      FIREBASE_WEB_API_KEY: "test-web-api-key"
    };
    vi.stubGlobal("fetch", vi.fn().mockResolvedValue(
      new Response(JSON.stringify({
        users: [{
          localId: "firebase-user-123",
          email: "customer@example.test",
          emailVerified: true
        }]
      }), { status: 200 })
    ));

    await expect(authenticate(new Request("https://example.test/me", {
      headers: { authorization: `Bearer ${makeToken({ firebase: { sign_in_provider: "password" } })}` }
    }), env)).resolves.toEqual({ uid: "firebase-user-123", roles: [] });

    expect(prepare.mock.calls.some(([sql]) =>
      String(sql).includes("INSERT INTO user_roles") && String(sql).includes("'customer'")
    )).toBe(false);
  });

  it("rejects a validly looked-up token issued for a different Firebase project", async () => {
    const { env, prepare } = makeEnv();
    const token = makeToken({
      aud: "another-project",
      iss: "https://securetoken.google.com/another-project"
    });
    vi.stubGlobal("fetch", vi.fn().mockResolvedValue(
      new Response(JSON.stringify({ users: [{ localId: "firebase-user-123" }] }), { status: 200 })
    ));

    await expect(authenticate(new Request("https://example.test/me", {
      headers: { authorization: `Bearer ${token}` }
    }), env)).resolves.toBeNull();
    expect(prepare).not.toHaveBeenCalled();
  });

  it("rejects expired tokens", async () => {
    const { env, prepare } = makeEnv();
    const token = makeToken({ exp: NOW - 1 });
    vi.stubGlobal("fetch", vi.fn().mockResolvedValue(
      new Response(JSON.stringify({ users: [{ localId: "firebase-user-123" }] }), { status: 200 })
    ));

    await expect(authenticate(new Request("https://example.test/me", {
      headers: { authorization: `Bearer ${token}` }
    }), env)).resolves.toBeNull();
    expect(prepare).not.toHaveBeenCalled();
  });

  it("fails closed with a service-unavailable error when Firebase cannot be reached", async () => {
    const { env } = makeEnv();
    vi.stubGlobal("fetch", vi.fn().mockRejectedValue(new Error("network down")));

    await expect(authenticate(new Request("https://example.test/me", {
      headers: { authorization: "Bearer valid-firebase-token" }
    }), env)).rejects.toBeInstanceOf(AuthServiceUnavailableError);
  });
});
