import type { Env } from "./index";

export interface AuthContext {
  uid: string;
  roles: string[];
}

interface FirebaseLookupResponse {
  users?: Array<{ localId?: string }>;
}

export class AuthServiceUnavailableError extends Error {
  constructor() {
    super("Authentication service is temporarily unavailable");
    this.name = "AuthServiceUnavailableError";
  }
}

export async function authenticate(
  request: Request,
  env: Env
): Promise<AuthContext | null> {
  const authorization = request.headers.get("authorization") ?? "";
  const match = /^Bearer\s+([^\s]+)$/i.exec(authorization);
  if (!match) return null;

  if (!env.FIREBASE_PROJECT_ID || !env.FIREBASE_WEB_API_KEY || !env.DB) {
    throw new AuthServiceUnavailableError();
  }

  let firebaseResponse: Response;
  try {
    firebaseResponse = await fetch(
      `https://identitytoolkit.googleapis.com/v1/accounts:lookup?key=${encodeURIComponent(env.FIREBASE_WEB_API_KEY)}`,
      {
        method: "POST",
        headers: { "content-type": "application/json" },
        body: JSON.stringify({ idToken: match[1] })
      }
    );
  } catch {
    throw new AuthServiceUnavailableError();
  }

  if (!firebaseResponse.ok) {
    if (firebaseResponse.status >= 500 || firebaseResponse.status === 429) {
      throw new AuthServiceUnavailableError();
    }
    return null;
  }

  let payload: FirebaseLookupResponse;
  try {
    payload = await firebaseResponse.json() as FirebaseLookupResponse;
  } catch {
    throw new AuthServiceUnavailableError();
  }

  if (!Array.isArray(payload.users) || payload.users.length !== 1) {
    return null;
  }

  const uid = payload.users[0]?.localId;
  if (typeof uid !== "string" || uid.length === 0) {
    return null;
  }

  let roleRows: { results?: Array<{ role: string }> };
  try {
    roleRows = await env.DB
      .prepare(
        `SELECT user_roles.role AS role
         FROM user_roles
         INNER JOIN users ON users.id = user_roles.user_id
         WHERE user_roles.user_id = ?
           AND user_roles.is_active = 1
           AND users.is_deactivated = 0`
      )
      .bind(uid)
      .all<{ role: string }>();
  } catch {
    throw new AuthServiceUnavailableError();
  }

  const roles = (roleRows.results ?? [])
    .map((row) => row.role)
    .filter((role): role is string => typeof role === "string");

  return { uid, roles };
}
