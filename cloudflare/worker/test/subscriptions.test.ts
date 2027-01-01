import { describe, expect, it, vi } from "vitest";
import {
  activateFreeSubscription,
  getMySubscription,
  SubscriptionAccessError
} from "../src/subscriptions";

const freePlan = {
  document_id: "basic-free",
  payload_json: JSON.stringify({
    titleMr: "मूलभूत योजना",
    isPublished: true,
    isVisible: true,
    isActive: true,
    price: 0,
    validityDays: 30,
    benefits: ["मूलभूत सुविधा"]
  })
};

function makeDb(options: {
  plan?: unknown;
  current?: unknown;
  history?: unknown[];
} = {}) {
  const calls: string[] = [];
  const prepare = vi.fn((sql: string) => {
    calls.push(sql);
    return {
      bind: (..._values: unknown[]) => ({
        first: async () => sql.includes("legacy_content")
          ? options.plan === undefined ? freePlan : options.plan
          : options.current ?? null,
        all: async () => ({ results: options.history ?? [] }),
        run: async () => ({ meta: { changes: 1 } })
      })
    };
  });
  const batch = vi.fn(async (_statements: unknown[]) => [{ meta: { changes: 1 } }, { meta: { changes: 1 } }, { meta: { changes: 1 } }]);
  return { db: { prepare, batch } as never, prepare, batch, calls };
}

describe("customer subscriptions", () => {
  it("returns only the authenticated customer's active subscription and payment history", async () => {
    const current = {
      id: "sub-1", plan_id: "basic", plan_snapshot_json: JSON.stringify({ title: "Basic" }),
      status: "active", payment_status: "paid", amount_minor: 49900,
      currency: "INR", starts_at: "2027-01-01T00:00:00.000Z",
      ends_at: "2027-02-01T00:00:00.000Z"
    };
    const history = [{
      id: "pay-1", subscription_id: "sub-1", provider: "gateway",
      provider_payment_id: "pay_x", amount_minor: 49900, currency: "INR",
      status: "captured", created_at: "2027-01-01T00:00:00.000Z"
    }];
    const { db, prepare } = makeDb({ current, history });
    const result = await getMySubscription(db, { uid: "customer-1", roles: ["customer"] }, "2027-01-01T12:00:00.000Z");
    expect(result.current).toMatchObject({ id: "sub-1", planId: "basic", paymentStatus: "paid" });
    expect(result.history).toHaveLength(1);
    expect(result.history[0]).not.toHaveProperty("provider_order_id");
    expect(prepare.mock.calls[0][0]).toContain("customer_id = ?");
    expect(prepare.mock.calls[1][0]).toContain("customer_id = ?");
  });

  it("rejects non-customer access without querying D1", async () => {
    const { db, prepare } = makeDb();
    await expect(getMySubscription(db, { uid: "admin-1", roles: ["admin"] }))
      .rejects.toBeInstanceOf(SubscriptionAccessError);
    expect(prepare).not.toHaveBeenCalled();
  });

  it("allows a customer to activate a published zero-price plan and writes an audit event", async () => {
    const { db, batch } = makeDb();
    const result = await activateFreeSubscription(
      db, { uid: "customer-1", roles: ["customer"] }, "basic-free",
      new Date("2027-01-01T00:00:00.000Z")
    );
    expect(result).toMatchObject({ customerId: "customer-1", planId: "basic-free", paymentStatus: "not_required", status: "active" });
    expect(result.endsAt).toBe("2027-01-31T00:00:00.000Z");
    expect(batch).toHaveBeenCalledOnce();
    expect(batch.mock.calls[0][0]).toHaveLength(3);
  });

  it("never activates a paid plan through the free-plan endpoint", async () => {
    const paid = { ...freePlan, payload_json: JSON.stringify({ ...JSON.parse(freePlan.payload_json), price: 99 }) };
    const { db, batch } = makeDb({ plan: paid });
    await expect(activateFreeSubscription(
      db, { uid: "customer-1", roles: ["customer"] }, "paid-plan"
    )).rejects.toMatchObject({ code: "PAYMENT_REQUIRED", status: 402 });
    expect(batch).not.toHaveBeenCalled();
  });

  it("does not activate unpublished or inactive plans", async () => {
    const hidden = { ...freePlan, payload_json: JSON.stringify({ ...JSON.parse(freePlan.payload_json), isPublished: false }) };
    const { db, batch } = makeDb({ plan: hidden });
    await expect(activateFreeSubscription(
      db, { uid: "customer-1", roles: ["customer"] }, "basic-free"
    )).rejects.toMatchObject({ code: "PLAN_UNAVAILABLE", status: 404 });
    expect(batch).not.toHaveBeenCalled();
  });
});
