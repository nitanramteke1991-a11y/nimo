# NiMo Three-App Premium UI and Fast Startup Implementation Plan

> **For agentic workers:** Use the host's available task-by-task implementation workflow. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Deliver a polished, fast-starting NiMo experience across Customer, Admin and Manager/Operator Android apps, sharing one NiMo design system while preserving role-specific workflows and security.

**Architecture:** Keep the existing Flutter project and its Provider-based state management. Extract shared NiMo theme/navigation/banner components, route each staging APK through a server-verified role gate, and defer non-essential FCM work until after the first Flutter frame. Keep the existing Cloudflare Worker/D1/R2 API contracts unchanged in this UI phase; any customer data migration or new Worker endpoints must be separately scoped before implementation.

**Tech Stack:** Flutter 3.24.5, Dart, Provider, Firebase Authentication/FCM, Cloudflare Workers, D1, R2, Vitest, GitHub Actions, Android Gradle product flavors.

## Global Constraints

- One NiMo brand identity across Customer, Admin and Manager/Operator: NiMo pink/white palette, logo, typography, icon family, card style, banners and spacing.
- Each app has a distinct menu, dashboard and permitted actions.
- Customer app focuses on service discovery, categories, applications, document upload/status, notifications and profile.
- Admin app focuses on applications, Manager/Operator accounts, services, categories, banners/content and only those reports/payments supported by the current API.
- Manager/Operator is one combined role and sees assigned work, permitted documents, work status and notifications only.
- Keep Google Sign-In; do not add SMS OTP.
- Firebase Authentication and server-side Cloudflare Worker role/authorization checks remain mandatory. A hidden menu item is not an authorization boundary.
- Never expose Admin actions or other users' restricted records to Customer or Manager/Operator.
- Do not log Google/Firebase ID tokens, FCM tokens, secrets, full auth headers or sensitive personal data.
- Keep private application documents private; do not introduce public document URLs.
- Do not fabricate counts, services, prices, eligibility, banner destinations or reports. Use only data supported by existing APIs/providers; show honest empty/unavailable states.
- Do not change existing Worker API contracts, D1 schema, Cloudflare bindings, Firebase project settings or Production configuration in this UI phase.
- Staging branch only: `feat/nimo-staging-admin-manager-apps`. No PR merge or Production deployment without the owner's explicit approval.
- Existing observed paths are listed below. New paths are proposed and must be created only when their responsibility is needed.

---

### Task 1: Remove non-essential startup blocking and measure first-frame performance

**Files:**
- Modify: `lib/main.dart`
- Modify: `lib/constant/messaging.dart`
- Modify: `lib/screens/splashscreen/splash_screen.dart`
- Create (proposed): `lib/startup/startup_coordinator.dart`
- Create (proposed): `test/startup_coordinator_test.dart`
- Modify: `test/widget_test.dart` only to replace the unrelated template counter test with NiMo startup smoke coverage.

**Interfaces:**
- `StartupCoordinator.initializeCore()`: performs only initialization required before the app can safely render; Firebase Core initialization remains awaited.
- `StartupCoordinator.initializeNotificationsInBackground()`: initializes local notification channels, attaches FCM foreground/opened-app listeners, obtains/subscribes the FCM token and topics after the first frame; failures are isolated from app launch.
- `MyApp`: may render once core initialization succeeds; it must not wait for FCM token retrieval or topic subscription.
- Preserve `backgroundHandler(RemoteMessage)` as the terminated-state FCM entry point and keep Firebase initialization inside that handler.

- [ ] **Step 1: Add focused failing startup tests**

Test an injectable startup coordinator with fake initialization functions:
1. Core Firebase initialization is awaited before the app is rendered.
2. A notification initialization failure is captured without failing core startup.
3. Token retrieval or topic subscription delay does not delay the first-frame callback.
4. Notification setup is scheduled once, not repeatedly on rebuild.
5. No test output or diagnostic contains token values or authorization data.

- [ ] **Step 2: Verify the relevant failure**

Run: `flutter test test/startup_coordinator_test.dart`

Expected: tests fail because the coordinator and non-blocking notification startup path do not yet exist.

- [ ] **Step 3: Implement the minimum startup change**

In `main.dart`, keep `WidgetsFlutterBinding.ensureInitialized()`, portrait orientation setup and `Firebase.initializeApp()` as required startup work. Register the FCM background handler after Firebase initialization. Remove awaited local notification initialization, topic subscriptions and `getToken()` from the pre-`runApp` path. Call `runApp(const MyApp())` after core initialization; schedule notification setup once after the first frame. Catch notification-only failures and allow the app to continue. Remove the FCM token log and avoid logging raw notification payloads.

