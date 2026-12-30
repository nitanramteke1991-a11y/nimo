Plan: docs/plans/2026-12-30-nimo-staging-workers-api.md

Task 1: complete — Worker scaffold, /health route, staging-only Wrangler config, CI workflow. GitHub Actions run 52775073122 passed tests, typecheck and Wrangler dry-run.
Task 2: complete — Firebase Identity Toolkit token lookup and D1 active-role resolution; authenticated /me route. GitHub Actions run 52775495258 passed.
Task 3: complete — D1 role-scoped application list/detail reads, private-field allowlist, retailer deny-by-default, /api/v1 route prefix. GitHub Actions run 52776934945 passed: 6 test files, 21 tests; TypeScript check passed; Wrangler deploy --dry-run passed.
Task 4: complete — staging configuration and setup documentation. GitHub Actions run 52776934945 passed.
Task 5: complete — Admin-only assignment/reassignment to active Manager/Operator; assignment and audit events; allowed status transitions for Admin and assigned Manager/Operator; status/audit events; seven-day document deletion due date on Admin completion; schedule cleared on reopen. Payment state is never modified by status routes. GitHub Actions run 52779801876 passed: 9 test files, 39 tests.
Task 6: code complete — authenticated private R2 upload/list/download routes; application-role checks; PDF/JPEG/PNG signature validation; 15 MB limit; safe metadata only; random R2 keys; audit records; no public URLs; customer generated-output downloads blocked until D1 payment_status is exactly paid. GitHub Actions run 52781072551 passed: 11 test files, 49 tests; TypeScript check and Wrangler deploy --dry-run passed.
Task 7: config prepared — Wrangler now declares the DOCUMENTS binding for the separate staging bucket nimo-staging-private-documents. Production bucket remains unbound. Cloudflare-side bucket existence/binding is not independently verified here. D1 binding remains pending creation of a separate staging database.

Current branch: feature/cloudflare-data-migration
Latest code commit verified by CI before Task 7: 742169854f471e7941704e0cf5b8bf0f249b48f2

Not provisioned or deployed: no staging D1 database/binding, no Worker secrets or Cloudflare deployment. No Firebase export/import, no app APK change, no production DNS change, no legacy server change. Existing production R2 bucket nimo-private-documents was not modified.

Next staging work: create and bind a separate staging D1 database after schema review; configure Firebase project settings outside source control; then request explicit approval before deploying to workers.dev. Further work: payment webhook/order verification, FCM, scheduled seven-day deletion worker, inspect Admin and Manager/Operator source projects, and integrate/test all three apps. Retailer access and deliverable retention remain open product decisions.
