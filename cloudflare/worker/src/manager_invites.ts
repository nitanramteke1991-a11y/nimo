import type { AuthContext } from "./auth";

export interface ManagerOperatorInviteInput {
  name: string;
  phone: string;
  email: string;
}

export interface ManagerOperatorInviteRecord {
  email: string;
  name: string;
  phone: string;
  claimedUid: string | null;
  active: boolean;
}

export class ManagerOperatorInviteError extends Error {
  constructor(readonly status: number, readonly code: string, message: string) {
    super(message);
    this.name = "ManagerOperatorInviteError";
  }
}

function requireAdmin(identity: AuthContext): void {
  if (!identity.roles.includes("admin") && !identity.roles.includes("super_admin")) {
    throw new ManagerOperatorInviteError(403, "FORBIDDEN", "Only Admin can manage Manager/Operator accounts");
  }
}

function normalize(input: ManagerOperatorInviteInput) {
  const name = input.name.trim().replace(/\s+/g, " ");
  const email = input.email.trim().toLowerCase();
  const digits = input.phone.replace(/\D/g, "");
  const phone = digits.length === 10 ? `+91${digits}`
    : digits.length === 12 && digits.startsWith("91") ? `+${digits}`
    : "";
  if (name.length < 2 || name.length > 100
      || !/^[^\s@]+@[^\s@]+\.[^\s@]+$/.test(email) || email.length > 254
      || !phone) {
    throw new ManagerOperatorInviteError(400, "INVALID_MANAGER_DETAILS", "नाव, योग्य 10 अंकी मोबाईल नंबर आणि Gmail ID भरा.");
  }
  if (!email.endsWith("@gmail.com")) {
    throw new ManagerOperatorInviteError(400, "GMAIL_REQUIRED", "Manager/Operator साठी Gmail ID आवश्यक आहे.");
  }
  return { name, email, phone };
}

export async function createManagerOperatorInvite(
  db: D1Database,
  identity: AuthContext,
  input: ManagerOperatorInviteInput
): Promise<ManagerOperatorInviteRecord & { status: "pending" | "registered" }> {
  requireAdmin(identity);
  const details = normalize(input);
  const existing = await db.prepare(
    "SELECT claimed_uid FROM manager_operator_invites WHERE email = ? AND is_active = 1"
  ).bind(details.email).first<{ claimed_uid: string | null }>();
  if (existing?.claimed_uid) {
    throw new ManagerOperatorInviteError(409, "ALREADY_REGISTERED", "या Gmail वर Manager/Operator खाते आधीच नोंदलेले आहे.");
  }
  await db.prepare(
    `INSERT INTO manager_operator_invites (email, name, phone_e164, invited_by, is_active)
     VALUES (?, ?, ?, ?, 1)
     ON CONFLICT(email) DO UPDATE SET
       name = excluded.name, phone_e164 = excluded.phone_e164,
       invited_by = excluded.invited_by, is_active = 1
     WHERE manager_operator_invites.claimed_uid IS NULL`
  ).bind(details.email, details.name, details.phone, identity.uid).run();
  return { ...details, claimedUid: null, active: true, status: "pending" };
}

export async function listManagerOperatorInvites(
  db: D1Database,
  identity: AuthContext
): Promise<ManagerOperatorInviteRecord[]> {
  requireAdmin(identity);
  const result = await db.prepare(
    `SELECT email, name, phone_e164, claimed_uid, is_active
     FROM manager_operator_invites ORDER BY lower(name) ASC`
  ).all<{
    email: string; name: string; phone_e164: string;
    claimed_uid: string | null; is_active: number;
  }>();
  return (result.results ?? []).map(row => ({
    email: row.email,
    name: row.name,
    phone: row.phone_e164,
    claimedUid: row.claimed_uid,
    active: row.is_active === 1
  }));
}