In `messaging.dart`, separate local notification channel setup from the background handler's responsibilities; retain notification display behavior and permission request behavior without making it a launch prerequisite. Keep FCM background messages working when the app is terminated.

In `splash_screen.dart`, remove the unconditional 3000 ms wait. Keep the NiMo branded splash visible while SharedPreferences/language/session routing is actually being resolved; route immediately once those checks finish. Do not bypass Firebase Auth or the role gate.

Add non-sensitive timing markers for core initialization, first frame, role-check completion and first dashboard data. Use debug/profile instrumentation without printing user identifiers or tokens.

- [ ] **Step 4: Verify the focused pass**

Run: `flutter test test/startup_coordinator_test.dart`

Expected: all startup coordinator tests pass, including simulated FCM failure and delayed-token cases.

- [ ] **Step 5: Run the affected integration check**

Run: `flutter analyze` and `flutter test`

Expected: no new analyzer errors; all Flutter tests pass. Profile-mode measurements are recorded separately during Task 5.

- [ ] **Step 6: Commit the passing deliverable**

```bash
git add lib/main.dart lib/constant/messaging.dart lib/screens/splashscreen/splash_screen.dart lib/startup/startup_coordinator.dart test/startup_coordinator_test.dart test/widget_test.dart
git commit -m "perf: defer nonessential notification startup"
```

### Task 2: Add explicit Customer staging routing and a Customer build target

**Files:**
- Modify: `lib/staging/role_gate_screen.dart`
- Modify: `lib/staging/nimo_staging_api.dart` only if a small typed role helper is needed; do not change request paths or response contracts.
- Modify: `lib/screens/splashscreen/splash_screen.dart` if flavor-aware routing needs to be passed explicitly.
- Modify: `android/app/build.gradle`
- Modify: `.github/workflows/nimo-staging-apks.yml`
- Create (proposed): `test/staging/role_gate_policy_test.dart`

**Interfaces:**
- Build-time role values: `customer`, `admin`, `manager_operator`.
- `NimoRoleGateScreen` consumes the existing `NIMO_EXPECTED_ROLE` define and the existing `GET /api/v1/me` roles response.
- Successful Customer authorization routes to the existing `BottomNavBar`; Admin and Manager/Operator continue to route to their role-specific staging dashboards.
- The existing Worker `GET /me` contract remains unchanged.

- [ ] **Step 1: Add focused failing role-policy tests**

Test:
1. Customer APK accepts only a verified `customer` role.
2. Admin APK accepts `admin` or `super_admin`, not `customer` or `manager_operator`.
3. Manager APK accepts only `manager_operator`.
4. Empty role set, missing role configuration, API error and unknown role all deny protected access and show the existing retry/logout recovery path.
5. No role is inferred from email address or client-provided profile fields.

- [ ] **Step 2: Verify the relevant failure**

Run: `flutter test test/staging/role_gate_policy_test.dart`

Expected: tests fail until Customer role policy and route selection are implemented.

- [ ] **Step 3: Implement Customer routing and build configuration**

Extend the role gate to recognize `customer` and route authorized Customer users to `BottomNavBar`; keep the current Admin and Manager/Operator branches and their permission checks. Do not grant a Customer role in the Flutter client. If the Worker returns no Customer role, show a clear access-denied/onboarding message and do not reveal customer data.

Add a `customer` Android product flavor. Preserve the current Admin and Manager application IDs and labels. Use the existing legacy Customer application ID only after confirming it against the installed Customer app and Firebase registration; do not silently change the package identity. Add a Customer staging build step and a separately named APK artifact to the workflow. Customer staging Firebase app registration must use its own registered Android app ID and SHA fingerprints; never reuse Admin or Manager Firebase app IDs.

- [ ] **Step 4: Verify the focused pass**

Run: `flutter test test/staging/role_gate_policy_test.dart`

Expected: all role-policy cases pass, and no unauthorized role can reach another app's dashboard.

- [ ] **Step 5: Run the affected integration check**

Run: `flutter analyze`; then run the workflow's Admin and Manager staging build commands. Run the Customer flavor build only after its package ID and Firebase Android app registration are confirmed.

Expected: existing Admin and Manager variants still compile; the Customer variant compiles with its own application ID and Firebase app ID once registration is complete.

