# NiMo Staging Admin and Manager/Operator Apps

**Status:** Implementation plan — staging only  
**Date:** 2026-12-31  
**Working branch:** `feat/nimo-staging-admin-manager-apps`  
**Base branch:** `feature/cloudflare-data-migration`

## Safety boundary

- Keep installed Admin (`com.nimo.admin`) and Manager (`com.nimo.manager`) APKs and the legacy API host `nimo.himwater.org/api/v1` untouched.
- Build and test new APKs against the Cloudflare staging Worker only:
  `https://nimo-staging-api.nitanramteke1991.workers.dev`.
- Do not deploy to production, change DNS, migrate live customer data, alter Firebase rules, or disable the legacy API.
- Do not put Cloudflare, R2, Firebase server, or payment secrets in Flutter code or Git.
- No PR merge or staging data mutation without a separate explicit approval.

## Source-code findings

1. The only supplied Flutter source is the general `nimo` app. Its current Android application ID is `com.nimoapp.nimoapp`; its manifest label is `Nimo Admin`.
2. Its login screen is generic. It checks the Firestore `auth` collection for a phone number and then sends Firebase OTP. It does not perform an Admin or Manager/Operator role check.
3. OTP verification signs into Firebase and routes to a disclaimer screen. The source does not currently gate the next screen on the role returned by the staging API.
4. The current Firebase configuration includes registered Android clients for `com.nimo.admin` and `com.nimo.manager`, as well as the original `com.nimoapp.nimoapp` package. This is promising, but an APK built with a different signing certificate may need its SHA fingerprints registered for Firebase Phone Auth.
5. The staging Worker already has `GET /api/v1/me`, role-scoped application list/detail, Admin assignment, status transitions, private document upload/list/download, and notifications. It does not yet provide every feature of the legacy apps, including the complete service/category/news/banner/payment management workflows.
6. The existing Worker authenticates Firebase ID tokens and resolves roles from active D1 `user_roles`. Missing roles must fail closed. The previous guarded staging role-bootstrap attempt failed because all three approved Firebase users were not yet present in staging D1; do not rerun bootstrap until that prerequisite is verified.

## App build strategy

Use one Flutter source tree with two Android product flavors and separate package IDs:
- Admin flavor: `com.nimo.admin`, app role expectation `admin`.
- Manager flavor: `com.nimo.manager`, app role expectation `manager_operator`.

Keep the common namespace/source tree shared. The API base URL must be a build-time staging configuration, not a hard-coded production endpoint. Use the existing Firebase project configuration only after confirming package registration and signing fingerprints.

The app must not trust a locally stored role or a role supplied by the client. After OTP:
1. Obtain the current Firebase ID token.
2. Call staging `GET /api/v1/me` with the Bearer token.
3. Require `admin` (or the explicitly approved admin role policy) in the Admin flavor.
4. Require `manager_operator` in the Manager flavor.
5. If the expected role is missing, deny access and sign out or return to login. Never offer a role selector that can grant privileges.
6. Re-check authorization on every protected API request; the Worker remains authoritative.

## Role-specific scope

### Admin
- View all applications and details.
- Assign/reassign applications to active Manager/Operator accounts.
- Review submitted work and control allowed status transitions, including completion.
- View and download authorized application documents.
- Review audit/status history and notifications.
- Do not expose unfinished payment controls as successful; payment must remain server-verified.

### Manager/Operator
- View only applications currently assigned to the signed-in account.
- View/download only documents for those assigned applications.
- Upload permitted working documents and generated work.
- Move work only through allowed assigned/in-progress/work-submitted states.
- Cannot assign applications, change roles, mark applications completed, set payment status, or access Admin-only reports.

## Implementation phases

1. Add app flavors, app identity/configuration, and a small typed staging API client.
2. Add a post-OTP role gate and tests for correct role, wrong role, no role, expired/invalid token, and API unavailable.
3. Build the Admin and Manager/Operator navigation/screens against the Worker routes that are actually implemented.
4. Add missing Worker endpoints only after defining and testing their authorization contract.
5. Build separate debug APK artifacts for staging. Do not call them production/release APKs.
6. Run automated tests and install/verify both APKs on the owner's Android device using test accounts.
7. Only after all staging tests pass, prepare a separate production cutover plan for approval.

## Blocking prerequisites and limitations

- Confirm the staging D1 contains the intended Firebase test users and their approved active roles before attempting app sign-in. Do not assign roles from client code.
- Firebase Phone Auth may require SHA-1/SHA-256 registration for the signing certificate used by the new builds. Do not ask the owner to share credentials or OTPs.
- The provided repository is not the exact source project used to create the currently installed Admin and Manager APKs. The new apps must be treated as a rebuilt implementation, not guaranteed byte-for-byte replacements.
- No local Flutter build environment or APK artifact has been verified in this work session. An APK must not be promised until a build workflow has completed and the artifact is confirmed.
- Existing Worker endpoints and D1 schema need further contract review before wiring all legacy features. In particular, do not assume payments, full service catalogue management, or all legacy admin operations are implemented.
