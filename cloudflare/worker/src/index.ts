import { authenticate, AuthServiceUnavailableError } from "./auth";
import { ApplicationAccessError, getApplication, listApplications } from "./applications";
import { ApplicationMutationError, assignApplication } from "./assignments";
import { transitionApplicationStatus } from "./status";
import { listResubmissionRequests, requestApplicationResubmission, submitApplicationResubmission } from "./resubmissions";
import { createApplicationDocument, getApplicationDocument, listApplicationDocuments, DocumentAccessError } from "./documents";
import { cleanupExpiredApplicationDocuments } from "./retention";
import { listNotifications, markNotificationRead, NotificationAccessError } from "./notifications";
import { listManagerOperators, ManagerDirectoryAccessError } from "./manager_operators";
import { createManagerOperatorInvite, listManagerOperatorInvites, ManagerOperatorInviteError } from "./manager_invites";
import { listCatalog, saveCatalogRecord, CatalogAccessError } from "./admin_catalog";
import { uploadCatalogMedia, downloadCatalogMedia, CatalogMediaError } from "./catalog_media";
import { listAdminContent, getAdminContent, saveAdminContent, AdminContentError } from "./admin_content";
import { listCustomerCatalog, createCustomerApplication, CustomerCatalogError } from "./customer_catalog";
import { listCustomerContent, CustomerContentError } from "./customer_content";
import { uploadContentPdf, downloadCustomerContentPdf, ContentMediaError } from "./content_media";
import { uploadContentVideo, downloadCustomerContentVideo, ContentVideoError } from "./content_video";
import { getMySubscription, activateFreeSubscription, SubscriptionAccessError } from "./subscriptions";
import { createRazorpayOrder, handleRazorpayWebhook, getMyWallet, getMyPayments, payApplicationFromWallet, PaymentError } from "./payments";

export interface Env {
  DB?: D1Database;
  DOCUMENTS?: R2Bucket;
  FIREBASE_PROJECT_ID?: string;
  FIREBASE_WEB_API_KEY?: string;
  ENVIRONMENT?: string;
  RAZORPAY_KEY_ID?: string;
  RAZORPAY_KEY_SECRET?: string;
  RAZORPAY_WEBHOOK_SECRET?: string;
}

function jsonResponse(body: unknown, status = 200): Response {
  return new Response(JSON.stringify(body), {
    status,
    headers: {
      "content-type": "application/json; charset=utf-8",
      "cache-control": "no-store"
    }
  });
}

function mutationErrorResponse(error: ApplicationMutationError): Response {
  return jsonResponse(
    { error: { code: error.code, message: error.message } },
    error.status
  );
}

async function requireIdentity(request: Request, env: Env) {
  try {
    const identity = await authenticate(request, env);
    return identity
      ? { identity, response: null }
      : {
          identity: null,
          response: jsonResponse(
            { error: { code: "UNAUTHORIZED", message: "Authentication required" } },
            401
          )
        };
  } catch (error) {
    if (error instanceof AuthServiceUnavailableError) {
      return {
        identity: null,
        response: jsonResponse(
          { error: { code: "AUTH_UNAVAILABLE", message: "Authentication service unavailable" } },
          503
        )
      };
    }
    return {
      identity: null,
      response: jsonResponse(
        { error: { code: "INTERNAL_ERROR", message: "Request could not be completed" } },
        500
      )
    };
  }
}

async function readJsonBody(request: Request): Promise<Record<string, unknown> | null> {
  try {
    const body = await request.json() as unknown;
    return body && typeof body === "object" && !Array.isArray(body)
      ? body as Record<string, unknown>
      : null;
  } catch {
    return null;
  }
}

