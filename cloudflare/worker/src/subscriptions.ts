import type { AuthContext } from "./auth";

export class SubscriptionAccessError extends Error {
  readonly status: number;
  readonly code: string;

  constructor(message: string, status = 403, code = "SUBSCRIPTION_ACCESS_DENIED") {
    super(message);
    this.name = "SubscriptionAccessError";
    this.status = status;
    this.code = code;
  }
}

interface SubscriptionRow {
  id: string;
  plan_id: string;
  plan_snapshot_json: string;
  status: string;
  payment_status: string;
  amount_minor: number;
  currency: string;
  starts_at: string;
  ends_at: string;
}

interface PaymentHistoryRow {
  id: string;
  subscription_id: string | null;
  provider: string;
  provider_order_id: string | null;
  provider_payment_id: string | null;
  amount_minor: number;
  currency: string;
  status: string;
  created_at: string;
}

function assertCustomer(identity: AuthContext): void {
  if (!identity.roles.includes("customer")) {
    throw new SubscriptionAccessError("Customer account required");
  }
}

function parseSnapshot(raw: string): Record<string, unknown> {
  try {
    const value: unknown = JSON.parse(raw);
    return value && typeof value === "object" && !Array.isArray(value)
      ? value as Record<string, unknown> : {};
  } catch {
    return {};
  }
}

function safeSubscription(row: SubscriptionRow) {
  return {
    id: row.id,
    planId: row.plan_id,
    plan: parseSnapshot(row.plan_snapshot_json),
    status: row.status,
    paymentStatus: row.payment_status,
    amountMinor: row.amount_minor,
    currency: row.currency,
    startsAt: row.starts_at,
    endsAt: row.ends_at
  };
}

function safePayment(row: PaymentHistoryRow) {
  return {
    id: row.id,
    subscriptionId: row.subscription_id,
    provider: row.provider,
    providerOrderId: row.provider_order_id,
    paymentReference: row.provider_payment_id,
    amountMinor: row.amount_minor,
    currency: row.currency,
    status: row.status,
    createdAt: row.created_at
  };
}

/** Customer-only subscription snapshot and safe payment ledger. */
export async function getMySubscription(
  db: D1Database,
  identity: AuthContext,
  now = new Date().toISOString()
) {
  assertCustomer(identity);
  const current = await db.prepare(
    `SELECT id, plan_id, plan_snapshot_json, status, payment_status,
            amount_minor, currency, starts_at, ends_at
     FROM customer_subscriptions
     WHERE customer_id = ? AND status = 'active'
       AND starts_at <= ? AND ends_at > ?
     ORDER BY ends_at DESC LIMIT 1`
  ).bind(identity.uid, now, now).first<SubscriptionRow>();

  const history = await db.prepare(
    `SELECT id, subscription_id, provider, provider_order_id, provider_payment_id,
            amount_minor, currency, status, created_at
     FROM subscription_payment_events
     WHERE customer_id = ?
     ORDER BY created_at DESC LIMIT 50`
  ).bind(identity.uid).all<PaymentHistoryRow>();

  return {
    current: current ? safeSubscription(current) : null,
    history: (history.results ?? []).map(safePayment)
  };
}

/** Activates only a published, visible, zero-price plan. Paid plans require a verified provider webhook. */
export async function activateFreeSubscription(
  db: D1Database,
  identity: AuthContext,
  planId: string,
  nowDate = new Date()
) {
  assertCustomer(identity);
  if (!/^[a-zA-Z0-9_-]{1,120}$/.test(planId)) {
    throw new SubscriptionAccessError("Invalid plan ID", 400, "BAD_REQUEST");
  }

  const planRow = await db.prepare(
    `SELECT payload_json FROM legacy_content
     WHERE collection_name = 'subscriptionPlans' AND document_id = ? LIMIT 1`
  ).bind(planId).first<{ payload_json: string }>();
  if (!planRow) {
    throw new SubscriptionAccessError("Subscription plan is unavailable", 404, "PLAN_UNAVAILABLE");
  }

  const plan = parseSnapshot(planRow.payload_json);
  const published = plan.isPublished === true || plan.published === true || plan.status === "published";
  if (!published || plan.isVisible === false || plan.visible === false || plan.isActive === false || plan.active === false) {
    throw new SubscriptionAccessError("Subscription plan is unavailable", 404, "PLAN_UNAVAILABLE");
  }

  const price = typeof plan.price === "number" ? plan.price
    : typeof plan.amount === "number" ? plan.amount : Number.NaN;
  if (!Number.isFinite(price) || price !== 0) {
    throw new SubscriptionAccessError("Paid plans require verified online payment", 402, "PAYMENT_REQUIRED");
  }

  const validityDays = Number(plan.validityDays ?? plan.durationDays ?? plan.validity);
  if (!Number.isInteger(validityDays) || validityDays < 1 || validityDays > 3650) {
    throw new SubscriptionAccessError("Plan validity is invalid", 400, "PLAN_INVALID");
  }

  const now = nowDate.toISOString();
  const endsAt = new Date(nowDate.getTime() + validityDays * 24 * 60 * 60 * 1000).toISOString();
  const active = await db.prepare(
    `SELECT id FROM customer_subscriptions
     WHERE customer_id = ? AND status = 'active' AND ends_at > ? LIMIT 1`
  ).bind(identity.uid, now).first<{ id: string }>();
  if (active) {
    throw new SubscriptionAccessError("An active subscription already exists", 409, "ACTIVE_SUBSCRIPTION_EXISTS");
  }

  const id = crypto.randomUUID();
  const snapshot = JSON.stringify({
    title: plan.title ?? plan.titleMr ?? plan.name ?? "Subscription",
    titleMr: plan.titleMr ?? plan.title ?? plan.name ?? "",
    titleHi: plan.titleHi ?? "",
    titleEn: plan.titleEn ?? "",
    description: plan.description ?? plan.descriptionMr ?? "",
    benefits: Array.isArray(plan.benefits) ? plan.benefits : [],
    validityDays
  });
  const statements = [
    db.prepare(
      `UPDATE customer_subscriptions SET status = 'expired', updated_at = ?
       WHERE customer_id = ? AND status = 'active' AND ends_at <= ?`
    ).bind(now, identity.uid, now),
    db.prepare(
      `INSERT INTO customer_subscriptions
       (id, customer_id, plan_id, plan_snapshot_json, status, payment_status,
        amount_minor, currency, starts_at, ends_at, created_at, updated_at)
       VALUES (?, ?, ?, ?, 'active', 'not_required', 0, 'INR', ?, ?, ?, ?)`
    ).bind(id, identity.uid, planId, snapshot, now, endsAt, now, now),
    db.prepare(
      `INSERT INTO audit_events
       (id, actor_user_id, action, entity_type, entity_id, details_json, created_at)
       VALUES (?, ?, 'subscription.free_activated', 'customer_subscription', ?, ?, ?)`
    ).bind(crypto.randomUUID(), identity.uid, id, JSON.stringify({ planId, validityDays }), now)
  ];
  const results = await db.batch(statements);
  if (!results[1] || (results[1].meta?.changes ?? 0) < 1) {
    throw new Error("Free subscription was not activated");
  }
  return {
    id,
    customerId: identity.uid,
    planId,
    status: "active",
    paymentStatus: "not_required",
    amountMinor: 0,
    currency: "INR",
    startsAt: now,
    endsAt
  };
}
