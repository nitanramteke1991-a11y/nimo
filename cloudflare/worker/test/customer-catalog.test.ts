import { describe, expect, it, vi } from "vitest";
import {
  CustomerCatalogError,
  createCustomerApplication,
  listCustomerCatalog
} from "../src/customer_catalog";

function makeDb(options: {
  service?: Record<string, unknown> | null;
  rows?: Array<Record<string, unknown>>;
} = {}) {
  const prepare = vi.fn((sql: string) => ({
    all: async () => ({ results: options.rows ?? [] }),
    bind: (..._values: unknown[]) => ({
      all: async () => ({ results: options.rows ?? [] }),
      first: async () => sql.includes("FROM services")
        ? options.service ?? null
        : null
    })
  }));
  const batch = vi.fn(async () => [
    { success: true, meta: { changes: 1 } },
    { success: true, meta: { changes: 1 } },
    { success: true, meta: { changes: 1 } }
  ]);
  return { db: { prepare, batch } as never, prepare, batch };
}

describe("Customer catalog API", () => {
  it("lists only active catalog records for an authenticated customer", async () => {
    const { db, prepare } = makeDb({
      rows: [{
        id: "svc-pan",
        name: "PAN Card",
        active: 1,
        payload_json: JSON.stringify({ details: "PAN service", price: 100, privateMedia: [{ storageKey: "catalog/services/svc-pan/private.png" }] })
      }]
    });

    await expect(listCustomerCatalog(
      db, { uid: "customer-1", roles: ["customer"] }, "services"
    )).resolves.toEqual([{
      id: "svc-pan",
      name: "PAN Card",
      active: true,
      details: "PAN service",
      price: 100
    }]);

    expect(prepare.mock.calls[0][0]).toContain("active = 1");
  });

  it("rejects non-customer roles from the customer catalog", async () => {
    const { db, prepare } = makeDb();
    await expect(listCustomerCatalog(
      db, { uid: "manager-1", roles: ["manager_operator"] }, "services"
    )).rejects.toBeInstanceOf(CustomerCatalogError);
    expect(prepare).not.toHaveBeenCalled();
  });
});

describe("Customer application creation", () => {
  it("creates an application for the token UID using the active service snapshot", async () => {
    const { db, batch, prepare } = makeDb({
      service: {
        id: "svc-pan",
        name: "PAN Card",
        active: 1,
        payload_json: JSON.stringify({ price: 100, discountedPrice: 80 })
      }
    });

    const result = await createCustomerApplication(
      db,
      { uid: "customer-1", roles: ["customer"] },
      { serviceId: "svc-pan", formData: [{ label: "Name", value: "Test" }] }
    );

    expect(result).toMatchObject({
      customer_id: "customer-1",
      status: "pending",
      payment_status: "pending"
    });
    expect(result.id).toBeTruthy();
    expect(prepare.mock.calls[0][0]).toContain("active = 1");
    expect(batch).toHaveBeenCalledTimes(1);
    expect(prepare.mock.calls.some(([sql]) => String(sql).includes("INSERT INTO applications"))).toBe(true);
  });

  it("does not create an application for an inactive or missing service", async () => {
    const { db, batch } = makeDb({ service: null });
    await expect(createCustomerApplication(
      db,
      { uid: "customer-1", roles: ["customer"] },
      { serviceId: "svc-missing", formData: [] }
    )).rejects.toMatchObject({ code: "SERVICE_NOT_AVAILABLE", status: 404 });
    expect(batch).not.toHaveBeenCalled();
  });

  it("rejects attempts to create applications with another customer's identity", async () => {
    const { db, batch } = makeDb();
    await expect(createCustomerApplication(
      db,
      { uid: "manager-1", roles: ["manager_operator"] },
      { serviceId: "svc-pan", formData: [] }
    )).rejects.toBeInstanceOf(CustomerCatalogError);
    expect(batch).not.toHaveBeenCalled();
  });
});
