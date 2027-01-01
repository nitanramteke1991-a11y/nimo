-- Unified Razorpay payment orders and separate customer wallet ledger.
-- Apply only to nimo-staging-db after schema review; never production by assumption.
CREATE TABLE IF NOT EXISTS payment_orders (
  id TEXT PRIMARY KEY,
  customer_id TEXT NOT NULL REFERENCES users(id),
  provider TEXT NOT NULL CHECK(provider='razorpay'),
  provider_order_id TEXT NOT NULL UNIQUE,
  provider_payment_id TEXT UNIQUE,
  kind TEXT NOT NULL CHECK(kind IN ('application','subscription','wallet_topup')),
  reference_id TEXT,
  amount_paise INTEGER NOT NULL CHECK(amount_paise > 0),
  currency TEXT NOT NULL DEFAULT 'INR' CHECK(currency='INR'),
  status TEXT NOT NULL CHECK(status IN ('created','captured','failed','refunded')),
  metadata_json TEXT NOT NULL DEFAULT '{}',
  created_at TEXT NOT NULL,
  updated_at TEXT NOT NULL
);
CREATE INDEX IF NOT EXISTS idx_payment_orders_customer_created ON payment_orders(customer_id,created_at DESC);
CREATE TABLE IF NOT EXISTS wallet_accounts (
  customer_id TEXT PRIMARY KEY REFERENCES users(id),
  balance_paise INTEGER NOT NULL DEFAULT 0 CHECK(balance_paise >= 0),
  updated_at TEXT NOT NULL
);
CREATE TABLE IF NOT EXISTS wallet_transactions (
  id TEXT PRIMARY KEY,
  customer_id TEXT NOT NULL REFERENCES users(id),
  kind TEXT NOT NULL CHECK(kind IN ('topup','debit','refund','adjustment')),
  amount_paise INTEGER NOT NULL CHECK(amount_paise > 0),
  provider_payment_id TEXT UNIQUE,
  reference_id TEXT,
  description TEXT,
  created_at TEXT NOT NULL
);
CREATE INDEX IF NOT EXISTS idx_wallet_transactions_customer_created ON wallet_transactions(customer_id,created_at DESC);

CREATE UNIQUE INDEX IF NOT EXISTS idx_wallet_one_application_debit
  ON wallet_transactions(customer_id, reference_id)
  WHERE kind = 'debit' AND reference_id IS NOT NULL;
