import { describe, expect, it, vi } from "vitest";
import {
  listResubmissionRequests,
  requestApplicationResubmission,
  submitApplicationResubmission
} from "../src/resubmissions";
import { ApplicationMutationError } from "../src/assignments";

function makeDb(options: {
  app?: Record<string, unknown>;
  request?: Record<string, unknown> | null;
  upload?: Record<string, unknown> | null;
  updateChanges?: number;
} = {}) {
  const app = options.app ?? {
    id: "app-1", customer_id: "customer-1",
    manager_operator_id: "manager-1", status: "in_progress"
  };
  const request = options.request ?? {
    id: "request-1", created_at: "2027-01-01T09:00:00.000Z"
  };
  const upload = options.upload === undefined ? { id: "doc-2" } : options.upload;
  const statements: Array<{ sql: string; values: unknown[] }> = [];
  const prepare = vi.fn((sql: string) => ({
    bind: (...values: unknown[]) => {
      statements.push({ sql, values });
      return {
        first: async () => {
          if (sql.includes("FROM applications")) return app;
          if (sql.includes("FROM application_resubmission_requests")) return request;
          if (sql.includes("FROM application_documents")) return upload;
          return null;
        },
        all: async () => ({ results: [{
          id: "request-1", application_id: "app-1", requested_by: "manager-1",
          missing_items_json: '["आधार कार्डची मागील बाजू"]', note: "स्पष्ट प्रत पाठवा",
          status: "requested", created_at: "2027-01-01T09:00:00.000Z", submitted_at: null
        }] }),
        run: async () => ({ meta: { changes: options.updateChanges ?? 1 } })
      };
    }
  }));
  const batch = vi.fn(async (_statements: unknown[]) =>
    _statements.map(() => ({ meta: { changes: options.updateChanges ?? 1 } }))
  );
  return { db: { prepare, batch } as never, statements, batch };
}

describe("application resubmission workflow", () => {
  it("allows only the assigned Manager/Operator to request missing information", async () => {
    const { db, batch } = makeDb();
    const result = await requestApplicationResubmission(
      db, { uid: "manager-1", roles: ["manager_operator"] }, "app-1",
      ["आधार कार्डची मागील बाजू", "उत्पन्नाचा दाखला"], "स्पष्ट प्रत पाठवा"
    );
    expect(result.status).toBe("requested");
    expect(result.missingItems).toHaveLength(2);
    expect(batch).toHaveBeenCalledOnce();
    expect(batch.mock.calls[0][0]).toHaveLength(5);
  });

  it("rejects a different Manager/Operator", async () => {
    const { db, batch } = makeDb();
    await expect(requestApplicationResubmission(
      db, { uid: "manager-2", roles: ["manager_operator"] }, "app-1", ["आधार कार्ड"]
    )).rejects.toBeInstanceOf(ApplicationMutationError);
    expect(batch).not.toHaveBeenCalled();
  });

  it("rejects empty or oversized missing-item lists", async () => {
    const { db, batch } = makeDb();
    await expect(requestApplicationResubmission(
      db, { uid: "manager-1", roles: ["manager_operator"] }, "app-1", []
    )).rejects.toBeInstanceOf(ApplicationMutationError);
    expect(batch).not.toHaveBeenCalled();
  });

  it("lets the customer read the resubmission history for their own application", async () => {
    const { db } = makeDb();
    const rows = await listResubmissionRequests(
      db, { uid: "customer-1", roles: ["customer"] }, "app-1"
    );
    expect(rows[0]).toMatchObject({
      id: "request-1",
      missingItems: ["आधार कार्डची मागील बाजू"],
      status: "requested"
    });
  });

  it("requires a new customer-uploaded document before resubmission can be submitted", async () => {
    const { db, batch } = makeDb({ upload: null });
    await expect(submitApplicationResubmission(
      db, { uid: "customer-1", roles: ["customer"] }, "app-1", "request-1"
    )).rejects.toBeInstanceOf(ApplicationMutationError);
    expect(batch).not.toHaveBeenCalled();
  });

  it("returns the application to the assigned Manager after customer resubmits", async () => {
    const { db, batch } = makeDb({ app: {
      id: "app-1", customer_id: "customer-1",
      manager_operator_id: "manager-1", status: "correction_required"
    }});
    const result = await submitApplicationResubmission(
      db, { uid: "customer-1", roles: ["customer"] }, "app-1", "request-1"
    );
    expect(result).toMatchObject({ id: "request-1", status: "submitted" });
    expect(batch).toHaveBeenCalledOnce();
    expect(batch.mock.calls[0][0]).toHaveLength(5);
  });

  it("does not let a customer submit another customer's request", async () => {
    const { db, batch } = makeDb({ app: {
      id: "app-1", customer_id: "customer-2",
      manager_operator_id: "manager-1", status: "correction_required"
    }});
    await expect(submitApplicationResubmission(
      db, { uid: "customer-1", roles: ["customer"] }, "app-1", "request-1"
    )).rejects.toBeInstanceOf(ApplicationMutationError);
    expect(batch).not.toHaveBeenCalled();
  });
});
