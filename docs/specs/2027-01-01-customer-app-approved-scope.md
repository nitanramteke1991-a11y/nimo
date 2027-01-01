# NiMo Customer App — Approved Product Scope

**Status:** Owner-approved target specification for staging implementation  
**Date:** 2027-01-01  
**Branch:** `feat/customer-content-api` (stacked on Customer UI PR #17)

## Non-negotiable navigation and header

The Customer app bottom navigation has exactly five entries in this order:
1. Home
2. All Services
3. News
4. Play
5. Official Website

Do not add Wallet, Applications, Profile, or Notifications as bottom tabs. Home header contains the language selector (Marathi, Hindi, English), notification icon and profile icon; the search field sits immediately below the top header. Keep NiMo's pink/white brand identity. Preserve required legacy app functionality after auditing the actual legacy screens and source.

## Home

- Admin-managed, swipeable/auto-advancing banners.
- Immediately below banners, show these three sections in this order:
  1. `आता चालू असलेल्या योजना`
  2. `सर्वात जास्त लाभ घेतलेल्या योजना`
  3. `नोकरीविषयक`
- Admin can add, edit, hide/show, reorder sections, set title/icon/image and select the schemes/services in each section.
- Show optional Admin-featured important GRs and shortcuts to Wallet and My Subscription.
- Content changes are server-driven and must not require an APK update.

## All Services

- Display verified service categories and service detail/application flows.
- Include distinct `ऑफलाइन अर्ज व दाखले` and `शासन निर्णय (GR)` entries.
- Offline forms: Admin adds/replaces PDF, title, description and category; Customer can preview, download, share and print.
- GR: show recent Maharashtra Government GR records when a reliable official source/feed/API supports it. Admin can also add GR records from other official government sources by URL or PDF, with title, department, date, GR number, summary and source attribution. Admin can edit, feature, hide and remove entries. Do not claim automatic daily sync without an official supported feed/API.

## News

- Three areas: Live Channel, Breaking News, and a day-long headline feed similar to Dailyhunt.
- Each item may show thumbnail, headline, short summary, publisher/source and publication time.
- Clicking a headline opens the original publisher's official article page; do not copy full articles into NiMo.
- Use permitted official RSS/API/feed sources and retain source attribution. Admin manages live-channel links and curated breaking-news items.

## Play

- Vertical reels-style short videos about government schemes/services.
- Show scheme name, short explanation, eligibility, required documents and Apply action.
- Admin uploads and manages videos, descriptions, category, publication state and apply destination.

## Official Website

- Open an in-app directory page, not the NiMo home page.
- Provide verified official portals for PAN, Voter ID, Aadhaar, Driving Licence, Passport, Ration Card, Scholarship and other government services.
- Explain the required acknowledgement/reference/EID/URN for status checks where applicable.
- Open the official portal directly. Never collect OTPs, passwords or portal credentials inside NiMo.

## Profile

Include:
- My Applications: application ID, service, date, status, assigned Manager/Operator where appropriate, documents and available result.
- History: prior applications/services and separate wallet/subscription/payment/refund history.
- My Wallet: balance, add money, ledger/transactions and refunds.
- My Subscription: available plans, current plan, price, benefits, validity, start/expiry, renew/upgrade and payment history.
- Help & Support: call/WhatsApp, FAQ and complaint/status.
- Refer & Earn.
- Terms & Conditions.
- Privacy Policy.
- Logout.
- Delete Account with clear confirmation and lawful retention safeguards.

Wallet and subscription are separate accounting concepts. Do not store customer funds or represent a database number as a regulated wallet; use an appropriate legally authorised payment/wallet arrangement after compliance review.

## Notifications and languages

- Notifications for application status, completion, schemes, GRs, breaking news, subscription and wallet events, and Admin announcements.
- Language selector supports Marathi, Hindi and English. Menus, section headings, notifications and available content follow the selected language; if a translation is unavailable, show the original text.

## Security and operational constraints

- Google Sign-In only; no SMS OTP.
- Server-side role and access checks; Customer sees only their own applications/documents.
- Manager/Operator is one combined role and can access only assigned work and permitted documents.
- Private document storage; no public URLs or client-exposed storage keys.
- Completed application documents are planned for automatic deletion seven days after Admin marks an application Completed; pending/in-progress files are retained. Preserve required metadata and comply with applicable legal retention.
- Verify payments server-side; maintain audit trails.
- All content is staging-first. Do not mutate the legacy production Firestore/Storage data or production configuration.
- Do not merge or deploy without the owner's explicit approval.
- Do not claim a feature is complete until tests, CI, Android build and relevant device workflow checks pass.

## Implementation gates

1. Audit actual legacy Customer/Admin/Manager screens and data contracts; preserve real functions, not assumptions based only on collection names.
2. Build customer-safe, Admin-managed content APIs with publish/hide controls and private media handling.
3. Implement Home and five-item navigation, then All Services/Offline Forms/GR, News, Play and Official Website.
4. Implement Profile, applications/history, wallet and subscription only with verified backend/payment contracts.
5. Add Marathi/Hindi/English localization and notifications.
6. Test role isolation, publication visibility, external links, file permissions, application lifecycle, payment verification, APK install and small-screen UI.
7. Keep the staging PR chain separate; owner approval is required before merge or deployment.
