-- Apply only to the dedicated nimo-staging-db D1 database.
-- Paid subscription rows and payment events must be written only by a verified
-- payment-provider webhook. The app cannot self-assert a paid payment status.

CREATE TABLE IF NOT EXISTS customer_subscriptions (
  id TEXT PRIMARY KEY,
  customer_id TEXT NOT NULL REFERENCES users(id),
  plan_id TEXT NOT NULL,
  plan_snapshot_json TEXT NOT NULL,
  status TEXT NOT NULL CHECK (status IN ('active', 'expired', 'cancelled')),
  payment_status TEXT NOT NULL CHECK (payment_status IN ('not_required', 'paid', 'refunded')),
  amount_minor INTEGER NOT NULL CHECK (amount_minor >= 0),
  currency TEXT NOT NULL DEFAULT 'INR',
  starts_at TEXT NOT NULL,
  ends_at TEXT NOT NULL,
  created_at TEXT NOT NULL,
  updated_at TEXT NOT NULL
);

CREATE INDEX IF NOT EXISTS idx_customer_subscriptions_customer_dates
  ON customer_subscriptions(customer_id, status, ends_at DESC);

CREATE UNIQUE INDEX IF NOT EXISTS idx_customer_subscriptions_one_active
  ON customer_subscriptions(customer_id)
  WHERE status = 'active';

CREATE TABLE IF NOT EXISTS subscription_payment_events (
  id TEXT PRIMARY KEY,
  customer_id TEXT NOT NULL REFERENCES users(id),
  subscription_id TEXT REFERENCES customer_subscriptions(id),
  provider TEXT NOT NULL,
  provider_order_id TEXT,
  provider_payment_id TEXT,
  amount_minor INTEGER NOT NULL CHECK (amount_minor >= 0),
  currency TEXT NOT NULL DEFAULT 'INR',
  status TEXT NOT NULL CHECK (status IN ('created', 'authorized', 'captured', 'failed', 'refunded')),
  event_id TEXT,
  created_at TEXT NOT NULL,
  UNIQUE(provider, provider_payment_id),
  UNIQUE(provider, event_id)
);

CREATE INDEX IF NOT EXISTS idx_subscription_payment_customer_created
  ON subscription_payment_events(customer_id, created_at DESC);
