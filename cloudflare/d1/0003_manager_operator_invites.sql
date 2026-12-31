-- Admin-managed Manager/Operator onboarding. Staging migration only.
CREATE TABLE IF NOT EXISTS manager_operator_invites (
  email TEXT PRIMARY KEY,
  name TEXT NOT NULL,
  phone_e164 TEXT NOT NULL,
  invited_by TEXT NOT NULL,
  claimed_uid TEXT UNIQUE,
  is_active INTEGER NOT NULL DEFAULT 1 CHECK (is_active IN (0, 1)),
  created_at TEXT NOT NULL DEFAULT (strftime('%Y-%m-%dT%H:%M:%fZ','now')),
  claimed_at TEXT,
  FOREIGN KEY (invited_by) REFERENCES users(id),
  FOREIGN KEY (claimed_uid) REFERENCES users(id)
);
CREATE INDEX IF NOT EXISTS idx_manager_operator_invites_claimed
  ON manager_operator_invites(claimed_uid, is_active);
