# NiMo Cloudflare migration (staged)

## Scope
This branch prepares the database design only. It does not change the production app, Firebase project, R2 bucket, DNS, Workers, payment gateway, or customer data.

## Target architecture
- Firebase Authentication remains in phase 1 for existing OTP sign-in and stable Firebase UIDs.
- Cloudflare D1 stores application, account-role, assignment, payment-reference, notification-outbox and audit metadata.
- Existing private R2 bucket `nimo-private-documents` stores uploaded files. Keep public access disabled.
- Cloudflare Workers will be the only trusted API between Flutter apps and D1/R2.
- Firebase Cloud Messaging remains temporarily for push delivery.

## Roles and access
- customer: own applications and their deliverables only.
- retailer: create applications for customers and see only records permitted by the agreed retailer model.
- admin: all applications, assignments, documents and operational reports.
- manager_operator: only applications currently assigned to that account; may read/download required source files and upload work/deliverables.
- Never trust a role, UID, application ID, R2 key, payment status or amount supplied by the Flutter client. The Worker must validate Firebase ID tokens and enforce permissions on every request.

## D1 schema
See `cloudflare/d1/0001_initial_schema.sql`. Existing Firestore nested maps are retained as JSON text initially where a safe field-by-field conversion is not yet proven. Important query fields are normalized and indexed.

## R2 document handling
- Store only opaque R2 object keys in D1; never store public object URLs.
- Worker checks authorization, then streams the object or issues a short-lived signed URL.
- Keep R2 bucket private. Do not place R2 access keys or Worker secrets in Flutter, GitHub, or website JavaScript.
- Use distinct document kinds: customer_original, manager_working, deliverable.

## Retention
- Seven-day deletion clock begins only after Admin marks an application completed.
- Pending, assigned, correction-required, in-progress and work-submitted records must not have their original files deleted.
- If an application is reopened before deletion, cancel its queued deletion.
- Deliverable/certificate retention is intentionally separate and must be confirmed before implementation; do not delete the customer's paid result by accident.
- Keep application metadata, payment records and audit history subject to applicable legal retention requirements.

## Payment security - blocking issue
The current Flutter payment implementation contains a Razorpay secret embedded in client source and marks a payment completed based on the client callback. Treat that credential as exposed: revoke/rotate it in Razorpay Dashboard and do not put the replacement in the app or Git. The Worker must create orders and verify webhook signatures server-side before marking an application paid or allowing download. Do not send secrets in chat.

## Migration sequence
1. Export and back up every Firestore collection and Storage object; record counts and checksums.
2. Confirm actual Admin and Manager/Operator app repositories and the legacy API owner at `nimo.himwater.org/api/v1`. Those APK reports show a server dependency not present in this Flutter repo.
3. Map all Firestore fields and roles to this schema; resolve retailer/customer ownership and payment history.
4. Provision a new D1 database and apply schema in a test environment only.
5. Implement Worker endpoints, Firebase ID-token verification, role/assignment authorization, private R2 upload/download, audit logging and scheduled deletion.
6. Import a sanitized test dataset; compare counts, relationships and sample records.
7. Update one test app/build to use Worker API; test customer, retailer, admin and manager_operator permissions, payments, notifications and retention.
8. Pilot with test users. Keep Firebase as rollback source.
9. Migrate production only after written verification and approval. Do not disable Firebase or delete source data until all three apps pass end-to-end tests.

## Known repository facts
- This repository is a Flutter app with Firebase Auth, Firestore, Firebase Storage, FCM and Razorpay dependencies.
- Customer applications use the Firestore `applications` collection; authentication/profile logic uses `auth` and `users`.
- Customer documents are currently uploaded directly to Firebase Storage and their download URLs are saved in Firestore.
- Existing Firestore collections also include admin/manager, services, categories, banners, news, plans, payments and settings data (based on the Firebase console inventory supplied by the project owner).
- Admin and Manager/Operator APKs reported by the owner use a separate legacy API host. Their source projects must be located before replacing that backend.

## Not yet done
- No live Firebase export/import.
- No D1 database created or connected.
- No R2 API token or Worker secret created.
- No Worker deployed and no production app changed.
- No Firebase rules changed.
