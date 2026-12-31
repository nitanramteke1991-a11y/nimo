import type { Env } from "./index";

export interface AuthContext {
  uid: string;
  roles: string[];
}

interface FirebaseLookupResponse {
  users?: Array<{ localId?: string; phoneNumber?: string; displayName?: string; email?: string; emailVerified?: boolean }>;
}

interface FirebaseIdTokenClaims {
  aud?: unknown;
  iss?: unknown;
  sub?: unknown;
  exp?: unknown;
  iat?: unknown;
  auth_time?: unknown;
  firebase?: { sign_in_provider?: unknown };
}

function logAuthDiagnostic(event: string, details: Record<string, string | number | boolean>): void {
  // Never include ID tokens, API keys, email addresses, UIDs, or raw exception messages.
  console.error("[nimo-auth-diagnostic]", JSON.stringify({ event, ...details }));
}

export class AuthServiceUnavailableError extends Error {
  constructor() {
    super("Authentication service is temporarily unavailable");
    this.name = "AuthServiceUnavailableError";
  }
}

/**
 * Firebase accounts:lookup validates the ID token with Identity Toolkit.
 * Also bind the verified token claims to the configured Firebase project so
 * a token from another Firebase project cannot be accepted by this Worker.
 */
function hasExpectedFirebaseClaims(
  idToken: string,
  projectId: string,
  uid: string,
  nowSeconds = Math.floor(Date.now() / 1000)
): boolean {
  const parts = idToken.split(".");
  if (parts.length !== 3) return false;

  try {
    const base64 = parts[1].replace(/-/g, "+").replace(/_/g, "/");
    const padded = base64.padEnd(Math.ceil(base64.length / 4) * 4, "=");
    const claims = JSON.parse(atob(padded)) as FirebaseIdTokenClaims;
    const exp = claims.exp;
    const iat = claims.iat;
    const authTime = claims.auth_time;

    return claims.aud === projectId
      && claims.iss === `https://securetoken.google.com/${projectId}`
      && claims.sub === uid
      && typeof exp === "number" && Number.isFinite(exp) && exp > nowSeconds
      && typeof iat === "number" && Number.isFinite(iat) && iat <= nowSeconds + 300
      && typeof authTime === "number" && Number.isFinite(authTime)
      && authTime <= nowSeconds + 300;
  } catch {
    return false;
  }
}


