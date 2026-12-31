#!/usr/bin/env python3
"""SQLite regression tests for the staging-only NiMo role bootstrap SQL."""

from pathlib import Path
import sqlite3

ROOT = Path(__file__).resolve().parent
D1_DIR = ROOT.parent
SCHEMA = (D1_DIR / "0001_initial_schema.sql").read_text(encoding="utf-8")
BOOTSTRAP = (D1_DIR / "0002_staging_role_bootstrap.sql").read_text(encoding="utf-8")

ADMIN = "XexfayXEgkUy4MWf6H54NmxxAYn1"
MANAGER = "Jz86ES2HKYQHTe1I5WmZxzBw6E33"
CUSTOMER = "VV8rrjGBjtetgaxx4d2cB8RGTqu1"
ALL_USERS = (ADMIN, MANAGER, CUSTOMER)


def database(user_ids):
    connection = sqlite3.connect(":memory:")
    connection.execute("PRAGMA foreign_keys = ON")
    connection.executescript(SCHEMA)
    connection.executemany(
        "INSERT INTO users (id, is_deactivated) VALUES (?, 0)",
        [(user_id,) for user_id in user_ids],
    )
    return connection


def test_success_and_rerun_are_idempotent():
    connection = database(ALL_USERS)
    connection.executescript(BOOTSTRAP)

    roles = connection.execute(
        "SELECT user_id, role, is_active FROM user_roles ORDER BY user_id"
    ).fetchall()
    assert roles == [
        (MANAGER, "manager_operator", 1),
        (CUSTOMER, "customer", 1),
        (ADMIN, "admin", 1),
    ]
    assert connection.execute("SELECT COUNT(*) FROM audit_events").fetchone()[0] == 3
    assert connection.execute(
        "SELECT COUNT(*) FROM sqlite_master WHERE type='table' "
        "AND name='_nimo_staging_role_seed_guard'"
    ).fetchone()[0] == 0

    connection.executescript(BOOTSTRAP)
    assert connection.execute("SELECT COUNT(*) FROM user_roles").fetchone()[0] == 3
    assert connection.execute("SELECT COUNT(*) FROM audit_events").fetchone()[0] == 3
    connection.close()


def test_missing_user_aborts_before_role_or_audit_writes():
    connection = database(ALL_USERS[:2])
    try:
        connection.executescript(BOOTSTRAP)
    except sqlite3.IntegrityError:
        pass
    else:
        raise AssertionError("Bootstrap must reject fewer than three active users")

    assert connection.execute("SELECT COUNT(*) FROM user_roles").fetchone()[0] == 0
    assert connection.execute("SELECT COUNT(*) FROM audit_events").fetchone()[0] == 0
    connection.close()


def test_conflicting_active_role_aborts_before_bootstrap_writes():
    connection = database(ALL_USERS)
    connection.execute(
        "INSERT INTO user_roles (user_id, role, is_active) VALUES (?, 'retailer', 1)",
        (MANAGER,),
    )
    try:
        connection.executescript(BOOTSTRAP)
    except sqlite3.IntegrityError:
        pass
    else:
        raise AssertionError("Bootstrap must reject a conflicting active role")

    roles = connection.execute(
        "SELECT user_id, role FROM user_roles ORDER BY user_id, role"
    ).fetchall()
    assert roles == [(MANAGER, "retailer")]
    assert connection.execute("SELECT COUNT(*) FROM audit_events").fetchone()[0] == 0
    connection.close()


if __name__ == "__main__":
    tests = (
        test_success_and_rerun_are_idempotent,
        test_missing_user_aborts_before_role_or_audit_writes,
        test_conflicting_active_role_aborts_before_bootstrap_writes,
    )
    for test in tests:
        test()
        print(f"PASS {test.__name__}")
    print(f"PASS {len(tests)} staging role bootstrap tests")
