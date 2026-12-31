#!/usr/bin/env python3
"""SQLite regression tests for the staging-only NiMo Admin role bootstrap."""

from pathlib import Path
import sqlite3

ROOT = Path(__file__).resolve().parent
D1_DIR = ROOT.parent
SCHEMA = (D1_DIR / "0001_initial_schema.sql").read_text(encoding="utf-8")
BOOTSTRAP = (D1_DIR / "0002_staging_role_bootstrap.sql").read_text(encoding="utf-8")

ADMIN = "2FMBgwSvGyRtqlKtIQbRpAngZBB2"
ADMIN_EMAIL = "nimoonlineservice@gmail.com"


def database(admin_uid=ADMIN, admin_email=ADMIN_EMAIL):
    connection = sqlite3.connect(":memory:")
    connection.execute("PRAGMA foreign_keys = ON")
    connection.executescript(SCHEMA)
    connection.execute(
        "INSERT INTO users (id, email, is_deactivated) VALUES (?, ?, 0)",
        (admin_uid, admin_email),
    )
    return connection


def test_verified_admin_role_and_rerun_are_idempotent():
    connection = database()
    connection.executescript(BOOTSTRAP)

    assert connection.execute(
        "SELECT user_id, role, is_active FROM user_roles"
    ).fetchall() == [(ADMIN, "admin", 1)]
    assert connection.execute("SELECT COUNT(*) FROM audit_events").fetchone()[0] == 1

    connection.executescript(BOOTSTRAP)
    assert connection.execute("SELECT COUNT(*) FROM user_roles").fetchone()[0] == 1
    assert connection.execute("SELECT COUNT(*) FROM audit_events").fetchone()[0] == 1
    assert connection.execute(
        "SELECT COUNT(*) FROM sqlite_master WHERE type='table' "
        "AND name='_nimo_staging_admin_seed_guard'"
    ).fetchone()[0] == 0
    connection.close()


def test_missing_or_mismatched_admin_identity_aborts_without_writes():
    for uid, email in (
        ("different-firebase-uid", ADMIN_EMAIL),
        (ADMIN, "someone-else@gmail.com"),
    ):
        connection = database(uid, email)
        try:
            connection.executescript(BOOTSTRAP)
        except sqlite3.IntegrityError:
            pass
        else:
            raise AssertionError("Bootstrap must reject a UID/email mismatch")
        assert connection.execute("SELECT COUNT(*) FROM user_roles").fetchone()[0] == 0
        assert connection.execute("SELECT COUNT(*) FROM audit_events").fetchone()[0] == 0
        connection.close()


def test_deactivated_admin_aborts_without_writes():
    connection = database()
    connection.execute("UPDATE users SET is_deactivated = 1 WHERE id = ?", (ADMIN,))
    try:
        connection.executescript(BOOTSTRAP)
    except sqlite3.IntegrityError:
        pass
    else:
        raise AssertionError("Bootstrap must reject a deactivated Admin account")
    assert connection.execute("SELECT COUNT(*) FROM user_roles").fetchone()[0] == 0
    assert connection.execute("SELECT COUNT(*) FROM audit_events").fetchone()[0] == 0
    connection.close()


def test_conflicting_active_role_aborts_without_writes():
    connection = database()
    connection.execute(
        "INSERT INTO user_roles (user_id, role, is_active) VALUES (?, 'retailer', 1)",
        (ADMIN,),
    )
    try:
        connection.executescript(BOOTSTRAP)
    except sqlite3.IntegrityError:
        pass
    else:
        raise AssertionError("Bootstrap must reject a conflicting active role")
    assert connection.execute(
        "SELECT user_id, role, is_active FROM user_roles"
    ).fetchall() == [(ADMIN, "retailer", 1)]
    assert connection.execute("SELECT COUNT(*) FROM audit_events").fetchone()[0] == 0
    connection.close()


if __name__ == "__main__":
    tests = (
        test_verified_admin_role_and_rerun_are_idempotent,
        test_missing_or_mismatched_admin_identity_aborts_without_writes,
        test_deactivated_admin_aborts_without_writes,
        test_conflicting_active_role_aborts_without_writes,
    )
    for test in tests:
        test()
        print(f"PASS {test.__name__}")
    print(f"PASS {len(tests)} staging Admin role bootstrap tests")
