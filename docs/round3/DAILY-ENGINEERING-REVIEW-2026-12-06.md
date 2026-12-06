# ProjectVault Daily Engineering Review — 2026-12-06

## Repository and branch (verified)
- Repository: `Coding-warrior212/Project-Vault`.
- Branch: `round3-development`.
- Current branch HEAD: `c89fd4a7495a0aa3791da3b592c6457ebfe315d9` (`docs: add Dec 5 ProjectVault engineering review`), parent `b130f8394aed31af268b8e6fa4944054547e5b0f`.
- Compare against `main`: diverged, 333 commits ahead and 3 behind; merge base `67cd33b0a003c7590c12f5d18a5b2a316167a1ea`.
- Branch protection is disabled; required status checks are off.
- PR #3 is open, unmerged, targets `main`, and is a separate OAuth error-handling change. No merge/rebase/reset/push was performed in this review.

## CI (verified)
- Source-deletion fix commit `b130f8394aed31af268b8e6fa4944054547e5b0f`: push workflow run [#47271511703](https://github.com/Coding-warrior212/Project-Vault/actions/runs/47271511703) completed successfully.
- Current branch HEAD `c89fd4a7495a0aa3791da3b592c6457ebfe315d9`: push workflow run [#47484774705](https://github.com/Coding-warrior212/Project-Vault/actions/runs/47484774705) completed successfully.
- The successful workflow is the repository's Round 3 verification workflow. No claim is made about a local test run in this review.

## Source deletion fix (verified in branch and CI)
- `src/services/workspaceCloud.ts` uses DELETE `.select('id')` and `assertAffectedRows` to fail closed when PostgREST returns no affected rows without an error.
- This addresses false-success on RLS-filtered zero-row deletion.
- It does not make Storage deletion and database deletion atomic. The current cross-service order still requires a recoverable cleanup/outbox or compensation design and failure-injection coverage.

## New confirmed M4 scalability gap
- Current `loadWorkspaceData()` performs six parallel PostgREST queries (`sources`, `claims`, `conflicts`, `missing_info`, `questions`, `activity_events`) filtered by workspace and ordered only by `created_at DESC`.
- No `.range()`, cursor, or pagination loop is present in the inspected implementation.
- This means results can be truncated at the effective PostgREST row cap. The local `supabase/config.toml` max-row setting is not proof of the hosted API cap; hosted effective configuration remains unverified.
- Follow-up: implement deterministic bounded pagination (stable secondary key, explicit page size, safe termination) and test more than one page for all six collections, including equal timestamps and empty final pages. Do not assume a 1,000-row hosted cap without verifying it.

## Connected Supabase — read-only facts
- Project `asjxqshuvepjsqzttafc`: `ACTIVE_HEALTHY`, PostgreSQL 17.11.0.019, region `ap-northeast-2`.
- Hosted migration ledger contains 11 versions: 20261116131337, 20261116131347, 20261116131412, 20261116131415, 20261116131418, 20261116131422, 20261116131429, 20261116131432, 20261116131443, 20261116131446, 20261116131735.
- Public schema has 14 listed application tables; all 14 report RLS enabled. Table row counts are nonzero in several tables (e.g. workspaces 2, workspace_members 2, sources 7, claims 13); this is not an empty project.
- A read-only `information_schema.role_table_grants` query confirms `anon` has SELECT on `workspace_members`; `authenticated` has SELECT/INSERT/UPDATE/DELETE; `service_role` has its expected broad table privileges. This illustrates that RLS enablement does not remove SQL grants.
- Security issues endpoint reports 9 authenticated SECURITY DEFINER warnings and 1 leaked-password-protection warning. The latter is a free-tier limitation; do not recommend a paid upgrade.
- Existing branch audit documentation records anonymous SELECT grants on all 14 application tables, ten anonymous SELECT policies, hosted owner-policy/trigger drift, and three unnecessary hosted service-role RPC grants. These remain blockers until rechecked and addressed through an approved managed change process.

## Milestone status
- M1 — Development foundation: PARTIAL; branch is unprotected and diverged (333 ahead / 3 behind).
- M2 — Supabase compatibility/security: OPEN. Hosted ACL/default-privilege drift, owner-delete guard mismatch, service-role RPC grants, and managed PostgREST/Auth/Storage/Realtime acceptance remain.
- M3 — Auth & RBAC: PARTIAL; full managed provider/email and five-role/tenant-isolation acceptance remains.
- M4 — Cloud persistence & Realtime: PARTIAL; pagination, recoverable Storage cleanup, real Storage lifecycle and Broadcast/revocation acceptance remain.
- M5 — Promised integrations: PARTIAL; private GitHub authorization/sync and automated impact propagation require end-to-end evidence.
- M6 — Judge Demo: previously verified as browser-local and Supabase-free; keep that evidence separate from managed-backend evidence.
- M7 — Security & E2E: CI green on current HEAD; managed adversarial acceptance remains.
- M8 — Final submission: OPEN; release evidence and final acceptance remain.

## Exact next engineering actions
1. Add a reusable paginated PostgREST loader with deterministic ordering and bounded page size; add unit tests for >1 page, same-timestamp rows, empty terminal page, and errors.
2. Design recoverable source-file deletion (soft-delete/outbox or compensation) before changing cross-service ordering; test failures after each step.
3. Add direct and concurrent owner-membership DELETE tests in disposable PostgreSQL, in addition to the already existing two-session competing-transfer regression.
4. Continue managed Supabase acceptance planning without applying migrations or changing live configuration.
5. Resolve branch governance/history deliberately; do not merge or rebase automatically.

## Safety
Only GitHub reads and read-only Supabase project/catalog/Advisor queries were used. No live schema/data/Auth/Storage changes, migrations, deployments, merges, secret changes, or paid resources were used. No user action is required for today's safe development work.
