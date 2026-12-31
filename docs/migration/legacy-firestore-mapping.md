# Legacy Firestore to NiMo Staging: migration mapping

Status: preparation only. No legacy records have been copied, modified, or deleted.

## Source and target boundaries

- Legacy source: Firebase project `bwi-nimo`, Firestore database `(default)`, region `asia-south1`.
- Target: NiMo Staging only (`nimo-staging-db` D1 and private R2 bucket).
- Production is out of scope.
- The source must remain read-only. Import must be repeatable and must not overwrite newer staging records without an explicit conflict policy.

## Legacy collections observed

`applications`, `users`, `user_profiles`, `services`, `categories`, `bannerCategories`, `banners`, `news`, `newsBanners`, `payments`, `plans`, `purchased_plans`, `admins`, `managers`, `super_admin`, `app_config`, `settings`, `homeHeading`, `profile_questions`, `appRating`, and `Notification`.

## Confirmed application document shape

Observed fields in a sample `applications` document:

- `createdAt`: Firestore timestamp
- `createdBy`: map with `id`, `name`, `phoneNo`
- `formData`: array of maps (may contain personal data such as Aadhaar-related references and email)
- `manager`: map with `id`, `name`
- `service`: array of maps with `id`, `name`, `price`, `discountedPrice`
- `status`: string (sample value: `pending`)
- `statusSummary`: map with `approved`, `assigned`, `docs`; each observed sub-map has `at` timestamp and `status` boolean
- `uploadedDocs`: array of maps; each observed entry has `name` and `docs.front.url` / `docs.back.url`

The visible sample was not sufficient to establish every optional field, all status values, or the complete nested document schema. Do not treat missing fields in this sample as proof that they never occur.

## Target mapping

| Legacy source | Staging target | Mapping rule |
|---|---|---|
| application document ID | `applications.id` | Preserve exact source document ID for traceability. |
| `createdBy.id` | `applications.customer_id` | Must match a migrated/verified `users.id`; quarantine if absent. |
| `manager.id` | `applications.manager_operator_id` | Must match an explicitly provisioned `manager_operator` user; do not infer roles from display names. |
| `status` | `applications.status` | Preserve only after validating against the Staging status allow-list; unknown values go to review. |
| `service` | `applications.service_snapshot_json` | Preserve full source array as a snapshot; do not rely on current service rows to reconstruct historical pricing. |
| `formData` | `applications.form_data_json` | Preserve structure, encrypt/protect in transit and at rest; never log values. |
| remaining application fields, including `createdAt`, `createdBy`, `manager`, `statusSummary` | `applications.metadata_json` and timestamps | Retain source metadata and timestamps without inventing missing values. |
| `uploadedDocs` | `application_documents` plus metadata | Copy actual file bytes into private R2; never import legacy public URLs as usable Staging document links. |

## Users and services: code-derived field inventory

The legacy Flutter model reads `users` with fields including `name`, `phoneNo`, `emailId`, `lastAccessAt`, `pincode`, `district`, `gender`, `dob`, `image`, `deviceTokens`, `referralLink`, `conditionAccepted`, and `referralCode`. Address records are stored under `users/{uid}/addresses` with `createdAt`, `userName`, `phoneNo`, `lat`, `lng`, `state`, `city`, `pincode`, `completeAddress`, and `type`.

The legacy Flutter service model reads `services` with `name`, `active`, `createdAt`, `categories`, `details`, `price`, `discountedPrice`, `images`, `requiredDocs`, `tags`, `benefits`, `eligibility`, `exlusions`, `documents`, `isPDf`, `pdflink`, `fromInputs`, and `langDetails`.

For Staging:
- `users.id` retains the Firebase UID; profile fields are stored in `profile_json`, with normalized name/email/phone columns populated only when validated.
- `services.id` and `categories.id` retain source document IDs. Preserve the complete legacy object in `payload_json`; normalize price fields to paise only after confirming source currency and numeric units.
- User role rows must be provisioned separately and only from explicitly confirmed account mappings. A legacy collection named `admins` or `managers` is not sufficient authorization by itself.

## Content collections

Until their document shapes and app access patterns are inspected, preserve `banners`, `news`, `newsBanners`, `plans`, `purchased_plans`, `app_config`, `settings`, `homeHeading`, `profile_questions`, `bannerCategories`, `appRating`, and `Notification` as opaque records in `legacy_content`. Do not expose them in app screens until access controls and field mappings are reviewed.

