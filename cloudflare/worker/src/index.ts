export interface Env {
  DB: D1Database;
  FIREBASE_PROJECT_ID: string;
  FIREBASE_WEB_API_KEY: string;
}

const worker = {
  async fetch(_request: Request, _env: Env): Promise<Response> {
    return new Response(
      JSON.stringify({ error: { code: "NOT_IMPLEMENTED", message: "Route not implemented" } }),
      { status: 501, headers: { "content-type": "application/json; charset=utf-8" } }
    );
  }
};

export default worker;