import { authenticate, AuthServiceUnavailableError } from "./auth";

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

const worker = {
  async fetch(request: Request, env: Env): Promise<Response> {
    const url = new URL(request.url);

    if (request.method === "GET" && url.pathname === "/health") {
      return jsonResponse({
        data: {
          status: "ok",
          environment: env.ENVIRONMENT ?? "staging"
        }
      });
    }

    if (request.method === "GET" && url.pathname === "/me") {
      try {
        const identity = await authenticate(request, env);
        if (!identity) {
          return jsonResponse(
            { error: { code: "UNAUTHORIZED", message: "Authentication required" } },
            401
          );
        }
        return jsonResponse({
          data: { uid: identity.uid, roles: identity.roles }
        });
      } catch (error) {
        if (error instanceof AuthServiceUnavailableError) {
          return jsonResponse(
            { error: { code: "AUTH_UNAVAILABLE", message: "Authentication service unavailable" } },
            503
          );
        }
        return jsonResponse(
          { error: { code: "INTERNAL_ERROR", message: "Request could not be completed" } },
          500
        );
      }
    }

    return jsonResponse(
      { error: { code: "NOT_FOUND", message: "Route not found" } },
      404
    );
  }
};

export default worker;
