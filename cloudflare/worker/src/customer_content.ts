import type { AuthContext } from "./auth";

export const CUSTOMER_CONTENT_COLLECTIONS = new Set([
  "homeSections",
  "banners",
  "news",
  "newsBanners",
  "liveChannels",
  "governmentResolutions",
  "offlineForms",
  "shortVideos",
  "officialWebsites",
  "homeHeading",
  "bannerCategories",
  "app_config",
  "subscriptionPlans",
  "supportPages",
  "referralSettings"
]);

export class CustomerContentError extends Error {
  readonly status: number;
  readonly code: string;

  constructor(message: string, status = 403, code = "FORBIDDEN") {
    super(message);
    this.name = "CustomerContentError";
    this.status = status;
    this.code = code;
  }
}

function assertCustomer(identity: AuthContext): void {
  if (!identity.roles.includes("customer")) {
    throw new CustomerContentError("Customer account required");
  }
}

function parsePayload(raw: string): Record<string, unknown> {
  try {
    const value: unknown = JSON.parse(raw);
    return value && typeof value === "object" && !Array.isArray(value)
      ? value as Record<string, unknown>
      : {};
  } catch {
    return {};
  }
}

function isPublished(payload: Record<string, unknown>): boolean {
  if (
    payload.isPublished === false ||
    payload.published === false ||
    payload.active === false ||
    payload.isActive === false ||
    payload.visible === false ||
    payload.isVisible === false ||
    ["draft", "hidden", "archived"].includes(String(payload.status ?? "").toLowerCase())
  ) return false;

  return payload.isPublished === true ||
    payload.published === true ||
    payload.active === true ||
    payload.isActive === true ||
    payload.visible === true ||
    payload.isVisible === true ||
    String(payload.status ?? "").toLowerCase() === "published";
}

function stripPrivateMetadata(value: unknown): unknown {
  if (Array.isArray(value)) return value.map(stripPrivateMetadata);
  if (!value || typeof value !== "object") return value;
  const result: Record<string, unknown> = {};
  for (const [key, child] of Object.entries(value as Record<string, unknown>)) {
    if (/private|storagekey|r2objectkey|internalkey|signedurl/i.test(key)) continue;
    result[key] = stripPrivateMetadata(child);
  }
  return result;
}

/** Returns explicitly published, customer-safe records only. */
export async function listCustomerContent(
  db: D1Database,
  identity: AuthContext,
  collection: string
): Promise<Array<{ id: string; payload: Record<string, unknown>; updatedAt: string | null }>> {
  assertCustomer(identity);
  if (!CUSTOMER_CONTENT_COLLECTIONS.has(collection)) {
    throw new CustomerContentError("Unsupported customer content collection", 404, "NOT_FOUND");
  }

  const rows = await db.prepare(
    "SELECT document_id, payload_json, updated_at FROM legacy_content WHERE collection_name = ? ORDER BY updated_at DESC, document_id ASC LIMIT 500"
  ).bind(collection).all<{
    document_id: string;
    payload_json: string;
    updated_at: string | null;
  }>();

  return (rows.results ?? []).flatMap(row => {
    const payload = parsePayload(row.payload_json);
    if (!isPublished(payload)) return [];
    const safePayload = stripPrivateMetadata(payload) as Record<string, unknown>;
    const privateMedia = payload.privateMedia && typeof payload.privateMedia === "object"
      ? payload.privateMedia as Record<string, unknown> : {};
    if (typeof privateMedia.storageKey === "string" && privateMedia.storageKey.startsWith(`content/${collection}/${row.document_id}/`)) {
      safePayload.hasDocument = true;
    }
    if (collection === "shortVideos" && typeof privateMedia.videoStorageKey === "string" &&
        privateMedia.videoStorageKey.startsWith(`content/shortVideos/${row.document_id}/`)) {
      safePayload.hasVideo = true;
    }
    return [{
      id: row.document_id,
      payload: safePayload,
      updatedAt: row.updated_at
    }];
  });
}
