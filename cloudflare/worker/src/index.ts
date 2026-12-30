export interface Env {
  DB?: D1Database;
  FIREBASE_PROJECT_ID?: string;
  FIREBASE_WEB_API_KEY?: string;
  ENVIRONMENT?: string;
}

function jsonResponse(
  body: unknown,
  status = 200
): Response {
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

    return jsonResponse(
      { error: { code: "NOT_FOUND", message: "Route not found" } },
      404
    );
  }
};

export default worker;
