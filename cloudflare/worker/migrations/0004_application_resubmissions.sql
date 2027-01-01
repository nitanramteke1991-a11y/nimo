-- Dedicated NiMo staging D1 only. Compare against the live staging schema before applying.
CREATE TABLE IF NOT EXISTS application_resubmission_requests (
  id TEXT PRIMARY KEY,
  application_id TEXT NOT NULL REFERENCES applications(id),
  requested_by TEXT NOT NULL REFERENCES users(id),
  missing_items_json TEXT NOT NULL,
  note TEXT,
  status TEXT NOT NULL CHECK (status IN ('requested', 'submitted')),
  created_at TEXT NOT NULL,
  submitted_at TEXT,
  response_text TEXT
);
CREATE INDEX IF NOT EXISTS idx_resubmission_application_status
  ON application_resubmission_requests(application_id, status, created_at DESC);
