# NiMo Staging Worker

This is the first API foundation for the NiMo Cloudflare migration. It is isolated from the production website, existing API host, and installed APKs.

## Implemented routes

| Method | Path | Behavior |
|---|---|---|
| GET | `/api/v1/health` | Public minimal staging health response |
| GET | `/api/v1/me` | Verifies Firebase ID token and returns verified UID plus active D1 roles |
| GET | `/api/v1/applications` | Lists only applications allowed by the verified role |
| GET | `/api/v1/applications/:id` | Reads one application only when the caller owns it, is its current assignee, or is Admin |\n| PUT | `/api/v1/applications/:id` | Admin assigns/reassigns a reviewed application to an active Manager/Operator |\n| PATCH | `/api/v1/applications/:id` | Role-checked status transition with status and audit events |

Role behavior:
- `admin` and `super_admin`: all application records.
- `customer`: records where `customer_id` matches the verified Firebase UID.
- `manager_operator`: records where `manager_operator_id` matches the verified Firebase UID.
- `retailer`: denied until the retailer ownership model is explicitly confirmed.
- Missing or inactive roles: denied.

Application responses use an allowlist of safe metadata fields. R2 object keys and private document metadata are not returned.

## Current limitations

- No D1 database has been created or bound yet. The Worker code expects a D1 binding named `DB` for protected routes.
- No R2 binding or document upload/download route is implemented yet.
- Assignment, status transitions, payments, webhooks, notifications and retention scheduling are not implemented yet.
- No Worker has been deployed. `wrangler deploy --dry-run` only bundles the code and does not publish it.
- The legacy API, Firebase data, current APKs, production website and DNS remain unchanged.

Until the staging D1 database and Firebase configuration are bound, `/api/v1/health` can respond but protected routes will return a service-unavailable response.

## Local checks

From this directory:

```bash
npm install
npm test
npm run typecheck
npx wrangler deploy --dry-run
```

The GitHub Actions workflow `.github/workflows/nimo-worker-checks.yml` runs the same test, type-check and dry-run checks on changes to this Worker.

## Staging setup — not yet executed

Only after reviewing the code and confirming the Cloudflare account:

1. Create a new, separate staging D1 database:

   ```bash
   npx wrangler d1 create nimo-staging-db
   ```

2. Add the returned database ID to a `[[d1_databases]]` binding named `DB` in the staging Wrangler configuration. Do not point this binding at a production database.
3. Review `../d1/0001_initial_schema.sql` against the actual Customer, Admin and Manager/Operator data model before applying it to staging.
4. Apply the reviewed schema only to the new staging database:

   ```bash
   npx wrangler d1 execute nimo-staging-db --remote --file ../d1/0001_initial_schema.sql
   ```

5. Configure `FIREBASE_PROJECT_ID` as a Worker variable and `FIREBASE_WEB_API_KEY` as a Worker secret through Cloudflare/Wrangler. Never commit secrets or paste credentials into GitHub source, Flutter code or chat.
6. Deploy only to the generated `workers.dev` staging hostname after explicit review. Do not add a custom domain, production route or DNS record.

The Firebase Web API key is a project configuration value, not a service-account credential. It is still kept out of source code to make environment separation straightforward.

## Security requirements

- All protected routes require a Firebase Bearer ID token.
- Token verification is delegated to Firebase Identity Toolkit `accounts:lookup` using the configured project Web API key; D1 role lookup uses the verified local UID.
- Never accept a UID, role, assignment or payment state from client-supplied JSON as authoritative.
- Use parameterized D1 statements.
- Keep the R2 bucket private when document routes are added. Store object keys only; do not create public URLs.
- Do not add service-account keys, R2 credentials, Razorpay secrets, user tokens, customer documents or production exports to this repository.
- Never treat a client-side Razorpay callback as proof of captured payment.
- Keep the old server and Firebase data intact until all three apps pass end-to-end testing and a separate cutover is approved.
