import sqlite3
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]


class ManagerOperatorInviteMigrationTests(unittest.TestCase):
    def setUp(self):
        self.db = sqlite3.connect(":memory:")
        self.db.execute("PRAGMA foreign_keys = ON")
        self.db.executescript((ROOT / "0001_initial_schema.sql").read_text())
        self.db.executescript((ROOT / "0003_manager_operator_invites.sql").read_text())
        self.db.execute(
            "INSERT INTO users (id, email) VALUES (?, ?)",
            ("admin-uid", "nimoonlineservice@gmail.com"),
        )

    def tearDown(self):
        self.db.close()

    def test_invitation_schema_accepts_admin_registered_manager_details(self):
        self.db.execute(
            """INSERT INTO manager_operator_invites
               (email, name, phone_e164, invited_by)
               VALUES (?, ?, ?, ?)""",
            ("nitanramteke1991@gmail.com", "Demo Manager", "+919876543210", "admin-uid"),
        )
        row = self.db.execute(
            "SELECT email, name, phone_e164, claimed_uid, is_active FROM manager_operator_invites"
        ).fetchone()
        self.assertEqual(
            row,
            ("nitanramteke1991@gmail.com", "Demo Manager", "+919876543210", None, 1),
        )

    def test_invitation_email_is_unique(self):
        values = ("nitanramteke1991@gmail.com", "Demo Manager", "+919876543210", "admin-uid")
        self.db.execute(
            "INSERT INTO manager_operator_invites (email, name, phone_e164, invited_by) VALUES (?, ?, ?, ?)",
            values,
        )
        with self.assertRaises(sqlite3.IntegrityError):
            self.db.execute(
                "INSERT INTO manager_operator_invites (email, name, phone_e164, invited_by) VALUES (?, ?, ?, ?)",
                values,
            )

    def test_claimed_uid_must_reference_a_known_firebase_user(self):
        with self.assertRaises(sqlite3.IntegrityError):
            self.db.execute(
                """INSERT INTO manager_operator_invites
                   (email, name, phone_e164, invited_by, claimed_uid)
                   VALUES (?, ?, ?, ?, ?)""",
                ("manager@gmail.com", "Manager", "+919876543210", "admin-uid", "unknown-uid"),
            )


if __name__ == "__main__":
    unittest.main()
