Plan: docs/plans/2026-12-30-nimo-staging-workers-api.md

Task 1: complete — Worker scaffold, /health route, staging-only Wrangler config, CI workflow. GitHub Actions run 52775073122 passed tests, typecheck and Wrangler dry-run.
Task 2: complete — Firebase Identity Toolkit token lookup and D1 active-role resolution; authenticated /me route. GitHub Actions run 52775495258 passed.
Task 3: complete — D1 role-scoped application list/detail reads, private-field allowlist, retailer deny-by-default, /api/v1 route prefix. GitHub Actions run 52776934945 passed: 6 test files, 21 tests; TypeScript check passed; Wrangler deploy --dry-run passed.
Task 4: complete — staging configuration and setup documentation. GitHub Actions run 52776934945 passed.
Task 5: complete — Admin-only assignment/reassignment to active Manager/Operator; assignment and audit events; allowed status transitions for Admin and assigned Manager/Operator; status/audit events; seven-day document deletion schedule on Admin completion; schedule cleared on reopen. Payment state is never modified by status routes. GitHub Actions run 52779801876 passed: 9 test files, 39 tests; TypeScript check passed; Wrangler deploy --dry-run passed.

Current branch: feature/cloudflare-data-migration
Latest code commit verified by CI: aba5f5d27c72fbde39e1bece7175d01086bf10f1
Latest documentation commit: 9757ebe7f266bcdb35698941d42d2d4368365e1f

Not provisioned or deployed: no D1 database, D1 binding, R2 binding, Worker secret, Cloudflare deployment or custom domain. No Firebase export/import, no app APK change, no production DNS change, no legacy server change.

Remaining implementation before a real staging pilot: create and bind a separate staging D1 database after schema review; add private R2 upload/download; add server-side payment order/webhook verification and paid-download gate; add FCM and the scheduled seven-day retention worker; inspect Admin and Manager/Operator source projects and integrate all three apps. Retailer access and deliverable retention remain open product decisions. The status API records the seven-day deletion due date, but no deletion job exists yet.