function hasGoogleSignInProvider(idToken: string): boolean {
  const parts = idToken.split(".");
  if (parts.length !== 3) return false;
  try {
    const base64 = parts[1].replace(/-/g, "+").replace(/_/g, "/");
    const padded = base64.padEnd(Math.ceil(base64.length / 4) * 4, "=");
    const claims = JSON.parse(atob(padded)) as FirebaseIdTokenClaims;
    return claims.firebase?.sign_in_provider === "google.com";
  } catch {
    return false;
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
    logAuthDiagnostic("configuration_missing", {
      hasFirebaseProjectId: Boolean(env.FIREBASE_PROJECT_ID),
      hasFirebaseWebApiKey: Boolean(env.FIREBASE_WEB_API_KEY),
      hasD1Binding: Boolean(env.DB)
    });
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
    logAuthDiagnostic("firebase_fetch_failed", { service: "identitytoolkit_accounts_lookup" });
    throw new AuthServiceUnavailableError();
  }

  if (!firebaseResponse.ok) {
    if (firebaseResponse.status >= 500 || firebaseResponse.status === 429) {
      logAuthDiagnostic("firebase_http_unavailable", {
        httpStatus: firebaseResponse.status,
        service: "identitytoolkit_accounts_lookup"
      });
      throw new AuthServiceUnavailableError();
    }
    return null;
  }

  let payload: FirebaseLookupResponse;
  try {
    payload = await firebaseResponse.json() as FirebaseLookupResponse;
  } catch {
    logAuthDiagnostic("firebase_response_parse_failed", {
      httpStatus: firebaseResponse.status,
      service: "identitytoolkit_accounts_lookup"
    });
    throw new AuthServiceUnavailableError();
  }

  if (!Array.isArray(payload.users) || payload.users.length !== 1) {
    return null;
  }

  const uid = payload.users[0]?.localId;
  if (typeof uid !== "string" || uid.length === 0
      || !hasExpectedFirebaseClaims(match[1], env.FIREBASE_PROJECT_ID, uid)) {
    return null;
  }

  const firebaseUser = payload.users[0];
  let roleRows: { results?: Array<{ role: string }> };
  let databaseStage = "upsert_user";
  try {
    await env.DB
      .prepare(
        `INSERT INTO users (id, phone_e164, name, email, created_at, updated_at)
         VALUES (?, ?, ?, ?, strftime('%Y-%m-%dT%H:%M:%fZ','now'), strftime('%Y-%m-%dT%H:%M:%fZ','now'))
         ON CONFLICT(id) DO UPDATE SET
           phone_e164 = COALESCE(excluded.phone_e164, users.phone_e164),
           name = COALESCE(excluded.name, users.name),
           email = COALESCE(excluded.email, users.email),
           updated_at = excluded.updated_at`
      )
      .bind(
        uid,
        typeof firebaseUser.phoneNumber === "string" ? firebaseUser.phoneNumber : null,
        typeof firebaseUser.displayName === "string" ? firebaseUser.displayName : null,
        typeof firebaseUser.email === "string" ? firebaseUser.email : null
      )
      .run();

    // A Manager/Operator role is granted only after Firebase verifies the exact
    // Gmail address previously entered by Admin in the invitation table.
    if (firebaseUser.emailVerified === true && typeof firebaseUser.email === "string") {
      databaseStage = "claim_manager_invitation";
      const invitedEmail = firebaseUser.email.trim().toLowerCase();
      await env.DB.prepare(
        `UPDATE manager_operator_invites
         SET claimed_uid = ?, claimed_at = strftime('%Y-%m-%dT%H:%M:%fZ','now')
         WHERE lower(email) = ? AND claimed_uid IS NULL AND is_active = 1`
      ).bind(uid, invitedEmail).run();

      databaseStage = "read_manager_invitation";
      const invitation = await env.DB.prepare(
        `SELECT name, phone_e164, invited_by, claimed_uid
         FROM manager_operator_invites
         WHERE lower(email) = ? AND is_active = 1`
      ).bind(invitedEmail).first<{
        name: string; phone_e164: string; invited_by: string; claimed_uid: string | null;
      }>();

      if (invitation?.claimed_uid === uid) {
        databaseStage = "update_invited_user";
        await env.DB.prepare(
          `UPDATE users SET name = ?, phone_e164 = ?, email = ?, updated_at = strftime('%Y-%m-%dT%H:%M:%fZ','now')
           WHERE id = ?`
        ).bind(invitation.name, invitation.phone_e164, invitedEmail, uid).run();
        databaseStage = "assign_manager_operator_role";
        await env.DB.prepare(
          `INSERT INTO user_roles (user_id, role, is_active, assigned_by)
           SELECT ?, 'manager_operator', 1, invited_by
           FROM manager_operator_invites
           WHERE lower(email) = ? AND claimed_uid = ? AND is_active = 1
           ON CONFLICT(user_id, role) DO UPDATE SET is_active = 1, assigned_by = excluded.assigned_by`
        ).bind(uid, invitedEmail, uid).run();
        databaseStage = "write_invitation_audit_event";
        await env.DB.prepare(
          `INSERT INTO audit_events (id, actor_user_id, action, entity_type, entity_id, details_json)
           SELECT lower(hex(randomblob(16))), invited_by, 'role.invite.claimed', 'user', ?,
                  json_object('role', 'manager_operator', 'email', ?)
           FROM manager_operator_invites
           WHERE lower(email) = ? AND claimed_uid = ? AND is_active = 1
             AND NOT EXISTS (
               SELECT 1 FROM audit_events
               WHERE action = 'role.invite.claimed' AND entity_type = 'user'
                 AND entity_id = ? AND details_json = json_object('role', 'manager_operator', 'email', ?)
             )`
        ).bind(uid, invitedEmail, invitedEmail, uid, uid, invitedEmail).run();
      }
    }

    // A verified first-time account receives the Customer role automatically.
    // Never override an existing role or an Admin-created Manager/Operator invite.
    if (firebaseUser.emailVerified === true
        && typeof firebaseUser.email === "string"
        && hasGoogleSignInProvider(match[1])) {
      databaseStage = "assign_customer_role";
      const customerEmail = firebaseUser.email.trim().toLowerCase();
      await env.DB.prepare(
        `INSERT INTO user_roles (user_id, role, is_active, assigned_by)
         SELECT ?, 'customer', 1, NULL
         WHERE NOT EXISTS (
           SELECT 1 FROM user_roles WHERE user_id = ?
         )
         AND NOT EXISTS (
           SELECT 1 FROM manager_operator_invites
           WHERE lower(email) = ? AND is_active = 1
         )
         ON CONFLICT(user_id, role) DO NOTHING`
      ).bind(uid, uid, customerEmail).run();
    }

    databaseStage = "read_user_roles";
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
    logAuthDiagnostic("d1_operation_failed", { databaseStage });
    throw new AuthServiceUnavailableError();
  }

  const roles = (roleRows.results ?? [])
    .map((row) => row.role)
    .filter((role): role is string => typeof role === "string");

  return { uid, roles };
}
