import { authenticate, AuthServiceUnavailableError } from "./auth";
import { ApplicationAccessError, getApplication, listApplications } from "./applications";
import { ApplicationMutationError, assignApplication } from "./assignments";
import { transitionApplicationStatus } from "./status";

export interface Env {
  DB?: D1Database;
  FIREBASE_PROJECT_ID?: string;
  FIREBASE_WEB_API_KEY?: string;
  ENVIRONMENT?: string;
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

    const applicationMatch = /^\/applications\/([^/]+)$/.exec(pathname);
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
