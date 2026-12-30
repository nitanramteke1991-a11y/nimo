# NiMo Cloudflare migration (staged)

## Current implementation status

This branch now contains:
- An initial D1 schema proposal at `d1/0001_initial_schema.sql`.
- A standalone TypeScript Worker project at `worker/`.
- Implemented staging API routes: `GET /api/v1/health`, `GET /api/v1/me`, `GET /api/v1/applications`, and `GET /api/v1/applications/:id`.
- Firebase ID-token verification via Firebase Identity Toolkit and active-role lookup in D1.
- Customer and Manager/Operator application scoping, Admin read access, and explicit denial for retailer until its ownership model is approved.
- Vitest tests, TypeScript checks, Wrangler dry-run and a GitHub Actions workflow.

The Worker is **not deployed** and no D1 database has been created or connected. This is source code and automated checks only.

## Target architecture

- Cloudflare D1: application/business metadata.
- Private Cloudflare R2 bucket `nimo-private-documents`: original uploads and generated outputs, public access disabled.
- Cloudflare Workers: authenticated API; all database and object-storage access goes through this API.
- Firebase Authentication: retained initially for existing phone OTP and Firebase ID-token identity.
- Firebase Cloud Messaging: retained initially for push notifications.

Do not remove Firebase Authentication or Messaging until replacement workflows have passed end-to-end testing in all three apps and a staged cutover is approved.

## Existing app findings (from current customer app source)

- The Flutter customer app uses Firebase Phone Authentication.
- The app writes customer profile/authentication records to `auth` and `users`.
- Applications are stored in `applications`; the current customer query filters by `createdBy.id`.
- Uploaded files are currently stored directly in Firebase Storage and their download URLs are saved in application documents. Migration must replace those URLs with private R2 object keys.
- The current payment screen contains a payment secret embedded in client source. Treat it as compromised: revoke/rotate it in the payment provider dashboard. Keep replacement secrets only in Worker secrets; never copy them into app code, Git or chat.
- Application serialization appears to omit `metaData` in `ApplicationModal.toJson()`; fix separately with a regression test before relying on that field during migration.

## Implemented API access contract

- Customer: own application metadata only.
- Admin: all application metadata.
- Manager/Operator: only currently assigned application metadata.
- Retailer: denied until retailer-to-customer/application ownership rules are confirmed.
- The API returns an allowlist of application fields and excludes R2 object keys and private document metadata.
- Every protected request verifies a Firebase ID token; D1 roles are looked up using the verified Firebase UID.
- Client-supplied UID or role values are never used to authorize requests.

## Not yet implemented

- D1 provisioning, binding and migration/import of real Firestore data.
- R2 binding, private upload/download and file lifecycle.
- Admin assignment/reassignment endpoint.
- Application status transition endpoint and audit trail writes.
- Payment order creation, webhook verification and paid-output download gate.
- FCM notification integration and scheduled seven-day document deletion.
- Customer/Admin/Manager-Operator app API integration.
- Runtime staging deployment and all three app end-to-end tests.

## Migration sequence

1. Export and back up Firestore collections and Storage objects securely. Never commit exports or customer documents to Git.
2. Inspect every collection, document shape, subcollection, query and write path in Customer, Admin and Manager/Operator apps.
3. Finalize the D1 schema and mapping. The SQL in `d1/0001_initial_schema.sql` remains a starter schema until reconciled with all app sources and a verified export.
4. Create a separate staging D1 database and bind it to the Worker only after schema review.
5. Configure Firebase project variables/secrets without committing them.
6. Implement and test assignment, status, private R2 files, payment verification, notifications and retention.
7. Run a controlled test with separate Customer, Admin and Manager/Operator accounts; verify cross-account and cross-assignment denial.
8. Connect a dedicated test build. Keep current APKs and the legacy API unchanged.
9. Only after all three apps pass and written approval is given, prepare a separate production cutover.

## Important blockers before live migration

- Admin and Manager/Operator app source code and their full API/backend contracts have not yet been inspected; APK static reports alone are insufficient.
- The legacy API host `nimo.himwater.org/api/v1` ownership and current backend availability must be confirmed.
- Retailer ownership rules remain undefined.
- Final certificate retention must be confirmed separately from the seven-day original-document deletion policy.
- Current Firestore rules were previously shown as public read/write. Do not leave them public; however, do not publish a blanket deny rule because it would break existing apps. Plan a tested, role-aware rules transition.
- Cloudflare D1, Worker bindings, R2 credentials and secrets still need to be configured in Cloudflare. This repository change does not create those resources.
- Free-tier quotas are limited and third-party OTP/payment charges may still apply.

## Safety rules

- Never put R2 credentials, payment secrets, Firebase service-account keys or customer data in Flutter code or Git.
- Keep the R2 bucket private; do not use public bucket URLs.
- Do not delete Firebase data, disable Firebase services or shut down the legacy API before successful reconciliation and owner-approved cutover.
- No production DNS, production website or installed APK changes are part of this branch.
