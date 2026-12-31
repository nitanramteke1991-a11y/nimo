import { describe, expect, it, vi } from "vitest";
import { createManagerOperatorInvite, listManagerOperatorInvites } from "../src/manager_invites";

function fakeDb(existing: boolean) {
  const run = vi.fn(async () => ({ meta: { changes: existing ? 0 : 1 } }));
  const all = vi.fn(async () => ({ results: [{
    email: "manager@gmail.com",
    name: "Manager One",
    phone_e164: "+919876543210",
    claimed_uid: null,
    is_active: 1
  }] }));
  const statement = {
    bind: vi.fn(() => ({ run, all, first: async () => null })),
    all,
    first: async () => null
  };
  const prepare = vi.fn(() => statement);
  return { db: { prepare } as never, prepare, run, all };
}

describe("Manager/Operator invitations", () => {
  it("creates an invitation with normalized email and Admin-provided details", async () => {
    const { db, prepare } = fakeDb(false);
    const result = await createManagerOperatorInvite(
      db,
      { uid: "admin-1", roles: ["admin"] },
      { name: "Manager One", phone: "9876543210", email: " Manager@Gmail.com " }
    );
    expect(result).toMatchObject({ name: "Manager One", phone: "+919876543210", email: "manager@gmail.com", status: "pending" });
    expect(prepare).toHaveBeenCalled();
  });

  it("rejects non-Admin callers", async () => {
    const { db } = fakeDb(false);
    await expect(createManagerOperatorInvite(
      db,
      { uid: "manager-1", roles: ["manager_operator"] },
      { name: "Manager One", phone: "9876543210", email: "manager@gmail.com" }
    )).rejects.toMatchObject({ status: 403 });
  });

  it("rejects invalid email and phone details", async () => {
    const { db } = fakeDb(false);
    await expect(createManagerOperatorInvite(
      db,
      { uid: "admin-1", roles: ["admin"] },
      { name: "Manager One", phone: "123", email: "not-an-email" }
    )).rejects.toMatchObject({ status: 400 });
  });

  it("lists only registered Manager/Operator invitations for Admin", async () => {
    const { db } = fakeDb(false);
    const result = await listManagerOperatorInvites(db, { uid: "admin-1", roles: ["admin"] });
    expect(result).toEqual([{
      email: "manager@gmail.com",
      name: "Manager One",
      phone: "+919876543210",
      claimedUid: null,
      active: true
    }]);
  });
});