- [ ] **Step 6: Commit the passing deliverable**

```bash
git add lib/staging/role_gate_screen.dart lib/staging/nimo_staging_api.dart lib/screens/splashscreen/splash_screen.dart android/app/build.gradle .github/workflows/nimo-staging-apks.yml test/staging/role_gate_policy_test.dart
git commit -m "feat: add customer staging app role route"
```

### Task 3: Build the shared NiMo design system and premium Customer experience

**Files:**
- Create (proposed): `lib/theme/nimo_theme.dart`
- Create (proposed): `lib/widgets/nimo_app_header.dart`
- Create (proposed): `lib/widgets/nimo_banner_carousel.dart`
- Create (proposed): `lib/widgets/nimo_category_rail.dart`
- Create (proposed): `lib/widgets/nimo_service_card.dart`
- Modify: `lib/main.dart` to apply the shared theme.
- Modify: `lib/botton_nav_bar.dart`
- Modify: `lib/screens/home/home_screen.dart`
- Modify: `lib/screens/category/all_category_screen.dart`
- Modify: `lib/screens/application/all_applications_sreen.dart`
- Modify: `lib/screens/profile/profile_screen.dart`
- Modify: `lib/screens/menu/menu.dart`
- Create (proposed): `test/widgets/nimo_navigation_test.dart`
- Create (proposed): `test/screens/customer_home_test.dart`

**Interfaces:**
- `NimoTheme.light()`: one shared Material theme and NiMo color/type/shape tokens.
- `NimoAppHeader`: reusable brand header with optional search/action slots.
- `NimoBannerCarousel`: accepts already-loaded banner data and a local fallback asset; it does not fetch data or block the first frame.
- `NimoCategoryRail`: accepts category display models and selection callbacks.
- `NimoServiceCard`: accepts existing service display data and a navigation callback.
- Customer navigation retains existing real routes: Home, Categories/Services, Menu/My Applications, News/Notifications where supported, and Account/Profile. Final labels and order must map to actual destinations, not inert icons.

- [ ] **Step 1: Add focused failing widget tests**

Test:
1. Theme tokens are consistently applied to header, cards, buttons and navigation.
2. Customer bottom navigation opens the expected existing screen for every tab.
3. Banner carousel renders local fallback when no banner data is available and does not throw.
4. Category rail handles an empty list and long Marathi labels without overflow.
5. Service cards open only the supplied real destination.
6. Customer Home shows loading, empty and provider-error states without fabricated services or prices.
7. Small-screen widget tests report no layout overflow.

- [ ] **Step 2: Verify the relevant failure**

Run: `flutter test test/widgets/nimo_navigation_test.dart test/screens/customer_home_test.dart`

Expected: tests fail because the shared components and premium navigation behavior are not yet present.

- [ ] **Step 3: Implement the shared components and Customer UI**

Create a reusable NiMo theme using the existing pink brand color and local logo/assets. Use consistent typography, rounded cards, clear section headers, restrained elevation and comfortable touch targets. Build the Customer Home with a full-width responsive banner area, category icon rail, service search only if it can filter currently available service data, and service cards. Preserve existing application entry points, document upload/status flows, language selection, profile and help routes. Keep the current provider boundaries in this UI task; do not add new Firestore reads, new Worker endpoints or new database fields. Banner images load progressively and fall back to local NiMo artwork. Avoid random third-party placeholder images.

Refactor the Customer bottom navigation to make Home, Services/Categories, My Applications, Notifications/News and Profile easy to reach, while mapping each tab to an existing screen. Keep other existing functions such as wallet/help reachable from the appropriate More/Menu destination. Preserve localization support and Marathi-first visual hierarchy.

- [ ] **Step 4: Verify the focused pass**

Run: `flutter test test/widgets/nimo_navigation_test.dart test/screens/customer_home_test.dart`

Expected: all navigation, fallback, empty-state and small-screen tests pass.

- [ ] **Step 5: Run the affected integration check**

Run: `flutter analyze` and `flutter test`

Expected: no new analyzer errors, no broken Customer navigation and no layout overflow in the widget test sizes.

- [ ] **Step 6: Commit the passing deliverable**