## Required import safeguards

1. Obtain an authenticated export of the legacy Firestore records and referenced file bytes; screenshots are not a data export.
2. Keep a checksum and source document ID for every exported record. Do not put personal data or document contents in GitHub, CI logs, or chat.
3. Run a dry-run validator first: counts, duplicate IDs, missing customer/manager references, unknown statuses, timestamp conversions, and document URL/file availability.
4. Import only into Staging using deterministic IDs and idempotent upserts; record source project, collection, document ID, and import batch ID.
5. Copy document bytes to the private R2 bucket and store only private object keys in D1. Verify each object before marking the document imported.
6. Compare source/export/import counts and sample records. Keep rejected records in a restricted quarantine report without sensitive field values.
7. Do not delete or modify legacy Firestore data. Do not deploy to or write to Production.

## Current blocker

The collection list and one sample application document have been inspected, and the legacy user/service model definitions have been read from the repository. Actual user, service, category, and application records plus document bytes have not been exported. Therefore no data import is safe or possible yet.


## Confirmed service document shape (sample from Firebase Console)

Observed service document ID: `0ON4awuUEElI9KP85dNo`. Fields visible in the sample:

- `active`: boolean
- `benefits`, `details`, `documents`, `eligibility`, `exclusions`, `exlusions`: strings (some HTML content)
- `categories`: array of category document IDs
- `createdAt`: Firestore timestamp
- `discountedPrice`, `distributorPrice`, `price`, `retailerPrice`: integer values (currency unit must be confirmed before conversion)
- `fromInputs`: array of customer form labels (sample includes Marathi labels)
- `id`: string (sample matches document ID)
- `images`: array (sample displayed empty)
- `isPDf`, `pdflink`: nullable fields in the sample
- `langDetails`: array of language maps with `code` and nested `html` fields (`benefits`, `details`, `document`, `eligibility`, `exclusions`)
- `name`: service name
- `requiredDocs`: array of document maps with `name` and `mandatory.front`, `mandatory.back`, `mandatory.status`
- `tags`: array of search/display labels

The sample is an Income Tax Return (ITR) service and contains Marathi HTML text and customer-input labels. Avoid logging or exposing full payloads because some services may include sensitive instructions or user-input field definitions.

## Confirmed category model from legacy code

The legacy category model reads `categories` fields: document ID, `name`, `active`, `createdAt`, and `image`. The app fetches only active categories and sorts newest first. Preserve source IDs and the full original object in `categories.payload_json`.

## Updated service mapping rules

- Preserve service document ID in `services.id`.
- Preserve the full original service object in `services.payload_json`, including multilingual HTML, input labels, required document definitions, images and nullable PDF fields.
- Map `active` to the normalized integer flag.
- Map `name` to the normalized name.
- Map `categories[0]` only to `category_id` when a single category relationship is needed; preserve the complete categories array in payload because a service may belong to multiple categories.
- Do not convert `price`, `discountedPrice`, `distributorPrice`, or `retailerPrice` to paise until the currency unit and intended price semantics are confirmed. Retain original integer values unchanged in payload.
- Any image/PDF references that point to Firebase Storage must be inspected and, where files are required, copied into private R2 before Staging uses them. Do not assume a URL remains accessible or safe.


## Confirmed user document shape (sample from Firebase Console)

Observed fields in a sample `users` document:

