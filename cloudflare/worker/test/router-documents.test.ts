import { afterEach, describe, expect, it, vi } from "vitest";
import worker from "../src/index";
import { makeFirebaseTestToken } from "./firebase-token";

function makeEnv(role: string, paymentStatus = "pending") {
  const app = {
    id: "app-1", customer_id: "customer-1", manager_operator_id: "manager-1",
    status: "pending", payment_status: paymentStatus
  };
  const document = {
    id: "doc-1", application_id: "app-1", uploaded_by: "manager-1",
    document_kind: "generated_output", original_name: "certificate.pdf",
    content_type: "application/pdf", file_size_bytes: 8, is_deleted: 0,
    r2_object_key: "applications/app-1/doc-1.pdf", created_at: "2026-12-30T00:00:00.000Z"
  };
  const prepare = vi.fn((sql: string) => ({
    bind: (..._values: unknown[]) => ({
      first: async () => sql.includes("FROM applications") ? app
        : sql.includes("FROM application_documents") ? document : null,
      all: async () => sql.includes("FROM user_roles")
        ? { results: [{ role }] }
        : { results: [document] },
      run: async () => ({ meta: { changes: 1 } })
    })
  }));
  const batch = vi.fn(async (items: Array<{ run: () => Promise<unknown> }>) => {
    for (const item of items) await item.run();
    return items.map(() => ({ meta: { changes: 1 } }));
  });
  const bucket = {
    put: vi.fn(async () => ({})),
    get: vi.fn(async () => ({
      body: new Blob([new TextEncoder().encode("%PDF-1.7")]).stream(),
      size: 8,
      httpEtag: '"etag"'
    })),
    delete: vi.fn(async () => undefined)
  } as unknown as R2Bucket;
  return {
    env: {
      DB: { prepare, batch } as never,
      DOCUMENTS: bucket,
      FIREBASE_PROJECT_ID: "bwi-nimo",
      FIREBASE_WEB_API_KEY: "test-key"
    },
    bucket,
    batch
  };
}

function authFetch(uid: string) {
  return vi.fn().mockResolvedValue(
    new Response(JSON.stringify({ users: [{ localId: uid }] }), { status: 200 })
  );
}

afterEach(() => vi.unstubAllGlobals());

describe("private document API routes", () => {
  it("lists documents on the nested application route for the assigned Manager/Operator", async () => {
    const { env } = makeEnv("manager_operator");
    vi.stubGlobal("fetch", authFetch("manager-1"));
    const response = await worker.fetch(new Request(
      "https://nimo-staging-api.example.workers.dev/api/v1/applications/app-1/documents",
      { headers: { authorization: `Bearer ${makeFirebaseTestToken("manager-1")}` } }
    ), env);
    expect(response.status).toBe(200);
    await expect(response.json()).resolves.toMatchObject({
      data: [{ id: "doc-1", kind: "generated_output" }]
    });
  });

  it("blocks customer output downloads before the application payment is verified", async () => {
    const { env, bucket } = makeEnv("customer", "pending");
    vi.stubGlobal("fetch", authFetch("customer-1"));
    const response = await worker.fetch(new Request(
      "https://nimo-staging-api.example.workers.dev/api/v1/applications/app-1/documents/doc-1",
      { headers: { authorization: `Bearer ${makeFirebaseTestToken("customer-1")}` } }
    ), env);
    expect(response.status).toBe(402);
    expect(bucket.get).not.toHaveBeenCalled();
  });

  it("streams an authorized paid output from the private R2 binding", async () => {
    const { env, bucket } = makeEnv("customer", "paid");
    vi.stubGlobal("fetch", authFetch("customer-1"));
    const response = await worker.fetch(new Request(
      "https://nimo-staging-api.example.workers.dev/api/v1/applications/app-1/documents/doc-1",
      { headers: { authorization: `Bearer ${makeFirebaseTestToken("customer-1")}` } }
    ), env);
    expect(response.status).toBe(200);
    expect(response.headers.get("cache-control")).toBe("private, no-store");
    expect(response.headers.get("content-disposition")).toContain("certificate.pdf");
    expect(bucket.get).toHaveBeenCalledOnce();
    expect(await response.text()).toBe("%PDF-1.7");
  });
});
