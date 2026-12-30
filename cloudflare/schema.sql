-- NiMo Cloudflare D1 baseline schema
-- Apply only to a NEW D1 database after backup and review. This does not migrate live Firebase data.
PRAGMA foreign_keys = ON;

CREATE TABLE IF NOT EXISTS users (
  uid TEXT PRIMARY KEY,                 -- Firebase Auth UID retained during phase 1
  role TEXT NOT NULL CHECK (role IN ('customer','retailer','admin','manager_operator')),
  name TEXT,
  phone_e164 TEXT,
  email TEXT,
  is_active INTEGER NOT NULL DEFAULT 1 CHECK (is_active IN (0,1)),
  profile_json TEXT NOT NULL DEFAULT '{}',
  created_at TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP,
  updated_at TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP
);

CREATE INDEX IF NOT EXISTS idx_users_role_active ON users(role, is_active);
CREATE INDEX IF NOT EXISTS idx_users_phone ON users(phone_e164);

CREATE TABLE IF NOT EXISTS applications (
  id TEXT PRIMARY KEY,
  application_number TEXT UNIQUE,
  created_by_uid TEXT NOT NULL REFERENCES users(uid),
  assigned_to_uid TEXT REFERENCES users(uid),
  status TEXT NOT NULL DEFAULT 'pending' CHECK (status IN (
    'pending','under_review','correction_required','assigned','in_progress',
    'work_submitted','completed','payment_pending','paid','rejected','cancelled'
  )),
  service_id TEXT,
  service_name TEXT,
  service_json TEXT NOT NULL DEFAULT '{}',
  form_data_json TEXT NOT NULL DEFAULT '{}',
  metadata_json TEXT NOT NULL DEFAULT '{}',
  manager_snapshot_json TEXT NOT NULL DEFAULT '{}',
  payment_status TEXT NOT NULL DEFAULT 'unpaid' CHECK (payment_status IN ('unpaid','pending','paid','failed','refunded')),
  completed_at TEXT,
  original_docs_delete_after TEXT,
  original_docs_deleted_at TEXT,
  created_at TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP,
  updated_at TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP
);

CREATE INDEX IF NOT EXISTS idx_applications_customer_created ON applications(created_by_uid, created_at DESC);
CREATE INDEX IF NOT EXISTS idx_applications_assignee_status ON applications(assigned_to_uid, status, created_at DESC);
CREATE INDEX IF NOT EXISTS idx_applications_status_created ON applications(status, created_at DESC);

-- Store object keys, never public R2 URLs or credentials.
CREATE TABLE IF NOT EXISTS application_documents (
  id TEXT PRIMARY KEY,
  application_id TEXT NOT NULL REFERENCES applications(id) ON DELETE CASCADE,
  uploaded_by_uid TEXT NOT NULL REFERENCES users(uid),
  document_kind TEXT NOT NULL CHECK (document_kind IN ('customer_original','manager_working','deliverable')),
  document_name TEXT,
  side TEXT CHECK (side IN ('front','back','single') OR side IS NULL),
  r2_object_key TEXT NOT NULL UNIQUE,
  content_type TEXT,
  byte_size INTEGER,
  is_deleted INTEGER NOT NULL DEFAULT 0 CHECK (is_deleted IN (0,1)),
  uploaded_at TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP,
  deleted_at TEXT
);

CREATE INDEX IF NOT EXISTS idx_documents_application_kind ON application_documents(application_id, document_kind, is_deleted);

CREATE TABLE IF NOT EXISTS application_assignments (
  id TEXT PRIMARY KEY,
  application_id TEXT NOT NULL REFERENCES applications(id) ON DELETE CASCADE,
  assigned_by_uid TEXT NOT NULL REFERENCES users(uid),
  assigned_to_uid TEXT NOT NULL REFERENCES users(uid),
  assigned_at TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP,
  unassigned_at TEXT,
  note TEXT
);

CREATE INDEX IF NOT EXISTS idx_assignments_application ON application_assignments(application_id, assigned_at DESC);
CREATE INDEX IF NOT EXISTS idx_assignments_manager ON application_assignments(assigned_to_uid, assigned_at DESC);