- `conditionAccepted`: boolean
- `createdAt`: Firestore timestamp
- `deviceTokens`: array of push-notification tokens (sensitive; do not migrate or log as ordinary profile data; tokens should be refreshed by the user's new app installation)
- `district`, `emailId`, `name`, `phoneNo`, `pincode`, `referralLink`: profile/contact fields
- `isDeactivate`: boolean account-state flag
- `wallet`: map containing `balance` (integer in sample)

The sample contains personal information. No real customer values, phone numbers, email addresses, UIDs, or device-token values are recorded in this mapping document.

## User migration rules

- Preserve the source Firebase UID as `users.id`; keep the original profile object in `profile_json` with access restricted to authorized Staging roles.
- Map `isDeactivate` to a reviewed account-state field; inactive legacy users must not gain access simply by signing in. Preserve the original flag in `profile_json`.
- Do not migrate `deviceTokens`; require the new app to register fresh tokens after authenticated sign-in.
- Do not import `wallet.balance` by itself. Reconcile it against the legacy `payments` and any wallet transaction records first; quarantine balances with no auditable ledger. Preserve the original value in a restricted migration payload only when retention is approved.
- Do not use legacy profile fields or collection membership to grant Admin or Manager/Operator permissions. Staging role grants remain a separate, explicit provisioning step.

## Admin app feature-parity requirement

The new Staging Admin App is expected to reproduce the legacy Admin App's operational capabilities, not merely display migrated data. The audit must inventory every legacy Admin screen, menu item, action, form, filter, report, and permission from the legacy Admin source code and verify each against a working Staging API operation and an end-to-end test.

Minimum functional areas to audit against the legacy implementation:

- Dashboard and operational summaries
- Application queue, application detail, assignment to the combined Manager/Operator role, status transitions, approval/rejection/completion, and document viewing/download
- Customer/user search, profile view, activation/deactivation, and account support actions
- Service and category create/edit/activate/deactivate, pricing fields, required-document definitions, input fields, multilingual content, images and PDF references
- Banner categories, banners, news, news banners, home headings and app configuration/content settings
- Payments, purchased plans, plans, wallet/ledger reconciliation, and financial summaries
- Manager/Operator account and access administration, with role changes restricted to explicitly authorized Admin actions
- Notifications, app ratings, profile questions, and other legacy operational collections
- Search, filters, pagination, sorting, audit history, validation, loading/error/empty states, and confirmation dialogs

This list is an audit checklist, not a claim that every item has already been implemented or that every listed action exists in the old Admin App. Confirm exact legacy behavior from source code before reproducing it. Every implemented feature must use Staging APIs, enforce server-side role checks, write an audit event for privileged mutations, and have a test. Destructive actions require explicit confirmation.

## Admin feature-parity acceptance criteria

1. Create a screen/action inventory from the actual legacy Admin source, marking each item as present, absent, or unclear; do not infer from collection names alone.
2. For every legacy capability, document the Staging screen, API route, required role, data mapping, and test case.
3. Migrate the corresponding legacy content/data with stable source IDs, preserving historical values and relationships.
4. Verify Admin can perform each allowed action in Staging and cannot perform Manager/Operator-only or unauthorized actions.
5. Verify document access is private and scoped to the application and authorized role; retain the existing rule to delete uploaded application files 7 days after Admin marks an application Completed, while retaining required metadata/status records.
6. Complete mobile-device end-to-end tests before any Production release. No Production deployment is authorized by this parity request.

## Remaining evidence needed for a complete legacy Admin audit

The currently inspected repository evidence includes legacy providers/models and the migration mapping, but not a complete verified inventory of all legacy Admin screens and actions. The old Admin screen source files and any remote configuration/Cloud Functions that implement Admin actions must be inspected before declaring feature parity complete. The observed Firestore collection list and sample documents are not sufficient to prove the exact Admin UI behavior.


## Repository source audit: Admin feature inventory status (2026-12-31)

Inspected the `lib/` tree on branch `feat/nimo-staging-admin-manager-apps` (106 paths) and the following source files:

- `lib/main.dart`: initializes the legacy app with customer-facing providers (`LocalProvider`, `UserAuth`, `Categories`, `Services`, `Banners`, `UserProv`, `Applications`) and starts at `MySplashScreen`. This is not evidence of the complete Admin app entry point.
- `lib/screens/news/news_screen_admin.dart`: a concrete legacy Admin-only screen exists for editing news banner titles, YouTube/image banners, image carousel entries, and news items. It reads/writes `newsBanners/youtubeVideos` and `news`; image uploads use Firebase Storage. This screen must be reimplemented against the private Staging R2/API rather than retaining public legacy Storage URLs.
- `lib/staging/staging_dashboard.dart`: current Staging dashboard lists applications and offers status changes. Its detail screen explicitly says document viewing/download is not yet included. It does not yet demonstrate feature parity with the full legacy Admin App.
- `lib/staging/role_gate_screen.dart`: role-gated entry checks Admin or combined Manager/Operator role before opening the dashboard.
- `lib/staging/nimo_staging_api.dart`: current app API client exposes role lookup, application list/detail, and application status update methods in the inspected version.

The repository's `lib/screens/` tree includes application, category, news, payment, plans, profile, services, wallet and customer flows, but it does not contain a separately identifiable complete legacy Admin application/dashboard or its full navigation/menu/action source. The second connected repository, `nimo-online-services`, contains only a static website (README, HTML, CSS, JavaScript and SVG assets), not an Admin Flutter source project.

### Verified parity gaps from available code

- Full legacy Admin navigation/menu and its complete screen inventory: not present in the inspected source.
- Legacy News Admin behavior: evidenced by `news_screen_admin.dart`; Staging replacement not yet verified.
- Staging application list/detail/status workflow: present in source, but full document view/download is explicitly absent from the detail UI.
- Staging Admin customer/service/category/banner/payment/plan/wallet/settings management screens: not evidenced by the inspected Staging dashboard/API client.

Do not mark these features complete based only on collection names or the existence of a data table. Before claiming full parity, locate the original Admin Flutter project/source or reconstruct only the behaviors that can be confirmed from the legacy Admin APK/screens and trusted backend logic. Do not create guessed destructive actions or expose legacy customer data.


## Staging implementation update: private application documents

On 2026-12-31, the Staging Flutter app was extended to call the existing authenticated private-document routes:

- `GET /api/v1/applications/{applicationId}/documents` to list document metadata.
- `GET /api/v1/applications/{applicationId}/documents/{documentId}` to retrieve the authorized file bytes.
- The application detail screen now shows available document name/type/date and offers a download/share action using an app-temporary file. It does not expose R2 object keys or public file URLs.
- Existing Worker authorization remains authoritative: Admin, the assigned Manager/Operator, and the owning customer have only their allowed access; customer generated outputs remain payment-gated.

Flutter dependency and APK build checks are running through the existing draft PR #9. This UI cannot show legacy attachments until their actual bytes and metadata are safely migrated into Staging D1/private R2. No APK has been distributed, no PR merged, and no Production service changed.


## Staging implementation update: Admin assignment workflow

- Added Admin-only `GET /api/v1/manager-operators` backed by active `manager_operator` role rows and non-deactivated users. Response is limited to UID, display name, email and phone; it does not expose profile JSON or customer records.
- Added Flutter API methods to load the directory and assign an application using the existing Admin-only `PUT /api/v1/applications/{id}` route.
- Application detail UI now allows Admin to select an active Manager/Operator and assign/reassign applications in `under_review` or `assigned` status. Server-side authorization and audit event logic remain authoritative.
- Worker tests cover Admin success and Manager/Operator denial. The latest Worker CI run for commit `41b0dcaab45b5549eb4a9201a998ece29793a6cd` passed. Staging APK build is still running; device testing has not happened.


## Staging implementation update: Admin service and category management

- Added Admin-only `GET /api/v1/admin/services` and `GET /api/v1/admin/categories` list endpoints.
- Added Admin-only `PUT /api/v1/admin/services/{id}` and `PUT /api/v1/admin/categories/{id}` save/upsert endpoints.
- Records retain the complete source-compatible payload in D1 `payload_json`; service price values remain in their original legacy units inside that payload. The code does not convert legacy price values into paise without a confirmed unit definition.
- Admin app now exposes separate Service and Category screens, with add/edit, active/inactive toggle, and core service text/price/category/tag fields. Other legacy service fields (requiredDocs, fromInputs, langDetails, images and PDF metadata) are preserved from the existing payload rather than being discarded. Secure image/PDF upload and editing is not yet implemented.
- Every save is written with an audit event in the same D1 batch. Manager/Operator cannot read or write these catalog endpoints. No physical delete route is exposed; records are deactivated instead.
- Worker tests, TypeScript typecheck and Wrangler deploy dry-run passed for commit `23f0268c95e6d104973763bff9034bfe5446d6ac`. Admin/Manager APK build is still running. No live deployment or Production change was made.

- Follow-up Admin editor update: the Service editor now exposes the legacy `requiredDocs`, `fromInputs`, and `langDetails` arrays as formatted JSON fields. It validates that each is a JSON array before saving and preserves the rest of the existing payload. This is a structured power-editor, not yet a guided visual form builder; service/category image and PDF upload remains pending.
- Validation for commit `d8f00b61db39ef26c65aefed50694386a9f3db0d`: Worker tests, TypeScript typecheck and Wrangler dry-run passed; Staging API smoke and role-bootstrap checks passed. Admin/Manager APK build is still running.
