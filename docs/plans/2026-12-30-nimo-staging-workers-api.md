# NiMo Staging Workers API Implementation Plan

> **For agentic workers:** Use the host's available task-by-task implementation workflow. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Build a testable Cloudflare Worker API foundation on the isolated migration branch, with Firebase token verification and D1-enforced application visibility, without touching production.

**Architecture:** A standalone TypeScript Worker under `cloudflare/worker` exposes a minimal health route and authenticated identity/application read routes. It verifies Firebase ID tokens through Firebase Identity Toolkit, loads active roles from D1, and scopes application queries by customer or assigned Manager/Operator. The Worker will be deployable only to a separate staging `workers.dev` hostname after Cloudflare resources and secrets are configured.

**Tech Stack:** Cloudflare Workers, TypeScript, D1, Vitest, GitHub Actions, Wrangler.

## Global Constraints

- Work only on `feature/cloudflare-data-migration`.
- Do not modify the legacy `nimo.himwater.org/api/v1` server, production DNS, the live website, or currently installed APKs.
- Do not create Cloudflare resources, deploy, import live data, or upgrade to a paid plan in this implementation phase.
- Firebase OTP and FCM remain unchanged.
- D1 stores application metadata; R2 remains private and stores files. Never expose public R2 URLs or credentials.
- Manager/Operator is one role and can see only currently assigned applications.
- Customer can see only their own applications; Admin can see all applications.
- Retailer access stays denied until retailer ownership rules are confirmed.
- Payment status must never be trusted from a client. No certificate download route may be enabled before server-side payment verification is implemented and tested.
- Keep Firebase data and the old server intact for rollback.
- Never commit API keys that are secret, service-account keys, payment secrets, R2 credentials, or customer data. Firebase Web API key is configured as an environment variable, not hardcoded.

---

### Task 1: Worker project scaffold and public health endpoint

**Files:**
- Create: `cloudflare/worker/package.json`
- Create: `cloudflare/worker/tsconfig.json`
- Create: `cloudflare/worker/wrangler.toml` (staging name only; no production route)
- Create: `cloudflare/worker/src/index.ts`
- Create: `cloudflare/worker/test/health.test.ts`
- Create: `.github/workflows/nimo-worker-checks.yml`

**Interfaces:**
- Worker entry point: `export default { fetch(request: Request, env: Env): Promise<Response> }`.
- `GET /health` returns HTTP 200 with `{ "data": { "status": "ok", "environment": "staging" } }`; it reveals no resource IDs, secrets, or database contents.
- Initial `Env` contains D1 binding `DB`, `FIREBASE_PROJECT_ID`, and `FIREBASE_WEB_API_KEY`. R2 binding is added only when document routes are implemented.

- [ ] **Step 1: Add focused failing tests**
  - Assert `GET /health` returns 200, JSON content type, and the exact status/environment fields.
  - Assert an unknown path returns 404 and does not expose stack traces.

- [ ] **Step 2: Verify the relevant failure**
  - Run: `cd cloudflare/worker && npm install && npm test`
  - Expected: the tests fail because the Worker route implementation is absent, not because of dependency or test-runner setup.

- [ ] **Step 3: Implement the minimum behavior**
  - Add a TypeScript Worker entry point with explicit route dispatch, JSON response helpers, and a generic 404 response.
  - Keep `wrangler.toml` bound to a staging-only Worker name; do not include a custom domain or production route.
  - Add a GitHub Actions workflow that runs the Worker tests and TypeScript check on pushes and pull requests affecting Worker files.

- [ ] **Step 4: Verify the focused pass**
  - Run: `cd cloudflare/worker && npm test && npm run typecheck`
  - Expected: all health/router tests pass and TypeScript exits with code 0.

- [ ] **Step 5: Run the affected integration check**
  - Run: `cd cloudflare/worker && npx wrangler deploy --dry-run`
  - Expected: Wrangler bundles the Worker without deploying it. This command must not create or modify Cloudflare resources.

- [ ] **Step 6: Commit the passing deliverable**
  - Commit message: `feat: scaffold NiMo staging Worker`.

### Task 2: Firebase token verification and D1 role resolution

**Files:**
- Modify: `cloudflare/worker/src/index.ts`
- Create: `cloudflare/worker/src/auth.ts`
- Create: `cloudflare/worker/test/auth.test.ts`

**Interfaces:**
- `authenticate(request: Request, env: Env): Promise<AuthContext | null>`.
- `AuthContext = { uid: string; roles: string[] }`.
- `Env.FIREBASE_PROJECT_ID` and `Env.FIREBASE_WEB_API_KEY` are required for protected routes.
- Firebase Identity Toolkit `accounts:lookup` verifies the supplied ID token; D1 supplies active roles for the verified UID.

- [ ] **Step 1: Add focused failing tests**
  - Missing Bearer token returns unauthenticated.
  - Invalid/expired/wrong-project token response is rejected.
  - A valid token response maps the Firebase local UID to only active D1 roles.
  - Firebase lookup network failure returns a generic 503 and does not reveal token or API key.

- [ ] **Step 2: Verify the relevant failure**
  - Run: `cd cloudflare/worker && npm test -- auth.test.ts`
  - Expected: auth behavior tests fail on the missing implementation.

