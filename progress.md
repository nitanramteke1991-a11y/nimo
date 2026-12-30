Plan: docs/plans/2026-12-30-nimo-staging-workers-api.md

Task 1: complete — Worker scaffold, /health route, staging-only Wrangler config, CI workflow. GitHub Actions run 52775073122 passed tests, typecheck and Wrangler dry-run.
Task 2: complete — Firebase Identity Toolkit token lookup and D1 active-role resolution; authenticated /me route. GitHub Actions run 52775495258 passed.
Task 3: complete — D1 role-scoped application list/detail reads, private-field allowlist, retailer deny-by-default, /api/v1 route prefix. GitHub Actions run 52776934945 passed: 6 test files, 21 tests; TypeScript check passed; Wrangler deploy --dry-run passed.
Task 4: complete — staging configuration and setup documentation. GitHub Actions run 52776934945 passed.

Current branch: feature/cloudflare-data-migration
Latest verified Worker commit: 287b16f3e56e76131a3b4c8772c81fa9e67f3c5b

Not provisioned or deployed: no D1 database, D1 binding, R2 binding, Worker secret, Cloudflare deployment or custom domain. No Firebase export/import, no app APK change, no production DNS change, no legacy server change.

Remaining implementation before a real staging pilot: create and bind a separate staging D1 database after schema review; add Admin assignment and status transition endpoints; add private R2 upload/download; add server-side payment order/webhook verification and paid-download gate; add FCM and seven-day retention; inspect Admin and Manager/Operator source projects and integrate all three apps. Retailer access and deliverable retention remain open product decisions.
