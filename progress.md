Plan: docs/plans/2026-12-30-nimo-staging-workers-api.md

Task 1: complete — Worker scaffold, /health route, staging-only Wrangler config, CI workflow. GitHub Actions run 52775073122 passed tests, typecheck and Wrangler dry-run.
Task 2: complete — Firebase Identity Toolkit token lookup and D1 active-role resolution; authenticated /me route. GitHub Actions run 52775495258 passed.
Task 3: complete — D1 role-scoped application list/detail reads, private-field allowlist, retailer deny-by-default, /api/v1 route prefix. GitHub Actions run 52776934945 passed: 6 test files, 21 tests; TypeScript check passed; Wrangler deploy --dry-run passed.
Task 4: complete — staging configuration and setup documentation. GitHub Actions run 52776934945 passed.
Task 5: complete — Admin-only assignment/reassignment to active Manager/Operator; assignment and audit events; allowed status transitions for Admin and assigned Manager/Operator; status/audit events; seven-day document deletion due date on Admin completion; schedule cleared on reopen. Payment state is never modified by status routes. GitHub Actions run 52779801876 passed: 9 test files, 39 tests.
Task 6: code complete — authenticated private R2 upload/list/download routes; application-role checks; PDF/JPEG/PNG signature validation; 15 MB limit; safe metadata only; random R2 keys; audit records; no public URLs; customer generated-output downloads blocked until D1 payment_status is exactly paid. GitHub Actions run 52781072551 passed: 11 test files, 49 tests; TypeScript check and Wrangler deploy --dry-run passed.
Task 7: config prepared — Wrangler declares DOCUMENTS binding for the separate staging bucket nimo-staging-private-documents and a daily 02:00 UTC cron trigger. D1 binding awaits the database_id from Cloudflare.
Task 8: code added — scheduled seven-day cleanup scans only completed applications whose documents_delete_after is due, rechecks the application before processing, deletes only non-generated_output documents from private R2, marks metadata deleted and writes audit events. Generated certificate outputs are intentionally preserved for post-payment customer download. Unit tests added; awaiting CI result.

Current branch: feature/cloudflare-data-migration

Not provisioned or deployed: no staging D1 binding, no Worker secrets or Cloudflare deployment. R2 staging binding is in Wrangler but Cloudflare-side bucket existence/binding has not been verified from this workspace. No Firebase export/import, no app APK change, no production DNS change, no legacy server change. Existing production R2 bucket nimo-private-documents was not modified.

Next staging work: retrieve the staging D1 database_id from Cloudflare and add the D1 binding; review/apply schema to staging; configure Firebase project settings outside source control; then request explicit approval before deploying to workers.dev. Further work: payment webhook/order verification, FCM, inspect Admin and Manager/Operator source projects, and integrate/test all three apps. Retailer access remains an open product decision.
