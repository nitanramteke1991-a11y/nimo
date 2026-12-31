-- One-time, staging-only NiMo Admin role bootstrap.
-- The UID AND email must match the verified Firebase Auth account.
-- This script assigns only the Admin role; it does not seed Manager/Operator or Customer.
-- Run only against nimo-staging-db after review and explicit approval.

CREATE TABLE IF NOT EXISTS _nimo_staging_admin_seed_guard (
  matched_admin INTEGER NOT NULL CHECK (matched_admin = 1),
  conflicting_roles INTEGER NOT NULL CHECK (conflicting_roles = 0)
);

DELETE FROM _nimo_staging_admin_seed_guard;

INSERT INTO _nimo_staging_admin_seed_guard (matched_admin, conflicting_roles)
SELECT
  (SELECT COUNT(*) FROM users
   WHERE id = '2FMBgwSvGyRtqlKtIQbRpAngZBB2'
     AND lower(email) = 'nimoonlineservice@gmail.com'
     AND is_deactivated = 0),
  (SELECT COUNT(*) FROM user_roles
   WHERE user_id = '2FMBgwSvGyRtqlKtIQbRpAngZBB2'
     AND is_active = 1
     AND role <> 'admin');

INSERT INTO user_roles (user_id, role, is_active, assigned_by)
SELECT '2FMBgwSvGyRtqlKtIQbRpAngZBB2', 'admin', 1, '2FMBgwSvGyRtqlKtIQbRpAngZBB2'
WHERE EXISTS (
  SELECT 1 FROM users
  WHERE id = '2FMBgwSvGyRtqlKtIQbRpAngZBB2'
    AND lower(email) = 'nimoonlineservice@gmail.com'
    AND is_deactivated = 0
)
ON CONFLICT(user_id, role) DO UPDATE
  SET is_active = 1, assigned_by = excluded.assigned_by;

INSERT INTO audit_events (id, actor_user_id, action, entity_type, entity_id, details_json)
SELECT lower(hex(randomblob(16))),
       '2FMBgwSvGyRtqlKtIQbRpAngZBB2',
       'role.bootstrap',
       'user',
       '2FMBgwSvGyRtqlKtIQbRpAngZBB2',
       '{"role":"admin","environment":"staging","email":"nimoonlineservice@gmail.com"}'
WHERE NOT EXISTS (
  SELECT 1 FROM audit_events
  WHERE action = 'role.bootstrap'
    AND entity_type = 'user'
    AND entity_id = '2FMBgwSvGyRtqlKtIQbRpAngZBB2'
    AND details_json = '{"role":"admin","environment":"staging","email":"nimoonlineservice@gmail.com"}'
);

DROP TABLE _nimo_staging_admin_seed_guard;