CREATE TABLE IF NOT EXISTS payments (
  id TEXT PRIMARY KEY,
  application_id TEXT REFERENCES applications(id),
  user_uid TEXT NOT NULL REFERENCES users(uid),
  provider TEXT NOT NULL DEFAULT 'razorpay',
  provider_order_id TEXT,
  provider_payment_id TEXT UNIQUE,
  amount_paise INTEGER NOT NULL CHECK (amount_paise >= 0),
  currency TEXT NOT NULL DEFAULT 'INR',
  status TEXT NOT NULL DEFAULT 'created' CHECK (status IN ('created','pending','captured','failed','refunded')),
  verified_at TEXT,
  provider_payload_json TEXT NOT NULL DEFAULT '{}',
  created_at TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP,
  updated_at TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP
);

CREATE INDEX IF NOT EXISTS idx_payments_application ON payments(application_id, created_at DESC);
CREATE INDEX IF NOT EXISTS idx_payments_user ON payments(user_uid, created_at DESC);
CREATE INDEX IF NOT EXISTS idx_payments_status ON payments(status, created_at DESC);

CREATE TABLE IF NOT EXISTS notification_outbox (
  id TEXT PRIMARY KEY,
  user_uid TEXT NOT NULL REFERENCES users(uid),
  application_id TEXT REFERENCES applications(id),
  channel TEXT NOT NULL CHECK (channel IN ('fcm','in_app')),
  title TEXT NOT NULL,
  body TEXT NOT NULL,
  payload_json TEXT NOT NULL DEFAULT '{}',
  status TEXT NOT NULL DEFAULT 'queued' CHECK (status IN ('queued','sent','failed')),
  created_at TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP,
  sent_at TEXT
);

CREATE TABLE IF NOT EXISTS device_tokens (
  id TEXT PRIMARY KEY,
  user_uid TEXT NOT NULL REFERENCES users(uid) ON DELETE CASCADE,
  token TEXT NOT NULL UNIQUE,
  platform TEXT,
  active INTEGER NOT NULL DEFAULT 1 CHECK (active IN (0,1)),
  updated_at TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE IF NOT EXISTS app_content (
  id TEXT PRIMARY KEY,
  collection_name TEXT NOT NULL,
  item_key TEXT NOT NULL,
  data_json TEXT NOT NULL DEFAULT '{}',
  is_active INTEGER NOT NULL DEFAULT 1 CHECK (is_active IN (0,1)),
  updated_at TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP,
  UNIQUE(collection_name, item_key)
);

CREATE TABLE IF NOT EXISTS audit_logs (
  id TEXT PRIMARY KEY,
  actor_uid TEXT REFERENCES users(uid),
  application_id TEXT REFERENCES applications(id),
  action TEXT NOT NULL,
  details_json TEXT NOT NULL DEFAULT '{}',
  created_at TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP
);

CREATE INDEX IF NOT EXISTS idx_audit_application ON audit_logs(application_id, created_at DESC);
CREATE INDEX IF NOT EXISTS idx_audit_actor ON audit_logs(actor_uid, created_at DESC);

CREATE TABLE IF NOT EXISTS document_deletion_jobs (
  id TEXT PRIMARY KEY,
  application_id TEXT NOT NULL REFERENCES applications(id) ON DELETE CASCADE,
  run_after TEXT NOT NULL,
  status TEXT NOT NULL DEFAULT 'queued' CHECK (status IN ('queued','running','done','cancelled','failed')),
  attempts INTEGER NOT NULL DEFAULT 0,
  last_error TEXT,
  completed_at TEXT,
  created_at TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP
);

CREATE INDEX IF NOT EXISTS idx_deletion_jobs_due ON document_deletion_jobs(status, run_after);

-- Retention policy:
-- Queue deletion of customer_original/manager_working objects 7 days after Admin sets completed_at.
-- Never queue deletion while application is pending, assigned, in progress, correction_required or work_submitted.
-- Keep deliverable objects separate; retention/download policy for certificates must be explicitly decided.
