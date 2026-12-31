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
