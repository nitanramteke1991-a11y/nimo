-- One-time, staging-only NiMo role bootstrap.
-- Run only after all three verified Firebase accounts have signed in through the staging Worker.
-- This script deliberately fails unless the exact three expected Firebase UIDs exist and are active.
-- It does not touch production resources. Re-running it is safe: role upserts are stable and
-- audit events are inserted only if the matching bootstrap event does not already exist.

CREATE TABLE IF NOT EXISTS _nimo_staging_role_seed_guard (
  matched_users INTEGER NOT NULL CHECK (matched_users = 3),
  conflicting_roles INTEGER NOT NULL CHECK (conflicting_roles = 0)
);

DELETE FROM _nimo_staging_role_seed_guard;

INSERT INTO _nimo_staging_role_seed_guard (matched_users, conflicting_roles)
SELECT
  (SELECT COUNT(*) FROM users
   WHERE is_deactivated = 0
     AND id IN (
       'XexfayXEgkUy4MWf6H54NmxxAYn1',
       'Jz86ES2HKYQHTe1I5WmZxzBw6E33',
       'VV8rrjGBjtetgaxx4d2cB8RGTqu1'
     )),
  (SELECT COUNT(*) FROM user_roles
   WHERE is_active = 1
     AND (
       (user_id = 'XexfayXEgkUy4MWf6H54NmxxAYn1' AND role <> 'admin')
       OR (user_id = 'Jz86ES2HKYQHTe1I5WmZxzBw6E33' AND role <> 'manager_operator')
       OR (user_id = 'VV8rrjGBjtetgaxx4d2cB8RGTqu1' AND role <> 'customer')
     ));

INSERT INTO user_roles (user_id, role, is_active, assigned_by)
SELECT 'XexfayXEgkUy4MWf6H54NmxxAYn1', 'admin', 1, 'XexfayXEgkUy4MWf6H54NmxxAYn1'
WHERE EXISTS (SELECT 1 FROM users WHERE id = 'XexfayXEgkUy4MWf6H54NmxxAYn1' AND is_deactivated = 0)
ON CONFLICT(user_id, role) DO UPDATE SET is_active = 1, assigned_by = excluded.assigned_by;

INSERT INTO user_roles (user_id, role, is_active, assigned_by)
SELECT 'Jz86ES2HKYQHTe1I5WmZxzBw6E33', 'manager_operator', 1, 'XexfayXEgkUy4MWf6H54NmxxAYn1'
WHERE EXISTS (SELECT 1 FROM users WHERE id = 'Jz86ES2HKYQHTe1I5WmZxzBw6E33' AND is_deactivated = 0)
ON CONFLICT(user_id, role) DO UPDATE SET is_active = 1, assigned_by = excluded.assigned_by;

INSERT INTO user_roles (user_id, role, is_active, assigned_by)
SELECT 'VV8rrjGBjtetgaxx4d2cB8RGTqu1', 'customer', 1, 'XexfayXEgkUy4MWf6H54NmxxAYn1'
WHERE EXISTS (SELECT 1 FROM users WHERE id = 'VV8rrjGBjtetgaxx4d2cB8RGTqu1' AND is_deactivated = 0)
ON CONFLICT(user_id, role) DO UPDATE SET is_active = 1, assigned_by = excluded.assigned_by;

-- Admin audit event: insert once even if this bootstrap is rerun.
INSERT INTO audit_events (id, actor_user_id, action, entity_type, entity_id, details_json)
SELECT lower(hex(randomblob(16))), 'XexfayXEgkUy4MWf6H54NmxxAYn1', 'role.bootstrap', 'user',
       'XexfayXEgkUy4MWf6H54NmxxAYn1', '{"role":"admin","environment":"staging"}'
WHERE NOT EXISTS (
  SELECT 1 FROM audit_events
  WHERE action = 'role.bootstrap' AND entity_type = 'user'
    AND entity_id = 'XexfayXEgkUy4MWf6H54NmxxAYn1'
    AND details_json = '{"role":"admin","environment":"staging"}'
);

-- Manager/Operator audit event: insert once even if this bootstrap is rerun.
INSERT INTO audit_events (id, actor_user_id, action, entity_type, entity_id, details_json)
SELECT lower(hex(randomblob(16))), 'XexfayXEgkUy4MWf6H54NmxxAYn1', 'role.bootstrap', 'user',
       'Jz86ES2HKYQHTe1I5WmZxzBw6E33', '{"role":"manager_operator","environment":"staging"}'
WHERE NOT EXISTS (
  SELECT 1 FROM audit_events
  WHERE action = 'role.bootstrap' AND entity_type = 'user'
    AND entity_id = 'Jz86ES2HKYQHTe1I5WmZxzBw6E33'
    AND details_json = '{"role":"manager_operator","environment":"staging"}'
);

-- Customer audit event: insert once even if this bootstrap is rerun.
INSERT INTO audit_events (id, actor_user_id, action, entity_type, entity_id, details_json)
SELECT lower(hex(randomblob(16))), 'XexfayXEgkUy4MWf6H54NmxxAYn1', 'role.bootstrap', 'user',
       'VV8rrjGBjtetgaxx4d2cB8RGTqu1', '{"role":"customer","environment":"staging"}'
WHERE NOT EXISTS (
  SELECT 1 FROM audit_events
  WHERE action = 'role.bootstrap' AND entity_type = 'user'
    AND entity_id = 'VV8rrjGBjtetgaxx4d2cB8RGTqu1'
    AND details_json = '{"role":"customer","environment":"staging"}'
);

DROP TABLE _nimo_staging_role_seed_guard;
