# NiMo Staging Worker

This API is isolated from the production website, legacy API host and installed APKs.

## Implemented routes

| Method | Path | Behavior |
|---|---|---|
| GET | `/api/v1/health` | Public staging health |
| GET | `/api/v1/me` | Firebase ID token verification and active D1 roles |
| GET | `/api/v1/applications` | Role-scoped application list |
| GET | `/api/v1/applications/:id` | Role-scoped application detail |
| PUT | `/api/v1/applications/:id` | Admin assigns/reassigns a reviewed application to an active Manager/Operator |
| PATCH | `/api/v1/applications/:id` | Role-checked status transition with status/audit events |
| POST | `/api/v1/applications/:id/documents` | Authenticated binary upload to private R2 |
| GET | `/api/v1/applications/:id/documents` | Safe document metadata list; never exposes R2 object keys |
| GET | `/api/v1/applications/:id/documents/:documentId` | Authenticated document download streamed from private R2 |\n| GET | `/api/v1/subscriptions/me` | Customer-only current subscription and safe payment history |
| POST | `/api/v1/subscriptions/free-activate` | Activate a published, visible zero-price plan only; paid plans are rejected |
| GET | `/api/v1/notifications` | List only the signed-in user's in-app notifications |\n| PATCH | `/api/v1/notifications/:id/read` | Mark a notification read only for its recipient |

## Roles and document permissions

- `admin` and `super_admin`: read all application documents; upload admin attachments and generated output.
- `customer`: read documents only for their own applications; upload customer documents only while Pending or Correction Required.
- `manager_operator`: read and download documents only for currently assigned applications; upload manager attachments or generated output while Assigned or In Progress.
- `retailer`: denied until the retailer ownership model is explicitly confirmed.
- Manager/Operator cannot mark an application Completed. Admin reviews submitted work.
- Customer cannot list or download a `generated_output` document until D1 application `payment_status` is exactly `paid`. This is a server-side check; client payment callbacks are not trusted.

## Private file handling

- R2 is accessed only through the Worker's private bucket binding. No public URL or direct client R2 credential is created.
- Staging binding: `DOCUMENTS` → `nimo-staging-private-documents`. Keep Public Access disabled.
- The production bucket `nimo-private-documents` is not bound to this staging Worker.
- Only PDF, JPEG and PNG are accepted. The service checks the file signature as well as the declared MIME type.
- Upload limit: 15 MB per file. The HTTP request must provide a valid Content-Length.
- Original names are sanitized. Random object keys are stored in D1; API responses never reveal object keys.
- Uploads are audited. If D1 metadata insertion fails after the R2 write, the Worker attempts to delete the orphaned R2 object.
- Download responses use `private, no-store` and `X-Content-Type-Options: nosniff`.
- This is not malware scanning; files should still be handled cautiously by operators.

## Assignment and status rules

- Only Admin can assign/reassign; target must be an active `manager_operator`.
- Manager/Operator can move `assigned` → `in_progress` → `work_submitted`.
- Admin controls review, correction, rejection and completion.
- Admin completion records a deletion due date seven days later. Reopening clears that schedule. A daily 02:00 UTC scheduled task checks due applications and deletes source/temporary uploads only; it deliberately preserves `generated_output` certificates so paid customer downloads remain available. Reopened or no-longer-due applications are skipped.
- Status endpoints do not change payment state.

## Subscription ledger

- Apply `migrations/0002_subscriptions.sql` only to the dedicated `nimo-staging-db` after confirming the database selected in the Cloudflare dashboard. Do not apply it to production.
- The migration creates `customer_subscriptions` and `subscription_payment_events`; it does not alter the existing application `payments` table.
- Customers can read only their own active subscription and payment history. The API never accepts a client-supplied customer UID.
- A published, visible plan with a numeric price of exactly zero can be activated through the free-plan endpoint. Paid plans are rejected with `PAYMENT_REQUIRED`.
- The API does not currently create paid checkouts or write captured payment events. A paid subscription must not be activated until a chosen provider's signed webhook has verified the captured amount, currency, order, customer and idempotency key. No gateway/provider has been configured for this project yet.
- Wallet balances and transactions are separate and are not represented by the subscription ledger.

## Current limitations

- The staging R2 binding is configured in Wrangler, but bucket existence and Cloudflare-side binding have not been independently verified from this workspace.
- The staging D1 database ID is configured in `wrangler.toml` as binding `DB`. On 2026-12-30, the user applied the starter schema in the Cloudflare Console and verified the 11 application tables (`users`, `user_roles`, `services`, `categories`, `applications`, `application_documents`, `application_status_events`, `payments`, `notifications`, `audit_events`, `legacy_content`) in `nimo-staging-db`.
- No Worker has been deployed. Wrangler dry-run only bundles and validates code.
- No customer/Admin/Manager APK has been connected to these endpoints.
- No payment webhook or FCM push integration exists yet. The in-app notification read/list API is implemented, but notification creation from status changes and admin broadcast are not implemented yet. Scheduled seven-day source-document cleanup is implemented in code but not deployed or exercised against a real Cloudflare staging database/bucket.
- Legacy API, Firebase data, APKs, production website and DNS remain unchanged.

## Staging setup — next steps

1. Confirm in Cloudflare R2 that `nimo-staging-private-documents` exists and Public Access is disabled.
2. Create a separate D1 database named `nimo-staging-db`. Do not use production data or the production D1 database.
3. The staging D1 binding `DB` is already configured in `wrangler.toml` using the database ID supplied for `nimo-staging-db`.
4. The starter schema is already applied to `nimo-staging-db` through the Cloudflare Console and the expected 11 application tables were visible in the user's verification output. Do not re-run the schema against production. Before adding migrations, compare each change with the live staging schema.
5. Configure `FIREBASE_PROJECT_ID` and `FIREBASE_WEB_API_KEY` as Worker variables/secrets in Cloudflare; never commit secret values.
6. Deploy only to the generated `workers.dev` staging hostname after explicit review. Do not add a custom domain, production route or DNS record.

No Cloudflare database, secret or deployment has been created by this code change. Cloudflare usage can exceed free quotas; do not assume unlimited free operation.
