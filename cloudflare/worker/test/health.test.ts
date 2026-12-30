import { describe, expect, it } from "vitest";
import worker from "../src/index";

describe("NiMo staging Worker router", () => {
  it("returns a minimal staging health response", async () => {
    const response = await worker.fetch(
      new Request("https://nimo-staging-api.example.workers.dev/health"),
      {} as never
    );

    expect(response.status).toBe(200);
    expect(response.headers.get("content-type")).toContain("application/json");
    await expect(response.json()).resolves.toEqual({
      data: { status: "ok", environment: "staging" }
    });
  });

  it("supports the versioned API health path", async () => {
    const response = await worker.fetch(
      new Request("https://nimo-staging-api.example.workers.dev/api/v1/health"),
      {} as never
    );

    expect(response.status).toBe(200);
    await expect(response.json()).resolves.toEqual({
      data: { status: "ok", environment: "staging" }
    });
  });

  it("returns a generic 404 for unknown paths", async () => {
    const response = await worker.fetch(
      new Request("https://nimo-staging-api.example.workers.dev/not-a-route"),
      {} as never
    );

    expect(response.status).toBe(404);
    await expect(response.json()).resolves.toEqual({
      error: { code: "NOT_FOUND", message: "Route not found" }
    });
  });
});