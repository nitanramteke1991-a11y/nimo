import { describe, expect, it, vi } from "vitest";
import { getApplication, listApplications, ApplicationAccessError } from "../src/applications";

const sample = {
  id: "app-1",
  application_number: 1001,
  customer_id: "customer-1",
  manager_operator_id: "manager-1",
  status: "in_progress",
  payment_status: "pending",
  created_at: "2026-12-30T00:00:00Z",
  updated_at: "2026-12-30T00:00:00Z"
};

function makeDb(rows = [sample], detail: unknown = sample) {
  const all = vi.fn().mockResolvedValue({ results: rows });
  const first = vi.fn().mockResolvedValue(detail);
  const bind = vi.fn().mockReturnValue({ all, first });
  const prepare = vi.fn().mockReturnValue({ all, first, bind });
  return { db: { prepare } as never, prepare, bind, all, first };
}

describe("D1 application access", () => {
  it("lists only applications owned by the authenticated customer", async () => {
    const { db, prepare, bind } = makeDb();
    await expect(listApplications(db, { uid: "customer-1", roles: ["customer"] }))
      .resolves.toEqual([sample]);

    expect(prepare.mock.calls[0][0]).toContain("customer_id = ?");
    expect(bind).toHaveBeenCalledWith("customer-1");
  });

  it("lists only applications assigned to the authenticated Manager/Operator", async () => {
    const { db, prepare, bind } = makeDb();
    await expect(listApplications(db, { uid: "manager-1", roles: ["manager_operator"] }))
      .resolves.toEqual([sample]);

    expect(prepare.mock.calls[0][0]).toContain("manager_operator_id = ?");
    expect(bind).toHaveBeenCalledWith("manager-1");
  });

  it("allows Admin to list all applications without a user-supplied filter", async () => {
    const { db, prepare, bind } = makeDb();
    await expect(listApplications(db, { uid: "admin-1", roles: ["admin"] }))
      .resolves.toEqual([sample]);

    expect(prepare.mock.calls[0][0]).not.toContain("customer_id = ?");
    expect(prepare.mock.calls[0][0]).not.toContain("manager_operator_id = ?");
    expect(bind).not.toHaveBeenCalled();
  });

  it("denies retailer list access until the ownership model is approved", async () => {
    const { db, prepare } = makeDb();
    await expect(listApplications(db, { uid: "retailer-1", roles: ["retailer"] }))
      .rejects.toBeInstanceOf(ApplicationAccessError);
    expect(prepare).not.toHaveBeenCalled();
  });

  it("does not disclose another customer's application by ID", async () => {
    const { db } = makeDb([], sample);
    await expect(getApplication(db, { uid: "customer-2", roles: ["customer"] }, "app-1"))
      .resolves.toBeNull();
  });

  it("does not disclose an application not currently assigned to the Manager/Operator", async () => {
    const { db } = makeDb([], { ...sample, manager_operator_id: "manager-2" });
    await expect(getApplication(db, { uid: "manager-1", roles: ["manager_operator"] }, "app-1"))
      .resolves.toBeNull();
  });

  it("returns only safe application fields and excludes R2 object keys", async () => {
    const { db } = makeDb([], { ...sample, r2_object_key: "private/path" });
    const result = await getApplication(db, { uid: "admin-1", roles: ["admin"] }, "app-1");

    expect(result).toEqual(sample);
    expect(result).not.toHaveProperty("r2_object_key");
  });
});