const worker = {
  async scheduled(_controller: ScheduledController, env: Env, _ctx: ExecutionContext): Promise<void> {
    if (!env.DB || !env.DOCUMENTS) {
      throw new Error("Staging D1 and private R2 bindings are required for retention cleanup");
    }
    await cleanupExpiredApplicationDocuments(env.DB, env.DOCUMENTS);
  },

  async fetch(request: Request, env: Env): Promise<Response> {
    const url = new URL(request.url);
    const pathname = url.pathname.startsWith("/api/v1/")
      ? url.pathname.slice("/api/v1".length)
      : url.pathname;

    if (request.method === "GET" && pathname === "/health") {
      return jsonResponse({
        data: {
          status: "ok",
          environment: env.ENVIRONMENT ?? "staging"
        }
      });
    }

    if (request.method === "GET" && pathname === "/me") {
      const auth = await requireIdentity(request, env);
      if (auth.response) return auth.response;
      return jsonResponse({
        data: { uid: auth.identity!.uid, roles: auth.identity!.roles }
      });
    }

    const adminContentMatch = /^\/admin\/content\/([a-zA-Z0-9_-]+)(?:\/([^/]+))?$/.exec(pathname);
    if (adminContentMatch) {
      const auth = await requireIdentity(request, env);
      if (auth.response) return auth.response;
      if (!env.DB) return jsonResponse({ error: { code: "DATABASE_UNAVAILABLE", message: "Service temporarily unavailable" } }, 503);
      let recordId: string | undefined;
      try { recordId = adminContentMatch[2] ? decodeURIComponent(adminContentMatch[2]) : undefined; }
      catch { return jsonResponse({ error: { code: "BAD_REQUEST", message: "Invalid content record ID" } }, 400); }
      try {
        const collection = adminContentMatch[1];
        if (request.method === "GET" && !recordId) {
          const data = await listAdminContent(env.DB, auth.identity!, collection);
          return jsonResponse({ data });
        }
        if (request.method === "GET" && recordId) {
          const data = await getAdminContent(env.DB, auth.identity!, collection, recordId);
          return data ? jsonResponse({ data }) : jsonResponse({ error: { code: "NOT_FOUND", message: "Content record not found" } }, 404);
        }
        if (request.method === "PUT" && recordId) {
          const body = await readJsonBody(request);
          if (!body) return jsonResponse({ error: { code: "BAD_REQUEST", message: "A JSON object is required" } }, 400);
          if (!body.payload || typeof body.payload !== "object" || Array.isArray(body.payload)) {
            return jsonResponse({ error: { code: "BAD_REQUEST", message: "A content payload object is required" } }, 400);
          }
          const data = await saveAdminContent(env.DB, auth.identity!, collection, recordId, body);
          return jsonResponse({ data });
        }
        return jsonResponse({ error: { code: "METHOD_NOT_ALLOWED", message: "Method not allowed for content route" } }, 405);
      } catch (error) {
        if (error instanceof AdminContentError) return jsonResponse({ error: { code: error.code, message: error.message } }, error.status);
        return jsonResponse({ error: { code: "CONTENT_SERVICE_ERROR", message: "Content request could not be completed" } }, 503);
      }
    }

    const adminContentPdfMatch = /^\/admin\/content\/([a-zA-Z0-9_-]+)\/([^/]+)\/pdf$/.exec(pathname);
    if (adminContentPdfMatch && request.method === "PUT") {
      const auth = await requireIdentity(request, env);
      if (auth.response) return auth.response;
      if (!env.DB || !env.DOCUMENTS) return jsonResponse({ error: { code: "MEDIA_STORAGE_UNAVAILABLE", message: "PDF service temporarily unavailable" } }, 503);
      let recordId: string;
      try { recordId = decodeURIComponent(adminContentPdfMatch[2]); }
      catch { return jsonResponse({ error: { code: "BAD_REQUEST", message: "Invalid content record ID" } }, 400); }
      const size = Number(request.headers.get("content-length") ?? "0");
      if (!Number.isSafeInteger(size) || size < 5 || size > 15 * 1024 * 1024) {
        return jsonResponse({ error: { code: "FILE_SIZE_INVALID", message: "PDF must be between 5 bytes and 15 MB" } }, 413);
      }
      if ((request.headers.get("content-type") ?? "").split(";")[0].trim().toLowerCase() !== "application/pdf") {
        return jsonResponse({ error: { code: "FILE_TYPE_UNSUPPORTED", message: "Only PDF files are allowed" } }, 415);
      }
      try {
        const bytes = await request.arrayBuffer();
        if (bytes.byteLength !== size) return jsonResponse({ error: { code: "FILE_SIZE_MISMATCH", message: "PDF size does not match Content-Length" } }, 400);
        const result = await uploadContentPdf(env.DB, env.DOCUMENTS, auth.identity!, adminContentPdfMatch[1], recordId, bytes, request.headers.get("x-file-name") ?? "document.pdf");
        return jsonResponse({ data: result }, 201);
      } catch (error) {
        if (error instanceof ContentMediaError) return jsonResponse({ error: { code: error.code, message: error.message } }, error.status);
        return jsonResponse({ error: { code: "PDF_UPLOAD_FAILED", message: "PDF could not be stored" } }, 503);
      }
    }

    const customerContentPdfMatch = /^\/content\/([a-zA-Z0-9_-]+)\/([^/]+)\/pdf$/.exec(pathname);
    if (customerContentPdfMatch && request.method === "GET") {
      const auth = await requireIdentity(request, env);
      if (auth.response) return auth.response;
      if (!env.DB || !env.DOCUMENTS) return jsonResponse({ error: { code: "MEDIA_STORAGE_UNAVAILABLE", message: "PDF service temporarily unavailable" } }, 503);
      let recordId: string;
      try { recordId = decodeURIComponent(customerContentPdfMatch[2]); }
      catch { return jsonResponse({ error: { code: "BAD_REQUEST", message: "Invalid content record ID" } }, 400); }
      try {
        const result = await downloadCustomerContentPdf(env.DB, env.DOCUMENTS, auth.identity!, customerContentPdfMatch[1], recordId);
        return new Response(result.object.body, {
          status: 200,
          headers: {
            "content-type": result.contentType,
            "content-disposition": `inline; filename="${result.fileName}"`,
            "cache-control": "private, no-store",
            "x-content-type-options": "nosniff"
          }
        });
      } catch (error) {
        if (error instanceof ContentMediaError) return jsonResponse({ error: { code: error.code, message: error.message } }, error.status);
        return jsonResponse({ error: { code: "PDF_DOWNLOAD_FAILED", message: "PDF could not be retrieved" } }, 503);
      }
    }

    const adminShortVideoMatch = /^\/admin\/content\/shortVideos\/([^/]+)\/video$/.exec(pathname);
    if (adminShortVideoMatch && request.method === "PUT") {
      const auth = await requireIdentity(request, env);
      if (auth.response) return auth.response;
      if (!env.DB || !env.DOCUMENTS) return jsonResponse({ error: { code: "MEDIA_STORAGE_UNAVAILABLE", message: "Video service temporarily unavailable" } }, 503);
      let recordId: string;
      try { recordId = decodeURIComponent(adminShortVideoMatch[1]); }
      catch { return jsonResponse({ error: { code: "BAD_REQUEST", message: "Invalid video record ID" } }, 400); }
      const size = Number(request.headers.get("content-length") ?? "0");
      if (!Number.isSafeInteger(size) || size < 12 || size > 50 * 1024 * 1024) {
        return jsonResponse({ error: { code: "FILE_SIZE_INVALID", message: "MP4 video must be between 12 bytes and 50 MB" } }, 413);
      }
      if ((request.headers.get("content-type") ?? "").split(";")[0].trim().toLowerCase() !== "video/mp4") {
        return jsonResponse({ error: { code: "FILE_TYPE_UNSUPPORTED", message: "Only MP4 videos are allowed" } }, 415);
      }
      try {
        const bytes = await request.arrayBuffer();
        if (bytes.byteLength !== size) return jsonResponse({ error: { code: "FILE_SIZE_MISMATCH", message: "Video size does not match Content-Length" } }, 400);
        const result = await uploadContentVideo(env.DB, env.DOCUMENTS, auth.identity!, recordId, bytes, request.headers.get("x-file-name") ?? "video.mp4");
        return jsonResponse({ data: result }, 201);
      } catch (error) {
        if (error instanceof ContentVideoError) return jsonResponse({ error: { code: error.code, message: error.message } }, error.status);
        return jsonResponse({ error: { code: "VIDEO_UPLOAD_FAILED", message: "Video could not be stored" } }, 503);
      }
    }

    const customerShortVideoMatch = /^\/content\/shortVideos\/([^/]+)\/video$/.exec(pathname);
    if (customerShortVideoMatch && request.method === "GET") {
      const auth = await requireIdentity(request, env);
      if (auth.response) return auth.response;
      if (!env.DB || !env.DOCUMENTS) return jsonResponse({ error: { code: "MEDIA_STORAGE_UNAVAILABLE", message: "Video service temporarily unavailable" } }, 503);
      let recordId: string;
      try { recordId = decodeURIComponent(customerShortVideoMatch[1]); }
      catch { return jsonResponse({ error: { code: "BAD_REQUEST", message: "Invalid video record ID" } }, 400); }
      try {
        const result = await downloadCustomerContentVideo(env.DB, env.DOCUMENTS, auth.identity!, recordId, request.headers.get("range"));
        const headers = new Headers({
          "content-type": "video/mp4",
          "content-length": String(result.contentLength),
          "content-disposition": `inline; filename="${result.fileName}"`,
          "cache-control": "private, no-store",
          "x-content-type-options": "nosniff",
          "accept-ranges": "bytes"
        });
        if (result.contentRange) headers.set("content-range", result.contentRange);
        return new Response(result.object.body, { status: result.status, headers });
      } catch (error) {
        if (error instanceof ContentVideoError) return jsonResponse({ error: { code: error.code, message: error.message } }, error.status);
        return jsonResponse({ error: { code: "VIDEO_DOWNLOAD_FAILED", message: "Video could not be retrieved" } }, 503);
      }
    }


    if (pathname === "/webhooks/razorpay" && request.method === "POST") {
      if (!env.DB) return jsonResponse({ error: { code: "DATABASE_UNAVAILABLE", message: "Service temporarily unavailable" } }, 503);
      try {
        const raw = await request.text();
        const result = await handleRazorpayWebhook(env.DB, env, raw, request.headers.get("x-razorpay-signature"));
        return jsonResponse({ data: result });
      } catch (error) {
        if (error instanceof PaymentError) return jsonResponse({ error: { code: error.code, message: error.message } }, error.status);
        return jsonResponse({ error: { code: "WEBHOOK_PROCESSING_FAILED", message: "Webhook could not be processed" } }, 500);
      }
    }



    if (pathname === "/payments/me" && request.method === "GET") {
      const auth = await requireIdentity(request, env);
      if (auth.response) return auth.response;
      if (!env.DB) return jsonResponse({ error: { code: "DATABASE_UNAVAILABLE", message: "Service temporarily unavailable" } }, 503);
      try { return jsonResponse({ data: await getMyPayments(env.DB, auth.identity!) }); }
      catch (error) {
        if (error instanceof PaymentError) return jsonResponse({ error: { code: error.code, message: error.message } }, error.status);
        return jsonResponse({ error: { code: "PAYMENT_HISTORY_FAILED", message: "Payment history could not be loaded" } }, 503);
      }
    }

    if (pathname === "/wallet/me" && request.method === "GET") {
      const auth = await requireIdentity(request, env);
      if (auth.response) return auth.response;
      if (!env.DB) return jsonResponse({ error: { code: "DATABASE_UNAVAILABLE", message: "Service temporarily unavailable" } }, 503);
      try { return jsonResponse({ data: await getMyWallet(env.DB, auth.identity!) }); }
      catch (error) {
        if (error instanceof PaymentError) return jsonResponse({ error: { code: error.code, message: error.message } }, error.status);
        return jsonResponse({ error: { code: "WALLET_READ_FAILED", message: "Wallet could not be loaded" } }, 503);
      }
    }
    if (pathname === "/wallet/pay-application" && request.method === "POST") {
      const auth = await requireIdentity(request, env);
      if (auth.response) return auth.response;
      if (!env.DB) return jsonResponse({ error: { code: "DATABASE_UNAVAILABLE", message: "Service temporarily unavailable" } }, 503);
      const body = await readJsonBody(request);
      if (!body || typeof body.applicationId !== "string") return jsonResponse({ error: { code: "BAD_REQUEST", message: "applicationId is required" } }, 400);
      try { return jsonResponse({ data: await payApplicationFromWallet(env.DB, auth.identity!, body.applicationId) }); }
      catch (error) {
        if (error instanceof PaymentError) return jsonResponse({ error: { code: error.code, message: error.message } }, error.status);
        return jsonResponse({ error: { code: "WALLET_PAYMENT_FAILED", message: "Wallet payment could not be completed" } }, 503);
      }
    }

    if (pathname === "/payments/order" && request.method === "POST") {
      const auth = await requireIdentity(request, env);
      if (auth.response) return auth.response;
      if (!env.DB) return jsonResponse({ error: { code: "DATABASE_UNAVAILABLE", message: "Service temporarily unavailable" } }, 503);
      const body = await readJsonBody(request);
      if (!body) return jsonResponse({ error: { code: "BAD_REQUEST", message: "A JSON object is required" } }, 400);
      try {
        const data = await createRazorpayOrder(env.DB, env, auth.identity!, body);
        return jsonResponse({ data }, 201);
      } catch (error) {
        if (error instanceof PaymentError) return jsonResponse({ error: { code: error.code, message: error.message } }, error.status);
        return jsonResponse({ error: { code: "PAYMENT_ORDER_FAILED", message: "Payment order could not be created" } }, 502);
      }
    }

    if (pathname === "/subscriptions/me" && request.method === "GET") {
      const auth = await requireIdentity(request, env);
      if (auth.response) return auth.response;
      if (!env.DB) return jsonResponse({ error: { code: "DATABASE_UNAVAILABLE", message: "Service temporarily unavailable" } }, 503);
      try {
        const data = await getMySubscription(env.DB, auth.identity!);
        return jsonResponse({ data });
      } catch (error) {
        if (error instanceof SubscriptionAccessError) return jsonResponse({ error: { code: error.code, message: error.message } }, error.status);
        return jsonResponse({ error: { code: "SUBSCRIPTION_SERVICE_ERROR", message: "Subscription request could not be completed" } }, 503);
      }
    }

    if (pathname === "/subscriptions/free-activate" && request.method === "POST") {
      const auth = await requireIdentity(request, env);
      if (auth.response) return auth.response;
      if (!env.DB) return jsonResponse({ error: { code: "DATABASE_UNAVAILABLE", message: "Service temporarily unavailable" } }, 503);
      const body = await readJsonBody(request);
      if (!body || typeof body.planId !== "string") {
        return jsonResponse({ error: { code: "BAD_REQUEST", message: "planId is required" } }, 400);
      }
      try {
        const data = await activateFreeSubscription(env.DB, auth.identity!, body.planId);
        return jsonResponse({ data }, 201);
      } catch (error) {
        if (error instanceof SubscriptionAccessError) return jsonResponse({ error: { code: error.code, message: error.message } }, error.status);
        return jsonResponse({ error: { code: "SUBSCRIPTION_ACTIVATION_FAILED", message: "Subscription could not be activated" } }, 503);
      }
    }

    const customerContentMatch = /^\/content\/([a-zA-Z0-9_-]+)$/.exec(pathname);
    if (request.method === "GET" && customerContentMatch) {
      const auth = await requireIdentity(request, env);
      if (auth.response) return auth.response;
      if (!env.DB) return jsonResponse({ error: { code: "DATABASE_UNAVAILABLE", message: "Service temporarily unavailable" } }, 503);
      try {
        const data = await listCustomerContent(env.DB, auth.identity!, customerContentMatch[1]);
        return jsonResponse({ data });
      } catch (error) {
        if (error instanceof CustomerContentError) {
          return jsonResponse({ error: { code: error.code, message: error.message } }, error.status);
        }
        return jsonResponse({ error: { code: "CUSTOMER_CONTENT_ERROR", message: "Content request could not be completed" } }, 503);
      }
    }

    const catalogMediaMatch = /^\/admin\/(services|categories)\/([^/]+)\/media$/.exec(pathname);
    if (catalogMediaMatch && request.method === "GET") {
      const auth = await requireIdentity(request, env);
      if (auth.response) return auth.response;
      if (!env.DB || !env.DOCUMENTS) return jsonResponse({ error: { code: "MEDIA_STORAGE_UNAVAILABLE", message: "Media service temporarily unavailable" } }, 503);
      let recordId: string;
      try { recordId = decodeURIComponent(catalogMediaMatch[2]); } catch { return jsonResponse({ error: { code: "BAD_REQUEST", message: "Invalid catalog record ID" } }, 400); }
      const storageKey = url.searchParams.get("key") ?? "";
      try {
        const result = await downloadCatalogMedia(env.DB, env.DOCUMENTS, auth.identity!, catalogMediaMatch[1] as "services" | "categories", recordId, storageKey);
        return new Response(result.object.body, {
          status: 200,
          headers: {
            "content-type": result.contentType,
            "content-disposition": `attachment; filename="${result.fileName}"`,
            "cache-control": "private, no-store",
            "x-content-type-options": "nosniff"
          }
        });
      } catch (error) {
        if (error instanceof CatalogMediaError) return jsonResponse({ error: { code: error.code, message: error.message } }, error.status);
        return jsonResponse({ error: { code: "MEDIA_DOWNLOAD_FAILED", message: "Media could not be retrieved" } }, 503);
      }
    }
    if (catalogMediaMatch && request.method === "PUT") {
      const auth = await requireIdentity(request, env);
      if (auth.response) return auth.response;
      if (!env.DB || !env.DOCUMENTS) {
        return jsonResponse({ error: { code: "MEDIA_STORAGE_UNAVAILABLE", message: "Media service temporarily unavailable" } }, 503);
      }
      let recordId: string;
      try { recordId = decodeURIComponent(catalogMediaMatch[2]); }
      catch {
        return jsonResponse({ error: { code: "BAD_REQUEST", message: "Invalid catalog record ID" } }, 400);
      }
      const declaredSize = Number(request.headers.get("content-length") ?? "0");
      if (!Number.isSafeInteger(declaredSize) || declaredSize < 1 || declaredSize > 10 * 1024 * 1024) {
        return jsonResponse({ error: { code: "FILE_SIZE_INVALID", message: "File must be between 1 byte and 10 MB" } }, 413);
      }
      try {
        const bytes = await request.arrayBuffer();
        if (bytes.byteLength !== declaredSize) {
          return jsonResponse({ error: { code: "FILE_SIZE_MISMATCH", message: "Uploaded file size does not match Content-Length" } }, 400);
        }
        const kind = catalogMediaMatch[1] as "services" | "categories";
        const data = await uploadCatalogMedia(
          env.DB, env.DOCUMENTS, auth.identity!, kind, recordId,
          request.headers.get("content-type") ?? "", bytes
        );
        return jsonResponse({ data }, 201);
      } catch (error) {
        if (error instanceof CatalogMediaError) {
          return jsonResponse({ error: { code: error.code, message: error.message } }, error.status);
        }
        return jsonResponse({ error: { code: "MEDIA_UPLOAD_FAILED", message: "Media could not be stored" } }, 503);
      }
    }

    const catalogMatch = /^\/admin\/(services|categories)(?:\/([^/]+))?$/.exec(pathname);
    if (catalogMatch) {
      const auth = await requireIdentity(request, env);
      if (auth.response) return auth.response;
      if (!env.DB) {
        return jsonResponse(
          { error: { code: "DATABASE_UNAVAILABLE", message: "Service temporarily unavailable" } },
          503
        );
      }
      const kind = catalogMatch[1] as "services" | "categories";
      try {
        if (request.method === "GET" && !catalogMatch[2]) {
          const data = await listCatalog(env.DB, auth.identity!, kind);
          return jsonResponse({ data });
        }
        if (request.method === "PUT" && catalogMatch[2]) {
          let recordId: string;
          try { recordId = decodeURIComponent(catalogMatch[2]); }
          catch {
            return jsonResponse({ error: { code: "BAD_REQUEST", message: "Invalid catalog record ID" } }, 400);
          }
          const body = await readJsonBody(request);
          if (!body) {
            return jsonResponse({ error: { code: "BAD_REQUEST", message: "A JSON object is required" } }, 400);
          }
          const data = await saveCatalogRecord(env.DB, auth.identity!, kind, recordId, body);
          return jsonResponse({ data });
        }
        return jsonResponse(
          { error: { code: "METHOD_NOT_ALLOWED", message: "Method not allowed for catalog route" } },
          405
        );
      } catch (error) {
        if (error instanceof CatalogAccessError) {
          return jsonResponse({ error: { code: error.code, message: error.message } }, error.status);
        }
        return jsonResponse(
          { error: { code: "CATALOG_SERVICE_ERROR", message: "Catalog request could not be completed" } },
          503
        );
      }
    }

    if (pathname === "/admin/manager-operators") {
      const auth = await requireIdentity(request, env);
      if (auth.response) return auth.response;
      if (!env.DB) return jsonResponse({ error: { code: "DATABASE_UNAVAILABLE", message: "Service temporarily unavailable" } }, 503);
      try {
        if (request.method === "GET") {
          const data = await listManagerOperatorInvites(env.DB, auth.identity!);
          return jsonResponse({ data });
        }
        if (request.method === "POST") {
          const body = await readJsonBody(request);
          if (!body || typeof body.name !== "string" || typeof body.phone !== "string" || typeof body.email !== "string") {
            return jsonResponse({ error: { code: "BAD_REQUEST", message: "नाव, मोबाईल नंबर आणि Gmail ID आवश्यक आहेत." } }, 400);
          }
          const data = await createManagerOperatorInvite(env.DB, auth.identity!, {
            name: body.name, phone: body.phone, email: body.email
          });
          return jsonResponse({ data }, 201);
        }
        return jsonResponse({ error: { code: "METHOD_NOT_ALLOWED", message: "Method not allowed" } }, 405);
      } catch (error) {
        if (error instanceof ManagerOperatorInviteError) {
          return jsonResponse({ error: { code: error.code, message: error.message } }, error.status);
        }
        return jsonResponse({ error: { code: "MANAGER_DIRECTORY_ERROR", message: "Manager/Operator माहिती सेव्ह करता आली नाही." } }, 503);
      }
    }

    if (request.method === "GET" && pathname === "/manager-operators") {
      const auth = await requireIdentity(request, env);
      if (auth.response) return auth.response;
      if (!env.DB) {
        return jsonResponse(
          { error: { code: "DATABASE_UNAVAILABLE", message: "Service temporarily unavailable" } },
          503
        );
      }
      try {
        const data = await listManagerOperators(env.DB, auth.identity!);
        return jsonResponse({ data });
      } catch (error) {
        if (error instanceof ManagerDirectoryAccessError) {
          return jsonResponse(
            { error: { code: error.code, message: "Manager/Operator directory access denied" } },
            error.status
          );
        }
        return jsonResponse(
          { error: { code: "DATABASE_UNAVAILABLE", message: "Service temporarily unavailable" } },
          503
        );
      }
    }

    const customerCatalogMatch = /^\/catalog\/(services|categories)$/.exec(pathname);
    if (customerCatalogMatch && request.method === "GET") {
      const auth = await requireIdentity(request, env);
      if (auth.response) return auth.response;
      if (!env.DB) return jsonResponse({ error: { code: "DATABASE_UNAVAILABLE", message: "Service temporarily unavailable" } }, 503);
      try {
        const data = await listCustomerCatalog(
          env.DB, auth.identity!, customerCatalogMatch[1] as "services" | "categories"
        );
        return jsonResponse({ data });
      } catch (error) {
        if (error instanceof CustomerCatalogError) {
          return jsonResponse({ error: { code: error.code, message: error.message } }, error.status);
        }
        return jsonResponse({ error: { code: "CUSTOMER_CATALOG_ERROR", message: "Catalog request could not be completed" } }, 503);
      }
    }

    if (request.method === "POST" && pathname === "/applications") {
      const auth = await requireIdentity(request, env);
      if (auth.response) return auth.response;
      if (!env.DB) return jsonResponse({ error: { code: "DATABASE_UNAVAILABLE", message: "Service temporarily unavailable" } }, 503);
      const body = await readJsonBody(request);
      if (!body || typeof body.serviceId !== "string" || !Array.isArray(body.formData)) {
        return jsonResponse({ error: { code: "BAD_REQUEST", message: "serviceId and formData are required" } }, 400);
      }
      try {
        const data = await createCustomerApplication(env.DB, auth.identity!, {
          serviceId: body.serviceId,
          formData: body.formData
        });
        return jsonResponse({ data }, 201);
      } catch (error) {
        if (error instanceof CustomerCatalogError) {
          return jsonResponse({ error: { code: error.code, message: error.message } }, error.status);
        }
        return jsonResponse({ error: { code: "APPLICATION_CREATE_FAILED", message: "Application could not be created" } }, 503);
      }
    }

    if (request.method === "GET" && pathname === "/applications") {
      const auth = await requireIdentity(request, env);
      if (auth.response) return auth.response;
      if (!env.DB) {
        return jsonResponse(
          { error: { code: "DATABASE_UNAVAILABLE", message: "Service temporarily unavailable" } },
          503
        );
      }
      try {
        const applications = await listApplications(env.DB, auth.identity!);
        return jsonResponse({ data: applications });
      } catch (error) {
        if (error instanceof ApplicationAccessError) {
          return jsonResponse(
            { error: { code: "FORBIDDEN", message: "Application access denied" } },
            403
          );
        }
        return jsonResponse(
          { error: { code: "DATABASE_UNAVAILABLE", message: "Service temporarily unavailable" } },
          503
        );
      }
    }

    if (pathname === "/notifications" && request.method === "GET") {
      const auth = await requireIdentity(request, env);
      if (auth.response) return auth.response;
      if (!env.DB) {
        return jsonResponse(
          { error: { code: "DATABASE_UNAVAILABLE", message: "Service temporarily unavailable" } },
          503
        );
      }
      const rawLimit = Number(url.searchParams.get("limit") ?? "50");
      try {
        const data = await listNotifications(env.DB, auth.identity!, rawLimit);
        return jsonResponse({ data });
      } catch {
        return jsonResponse(
          { error: { code: "DATABASE_UNAVAILABLE", message: "Service temporarily unavailable" } },
          503
        );
      }
    }

    const notificationReadMatch = /^\/notifications\/([^/]+)\/read$/.exec(pathname);
    if (notificationReadMatch && request.method === "PATCH") {
      const auth = await requireIdentity(request, env);
      if (auth.response) return auth.response;
      if (!env.DB) {
        return jsonResponse(
          { error: { code: "DATABASE_UNAVAILABLE", message: "Service temporarily unavailable" } },
          503
        );
      }
      let notificationId: string;
      try {
        notificationId = decodeURIComponent(notificationReadMatch[1]);
      } catch {
        return jsonResponse(
          { error: { code: "BAD_REQUEST", message: "Invalid notification ID" } },
          400
        );
      }
      try {
        const data = await markNotificationRead(env.DB, auth.identity!, notificationId);
        return jsonResponse({ data });
      } catch (error) {
        if (error instanceof NotificationAccessError) {
          return jsonResponse(
            { error: { code: error.code, message: error.message } },
            error.status
          );
        }
        return jsonResponse(
          { error: { code: "DATABASE_UNAVAILABLE", message: "Service temporarily unavailable" } },
          503
        );
      }
    }

    const resubmissionSubmitMatch = /^\/applications\/([^/]+)\/resubmission-requests\/([^/]+)\/submit$/.exec(pathname);
    const resubmissionCollectionMatch = /^\/applications\/([^/]+)\/resubmission-requests$/.exec(pathname);
    if (resubmissionSubmitMatch || resubmissionCollectionMatch) {
      const auth = await requireIdentity(request, env);
      if (auth.response) return auth.response;
      if (!env.DB) return jsonResponse({ error: { code: "DATABASE_UNAVAILABLE", message: "Service temporarily unavailable" } }, 503);
      let applicationId: string;
      let requestId: string | undefined;
      try {
        applicationId = decodeURIComponent((resubmissionSubmitMatch ?? resubmissionCollectionMatch)![1]);
        if (resubmissionSubmitMatch) requestId = decodeURIComponent(resubmissionSubmitMatch[2]);
      } catch {
        return jsonResponse({ error: { code: "BAD_REQUEST", message: "Invalid application or request ID" } }, 400);
      }
      try {
        if (request.method === "GET" && resubmissionCollectionMatch) {
          return jsonResponse({ data: await listResubmissionRequests(env.DB, auth.identity!, applicationId) });
        }
        if (request.method === "POST" && resubmissionCollectionMatch) {
          const body = await readJsonBody(request);
          if (!body || !Array.isArray(body.missingItems)) {
            return jsonResponse({ error: { code: "BAD_REQUEST", message: "missingItems array is required" } }, 400);
          }
          const data = await requestApplicationResubmission(env.DB, auth.identity!, applicationId, body.missingItems, body.note);
          return jsonResponse({ data }, 201);
        }
        if (request.method === "POST" && resubmissionSubmitMatch && requestId) {
          const data = await submitApplicationResubmission(env.DB, auth.identity!, applicationId, requestId, (await readJsonBody(request))?.responseText);
          return jsonResponse({ data });
        }
        return jsonResponse({ error: { code: "METHOD_NOT_ALLOWED", message: "Method not allowed for resubmission route" } }, 405);
      } catch (error) {
        if (error instanceof ApplicationMutationError) return mutationErrorResponse(error);
        return jsonResponse({ error: { code: "RESUBMISSION_SERVICE_ERROR", message: "Resubmission request could not be completed" } }, 503);
      }
    }

    const applicationMatch = /^\/applications\/([^/]+)(?:\/documents(?:\/([^/]+))?)?$/.exec(pathname);
    if (applicationMatch) {
      const auth = await requireIdentity(request, env);
      if (auth.response) return auth.response;
      if (!env.DB) {
        return jsonResponse(
          { error: { code: "DATABASE_UNAVAILABLE", message: "Service temporarily unavailable" } },
          503
        );
      }

      let applicationId: string;
      try {
        applicationId = decodeURIComponent(applicationMatch[1]);
      } catch {
        return jsonResponse(
          { error: { code: "BAD_REQUEST", message: "Invalid application ID" } },
          400
        );
      }

      if (pathname.endsWith("/documents") && (request.method === "GET" || request.method === "POST")) {
        if (!env.DOCUMENTS) {
          return jsonResponse({ error: { code: "DOCUMENT_STORAGE_UNAVAILABLE", message: "Document service temporarily unavailable" } }, 503);
        }
        if (request.method === "GET") {
          try {
            const documents = await listApplicationDocuments(env.DB, env.DOCUMENTS, auth.identity!, applicationId);
            return jsonResponse({ data: documents });
          } catch (error) {
            if (error instanceof DocumentAccessError) return jsonResponse({ error: { code: error.code, message: error.message } }, error.status);
            return jsonResponse({ error: { code: "DOCUMENT_SERVICE_ERROR", message: "Document request could not be completed" } }, 503);
          }
        }
        const declaredSize = Number(request.headers.get("content-length") ?? "0");
        if (!Number.isSafeInteger(declaredSize) || declaredSize <= 0 || declaredSize > 15 * 1024 * 1024) {
          return jsonResponse({ error: { code: "FILE_SIZE_INVALID", message: "File must be between 1 byte and 15 MB" } }, 413);
        }
        const fileName = request.headers.get("x-file-name") ?? "document";
        const documentKind = request.headers.get("x-document-kind") ?? "customer_upload";
        const contentType = (request.headers.get("content-type") ?? "").split(";")[0].trim().toLowerCase();
        try {
          const bytes = await request.arrayBuffer();
          if (bytes.byteLength !== declaredSize) return jsonResponse({ error: { code: "FILE_SIZE_MISMATCH", message: "Uploaded file size does not match Content-Length" } }, 400);
          const result = await createApplicationDocument(env.DB, env.DOCUMENTS, auth.identity!, applicationId, { name: fileName, type: contentType, size: bytes.byteLength, arrayBuffer: async () => bytes }, documentKind);
          return jsonResponse({ data: result }, 201);
        } catch (error) {
          if (error instanceof DocumentAccessError) return jsonResponse({ error: { code: error.code, message: error.message } }, error.status);
          return jsonResponse({ error: { code: "DOCUMENT_SERVICE_ERROR", message: "Document could not be stored" } }, 503);
        }
      }

      const documentMatch = /^\/applications\/[^/]+\/documents\/([^/]+)$/.exec(pathname);
      if (request.method === "GET" && documentMatch) {
        if (!env.DOCUMENTS) return jsonResponse({ error: { code: "DOCUMENT_STORAGE_UNAVAILABLE", message: "Document service temporarily unavailable" } }, 503);
        let documentId: string;
        try { documentId = decodeURIComponent(documentMatch[1]); }
        catch { return jsonResponse({ error: { code: "BAD_REQUEST", message: "Invalid document ID" } }, 400); }
        try {
          const result = await getApplicationDocument(env.DB, env.DOCUMENTS, auth.identity!, applicationId, documentId);
          const fileName = (result.metadata.originalName ?? "document").replace(/["\\\r\n]/g, "_");
          return new Response(result.object.body, { headers: {
            "content-type": result.metadata.contentType ?? "application/octet-stream",
            "content-length": String(result.object.size),
            "content-disposition": "attachment; filename=\"" + fileName + "\"",
            "cache-control": "private, no-store",
            "x-content-type-options": "nosniff"
          }});
        } catch (error) {
          if (error instanceof DocumentAccessError) return jsonResponse({ error: { code: error.code, message: error.message } }, error.status);
          return jsonResponse({ error: { code: "DOCUMENT_SERVICE_ERROR", message: "Document could not be retrieved" } }, 503);
        }
      }
      if (pathname.includes("/documents")) {
        return jsonResponse(
          { error: { code: "METHOD_NOT_ALLOWED", message: "Method not allowed for document route" } },
          405
        );
      }

      if (request.method === "PUT") {
        const body = await readJsonBody(request);
        const managerOperatorId = body?.managerOperatorId;
        if (typeof managerOperatorId !== "string" || managerOperatorId.length === 0) {
          return jsonResponse(
            { error: { code: "BAD_REQUEST", message: "managerOperatorId is required" } },
            400
          );
        }
        try {
          const result = await assignApplication(env.DB, auth.identity!, applicationId, managerOperatorId);
          return jsonResponse({ data: result });
        } catch (error) {
          if (error instanceof ApplicationMutationError) return mutationErrorResponse(error);
          return jsonResponse(
            { error: { code: "DATABASE_UNAVAILABLE", message: "Service temporarily unavailable" } },
            503
          );
        }
      }

      if (request.method === "PATCH") {
        const body = await readJsonBody(request);
        if (typeof body?.status !== "string") {
          return jsonResponse(
            { error: { code: "BAD_REQUEST", message: "status is required" } },
            400
          );
        }
        if (body.note !== undefined && typeof body.note !== "string") {
          return jsonResponse(
            { error: { code: "BAD_REQUEST", message: "note must be text" } },
            400
          );
        }
        try {
          const result = await transitionApplicationStatus(
            env.DB, auth.identity!, applicationId, body.status,
            typeof body.note === "string" ? body.note : undefined
          );
          return jsonResponse({ data: result });
        } catch (error) {
          if (error instanceof ApplicationMutationError) return mutationErrorResponse(error);
          return jsonResponse(
            { error: { code: "DATABASE_UNAVAILABLE", message: "Service temporarily unavailable" } },
            503
          );
        }
      }

      if (request.method === "GET") {
        try {
          const application = await getApplication(env.DB, auth.identity!, applicationId);
          if (!application) {
            return jsonResponse(
              { error: { code: "NOT_FOUND", message: "Application not found" } },
              404
            );
          }
          return jsonResponse({ data: application });
        } catch (error) {
          if (error instanceof ApplicationAccessError) {
            return jsonResponse(
              { error: { code: "FORBIDDEN", message: "Application access denied" } },
              403
            );
          }
          return jsonResponse(
            { error: { code: "DATABASE_UNAVAILABLE", message: "Service temporarily unavailable" } },
            503
          );
        }
      }
    }

    return jsonResponse(
      { error: { code: "NOT_FOUND", message: "Route not found" } },
      404
    );
  }
};

export default worker;
