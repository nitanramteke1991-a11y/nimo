# NiMo Workers API — Staging Design

**Status:** Proposed design for owner review  
**Branch:** `feature/cloudflare-data-migration`  
**Date:** 2026-12-30  
**Scope:** Design only. No Worker implementation, Cloudflare resource creation, production changes, or secrets.

## 1. Goal and safety boundary

Build a separate staging API on a Cloudflare `workers.dev` hostname. It must run alongside the existing `nimo.himwater.org/api/v1` service. The legacy server remains untouched until the new API and all three apps have passed end-to-end tests and the owner explicitly approves a cutover.

The first migration phase moves application metadata to D1 and private files to the existing private R2 bucket `nimo-private-documents`. Firebase Authentication (OTP) and Firebase Cloud Messaging (FCM) remain in place initially. Firebase data is retained as the rollback source.

No DNS changes, production app changes, Firebase deletion, Firebase rule changes, paid Cloudflare upgrades, or production deployments are included in this phase.

## 2. Target architecture

```text
Customer / Admin / Manager-Operator Flutter apps
                    |
          Firebase OTP sign-in
                    |
       Firebase ID token (Bearer)
                    |
        NiMo Staging Cloudflare Worker
             /              \
          D1 binding       Private R2 binding
       application data   private documents
             |
      payment provider webhook
      (signature verified server-side)

FCM remains the push delivery channel in phase 1.
```

The Worker is the only trusted application API for D1 and R2. Flutter apps must not connect directly to D1 or R2 and must not contain Cloudflare or payment-provider secrets.

## 3. Staging environment

- Worker name: `nimo-staging-api`.
- Hostname: Cloudflare-generated `workers.dev` hostname.
- Bindings: a newly created staging D1 database and the existing private R2 bucket, after owner confirms the exact account resources.
- Secrets/configuration: Firebase project ID and other non-secret environment identifiers as vars; private keys and webhook secrets only as Worker secrets.
- No custom domain or production DNS route in this stage.
- Staging must use test accounts and sanitized test records, not live customer documents.

The D1 schema in `cloudflare/d1/0001_initial_schema.sql` is a starter schema, not yet approved as a production migration. Reconcile it with all three app codebases and a verified Firestore export before applying it to any live database.

## 4. Authentication and authorization

1. Every protected request carries a Firebase ID token in the Authorization Bearer header.
2. Worker verifies token signature, issuer, audience, expiry and subject against the configured Firebase project. Reject invalid, expired or wrong-project tokens.
3. Resolve active account roles from D1 using the verified Firebase UID. Never accept role, UID, ownership, assignment, payment status or price from client-supplied JSON as authoritative.
4. Apply authorization on every request and every referenced application/document.
5. Roles:
   - `customer`: read own application and own permitted output only.
   - `retailer`: create applications and read only records allowed by the final retailer ownership model. This model must be confirmed before enabling retailer routes.
   - `admin`: manage all applications, documents, assignments and status.
   - `manager_operator`: read and work only on applications currently assigned to that account.
   - `super_admin`: restricted operational administration; exact powers to be defined before implementation.
6. Manager/Operator is one combined role. Only Admin assigns applications to it.
7. Deny by default. Return no cross-customer or cross-assignee information in error messages.

## 5. Initial API contract

All paths are under `/api/v1`. JSON responses use a consistent envelope:
- Success: `{ "data": ..., "requestId": "..." }`
- Error: `{ "error": { "code": "...", "message": "..." }, "requestId": "..." }`

Proposed routes:

| Method and path | Access | Purpose |
|---|---|---|
| `GET /health` | Public, minimal | Staging liveness only; no secrets or database details |
| `GET /me` | Any authenticated role | Verified UID and active role summary |
| `GET /applications` | Role-scoped | Customer's own; Manager/Operator's assigned; Admin's all; retailer only after ownership rules confirmed |
| `POST /applications` | Customer/Retailer | Create an application with server-derived creator identity |
| `GET /applications/:id` | Owner, current assignee, Admin | Read one authorized application |
| `POST /applications/:id/documents` | Owner, current assignee, Admin | Upload file through Worker to private R2 after validation |
| `GET /applications/:id/documents/:documentId` | Owner, current assignee, Admin | Authorized streamed download; no public object URL |
| `POST /applications/:id/assign` | Admin only | Assign/reassign Manager/Operator and record audit event |
| `PATCH /applications/:id/status` | Admin; Manager/Operator for allowed work states | Validated state transition with event and audit record |
| `POST /applications/:id/payment/order` | Customer, own application | Create payment order server-side using D1 amount |
| `POST /payments/webhook` | Payment provider only | Verify provider signature and idempotently record payment |
| `GET /applications/:id/download` | Customer owner after verified payment | Deliver eligible final output only after server-side payment verification |

Exact route payloads, pagination, status enum and document size/type limits are to be finalized after source-code and data review. No client-side payment callback can mark an application paid.

