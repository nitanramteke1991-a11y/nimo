-- NiMo D1 starter schema.
-- Design foundation only: review against full Admin/Manager app data before production use.
-- Apply with Wrangler only after review and a verified backup.

PRAGMA foreign_keys = ON;

CREATE TABLE IF NOT EXISTS users (
  id TEXT PRIMARY KEY,                 -- Firebase UID retained as stable identity
  phone_e164 TEXT,
  name TEXT,
  email TEXT,
  is_deactivated INTEGER NOT NULL DEFAULT 0 CHECK (is_deactivated IN (0, 1)),
  profile_json TEXT NOT NULL DEFAULT '{}',
  created_at TEXT,
  updated_at TEXT
);

CREATE TABLE IF NOT EXISTS user_roles (
  user_id TEXT NOT NULL,
  role TEXT NOT NULL CHECK (role IN ('customer', 'retailer', 'admin', 'manager_operator', 'super_admin')),
  is_active INTEGER NOT NULL DEFAULT 1 CHECK (is_active IN (0, 1)),
  assigned_by TEXT,
  created_at TEXT NOT NULL DEFAULT (strftime('%Y-%m-%dT%H:%M:%fZ','now')),
  PRIMARY KEY (user_id, role),
  FOREIGN KEY (user_id) REFERENCES users(id)
);

CREATE TABLE IF NOT EXISTS services (
  id TEXT PRIMARY KEY,
  category_id TEXT,
  name TEXT,
  active INTEGER NOT NULL DEFAULT 1 CHECK (active IN (0, 1)),
  price_paise INTEGER,
  discounted_price_paise INTEGER,
  payload_json TEXT NOT NULL DEFAULT '{}',
  updated_at TEXT
);

CREATE TABLE IF NOT EXISTS categories (
  id TEXT PRIMARY KEY,
  name TEXT,
  active INTEGER NOT NULL DEFAULT 1 CHECK (active IN (0, 1)),
  payload_json TEXT NOT NULL DEFAULT '{}',
  updated_at TEXT
);

CREATE TABLE IF NOT EXISTS applications (
  id TEXT PRIMARY KEY,
  application_number INTEGER,
  customer_id TEXT NOT NULL,
  manager_operator_id TEXT,
  status TEXT NOT NULL DEFAULT 'pending',
  service_snapshot_json TEXT NOT NULL DEFAULT '[]',
  form_data_json TEXT NOT NULL DEFAULT '[]',
  metadata_json TEXT NOT NULL DEFAULT '{}',
  payment_status TEXT NOT NULL DEFAULT 'pending',
  completion_marked_at TEXT,
  documents_delete_after TEXT,
  documents_deleted_at TEXT,
  reopened_at TEXT,
  created_at TEXT,
  updated_at TEXT,
  FOREIGN KEY (customer_id) REFERENCES users(id),
  FOREIGN KEY (manager_operator_id) REFERENCES users(id)
);

CREATE INDEX IF NOT EXISTS idx_applications_customer_created
  ON applications(customer_id, created_at DESC);
CREATE INDEX IF NOT EXISTS idx_applications_assignee_status
  ON applications(manager_operator_id, status, created_at DESC);
CREATE INDEX IF NOT EXISTS idx_applications_status_created
  ON applications(status, created_at DESC);
CREATE INDEX IF NOT EXISTS idx_applications_delete_after
  ON applications(documents_delete_after)
  WHERE documents_delete_after IS NOT NULL AND documents_deleted_at IS NULL;

CREATE TABLE IF NOT EXISTS application_documents (
  id TEXT PRIMARY KEY,
  application_id TEXT NOT NULL,
  uploaded_by TEXT NOT NULL,
  document_kind TEXT NOT NULL CHECK (document_kind IN ('customer_upload', 'manager_attachment', 'admin_attachment', 'generated_output')),
  original_name TEXT,
  content_type TEXT,
  r2_object_key TEXT NOT NULL UNIQUE,
  file_size_bytes INTEGER,
  is_deleted INTEGER NOT NULL DEFAULT 0 CHECK (is_deleted IN (0, 1)),
  created_at TEXT NOT NULL DEFAULT (strftime('%Y-%m-%dT%H:%M:%fZ','now')),
  deleted_at TEXT,
  FOREIGN KEY (application_id) REFERENCES applications(id),
  FOREIGN KEY (uploaded_by) REFERENCES users(id)
);