```bash
git add lib/theme/nimo_theme.dart lib/widgets/nimo_app_header.dart lib/widgets/nimo_banner_carousel.dart lib/widgets/nimo_category_rail.dart lib/widgets/nimo_service_card.dart lib/main.dart lib/botton_nav_bar.dart lib/screens/home/home_screen.dart lib/screens/category/all_category_screen.dart lib/screens/application/all_applications_sreen.dart lib/screens/profile/profile_screen.dart lib/screens/menu/menu.dart test/widgets/nimo_navigation_test.dart test/screens/customer_home_test.dart
git commit -m "feat: add shared NiMo design system and customer home"
```

### Task 4: Deliver separate premium Admin and Manager/Operator dashboards

**Files:**
- Modify: `lib/staging/staging_dashboard.dart` or extract it into role-specific screens without changing the public `StagingDashboard(role, api)` entry point.
- Create (proposed): `lib/staging/admin_dashboard_screen.dart`
- Create (proposed): `lib/staging/manager_dashboard_screen.dart`
- Create (proposed): `lib/staging/widgets/staging_bottom_navigation.dart`
- Create (proposed): `lib/staging/widgets/staging_more_menu.dart`
- Modify: `lib/staging/staging_content_screen.dart`
- Modify: `lib/staging/staging_manager_operators_screen.dart`
- Modify: `test/staging/staging_dashboard_test.dart`

**Interfaces:**
- Keep `StagingDashboard({required String role, required NimoStagingApi api})` as the role-gated entry point.
- Admin bottom navigation: Home, Applications, Accounts, More.
- Manager/Operator bottom navigation: Home, My Applications, Notifications, More.
- Shared dashboard widgets consume the existing `NimoStagingApi` methods; no new API path is assumed.
- Existing detail, assignment, catalog, content and private-document download screens remain the action destinations where supported.

- [ ] **Step 1: Add focused failing dashboard tests**

Test:
1. Admin sees Home, Applications, Accounts and More; Admin More contains only existing Admin destinations.
2. Manager/Operator sees Home, My Applications, Notifications and More; no account, service, category or banner-management actions appear.
3. Manager/Operator application list contains only records returned by the role-filtered Worker API.
4. Admin and Manager dashboards show skeleton/loading, empty, retry and loaded states.
5. Summary counts are derived from fetched records/statuses only; no hardcoded totals appear.
6. Admin can open existing assignment/account/catalog/content routes; Manager can open only assigned application and permitted document routes.
7. Logout clears Firebase Auth and returns to the login route.

- [ ] **Step 2: Verify the relevant failure**

Run: `flutter test test/staging/staging_dashboard_test.dart`

Expected: tests fail because the current dashboard shares one application-list body and has no role-specific hybrid navigation.

- [ ] **Step 3: Implement the role-specific dashboards**

Extract a shared branded shell and role-specific dashboard bodies. Admin Home presents API-backed operational summaries, quick actions and recent applications; Accounts opens the existing Manager/Operator account screen; More groups service/category/content/notifications/settings/logout actions. Keep reports/payments hidden or explicitly unavailable when the current API has no supported data/action.

Manager Home presents assigned-work priorities and status summaries based only on the Worker-filtered `GET /applications` response; My Applications opens assigned applications; Notifications uses the existing notification endpoint only if the current app screen/API is wired; More exposes documents, submitted/completed work, profile/help/logout only when the destination exists. Keep private document downloads through the existing authenticated API. Do not add a Manager route to Admin account or catalog screens.

Provide pull-to-refresh, empty state, API error/retry state and non-blocking loading skeletons. Do not wait for a full application list before rendering the dashboard shell.

- [ ] **Step 4: Verify the focused pass**

Run: `flutter test test/staging/staging_dashboard_test.dart`

Expected: all role visibility, destination, loading, empty and error-state assertions pass.

- [ ] **Step 5: Run the affected integration check**

Run: `flutter analyze` and `flutter test`

Expected: existing application details, assignment, Manager/Operator account, catalog/content editing and private document flows remain functional.

- [ ] **Step 6: Commit the passing deliverable**

```bash
git add lib/staging/staging_dashboard.dart lib/staging/admin_dashboard_screen.dart lib/staging/manager_dashboard_screen.dart lib/staging/widgets/staging_bottom_navigation.dart lib/staging/widgets/staging_more_menu.dart lib/staging/staging_content_screen.dart lib/staging/staging_manager_operators_screen.dart test/staging/staging_dashboard_test.dart
git commit -m "feat: add role-specific premium admin and manager dashboards"
```

### Task 5: Verify all three staging apps, startup speed and security boundaries