## 6. Application state and payment rules

- Preserve the existing workflow: submitted/pending → review → correction required if needed → assigned → in progress → work submitted → Admin review/completed → payment pending → paid/download available.
- Only Admin can assign a Manager/Operator and mark an application Completed.
- Manager/Operator can upload work and submit it for review, but cannot mark work paid or grant customer download access.
- All state changes are validated against an explicit transition table and written to status history and audit log.
- Amount and currency are read from trusted D1 service/application records, not client input.
- Payment order creation and webhook verification happen server-side. Verify signature, expected order, amount, currency, application and user. Make webhook processing idempotent.
- Final output download requires an authorized customer, a verified captured payment and an eligible output document.

## 7. Private R2 document handling

- Use the existing `nimo-private-documents` bucket only after verifying its ownership and binding configuration.
- Keep public access disabled.
- Store opaque R2 object keys and metadata in D1, never public download URLs.
- Worker checks application-level permission before reading or writing an object.
- Validate file size, allowed MIME types, filename handling and application/document association.
- Stream downloads through the Worker (or use carefully scoped, short-lived signed access only if a later reviewed design requires it).
- Do not put R2 credentials in Flutter, GitHub source, or website JavaScript.
- Separate original customer documents, manager working files, admin attachments and final deliverables.

## 8. Seven-day document retention

- Start the seven-day timer only when Admin marks the application Completed.
- Never delete files for pending, correction-required, assigned, in-progress or work-submitted applications.
- If an application is reopened before deletion, cancel the pending deletion.
- Keep the final paid certificate/card available according to a separately defined deliverable-retention rule. Do not accidentally delete the customer result with original source documents.
- Scheduled deletion must run server-side, be idempotent, and record each deletion outcome. Keep application metadata, payment records and audit history subject to applicable legal requirements.

## 9. Notifications

FCM remains the push delivery mechanism initially. The Worker records notification intent/status in D1 and triggers the existing FCM delivery integration only after its server credentials and current notification flow are confirmed. Do not expose FCM server credentials to clients. Notification failure must not silently roll back a valid application status transition.

## 10. Required tests before any app pilot

- No token, malformed token, expired token, wrong Firebase project token.
- Customer A cannot list, read, upload to or download Customer B's application/documents.
- Manager/Operator A cannot access another Manager/Operator's unassigned application, including by guessing IDs or R2 keys.
- Manager/Operator cannot assign work, change roles/prices, mark payment paid, or access Admin-only routes.
- Admin can review, assign, reassign, change permitted statuses and inspect audit history.
- Retailer access is denied until the ownership model is explicitly mapped and tested.
- R2 objects remain private; unauthorized access fails; object keys cannot be used as public URLs.
- Upload validation, large/invalid file rejection and interrupted upload behavior.
- Payment amount/order mismatch, invalid webhook signature, duplicate webhook, failed/refunded payment and unpaid download denial.
- Status transition validation and audit record creation.
- Seven-day deletion scheduling, non-Completed retention, reopen cancellation, idempotent deletion, and deliverable retention.
- FCM success/failure handling.
- D1 migration/import count and relationship checks against a verified export.
- End-to-end tests using separate Customer, Retailer, Admin and Manager/Operator test accounts before changing any app.

## 11. Open decisions / blockers

1. Confirm the actual source repositories for Admin and Manager/Operator apps and inspect their API contracts before implementing compatibility.
2. Confirm who owns/controls `nimo.himwater.org/api/v1`; do not replace or proxy it without authorization.
3. Confirm retailer-to-customer/application ownership rules.
4. Confirm final certificate retention and whether the seven-day deletion policy applies only to original/temporary documents.
5. Confirm payment provider account/configuration and rotate any payment secret previously embedded in client source before real payments. Never share replacement secrets in chat.
6. Export and back up Firestore collections and Storage objects; reconcile all fields and records with the D1 schema.
7. Verify Cloudflare free-plan quotas and expected usage; do not promise zero cost or upgrade automatically.

## 12. Rollout and rollback

1. Review and approve this design.
2. Reconcile app source and Firestore export; revise D1 schema.
3. Create staging-only D1 and Worker resources, with no production DNS changes.
4. Apply schema to staging and load sanitized test data.
5. Implement routes and tests; verify authorization and R2 privacy.
6. Pilot against a dedicated test build/account while existing apps and legacy server continue unchanged.
7. Compare results and run all role, payment, document, notification and retention tests.
8. Only after written owner approval, prepare a separate production cutover plan.
9. Keep Firebase and legacy API available as rollback until production stability is demonstrated.

## 13. Explicit non-goals for this stage

- No shutdown or modification of the legacy server.
- No Firebase data deletion or project shutdown.
- No changes to currently installed APKs.
- No production website, custom domain or DNS changes.
- No Cloudflare paid upgrade.
- No production D1 import, production Worker deployment or live payment processing.
- No creation or sharing of credentials in chat.
