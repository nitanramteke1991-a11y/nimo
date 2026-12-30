# NiMo Cloudflare migration (staged)

## Status
This branch contains a **design and schema foundation only**. It does not connect the mobile app to Cloudflare, create Cloudflare resources, copy Firebase data, change Firebase rules, or deploy anything.

## Target architecture
- Cloudflare D1: application/business data.
- Private Cloudflare R2 bucket `nimo-private-documents`: original uploads and generated outputs, with public access disabled.
- Cloudflare Workers: authenticated API; all database and object-storage access goes through this API.
- Firebase Authentication: retained initially for existing phone OTP and Firebase ID-token identity.
- Firebase Cloud Messaging: retained initially for push notifications.

Do not remove Firebase Authentication or Messaging until the replacement has been tested in all three apps and a staged cutover is approved.

## Existing app findings (from current `main` source)
- The Flutter customer app uses Firebase Phone Authentication.
- The app writes customer profile/authentication records to `auth` and `users`.
- Applications are stored in `applications`; the current customer query filters by `createdBy.id`.
- Uploaded files are currently stored in Firebase Storage and their download URLs are stored in application documents. Migration must replace URLs with private R2 object keys.
- The current payment screen contains a payment secret embedded in client source. Treat it as compromised: revoke/rotate it in the payment provider dashboard and keep replacement secrets only in Worker secrets. Never commit secrets.
- Application serialization currently appears to omit `metaData` in `ApplicationModal.toJson()`; fix separately with a regression test before relying on that field during migration.

## Roles and access contract
- Customer: own applications, own documents, own payment status and eligible output only.
- Admin: all applications; can review documents, assign work, set status, and mark completion.
- Manager/Operator: one combined role; can read/download only applications assigned to that account and submit work/output. Cannot change roles or assign work to others.
- Payment completion and output download authorization must be verified by the Worker, not trusted from the mobile client.

## Application lifecycle
Preserve existing status values during import, then map them deliberately to the agreed lifecycle:
submitted/pending -> under_review -> correction_required (if needed) -> assigned -> in_progress -> work_submitted -> completed -> payment_pending/paid -> downloadable.
Do not assume legacy values are equivalent without inspecting real records.

## Document retention
- Do not delete documents for pending, assigned, in-progress, correction, or other non-completed applications.
- Start the 7-day deletion schedule only after Admin marks an application Completed.
- If an application is reopened or disputed before deletion, cancel the schedule.
- Keep required metadata, payment evidence, and audit history according to applicable retention requirements.
- Decide separately whether the final customer certificate/output must be retained longer than source documents before enabling deletion.

## Migration sequence
1. Export and back up Firestore collections and Storage objects securely. Never commit exports or customer documents to Git.
2. Inventory every collection, document shape, subcollection, query, and write path in Customer, Admin, and Manager/Operator apps.
3. Finalize the D1 schema and mapping. The SQL in `d1/0001_initial_schema.sql` is a starting point, not a verified complete mapping.
4. Implement Worker authentication by verifying Firebase ID tokens; enforce role and ownership checks on every route.
5. Implement private R2 upload/download with short-lived authorization. Store object keys, not public URLs.
6. Build an idempotent migration/import tool with counts, checksums, retry handling, and reconciliation.
7. Test customer/admin/manager boundaries, assignment, notifications, payment verification, output downloads, and 7-day retention.
8. Run a controlled dual-read or staged cutover, monitor, and only then consider disabling Firebase database/storage usage.

## Important blockers before live migration
- Admin and Manager/Operator app source code and their full API/backend contracts have not yet been inspected; APK static reports alone are insufficient.
- The legacy API host `nimo.himwater.org/api/v1` ownership and current backend availability must be confirmed.
- Current Firestore rules were previously shown as public read/write. Do not leave them public; however, do not publish a blanket deny rule because it would break existing apps. Plan a tested, role-aware rules transition.
- Cloudflare account resources are not provisioned by this repository change. D1, Worker bindings, R2 credentials, secrets, and deployment still need to be configured in Cloudflare.
- Free-tier quotas are limited and third-party OTP/payment charges may still apply.

## Safety rules
- Never put R2 credentials, payment secrets, Firebase service-account keys, or customer data in Flutter code or Git.
- Keep the R2 bucket private; no public bucket URL.
- Do not delete Firebase data or disable Firebase services before successful reconciliation and user-approved cutover.
