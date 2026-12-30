import { describe, expect, it, vi } from "vitest";
import { assignApplication, ApplicationMutationError } from "../src/assignments";

function makeDb(options: { application?: unknown; managerActive?: boolean; updateChanges?: number } = {}) {
  const application = options.application ?? {
    id: "app-1",
    status: "under_review",
    manager_operator_id: null
  };
  const managerActive = options.managerActive ?? true;
  const update = vi.fn().mockResolvedValue({ meta: { changes: options.updateChanges ?? 1 } });
  const first = vi.fn(async (sql: string) => {
    if (sql.includes("FROM applications")) return application;
    if (sql.includes("FROM users")) return managerActive ? { id: "manager-1" } : null;
    return null;
  });
  const prepare = vi.fn((sql: string) => ({
    bind: (..._values: unknown[]) => ({ first: () => first(sql), run: update }),
    first: () => first(sql),
    run: update
  }));
  const batch = vi.fn(async (statements: unknown[]) => {
    await Promise.all(statements.map(async (statement: any) => statement.run()));
    return [{ meta: { changes: options.updateChanges ?? 1 } }, { meta: { changes: 1 } }];
  });
  return { db: { prepare, batch } as never, prepare, batch, update, first };
}

describe("Admin application assignment", () => {
  it("assigns an application only to an active Manager/Operator and records the change", async () => {
    const { db, batch } = makeDb();
    await expect(assignApplication(db, { uid: "admin-1", roles: ["admin"] }, "app-1", "manager-1"))
      .resolves.toEqual({ id: "app-1", manager_operator_id: "manager-1", status: "assigned" });
    expect(batch).toHaveBeenCalledOnce();
    expect(batch.mock.calls[0][0]).toHaveLength(2);
  });

  it("rejects non-admin callers before making database changes", async () => {
    const { db, prepare, batch } = makeDb();
    await expect(assignApplication(db, { uid: "manager-1", roles: ["manager_operator"] }, "app-1", "manager-2"))
      .rejects.toBeInstanceOf(ApplicationMutationError);
    expect(prepare).not.toHaveBeenCalled();
    expect(batch).not.toHaveBeenCalled();
  });

  it("rejects an inactive or non-Manager/Operator assignee", async () => {
    const { db, batch } = makeDb({ managerActive: false });
    await expect(assignApplication(db, { uid: "admin-1", roles: ["admin"] }, "app-1", "manager-1"))
      .rejects.toBeInstanceOf(ApplicationMutationError);
    expect(batch).not.toHaveBeenCalled();
  });

  it("does not assign an application before Admin review", async () => {
    const { db, batch } = makeDb({ application: { id: "app-1", status: "pending", manager_operator_id: null } });
    await expect(assignApplication(db, { uid: "admin-1", roles: ["admin"] }, "app-1", "manager-1"))
      .rejects.toBeInstanceOf(ApplicationMutationError);
    expect(batch).not.toHaveBeenCalled();
  });

  it("fails if the application changes before the assignment update", async () => {
    const { db } = makeDb({ updateChanges: 0 });
    await expect(assignApplication(db, { uid: "admin-1", roles: ["admin"] }, "app-1", "manager-1"))
      .rejects.toBeInstanceOf(ApplicationMutationError);
  });
});
