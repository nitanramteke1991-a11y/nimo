import { readFileSync } from "node:fs";
import { describe, expect, it } from "vitest";

const config = readFileSync(new URL("../wrangler.toml", import.meta.url), "utf8");
const readme = readFileSync(new URL("../README.md", import.meta.url), "utf8");

describe("staging Worker configuration", () => {
  it("targets only a workers.dev staging deployment", () => {
    expect(config).toContain('name = "nimo-staging-api"');
    expect(config).toContain("workers_dev = true");
    expect(config).toContain('ENVIRONMENT = "staging"');
    expect(config).not.toMatch(/^routes\s*=|^route\s*=|^custom_domain\s*=/m);
  });

  it("documents that secrets must not be committed", () => {
    expect(readme.toLowerCase()).toContain("never commit");
    expect(readme.toLowerCase()).toContain("secret");
  });
});