CREATE INDEX IF NOT EXISTS idx_application_documents_application
  ON application_documents(application_id, created_at);

CREATE TABLE IF NOT EXISTS application_status_events (
  id TEXT PRIMARY KEY,
  application_id TEXT NOT NULL,
  actor_user_id TEXT,
  old_status TEXT,
  new_status TEXT NOT NULL,
  note TEXT,
  created_at TEXT NOT NULL DEFAULT (strftime('%Y-%m-%dT%H:%M:%fZ','now')),
  FOREIGN KEY (application_id) REFERENCES applications(id),
  FOREIGN KEY (actor_user_id) REFERENCES users(id)
);

CREATE INDEX IF NOT EXISTS idx_status_events_application
  ON application_status_events(application_id, created_at);

CREATE TABLE IF NOT EXISTS payments (
  id TEXT PRIMARY KEY,
  application_id TEXT,
  user_id TEXT NOT NULL,
  provider TEXT NOT NULL,
  provider_order_id TEXT,
  provider_payment_id TEXT,
  amount_paise INTEGER NOT NULL CHECK (amount_paise >= 0),
  currency TEXT NOT NULL DEFAULT 'INR',
  status TEXT NOT NULL DEFAULT 'pending'
    CHECK (status IN ('pending', 'authorized', 'captured', 'failed', 'refunded')),
  verified_at TEXT,
  provider_payload_json TEXT NOT NULL DEFAULT '{}',
  created_at TEXT NOT NULL DEFAULT (strftime('%Y-%m-%dT%H:%M:%fZ','now')),
  FOREIGN KEY (application_id) REFERENCES applications(id),
  FOREIGN KEY (user_id) REFERENCES users(id)
);

CREATE UNIQUE INDEX IF NOT EXISTS idx_payments_provider_payment
  ON payments(provider, provider_payment_id)
  WHERE provider_payment_id IS NOT NULL;
CREATE INDEX IF NOT EXISTS idx_payments_user_created
  ON payments(user_id, created_at DESC);

CREATE TABLE IF NOT EXISTS notifications (
  id TEXT PRIMARY KEY,
  user_id TEXT NOT NULL,
  application_id TEXT,
  title TEXT,
  body TEXT,
  kind TEXT,
  read_at TEXT,
  created_at TEXT NOT NULL DEFAULT (strftime('%Y-%m-%dT%H:%M:%fZ','now')),
  payload_json TEXT NOT NULL DEFAULT '{}',
  FOREIGN KEY (user_id) REFERENCES users(id),
  FOREIGN KEY (application_id) REFERENCES applications(id)
);

CREATE TABLE IF NOT EXISTS audit_events (
  id TEXT PRIMARY KEY,
  actor_user_id TEXT,
  action TEXT NOT NULL,
  entity_type TEXT NOT NULL,
  entity_id TEXT NOT NULL,
  details_json TEXT NOT NULL DEFAULT '{}',
  created_at TEXT NOT NULL DEFAULT (strftime('%Y-%m-%dT%H:%M:%fZ','now')),
  FOREIGN KEY (actor_user_id) REFERENCES users(id)
);

CREATE INDEX IF NOT EXISTS idx_audit_entity
  ON audit_events(entity_type, entity_id, created_at);

-- Non-core legacy collections (banners, news, plans, settings, ratings, etc.)
-- are staged here until each collection's schema and access patterns are verified.
CREATE TABLE IF NOT EXISTS legacy_content (
  collection_name TEXT NOT NULL,
  document_id TEXT NOT NULL,
  payload_json TEXT NOT NULL,
  updated_at TEXT,
  PRIMARY KEY (collection_name, document_id)
);