**Files:**
- Modify: `.github/workflows/nimo-staging-apks.yml`
- Modify: `test/widget_test.dart` and focused tests from Tasks 1–4 as required by verified failures.
- Modify: `cloudflare/worker/test` only if an existing authorization regression is discovered; do not change Worker behavior in this UI phase.
- Create (proposed): `docs/testing/nimo-three-app-staging-acceptance.md`

**Interfaces:**
- CI outputs separately named Customer, Admin and Manager/Operator staging APK artifacts.
- Worker role tests remain the authority for server-side data access; Flutter tests verify that the UI does not expose role-inappropriate navigation.
- Performance report records cold/warm start timings and first usable screen timings without collecting user-identifying data.

- [ ] **Step 1: Add/complete end-to-end acceptance coverage**

Cover:
1. Customer Google Sign-In, Customer role gate, service/category discovery, application list, document upload/status and profile destinations.
2. Admin Google Sign-In, Admin role gate, application list/detail, assignment, Manager/Operator account management, catalog/content management.
3. Manager/Operator Google Sign-In, role gate, assigned application list/detail and private document download.
4. Cross-role denial: Customer cannot open Admin routes; Manager/Operator cannot open Admin routes; a user with no required role sees access denied.
5. FCM disabled, denied permission, delayed token and failed topic subscription do not block first usable screen.
6. Offline/slow network shows usable shell plus retry state; no fake metrics or data appear.
7. Private document URLs are not exposed publicly and auth tokens are never logged.

- [ ] **Step 2: Verify the relevant failures**

Run: `flutter test`

Expected: all focused tests from Tasks 1–4 and the existing Flutter suite pass. Run Worker tests with `cd cloudflare/worker && npm test`; expected existing authorization tests pass unchanged.

- [ ] **Step 3: Build staging artifacts**

Run: `flutter pub get`, `flutter gen-l10n`, `flutter analyze`, `flutter test`. Then build all three flavors in staging debug mode using the registered Customer/Admin/Manager Firebase Android app IDs and the staging Worker URL. Keep APK names and artifacts separate. Do not create a Production-signed APK in this task.

- [ ] **Step 4: Verify performance and security**

Run each app in Profile/Release-like staging mode on the same Android device. Record at least five cold starts and five warm starts per app; report median and slowest observed time. Capture timestamps for Firebase core init, first Flutter frame, role-check completion, first dashboard frame and first API data. Compare with the pre-change baseline. Treat the design targets (warm usable screen around 1 second; cold-start P50 ≤2.5 seconds and P95 ≤4 seconds on a mid-range phone) as goals, not guaranteed results.

Run: `cd cloudflare/worker && npm test && npm run typecheck`

Expected: Worker authorization tests and typecheck remain green; no production Worker or D1 changes are made.

- [ ] **Step 5: Complete device acceptance**

Install all three staging APKs separately. Verify correct app name/icon, Google Sign-In, language selection, role-specific menus, small-screen layout, banner fallback, real navigation, application/document flows, logout and relaunch. Record actual timings and any device-only issue in `docs/testing/nimo-three-app-staging-acceptance.md`. Do not mark the work complete until all three apps pass.

- [ ] **Step 6: Commit the verified deliverable**

```bash
git add .github/workflows/nimo-staging-apks.yml test docs/testing/nimo-three-app-staging-acceptance.md
git commit -m "test: verify all three NiMo staging apps"
```

---

## Unresolved product and setup decisions

1. **Customer role provisioning:** The current Worker `/me` endpoint returns roles from D1, but the observed auth flow only claims an Admin-created Manager/Operator invitation; it does not automatically grant a Customer role. Choose whether new verified Google accounts receive the Customer role automatically on first sign-in, or whether Admin approval/invitation is required. Until decided, the plan denies access to accounts without an explicit Customer role and never grants that role from the client.
2. **Customer Firebase staging registration:** The current staging workflow has separate registered Firebase Android app IDs for Admin and Manager, but no Customer staging app ID was found. The Customer flavor needs its own registered package/application ID and Firebase Android app registration/SHA fingerprints before its APK can authenticate against the staging Firebase project.
3. **Customer data backend boundary:** The current Customer screens/providers still read Firestore, while the approved UI specification says not to change Worker API contracts. The previously stated target architecture is Firebase Authentication only, with application/service/content data on Cloudflare Worker/D1/R2. Confirm whether Customer data migration and the required Worker endpoints are part of this implementation or a separate phase. The UI tasks must not silently add more Firestore dependencies or invent Worker endpoints.