- [ ] **Step 3: Implement the minimum behavior**
  - Call Firebase Identity Toolkit using the ID token and configured Web API key.
  - Require exactly one returned user with a non-empty local UID.
  - Read active roles using a parameterized D1 query.
  - Never accept UID or role from request JSON, query parameters, or headers other than the verified Bearer token.
  - Do not log bearer tokens, API keys, phone numbers, or email addresses.

- [ ] **Step 4: Verify the focused pass**
  - Run: `cd cloudflare/worker && npm test -- auth.test.ts`
  - Expected: all authentication tests pass.

- [ ] **Step 5: Run the affected integration check**
  - Run: `cd cloudflare/worker && npm test && npm run typecheck`
  - Expected: all Worker tests pass and TypeScript exits with code 0.

- [ ] **Step 6: Commit the passing deliverable**
  - Commit message: `feat: verify Firebase identity for staging API`.

### Task 3: D1-backed application read routes with role isolation

**Files:**
- Modify: `cloudflare/worker/src/index.ts`
- Create: `cloudflare/worker/src/applications.ts`
- Create: `cloudflare/worker/test/applications.test.ts`

**Interfaces:**
- `GET /me`: authenticated; returns verified UID and active roles.
- `GET /applications`: role-scoped list.
- `GET /applications/:id`: one authorized application.
- D1 binding uses prepared statements with bound parameters and returns only application fields needed by the API.

- [ ] **Step 1: Add focused failing tests**
  - Customer list query includes only rows where `customer_id` equals the verified UID.
  - Manager/Operator list query includes only rows where `manager_operator_id` equals the verified UID.
  - Admin and super_admin can list all applications.
  - Retailer receives 403 until retailer ownership rules are approved.
  - Customer cannot fetch another customer's application by ID.
  - Manager/Operator cannot fetch an unassigned application by ID.
  - Missing role and deactivated account are denied.

- [ ] **Step 2: Verify the relevant failure**
  - Run: `cd cloudflare/worker && npm test -- applications.test.ts`
  - Expected: application authorization tests fail because the read routes are not implemented.

- [ ] **Step 3: Implement the minimum behavior**
  - Use D1 prepared statements and parameter binding only.
  - Enforce application ownership/assignment on both list and detail routes.
  - Return 404 for inaccessible application IDs to avoid confirming another user's records.
  - Reject retailer requests explicitly; do not infer retailer permissions from legacy fields.
  - Do not include R2 object keys or internal metadata in list responses.

- [ ] **Step 4: Verify the focused pass**
  - Run: `cd cloudflare/worker && npm test -- applications.test.ts`
  - Expected: all ownership/assignment tests pass.

- [ ] **Step 5: Run the affected integration check**
  - Run: `cd cloudflare/worker && npm test && npm run typecheck && npx wrangler deploy --dry-run`
  - Expected: tests and typecheck pass; dry-run bundles without deployment.

- [ ] **Step 6: Commit the passing deliverable**
  - Commit message: `feat: scope NiMo application reads by role`.

### Task 4: Staging configuration and operator documentation

**Files:**
- Modify: `cloudflare/worker/wrangler.toml`
- Create: `cloudflare/worker/README.md`
- Modify: `cloudflare/README.md`

**Interfaces:**
- Documented staging configuration variables: `FIREBASE_PROJECT_ID`, `FIREBASE_WEB_API_KEY`; D1 binding name `DB`.
- Wrangler staging deployment target: `nimo-staging-api` on `workers.dev`, with no custom domain or production route.

- [ ] **Step 1: Add focused documentation checks**
  - Add a small test asserting the Wrangler config names the staging Worker and has no custom-domain route or production route.
  - Add a test that README instructions do not request committing secrets.

- [ ] **Step 2: Verify the relevant failure**
  - Run: `cd cloudflare/worker && npm test -- config.test.ts`
  - Expected: config checks fail until the staging config/docs are added.

- [ ] **Step 3: Implement the minimum behavior**
  - Document how to create a separate staging D1 database, bind the existing private R2 bucket only when needed, configure Worker variables/secrets through Cloudflare dashboard, and deploy only after owner review.
  - Explain that no live customer data should be used in staging.
  - State clearly that no resource is created by committing these files.

- [ ] **Step 4: Verify the focused pass**
  - Run: `cd cloudflare/worker && npm test -- config.test.ts`
  - Expected: config and documentation checks pass.

- [ ] **Step 5: Run the affected integration check**
  - Run: `cd cloudflare/worker && npm test && npm run typecheck && npx wrangler deploy --dry-run`
  - Expected: all tests pass, TypeScript passes, Wrangler dry-run succeeds without deployment.

- [ ] **Step 6: Commit the passing deliverable**
  - Commit message: `docs: document NiMo staging Worker setup`.

## Unresolved product decisions

1. Retailer ownership: whether a retailer can see only applications created by that retailer, applications for linked customers, or another explicitly defined set. Retailer routes remain denied until this is decided.
2. Deliverable retention: whether the final certificate/card must remain downloadable indefinitely, for a fixed period, or under another policy after the seven-day original-document deletion window.
3. Admin and Manager/Operator source repositories and their exact legacy API request/response contracts. The existing APK inspection reports do not provide enough source-level detail to safely migrate these apps.
4. Whether staging should use a separate, sanitized test Firebase project or the existing Firebase project with dedicated test accounts. No real customer data should be copied into staging either way.
