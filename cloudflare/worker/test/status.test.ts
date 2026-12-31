import { describe, expect, it, vi } from "vitest";
import { transitionApplicationStatus } from "../src/status";
import { ApplicationMutationError } from "../src/assignments";

const row = { id: "app-1", status: "assigned", manager_operator_id: "manager-1" };

function makeDb(application: unknown = row, updateChanges = 1) {
  const update = vi.fn().mockResolvedValue({ meta: { changes: updateChanges } });
  const first = vi.fn().mockResolvedValue(application);
  const prepare = vi.fn((sql: string) => ({
    sql,
    bind: (...values: unknown[]) => ({ first, run: update, sql, values }),
    first,
    run: update
  }));
  const batch = vi.fn(async (statements: unknown[]) => {
    await Promise.all(statements.map(async (statement: any) => statement.run()));
    return [{ meta: { changes: updateChanges } }, { meta: { changes: 1 } }, { meta: { changes: 1 } }];
  });
  return { db: { prepare, batch } as never, prepare, batch };
}

describe("application status transitions", () => {
  it("allows the assigned Manager/Operator to start work", async () => {
    const { db, batch } = makeDb();
    await expect(transitionApplicationStatus(
      db, { uid: "manager-1", roles: ["manager_operator"] }, "app-1", "in_progress"
    )).resolves.toEqual({ id: "app-1", status: "in_progress" });
    expect(batch).toHaveBeenCalledOnce();
  });

  it("allows the assigned Manager/Operator to submit completed work", async () => {
    const { db } = makeDb({ ...row, status: "in_progress" });
    await expect(transitionApplicationStatus(
      db, { uid: "manager-1", roles: ["manager_operator"] }, "app-1", "work_submitted"
    )).resolves.toEqual({ id: "app-1", status: "work_submitted" });
  });

  it("does not allow a Manager/Operator to mark work Completed", async () => {
    const { db, batch } = makeDb({ ...row, status: "work_submitted" });
    await expect(transitionApplicationStatus(
      db, { uid: "manager-1", roles: ["manager_operator"] }, "app-1", "completed"
    )).rejects.toBeInstanceOf(ApplicationMutationError);
    expect(batch).not.toHaveBeenCalled();
  });

  it("allows Admin to mark submitted work Completed and schedules deletion after seven days", async () => {
    const { db, batch } = makeDb({ ...row, status: "work_submitted" });
    await expect(transitionApplicationStatus(
      db, { uid: "admin-1", roles: ["admin"] }, "app-1", "completed"
    )).resolves.toEqual({ id: "app-1", status: "completed" });
    expect(batch).toHaveBeenCalledOnce();
    expect(batch.mock.calls[0][0]).toHaveLength(3);
  });

  it("allows Admin to reopen a completed application and clears the deletion schedule", async () => {
    const { db, batch } = makeDb({ ...row, status: "completed" });
    await expect(transitionApplicationStatus(
      db, { uid: "admin-1", roles: ["admin"] }, "app-1", "under_review"
    )).resolves.toEqual({ id: "app-1", status: "under_review" });
    expect(batch).toHaveBeenCalledOnce();
  });

  it("blocks Admin reopening while a source document deletion is pending", async () => {
    const { db, batch } = makeDb({ ...row, status: "completed" });
    await transitionApplicationStatus(
      db, { uid: "admin-1", roles: ["admin"] }, "app-1", "under_review"
    );
    const updateStatement = batch.mock.calls[0][0][0] as { sql: string; values: unknown[] };
    expect(updateStatement.sql).toContain("NOT EXISTS");
    expect(updateStatement.sql).toContain("document_kind != 'generated_output'");
    expect(updateStatement.sql).toContain("documents_deleted_at IS NOT NULL");
    expect(updateStatement.values).toContain(1);
  });

  it("does not allow a Manager/Operator to update an application assigned to someone else", async () => {
    const { db, batch } = makeDb({ ...row, manager_operator_id: "manager-2" });
    await expect(transitionApplicationStatus(
      db, { uid: "manager-1", roles: ["manager_operator"] }, "app-1", "in_progress"
    )).rejects.toBeInstanceOf(ApplicationMutationError);
    expect(batch).not.toHaveBeenCalled();
  });

  it("does not allow status updates to alter payment state", async () => {
    const { db, batch } = makeDb();
    await transitionApplicationStatus(
      db, { uid: "manager-1", roles: ["manager_operator"] }, "app-1", "in_progress"
    );
    const sql = batch.mock.calls[0][0].map((statement: any) => statement.sql ?? "");
    expect(sql.join(" ")).not.toMatch(/payment_status\s*=/i);
  });

  it("rejects invalid or skipped transitions", async () => {
    const { db, batch } = makeDb();
    await expect(transitionApplicationStatus(
      db, { uid: "manager-1", roles: ["manager_operator"] }, "app-1", "completed"
    )).rejects.toBeInstanceOf(ApplicationMutationError);
    expect(batch).not.toHaveBeenCalled();
  });

  it("fails if the application changes before the status update", async () => {
    const { db } = makeDb(row, 0);
    await expect(transitionApplicationStatus(
      db, { uid: "manager-1", roles: ["manager_operator"] }, "app-1", "in_progress"
    )).rejects.toBeInstanceOf(ApplicationMutationError);
  });
});
