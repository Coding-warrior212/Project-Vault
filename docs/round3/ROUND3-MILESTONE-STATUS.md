# ProjectVault Round 3 — Milestone Status

## Current verified snapshot — 2026-12-02

- Live GitHub branch API reports `round3-development` at `bf5b8a144d75c040db31523df6b7544cb6b47963` (2026-12-02 05:57:22 UTC). Branch protection is disabled and required status checks are off.
- GitHub compare against `main`: **329 ahead / 3 behind**, merge base `67cd33b0a003c7590c12f5d18a5b2a316167a1ea`.
- Latest branch-head workflow [#46820910396](https://github.com/Coding-warrior212/Project-Vault/actions/runs/46820910396) completed successfully on `bf5b8a1`; both PostgreSQL 17 database/adversarial and application/server/typecheck/build/Playwright jobs passed.
- PR #3 remains open, unmerged, and targets `main` from `fix/oauth-invite-reliability`.
- Development contains 18 migration files. The hosted ledger contains 11 versions; all 11 hosted versions have matching version-prefixed files in development, plus 7 development-only migrations.
- Hosted project `asjxqshuvepjsqzttafc` is `ACTIVE_HEALTHY`, PostgreSQL 17.11.0.019. Read-only catalog checks confirm 14 public application tables with RLS 14/14, 56 public policies, 11 hosted migration versions, 11 Realtime publication tables, and a private 50 MiB `projectvault-sources` bucket.
- Hosted `anon` retains SELECT table privileges on all 14 public application tables; ten SELECT policies include `anon`.
- Hosted `workspace_members_delete_policy` does not exclude owner rows; `enforce_workspace_member_guards()` lacks `OWNER_DELETE_REQUIRES_TRANSFER`; the AFTER-trigger owner count does not serialize concurrent owner removals.
- Hosted `service_role` retains EXECUTE on `create_workspace_atomic`, `transfer_workspace_ownership_atomic`, and `change_workspace_member_role_atomic`.
- `acldefault('f','postgres'::regrole)` returns `{=X/postgres,postgres=X/postgres}`, confirming implicit global PUBLIC EXECUTE. Explicit `public` default ACLs also grant anon/authenticated/service_role privileges on future tables, sequences and functions.
- Storage object DELETE is limited to authenticated owner/admin/editor membership derived from the workspace folder prefix; UPDATE is denied. The private bucket allows PDF, Markdown, plain text and octet-stream up to 50 MiB.
- The Realtime messages SELECT policy is authenticated-only and checks private workspace topics against current membership. The hosted publication contains 11 public tables; actual managed Broadcast delivery/revocation behavior remains unverified.
- Added `scripts/test-owner-transfer-concurrency.sh` and wired it into `scripts/validate-db-local.sh`. The test uses two real PostgreSQL sessions in disposable PostgreSQL 17: one transfer holds the workspace membership locks, a second transfer is confirmed blocked, then the first succeeds and the second is rejected with `OWNER_ONLY`; final state has exactly one owner. CI [#46820910396](https://github.com/Coding-warrior212/Project-Vault/actions/runs/46820910396) passed this test. This verifies competing transfer serialization in the local harness, not direct concurrent DELETE behavior or the managed Supabase project.
- `deleteWorkspaceSource()` still deletes Storage objects before the source row and does not verify affected rows. A recoverable cleanup/outbox or compensation design remains an M4 task; reversing the order blindly risks orphaned private objects.
- `loadWorkspaceData()` still issues six unpaginated workspace queries. Repository `supabase/config.toml` sets local `api.max_rows = 1000`; hosted `current_setting('pgrst.db_max_rows', true)` returned NULL, so the effective hosted cap is unknown. No truncation has been demonstrated.
- Gemini routes validate Supabase Auth, reject anonymous users, check workspace membership through the caller JWT/RLS, enforce route-specific roles, and fetch workspace data server-side. The current unit test still covers only the non-anonymous user-shape helper; full Auth/membership/role integration and live key availability remain unverified.
- Supabase Security issues: 9 authenticated SECURITY DEFINER warnings, 1 leaked-password-protection warning, 1 informational private capability-table finding. Performance issues: 15 unindexed foreign keys and 9 unused indexes. Health issues: 0. The leaked-password control remains a free-tier limitation; no paid upgrade is proposed.

### Current eight-milestone status

| Milestone | Status | Remaining gate |
|---|---|---|
| M1 — Development foundation | In progress | 329-ahead/3-behind divergence; branch protection disabled; PR #3 still open against main |
| M2 — Supabase foundation | **Open — no sign-off** | Hosted ACLs/default privileges, owner guard, service-role grants, managed PostgREST/Auth/Storage/Realtime and role/tenant acceptance |
| M3 — Authentication & RBAC | Partial | Live Google provider/callback and email delivery; all five roles; invite lifecycle and Gemini integration tests |
| M4 — Cloud persistence & Realtime | Partial | Recoverable Storage cleanup, high-volume pagination, managed Storage and Broadcast tests |
| M5 — Promised improvements | Partial | Private GitHub OAuth/background sync and automatic graph dependency/staleness propagation |
| M6 — Judge Demo | Browser isolation verified | Preserve isolated local-demo regression; demo is not managed-backend evidence |
| M7 — Security & E2E | CI verified | Managed negative tests, role/tenant isolation, invite concurrency and Auth/Gemini integration |
| M8 — Final submission/deployment | Not ready | Complete acceptance evidence, contribution statements and separately authorized release |

**Milestone 2 remains OPEN — no managed Supabase compatibility/security sign-off.** Seven development-only migrations remain unapplied. No hosted migration, live schema/data change, Auth/Storage setting, deployment, merge, secret change or paid resource was used.

## Current verified snapshot — 2026-11-30

- Current branch head: `58ef1e8455c01478fec60cc74dc7829b9f45942c`.
- Compared with `main`: 320 ahead / 3 behind; merge base `67cd33b0a003c7590c12f5d18a5b2a316167a1ea`. Branch protection is disabled.
- CI run [#46363160421](https://github.com/Coding-warrior212/Project-Vault/actions/runs/46363160421) passed both jobs after the migration filename reconciliation.
- Development has 18 migration files: all 11 hosted version prefixes are present, plus 7 development-only migrations. No duplicate versions were found. SQL blobs were preserved by the path-only rename; see [mapping](MIGRATION-VERSION-RECONCILIATION.md).
- Hosted Supabase remains `ACTIVE_HEALTHY` on PostgreSQL 17.11.0.019: 14 public tables, RLS 14/14, 56 public policies, 11 migration records, 11 Realtime publication tables, and a private 50 MiB source bucket.
- Hosted anonymous SELECT grants, future-object default privileges, owner-delete policy/trigger mismatch and three service-role actor-parameter RPC grants remain unresolved.

**Milestone 2 remains OPEN — no sign-off.** CI uses disposable PostgreSQL and does not verify managed PostgREST/Auth/Storage/Realtime behavior. No hosted migration or live schema/data change was made.

## Executive status

At the start of the 2026-11-29 review, the code-bearing `round3-development` head was `eed61ea115f0a60ba144b5632ddaa798f6b7f678`. Compared with `main` (`5f3657cffe0fada2ebb22a32814492dd1c48965c`), GitHub reports the branch as diverged: **317 commits ahead, 3 behind**, with merge base `67cd33b0a003c7590c12f5d18a5b2a316167a1ea`. Branch protection remains disabled; PR #3 remains open against `main` from `fix/oauth-invite-reliability`. This review adds a documentation-only commit after the code-bearing head.

The code-bearing head `eed61ea115f0a60ba144b5632ddaa798f6b7f678` passed both jobs in [#46229530248](https://github.com/Coding-warrior212/Project-Vault/actions/runs/46229530248). The run applied all 18 development migrations in disposable PostgreSQL 17, passed schema/adversarial assertions, server tests, TypeScript, production build, Chromium setup, and Playwright E2E. The prior documentation head `904a8aaba14f332a06e29ccb008a77478a9f55b3` also passed both jobs in [#46111562404](https://github.com/Coding-warrior212/Project-Vault/actions/runs/46111562404).

The connected Supabase project `asjxqshuvepjsqzttafc` is `ACTIVE_HEALTHY` on PostgreSQL 17.11.0.019. Fresh read-only checks confirm 14 public application tables with RLS enabled on 14/14, 56 policies, 11 hosted migration records, 11 Realtime publication tables, and a private `projectvault-sources` bucket. Hosted anonymous SELECT grants remain on all 14 application tables; ten SELECT policies include `anon`. The hosted `postgres` defaults retain API-role grants for future public tables/sequences/functions and PostgreSQL's built-in global PUBLIC EXECUTE default. The hosted membership DELETE policy and trigger still lack the development atomic-owner guard, and `service_role` can still execute the two actor-ID workspace RPCs. Development contains corrective migrations; none has been applied to the hosted project.

**Milestone 2 remains open; no milestone is fully signed off.** Managed PostgREST/Auth/Storage/Realtime behavior, five-role/tenant isolation, invite lifecycle, and two-session owner concurrency remain unverified. No live schema/data, Auth/Storage configuration, secrets, deployment, merge, or paid resources were changed.

## Eight-milestone tracker

| # | Milestone | Status | Verified progress | Remaining gates |
|---|---|---|---|---|
| 1 | Development foundation | In progress | Branch remains diverged from `main`; latest code-bearing head `38f57d0` passed CI and subsequent review commits are documentation-only. Branch protection is disabled; use the live branch page for exact commit counts. PRs #1, #2 and #4 merged; #3 remains open against `main` from a separate branch. The same Google OAuth thrown-error fix is already present in development. | Reconcile diverged history; decide branch governance; review bundle-size warning. |
| 2 | Supabase foundation | **Open — no sign-off** | Hosted: 14 public tables, RLS 14/14, 56 policies, 11 migration records, private capability schema inaccessible. Fresh checks confirm anon SELECT on 14/14 tables, broad postgres-owned public default ACLs, and hosted owner DELETE policy/trigger mismatch. Development has 18 migrations and now revokes service_role EXECUTE from actor-ID workspace creation/transfer RPCs. | Reconcile version prefixes: all 11 hosted SQL sources are now represented in development (10 byte-for-byte matches plus the recovered hosted-only migration); the first ten development filenames still use different version prefixes from hosted history. Seven development-only migrations remain (18 dev / 11 hosted / 10 main). Do not run `supabase db push` until version mapping is deliberately reconciled. Correct hosted ACL/default privileges and owner guard only through separately approved release. Complete PostgREST capability, five-role/tenant, Auth, invite, Storage, Realtime and two-session concurrency matrix. Review Advisor warnings. |
| 3 | Authentication and RBAC | In progress | Browser email/password, Google OAuth initiation, recovery and workspace selection exist. Server Gemini routes now verify Supabase user/session, reject anonymous users, query membership with user JWT/RLS and enforce route-specific roles. Invite redemption derives actor from Auth on server. | Verify live Google provider/callback, email confirmation/recovery delivery, invite expiry/revocation/replay/concurrency and all five roles. Full Gemini authorization integration tests and managed verification remain. PR #3 is open against `main`; its OAuth error-handling patch is already in development. |
| 4 | Cloud persistence and Realtime | Partial | Workspace-scoped cloud adapter, private source Storage paths, signed downloads, handover persistence and Realtime subscriptions exist. Hosted publication contains 11 tables; bucket is private (50 MiB). | Verify managed Storage lifecycle and replacement semantics, source-delete Storage/row consistency and cleanup recovery, actual membership-revocation Broadcast delivery, subscriptions/error recovery, and local-to-cloud import preservation. The membership-revocation migration is not hosted. |
| 5 | Three promised improvements | Partial | Shared workspace/invite foundation, public GitHub manual snapshots/sync, and derived source-to-claim evidence graph exist. | Private-repository GitHub OAuth/background sync and automated dependency/change-impact/staleness propagation are not implemented. |
| 6 | Judge Demo | **Browser isolation verified** | Interactive browser-local demo; tested edits/uploads remain isolated from default workspace storage and Supabase. Playwright isolation regression passes. | Keep regression. Do not describe it as read-only or as managed-backend security proof. |
| 7 | Security and E2E | Current code head CI verified | Run #46229530248 passed both jobs on code head `eed61ea`: PostgreSQL 17 applied all 18 migrations and passed schema/adversarial assertions; server tests, typecheck, production build and Playwright E2E also passed. | Managed role/tenant matrix, invite/owner concurrency, PostgREST capabilities, Storage/Realtime and Auth/Gemini integration acceptance. |
| 8 | Final deployment and submission | Not ready | Render last verified 2026-11-21: Free service auto-deploys from `main`, live commit `5f3657c`. No deployment was triggered. | Confirm Render workspace for read-only recheck. After gates, separately approve deployment/migration. Finish final PDF, improvements list, technical details, test evidence and verified team contributions. |

## Fresh hosted findings — 2026-11-22

- Hosted migration history: 11 entries. Development has 14 migration files; `main` has 10. Branch-only migrations: atomic owner-membership guard, membership-revocation Broadcast, anon helper EXECUTE revocation, and anon app-table access revocation. Hosted-only name: `restrict_security_definer_function_execution`; its exact SQL is unavailable. The new development ACL migration aligns observed anon EXECUTE privileges but does not reconstruct that hosted migration.
- All 14 public application tables have RLS enabled. API roles have no USAGE on `private`; `private.operation_capabilities` is accessible only to `postgres`. Realtime publication contains 11 public tables.
- Security Advisor: 9 WARNs for authenticated execution of SECURITY DEFINER helpers/RPCs, 1 WARN for leaked-password protection disabled (feature is Pro+; do not upgrade under free-only constraint), and 1 INFO for RLS/no policy on the inaccessible private capability table. Performance Advisor: 15 unindexed foreign keys and 9 unused indexes. Health Advisor: no lints.
- Development migration `20261122120000_revoke_anonymous_workspace_table_access.sql` removes anon SELECT from the 14 application tables and changes ten SELECT policies to authenticated-only. Schema assertions cover the table-grant and policy-role boundary. This assumes Judge Demo remains browser-local; hosted project was not changed.

## Current user action

No action is required for code or database work. To refresh Render read-only status, please confirm the workspace **Sakshamm's workspace**; I will not select a workspace on your behalf.

## Historical hosted Supabase baseline — read-only snapshot (2026-11-15)

Project `asjxqshuvepjsqzttafc`:
- PostgreSQL version: **17.11**.
- `supabase_realtime` publication: present.
- Application base tables in `public` and `private`: **0**.
- Migration history rows: **0**.
- `pgrst.db_schemas`: NULL from the read-only setting query; this does not prove the Dashboard's exposed-schema configuration.
- Security, Performance and Health Advisor responses: no lints on the empty schema; these are not a security sign-off for the proposed schema.

No schema, data, Auth provider, Storage, secret, or deployment settings were changed.

## Findings and changes from this review

1. **Migration runner coverage gap fixed:** `scripts/validate-db-local.sh` now applies every `supabase/migrations/*.sql` file in lexical order. Run #43681066786 passed the full migration set and updated schema assertions.
2. **Append-only audit integrity hardened:** migration 2 now drops source, claim and actor-user `ON DELETE SET NULL` foreign keys, and validates new source/claim references against the same workspace at INSERT time. The schema assertions passed in run #43681066786. The cross-workspace/source-deletion smoke tests and the oversized invite-body test passed in CI run #43681406630.
3. **Realtime completeness fixed:** `subscribeWorkspaceChanges` now subscribes to `activity_events`, matching `loadWorkspaceData`.
4. **Storage semantics:** the bucket is private, uploads use unique object paths with `upsert: false`, and the SQL UPDATE policy remains denied. Same-key replacement is intentionally unsupported until a narrowly scoped update policy and test are designed.
5. **AI availability:** extraction and conflict-analysis endpoints remain fail-closed with HTTP 503 until verified session, workspace, source and role authorization is implemented. This is a deliberate security mitigation, not a completed AI workflow.
6. **Judge Demo isolation verified:** Playwright now exercises the interactive claim-review and source-upload paths inside the demo, confirms the separate `ProjectVault_DB_judge_demo` store is used, checks the pre-existing `ProjectVault_DB` and default localStorage values after exit and reset, confirms demo records are cleared, and asserts no write requests are sent to Supabase/test backend hosts. The test is part of the required GitHub Actions job.

## Exact user actions

**Nothing is required from the user today.** Continue using the existing free local tooling. Do not create a paid Supabase branch or apply the draft migrations to the hosted project. When a real Auth/provider or local browser validation step becomes necessary, provide the exact dashboard clicks/commands and request only the required user-side action.

## Release rules

- Never apply these migrations to the hosted project without a separate explicit production approval.
- Never deploy, merge, change secrets, or modify live schema/data in this workflow. PR #1 and #2 are closed; closure does not authorize further release actions.
- Keep the service/secret key server-only; never use a `VITE_` prefix for it.
- Do not mark Milestone 2 complete based on PostgreSQL stubs or empty-schema advisors.
- The accepted Judge Demo is interactive within its isolated browser-local store; never claim it is read-only.
- Keep the passing Judge Demo browser isolation regression in CI. It verifies tested demo flows only; do not generalize it into a full managed-backend security sign-off.

## Automation review — 2026-11-16

### Verified repository and CI state

- The `round3-development` branch exists and compares to `main` as ahead and 0 behind at review time. This is a branch-history comparison, not a statement that every development commit is release-ready.
- PR #1 and #2 are closed. The review APIs returned no submitted review records or inline review threads.
- GitHub Actions run [#43758917330](https://github.com/Coding-warrior212/Project-Vault/actions/runs/43758917330) is confirmed complete with both jobs successful: server tests/typecheck/build/Playwright E2E, and all-migrations PostgreSQL 17 validation plus adversarial smoke tests.
- Two follow-up commits from this review improve Render-aware invite throttling. Their CI result is **pending** at the time of this note; do not reuse the previous green run as evidence for those new commits.

### New findings and mitigations

1. **Render invite rate-limit client identity:** the invite router previously used `req.socket.remoteAddress` unless an opt-in environment flag was set. Render documents that inbound web-service traffic passes through Cloudflare and recommends using the client-IP header; Cloudflare documents `CF-Connecting-IP` as a single-address origin header. The router now automatically trusts a syntactically valid `CF-Connecting-IP` only when `RENDER=true`, unless `PROJECTVAULT_TRUST_CF_CONNECTING_IP` explicitly overrides the behavior. It continues to ignore `X-Forwarded-For`. A regression test covers two clients and a forged forwarded-for header. This code is committed; CI is pending.
2. **Potential last-owner concurrency race — not yet reproduced:** `workspace_members_delete_policy` allows an owner to delete another membership, while `enforce_owner_minimum_after_change()` checks the remaining owner count in an AFTER trigger without first locking the parent workspace row. Two concurrent owner deletions of distinct membership rows may each see the other transaction's uncommitted owner row and both pass the count check, leaving the workspace ownerless. This is a static concurrency risk, not a reproduced exploit. Before sign-off, serialize owner membership removal/demotion on the workspace row (or route all such changes through a single locking RPC) and add a two-session race regression test.
3. **Membership revocation UI refresh — not yet verified:** `AuthGate` loads memberships during session/workspace access refresh, but the workspace Realtime subscription list does not include `workspace_members`. A membership revoked while a user is already in the workspace may leave the active workspace selection and already-loaded browser state visible until a refresh, even though RLS should reject subsequent database requests. Add a revocation/session-staleness E2E test and ensure the client clears the active workspace when access is no longer present.

### Hosted Supabase recheck — read-only

- PostgreSQL **17.11**.
- `supabase_realtime` publication exists.
- Zero application tables in `public` and `private`.
- Zero migration history entries returned by the Supabase migration-list API.
- Security, Performance, and Health Advisors returned no lints on the empty schema.
- No hosted schema/data/Auth/Storage/secret/deployment setting was changed.

### Milestone disposition

Milestone 2 remains **OPEN — not signed off**. The green CI run validates the disposable PostgreSQL harness and tested application flows, not managed Supabase/PostgREST/Auth/Storage/Realtime behavior. The newly identified owner-race and membership-revocation checks must be resolved before security sign-off. No user action is required for this review; no hosted migration, merge, or deployment is authorized.


### CI follow-up — 2026-11-16

- GitHub Actions run [#43813583777](https://github.com/Coding-warrior212/Project-Vault/actions/runs/43813583777) passed both jobs on the development branch head before the new 2026-11-17 changes. The new owner-guard migration, strict Gemini identity check, and AuthGate backport require a fresh CI run.
- PR #1 metadata reports **60 changed files**, is open, draft, unmerged, and mergeable at this check. The branch head is `7abe16baea877ce18564e72e63492011758b2b49`.


## Review addendum — 2026-11-17

### Repository and pull-request state

- At the start of this review, `round3-development` was `7d0360f8f949ae27bba40b0c1afc6450eef8a260`; `main` was `d8e6452dbd656983e6c73a7349a3106345e4be37`.
- GitHub reported the refs as diverged (214 ahead / 2 behind at that point). PR #1 and PR #2 are closed. Their closure timestamps coincide with web-flow commits on main, but the issue API view did not expose a definitive merged flag. Preserve the development branch; do not force-reset/rebase based on commit counts alone.
- PR review APIs returned no submitted reviews or inline review threads.
- Branch-head run [#43813583777](https://github.com/Coding-warrior212/Project-Vault/actions/runs/43813583777) passed both jobs before the new changes in this addendum. Run [#43880847494](https://github.com/Coding-warrior212/Project-Vault/actions/runs/43880847494) also has both jobs recorded as successful for the submission-preparation work. The new changes below need a fresh run.

### New development-branch work

- Backported the main-branch AuthGate hardening: membership lookup failures clear the selected workspace; membership-table Realtime events trigger a fresh server-authorized lookup.
- Added `20261117110000_require_atomic_owner_membership_changes.sql`. Direct owner membership deletion is denied by RLS and by the membership trigger; ownership must be transferred through the capability-gated atomic RPC, or the workspace must be deleted through its dedicated RPC.
- Added schema assertions and adversarial smoke tests for RLS denial, trigger denial under RLS bypass, atomic ownership transfer, and former-owner departure. These tests are committed but pending a fresh CI result.
- Gemini authorization now requires `is_anonymous === false`; a unit test covers anonymous, missing, malformed and valid user identities.
- Replaced the generated README and added the Round 3 final submission readiness draft. The draft explicitly distinguishes implemented scope from live acceptance evidence.

### Eight-milestone disposition

| Milestone | Current disposition |
|---|---|
| 1 — Development foundation | In progress; PRs closed, branch history remains diverged |
| 2 — Supabase foundation | **Open**; local PostgreSQL checks are not managed Supabase sign-off |
| 3 — Authentication and RBAC | Implementation present; managed Auth/provider, invite and five-role matrix pending |
| 4 — Cloud persistence and Realtime | Adapter present; full browser/managed Storage and Realtime acceptance pending |
| 5 — Promised improvements | Partial; public GitHub sync and derived evidence graph only |
| 6 — Judge Demo | Interactive browser-local isolation verified by CI; not read-only |
| 7 — Security and E2E | Local CI exists; managed role, tenant, concurrency and Realtime matrix pending |
| 8 — Final deployment/submission | Draft exists; final PDF, contributions and release acceptance not verified |

### Hosted Supabase evidence conflict

The previous read-only snapshot on 2026-11-15 reported zero application tables and zero migration history. PR #1's current description and the submission draft later report eleven hosted migrations, fourteen public tables, RLS, and seeded data. At the start of this review the repository had ten migration files; this review adds a new owner-guard migration, which is **not** the reported extra security-permissions migration. The exact reported hosted migration remains unidentified.

The Supabase skill was not available from the connected skill registry during this run, so no current hosted Supabase tool calls were made. Treat the current migration history, table count, seed rows, advisor output, Auth/Storage configuration and project status as **unverified** until a fresh read-only check is available.

No production database, Auth, Storage, secret, deployment or merge action was performed. No paid infrastructure was created.

## 2026-11-17 follow-up verification — current branch head

**Reviewed branch head:** `08369cbe56ad5b9a790b6bcf16ac3945b50f11cd`  
**CI:** [Run #44028139080](https://github.com/Coding-warrior212/Project-Vault/actions/runs/44028139080) — **both jobs passed**.

The successful run verifies:
- server security tests;
- TypeScript type-check;
- Vite production build;
- Playwright browser E2E;
- all eleven checked-in SQL migrations in lexical order on disposable PostgreSQL 17;
- schema assertions and the adversarial smoke suite, including owner self-delete denial, trigger denial, atomic transfer, former-owner departure, invite replay, demo immutability, and append-only activity references.

The run is local/disposable PostgreSQL validation, not managed Supabase acceptance.

### Corrected review findings

- The owner-guard smoke test initially had malformed single-dollar PL/pgSQL block delimiters. They were corrected.
- The next run exposed an RLS-observation mistake: after the former owner leaves, their JWT correctly cannot see the remaining owner's membership row. The test now performs the deletion under the former owner's JWT, resets role/claims, and checks final membership state as the local database owner. The latest run passes.
- AuthGate already subscribes to the current user's `workspace_members` changes and clears the selected workspace when access disappears or membership verification fails. Managed Realtime DELETE delivery still needs live testing.
- Storage upload uses unique UUID object paths with `upsert: false`; the deny-all UPDATE policy does not block the current replacement path because replacement creates a new object. Same-key upsert remains unsupported.

### Updated eight-milestone disposition

| Milestone | Current disposition |
|---|---|
| 1 — Development foundation | Branch and CI exist; PR #1 and #2 merged into main. Development branch remains diverged and unprotected. |
| 2 — Supabase foundation | **Open — not signed off.** Eleven checked-in migrations pass disposable PostgreSQL 17. Current hosted migration history, managed roles/ownership, PostgREST capabilities, RLS matrix, Storage, Auth, Realtime, concurrency and post-schema advisors are unverified. |
| 3 — Authentication and RBAC | AuthGate, email/password, Google OAuth initiation, workspace membership and server invite boundary exist. Google provider, live email/reset, invite RPC, and all five roles still need managed acceptance. |
| 4 — Cloud persistence and Realtime | Workspace data adapter, private file operations and Realtime subscriptions exist. Managed Storage/Realtime acceptance and a verified local-to-cloud importer remain outstanding. |
| 5 — Three promised improvements | Shared workspace foundation exists; GitHub is public-repository/manual sync; graph is derived source-to-claim evidence. Private OAuth/background sync and automatic persisted change-impact propagation are not delivered. |
| 6 — Judge Demo | Interactive browser-local demo isolation passes Playwright E2E. It is not read-only. |
| 7 — Security and E2E | Current local CI passes. Managed JWT/RLS, concurrency, Storage, Realtime and live Gemini tests remain open. |
| 8 — Final deployment/submission | Render free service is live from `main`; development branch is not deployed. Final PDF, live end-to-end evidence, member contributions and submission confirmation remain outstanding. |

### Deployment and repository facts

- Render service `Project-Vault` is on the free plan, configured to auto-deploy from `main`; latest listed deployment is live at commit `d8e6452dbd656983e6c73a7349a3106345e4be37`.
- PR #1 and PR #2 were merged on 2026-11-16. No merge or deployment was performed by this automation.
- The development branch is unprotected; no branch-protection settings were changed.
- The current repository has eleven migration files. The later report of eleven hosted migrations/fourteen public tables is not independently rechecked in this run. The last verified hosted snapshot is 2026-11-15 and was empty; the Supabase skill was unavailable, so current hosted state must remain **unverified**.

**User action required today:** none. No hosted migration, deployment, secret change, merge, or paid resource is requested or performed.

### Main/development migration drift — verified 2026-11-17

GitHub's recursive tree shows:
- `main` at `d8e6452dbd656983e6c73a7349a3106345e4be37` contains **10** migration files;
- `round3-development` contains **11** migration files;
- the only additional development migration is `20261117110000_require_atomic_owner_membership_changes.sql`.

Render auto-deploys from `main`, and its latest listed live deployment is the `main` commit above. Therefore the new owner-guard migration is **not present in the deployed main source tree**. There is no current verified evidence that an equivalent owner guard is installed in hosted Supabase. Treat last-owner protection in the live environment as unresolved until the exact hosted schema is inspected.

PR #1/release notes report eleven hosted migrations, including a follow-up security-permissions migration that is not present in either current branch migration directory. The repository's 10-versus-11 migration count and the reported hosted count are not reconciled. Do not apply, replay, merge, or deploy migrations to resolve this automatically; first identify and archive the exact hosted migration history and SQL.

## 2026-11-18 review — branch, deployment, and membership-revocation hardening

### Repository and deployment state verified from GitHub and Render

- `round3-development` head at the start of this review: `cb83c7adde50ee5a3fec97d3f7a9d82fcbfccb70`. The latest completed verification for that head was GitHub Actions run [#44028581080](https://github.com/Coding-warrior212/Project-Vault/actions/runs/44028581080); both the application and PostgreSQL 17 jobs succeeded.
- This review added a membership-revocation invalidation fix and a unit test. Code commits: `78c19ae`, `c10fb5b`, `5843563`, `1a420eb`, and `3812038`. A fresh CI run for the new code is pending; the previous green run does not cover these commits.
- GitHub branch metadata reports `protected: false` for `round3-development`. The branch-protection detail endpoint returned 403 to the connected integration, so detailed protection/ruleset configuration could not be inspected.
- The current comparison reports `round3-development` and `main` as diverged (234 commits ahead, 3 behind, merge base `67cd33b`). PR #1 and PR #2 are closed and merged. PR #3, “Fix Google OAuth error handling”, remains open against `main` from `fix/oauth-invite-reliability`; it has no submitted reviews or inline review threads in the current review API response. Do not merge it automatically.
- Render service `Project-Vault` is on the Free plan, auto-deploys from `main`, and its latest listed live deployment is commit `5f3657cffe0fada2ebb22a32814492dd1c48965c`. No deployment was triggered by this review.
- The checked-in migration directories contain 10 SQL files on `main` and 11 on `round3-development`. The only additional development migration is `20261117110000_require_atomic_owner_membership_changes.sql`. It is not in the deployed `main` source tree. Do not infer that the equivalent guard exists in hosted Supabase.

### Membership revocation and Realtime authorization finding

Static review found that AuthGate previously subscribed to `workspace_members` with `event: '*'` and a `user_id` filter. Supabase documents that DELETE filtering requires `REPLICA IDENTITY FULL`; with RLS enabled, the old record may still expose only the primary key, so a `user_id` filter is not a reliable revocation signal. Supabase also documents that Realtime authorization is cached for the connection until JWT expiry or a new token is sent. A removed member could therefore retain an open workspace subscription until the client revalidates and unsubscribes.

The development branch now:
- filters INSERT and UPDATE notifications to the signed-in user's `user_id`;
- listens for `workspace_members` DELETE without a row filter and treats it only as an invalidation signal (the payload is ignored);
- re-queries the signed-in user's memberships through RLS; and
- relies on the app's active-workspace effect cleanup to remove the workspace data channels when membership is no longer returned.

The unfiltered DELETE signal is intentionally coarse: it can cause other connected users to re-check their own membership after a membership deletion. The code does not consume or expose the deleted row payload. The table is already in the `supabase_realtime` publication. A unit test was added to assert the event/filter registration and cleanup behavior.

This is a code-level mitigation, not managed Realtime acceptance. Test actual DELETE delivery, RLS behavior, revocation timing, and channel cleanup against the connected Supabase project before sign-off.

Official references:
- [Supabase Postgres Changes — DELETE filters and replica identity](https://supabase.com/docs/guides/realtime/postgres-changes)
- [Supabase Postgres Changes troubleshooting — RLS and old records](https://supabase.com/kb/troubleshooting/realtime-postgres-changes-troubleshooting)
- [Supabase Realtime authorization — policy cache and revocation](https://supabase.com/docs/guides/realtime/authorization)

### Additional code review observations

- `server.ts` mounts the invite router before the general 16 KB JSON parser, so the invite router's dedicated 2 KB parser is not shadowed by the global parser.
- `server/geminiAuth.ts` validates the bearer session with Supabase Auth, rejects anonymous users, looks up membership through the user's JWT/RLS, and checks route-specific role allowlists.
- `workspaceCloud.ts` uses workspace-scoped table filters and authenticated client operations. Source files use UUID object keys and `upsert: false`, so the deny-all Storage UPDATE policy does not block the implemented replacement path; same-key upsert remains unsupported.
- The membership revocation fix is committed but its new CI result is pending. No local/managed Supabase runtime test was performed in this review.

### Hosted Supabase status and milestone disposition

The Supabase skill is not currently available in the connected skill registry (the skill listing returned no entries and the documented URI returned Resource not found). Therefore no current connected Supabase read-only query was run. The last independently verified hosted snapshot remains 2026-11-15 (zero application tables and zero migration history); later project notes report a populated 14-table/11-migration state, but that later state remains unverified. Do not apply or replay migrations.

- Milestone 1 — development foundation: substantial code and CI exist; branch drift and absent protection remain process risks.
- Milestone 2 — Supabase foundation: **OPEN — not signed off**. Managed schema/history, function owners/grants, PostgREST capabilities, JWT/RLS matrix, Storage, Realtime revocation, owner concurrency, and populated-schema advisors remain unverified.
- Milestone 3 — Auth/RBAC: implementation present; managed email confirmation, Google provider/callback, invite lifecycle and all-five-role acceptance remain pending. PR #3 is still open.
- Milestone 4 — cloud persistence/Realtime: workspace adapter and subscriptions are implemented; managed acceptance and a verified local-to-cloud importer remain outstanding.
- Milestone 5 — promised improvements: shared workspace foundation, public GitHub manual sync and evidence graph exist; private GitHub OAuth/background sync and automated dependency/staleness propagation are not delivered.
- Milestone 6 — Judge Demo: interactive browser-local isolation is covered by Playwright; it is not read-only.
- Milestone 7 — security/E2E: previous code-bearing CI passed; this review's membership-revocation change needs a fresh run, and managed security tests remain open.
- Milestone 8 — final deployment/submission: Render is live from `main`; final PDF, live managed acceptance evidence, individual contribution statements and submission confirmation are not verified.

No hosted schema/data/Auth/Storage settings, secrets, GitHub merge, Render deployment, or paid resource was changed. No user action is required for this review.

## 2026-11-18 follow-up — targeted private membership-revocation Broadcast

The earlier same-day review proposed an unfiltered Postgres DELETE invalidation handler. That approach would have caused every connected subscriber to re-check membership after any membership deletion. It has been superseded by a narrower, user-targeted private Broadcast.

### Current implementation on `round3-development`

- New migration: `20261118100000_membership_revocation_broadcast.sql`.
- An AFTER DELETE trigger sends `realtime.send(..., 'membership_revoked', 'pv-membership-revoked:' || OLD.user_id, true)`.
- A SELECT policy on `realtime.messages` permits only the authenticated user whose `auth.uid()` matches the user ID encoded in the private topic.
- AuthGate keeps filtered Postgres INSERT/UPDATE subscriptions for the signed-in user's own membership and listens on a separate private Broadcast channel `pv-membership-revoked:<user_id>`.
- On notification, AuthGate re-queries memberships using the user's JWT/RLS. If the active workspace is no longer authorized, the existing app effect clears its data and removes the workspace Realtime channels.
- The Broadcast payload contains only the workspace ID and is treated as an invalidation signal, never as authorization evidence.

### Local validation added

- The disposable PostgreSQL Realtime stand-in now records calls to `realtime.send`; it still does not emulate WebSocket delivery.
- The schema assertions require the private per-user SELECT policy, trigger, and Broadcast call.
- The adversarial smoke test verifies that the removed member can read their own notification topic and a different authenticated user cannot read that topic.
- A TypeScript unit test verifies the two filtered membership handlers, private per-user Broadcast channel configuration, and channel cleanup.

The local test suite must pass on the latest branch head before this change is considered locally verified. Managed Realtime delivery, private-channel authorization, actual token-cache behavior, and end-to-end revocation timing remain required before Milestone 2 sign-off.

### Migration and release state

- `main` still contains 10 migration files.
- `round3-development` now contains 12 migration files: the additional owner-membership guard and this new membership-revocation Broadcast migration.
- Render still auto-deploys from `main`; neither development-only migration is present in the currently listed live deployment source tree.
- The Supabase skill remains unavailable in the connected skill registry, so current hosted schema/history and advisor state remain unverified. No hosted migration was applied.

**Milestone 2 remains OPEN — not signed off.** No production changes, deployment, merge, secret change, or paid resource was made.

## 2026-11-19 review — CI failure triage and test syntax repairs

### Verified CI failure on the preceding code snapshot

Workflow run [#44244690750](https://github.com/Coding-warrior212/Project-Vault/actions/runs/44244690750) ran on commit `a11331b8b52903d77eea01fadfaa06dd4a72659a` and **failed both jobs**. Retrieved job logs identify three test-harness syntax defects (not an application runtime failure):

- `supabase/tests/local-bootstrap.sql`: the disposable `realtime.send` stand-in had single-dollar function-body delimiters (`AS $` / `$;`), causing PostgreSQL syntax error.
- `supabase/tests/local-adversarial-smoke.sql`: two private Broadcast authorization checks used malformed `DO $` / `$;` delimiters.
- `src/services/membershipRealtime.test.ts`: the mocked `removeChannel` function had `return 'ok',` instead of a valid statement terminator.

### Repairs committed to `round3-development`

- `4db1146443d7cb363b6bb656b8a120c80d01b2d3` — corrected the Realtime SQL stand-in function delimiters.
- `c0af5f7a16c47b3949496ba1565eb4981662b985` — corrected both smoke-test DO block delimiters.
- `f53fb5c94c19820f786b58b9cd631625acbef8dd` — corrected the membership Realtime test mock syntax.

These changes are reviewed textually and committed, but **a new CI run is required** to confirm they compile and pass together. No local Docker/PostgreSQL execution was available in this automation runtime.

### CI follow-up

The prior workflow failure must not be represented as green. The application job failed while running server tests; later typecheck/build/browser steps were skipped. The database job failed before migrations due to the malformed local Realtime stub. The three corrections above target those logged failure causes; the new branch snapshot remains unverified until CI completes successfully.

**Milestone 2 remains OPEN — no managed Supabase compatibility/security sign-off.** No production schema/data, Auth/Storage settings, secrets, merge, deployment, or paid resource was changed.

### Follow-up static verification of the repair commits

After the three CI-failure fixes were committed, the current files were re-fetched from `round3-development` and scanned textually: the local Realtime stub has **5 opening/5 closing `$$` function tags** and no malformed single-dollar `AS $`/`$;` tags; the smoke test has **12 `DO $$` blocks and 12 `$$;` closers** with no malformed `DO $`/`$;` tags; the membership test contains `return 'ok';` and no old `return 'ok',` fragment. This is a static delimiter/syntax-pattern check only, not PostgreSQL execution or TypeScript compilation. CI result for the post-fix branch is not exposed by the connected workflow-run tools in this review, so verification remains pending.
## 2026-11-20 review — branch-head and CI recheck

### Repository state independently checked

- `round3-development` resolves to commit `ce659f3d55ecc40f83f0f77b8062a3e19c25dfad` (confirmed by comparing the branch ref to that commit: identical).
- Comparison against `main`: **260 commits ahead, 3 behind**, merge base `67cd33b0a003c7590c12f5d18a5b2a316167a1ea`. Current `main` commit is `5f3657cffe0fada2ebb22a32814492dd1c48965c`.
- Development branch has 12 migration files; main's comparison shows 10. The development-only migration files are `20261117110000_require_atomic_owner_membership_changes.sql` and `20261118100000_membership_revocation_broadcast.sql`.
- PR #1 and #2 are merged; PR #3 remains open; PR #4 is confirmed merged. No merge or deployment was performed during this review.
- Commit status API returned no status entries for the current branch head. The connected workflow-runs tool returns only PR-triggered runs and returned no runs for this head. The last retrieved run, [#44244690750](https://github.com/Coding-warrior212/Project-Vault/actions/runs/44244690750), failed both jobs before the latest three syntax repairs. A new post-fix CI result is **not verified**.
- The Supabase skill could not be loaded; skill discovery returned no skills. Therefore no fresh connected Supabase query was run today.

### Milestone 2 Realtime note

The current membership revocation trigger uses `realtime.send(..., private=true)` and the client subscribes to a matching private user topic. Supabase's current Broadcast documentation says a database broadcast depends on `realtime.messages` daily partitions: client WebSocket connection creates partitions; `realtime.send` does not. If no partition for the current date exists, the message insert is dropped with `WarnSendingBroadcastMessage`. This is an availability limitation for the invalidation hint, not authorization: the client must re-query membership through RLS, and all database access remains governed by RLS.

Official documentation:
- [Broadcast from the database](https://supabase.com/docs/guides/realtime/broadcast)
- [WarnSendingBroadcastMessage troubleshooting](https://supabase.com/kb/troubleshooting/realtime-warn-sending-broadcast-message)

### Current disposition

- Milestone 2 remains **OPEN — no managed Supabase compatibility/security sign-off**.
- Local SQL syntax repairs are textually present, but PostgreSQL 17 execution of the post-fix branch is not verified in this automation run.
- The prior successful PostgreSQL/CI runs predate the latest membership-revocation and syntax-repair commits and must not be reused as proof for the branch head.
- Exact branch comparison and PR status were refreshed; release gates remain as listed in the tracker.
- No hosted schema/data/Auth/Storage settings, secrets, merge, deployment, or paid resource was changed. **No user action is required today.**
## 2026-11-20 documentation correction

The M7 row and executive summary were corrected to reflect the later failed workflow run #44244690750 and the post-failure test repairs. Run #43681406630 and #43758917330 are historical green results on earlier snapshots; they do not certify the latest code. The exact branch head before this documentation correction was `0ae2ecc19ff6422a61e9d11d17c515e40d6b4003`, and the current branch comparison remains 260 ahead / 3 behind. No current CI result is available through the connected workflow-run tool.
## 2026-11-20 follow-up — OAuth startup handling on development

Code review found that the development branch's Google OAuth initiation handled returned errors but not thrown/rejected startup failures, which could leave the sign-in button in a busy state. I applied the small try/catch correction from the open PR #3 pattern directly to AuthGate on the development branch, and corrected the nearby stale comment to describe the current private per-user Broadcast (rather than the superseded unfiltered DELETE listener).

- Commit: `119e6cbf7490a594a1d26f5f137725dfe506edc7`.
- The patch was inspected through its GitHub commit diff. It clears stale messages, catches thrown OAuth errors, logs a diagnostic and restores the busy state on failure.
- PR #3 remains open and was not merged. Hosted Google OAuth configuration and end-to-end login remain unverified.
- No local test, build or browser run was possible in this automation runtime because the repository is not mounted here. GitHub status checks for the branch head are not exposed by the connected workflow-run tool.

Milestone 3 remains **in progress**. This is a code-level error-handling improvement, not live OAuth acceptance.


## 2026-11-21 review — latest branch CI failure diagnosis

### Current branch and workflow status

- Branch API confirms `round3-development` at `5fea6371332b475aceec7506119dc3d0c4fa4abf`, last pushed 2026-11-20. Branch protection is reported disabled.
- Compare against `main`: **267 ahead, 3 behind**, merge base `67cd33b0a003c7590c12f5d18a5b2a316167a1ea`.
- Latest push-triggered run on the exact branch head: [#44679254146](https://github.com/Coding-warrior212/Project-Vault/actions/runs/44679254146), **failed both jobs**.
- Application job: 20 of 21 server tests passed. The membership Realtime test expected `private: true` at the top-level channel options, but implementation correctly passes Supabase channel options as `{ config: { private: true } }`. Type-check, build and Playwright were skipped due to test failure.
- PostgreSQL job: all migrations completed and schema output was produced. The smoke test failed at `Former owner did not receive the targeted private revocation signal`. This is distinct from the previous syntax failures and needs further diagnosis.

### Repairs prepared

- The unit-test assertion now reads the private-channel option from the nested `config.private` shape, matching the implementation and SDK channel-options contract.
- The Broadcast smoke test now first checks message recording as the disposable database owner, then checks visibility under the authenticated user's topic/RLS. This separates trigger insertion from policy filtering for better failure diagnosis; it does not relax authorization or turn a failed check into a pass.

The repairs are committed only to `round3-development`; CI will validate the new snapshot. If the privileged check fails, the trigger/stub interaction remains a blocker. If it passes and authenticated visibility fails, the local policy/Realtime-topic stub is the specific next layer to fix.

### Supabase limitation

Supabase skill discovery returned no skills and its documented skill URI returned Resource not found. No fresh connected Supabase query was run. Historical hosted reports remain inconsistent with the last independently verified empty-schema snapshot. Milestone 2 stays **OPEN — no managed compatibility/security sign-off**.

No live database/schema/data, Auth/Storage settings, secrets, merge, deployment, or paid resource was changed. No user action is required today.


## 2026-11-21 review — CI repairs verified

### Branch and CI

- Current code-bearing branch snapshot `83194cdbd2bd4a68521c4ba73d0b0fd25751d3d2` passed workflow [#44870786326](https://github.com/Coding-warrior212/Project-Vault/actions/runs/44870786326).
- The PostgreSQL 17 job applied the full migration set and passed schema assertions and adversarial smoke tests.
- The application job passed server security tests, TypeScript type-check, production build, and Playwright browser E2E.
- The previous failure #44679254146 was correctly diagnosed: the unit test inspected the wrong nested private-channel option; the SQL smoke failure was made more diagnostic by separating trigger recording from authenticated RLS visibility. The fixes are committed in `83194cd`.
- Branch protection is disabled; compare against `main` is 268 ahead / 3 behind, merge base `67cd33b`. Do not reset/rebase blindly.

### Managed Supabase status

Supabase skill discovery and the documented skill URI failed; no fresh connected query was run. The current hosted migration history/schema, function ownership/grants, managed role matrix, Auth, Storage, Realtime, concurrency and populated-schema advisors remain unverified. Milestone 2 is **OPEN — no managed compatibility/security sign-off**.

### Render deployment verified read-only

Render service configuration was re-read: `Project-Vault`, Free plan, auto-deploy from `main`, public service URL `https://project-vault-byzm.onrender.com`. Latest live deploy remains commit `5f3657cffe0fada2ebb22a32814492dd1c48965c`. Development changes are not deployed. No deployment or settings change was made.

PR #1 and #2 are merged, PR #4 is merged, and PR #3 (Google OAuth error handling) remains open. No PR was merged in this review.

No hosted schema/data/Auth/Storage settings, secrets, merge, deployment, or paid resource was changed. **No user action is required today.**

## 2026-11-22 review — populated hosted audit and ACL alignment

### Current GitHub/CI state

- Review began at branch head `b0e4fbb4d04a5f245eeb34c70cd741bca347df7a`; compare was 273 ahead / 3 behind `main`, merge base `67cd33b0a003c7590c12f5d18a5b2a316167a1ea`. Branch protection is disabled.
- Code-bearing snapshot `83194cd` passed both jobs in run [#44870786326](https://github.com/Coding-warrior212/Project-Vault/actions/runs/44870786326). Documentation snapshot `68710c5` passed both jobs in run [#44870897526](https://github.com/Coding-warrior212/Project-Vault/actions/runs/44870897526). The anonymous-helper ACL migration/assertion and runbook update were then included in [#44989057830](https://github.com/Coding-warrior212/Project-Vault/actions/runs/44989057830), which passed both jobs on code-bearing/documentation head `b0e4fbb`.
- The ACL alignment change adds `20261122110000_revoke_anon_execute_from_security_helpers.sql` and a schema assertion. Run [#44989057830](https://github.com/Coding-warrior212/Project-Vault/actions/runs/44989057830) passed the PostgreSQL job and the server-test/typecheck/build/Playwright application job.
- Development has 13 migration files; `main` has 10. PR #3 remains open. No merge or deployment was performed.

### Fresh hosted Supabase read-only verification

Project `asjxqshuvepjsqzttafc` was rechecked using the connected read-only Supabase tools on 2026-11-22:

- Migration history: **11 entries** (versions 20261116131337 through 20261116131735). The extra named entry is `restrict_security_definer_function_execution`, which is not present as a migration file in either branch. The three development-only migration files are the atomic owner-membership guard, membership-revocation Broadcast, and anonymous-helper ACL reconciliation; none appears in hosted migration history as a matching file. The ACL reconciliation matches the observed anon EXECUTE state but does not reconstruct the hosted migration's exact SQL. The exact SQL of the hosted extra migration is unavailable through the migration-list API, so exact history equivalence is unresolved.
- Application tables: **14 public tables**, all with RLS enabled, plus private `operation_capabilities` (RLS enabled). This supersedes the 2026-11-15 empty-schema snapshot.
- API roles `anon`, `authenticated`, and `service_role` have no USAGE on `private`; `private.operation_capabilities` table privileges were granted only to `postgres`. Its RLS-enabled/no-policy state is intentional and advisor INFO-level.
- All public SECURITY DEFINER functions are owned by `postgres` and have fixed `search_path` settings. No anonymous role has EXECUTE on any public SECURITY DEFINER function. Authenticated EXECUTE is present on nine functions: the five RLS helpers (`get_workspace_role`, `has_workspace_role`, `is_authenticated_non_demo`, `is_demo_workspace`, `is_workspace_member`) and four workspace RPCs (`change_workspace_member_role_atomic`, `create_workspace_atomic`, `delete_workspace_atomic`, `transfer_workspace_ownership_atomic`). The helper grants are needed by policies; RPCs require function-level authorization. Advisor warnings remain and are not dismissed by this audit.
- `supabase_realtime` publication currently contains 11 public tables: `workspaces`, `workspace_members`, `sources`, `claims`, `conflicts`, `missing_info`, `questions`, `handovers`, `activity_events`, `graph_nodes`, and `graph_edges`.

### Current Advisor results


**Security:** 9 WARNs for authenticated execution of SECURITY DEFINER helper/RPC functions; 1 WARN for leaked-password protection disabled; 1 INFO for RLS enabled with no policy on `private.operation_capabilities`. The function grants were checked and anon EXECUTE is absent. The 9 authenticated function warnings still require documented function-by-function review. Supabase documentation says leaked-password protection is available on Pro and above; preserve the free-only constraint and do not upgrade. Other password-strength/confirmation settings have not been read-only verified.

**Performance:** 15 unindexed foreign keys and 9 unused indexes. The unused-index report is not a reason to drop indexes on a small, low-traffic dataset. Review the foreign-key indexes later; do not change live indexes.

**Health:** no lints returned.


### Development ACL reconciliation

The initial development migration grants anon EXECUTE on `public.is_authenticated_non_demo()` and `public.is_demo_workspace(text)`, while the hosted ACL snapshot revokes anon from both (and all other public SECURITY DEFINER functions). The new development migration revokes only those two anon grants and retains authenticated execution needed by RLS. Schema assertions now test the anon-deny/authenticated-allow invariant. CI run #44989057830 passed the migration and assertion in the disposable PostgreSQL 17 harness. This aligns the observed ACL state; it does **not** reconstruct or prove the exact SQL of the hosted `restrict_security_definer_function_execution` migration.


### Milestone disposition and safety

Milestone 2 remains **OPEN — no sign-off**. The hosted schema is now populated, so the earlier empty-schema advisor results are obsolete. Remaining gates include PostgREST transaction-bound capability tests, five-role/cross-workspace isolation, invite replay/expiry/concurrency, Storage, managed Realtime delivery, ownership concurrency, and a reviewed advisor remediation/acceptance record. No hosted schema/data/Auth/Storage setting, secret, deployment, merge, or paid resource was changed.

No user action is required for the database code work. Render status is not freshly verified because its connector requires workspace confirmation; the available workspace is **Sakshamm's workspace**.

## Automation review — 2026-11-23

### Branch and CI evidence (freshly checked)
- The current development branch head is `7600bc6530bc5d528c61bd59d1163ff34cdd5b1a` (`docs: add anon read mismatch engineering note`). Comparing that SHA to `round3-development` returns **identical** (0 ahead / 0 behind), confirming the branch reference resolves to this snapshot.
- Compared with `main`, `round3-development` is **285 ahead / 3 behind**, status diverged; merge base remains `67cd33b0a003c7590c12f5d18a5b2a316167a1ea`.
- The latest code-bearing snapshot `7a6787d6d5f967d710c7115f2860101c3a8a5e03` is verified by GitHub Actions run [#44989544848](https://github.com/Coding-warrior212/Project-Vault/actions/runs/44989544848), with both application and PostgreSQL 17 jobs completed successfully. This includes server security tests, TypeScript, build, Playwright, all 14 migrations, schema assertions, and adversarial smoke tests.
- The current documentation-only head `7600bc6` has no combined status entries returned by GitHub's status API. The previous green run is evidence for the code-bearing snapshot, not a new run on the documentation head. CI for any subsequent tip must be checked separately.

### Current limitations / blockers
- Supabase skill is absent from the connected skills registry on this review. No fresh connected Supabase read-only query was run. Hosted migration history, current RLS/ACLs, advisors, Auth, Storage and Realtime remain unverified since the 2026-11-22 snapshot documented above.
- Render's connector still requires confirmation of workspace `Sakshamm's workspace`; no service/deployment recheck was performed today.
- Migration counts last documented: 14 development files, 11 hosted history entries, 10 on `main`. The exact hosted-only migration SQL remains unavailable.
- Milestone 2 remains **OPEN — not signed off**. No milestone is marked complete beyond its explicitly verified acceptance checks.

No code changes, hosted schema/data/Auth/Storage settings, secrets, merge, deployment, or paid resources were changed in this review. No user action is required for development-branch documentation or local verification work.

## 2026-11-23 follow-up — claim review persistence correctness

A source audit found a client persistence issue in `src/services/workspaceCloud.ts`: `updateWorkspaceClaim()` issued an UPDATE without selecting affected rows. PostgREST can return a successful empty response when RLS filters the target row, so the UI's awaited persistence path could treat a no-op as success. `App.tsx` explicitly persists before updating local review state and rolls back in its catch path, so this path now throws when no row is returned.

- Commit `1af01e1b82021ea80adeb5ccb1b931bd2e6f625b`: add `.select('id')` and reject zero-row claim updates.
- Commit `761d2e77c1d246dbabd8b8458b555d9873d5cc18`: write `last_reviewed_at` as an ISO timestamp. The UI's `'Just now'` label is not a valid database timestamp and is no longer sent to the `timestamptz` column.

The code was re-fetched from GitHub after both commits and the branch comparison against `761d2e7` returned identical. **No dedicated unit test or local runtime test was executed** for this change: the repository is not mounted in this automation environment, and the current commit's combined-status API returned no check entries. The earlier run [#44989544848](https://github.com/Coding-warrior212/Project-Vault/actions/runs/44989544848) passed on code-bearing commit `7a6787d`, but does not cover these two follow-up commits.

Current branch comparison after these changes: **288 ahead / 3 behind `main`**, diverged; merge base `67cd33b0a003c7590c12f5d18a5b2a316167a1ea`.

Supabase skill is unavailable in the connected skills registry, so no fresh hosted query was run. The latest hosted facts are the 2026-11-22 snapshot. Render status remains blocked pending confirmation of workspace `Sakshamm's workspace`. Milestone 2 stays **OPEN — not signed off**.

No hosted schema/data/Auth/Storage settings, secrets, merge, deployment, or paid resource was changed.


## 2026-11-24 review — fresh hosted audit and default-ACL migration gap

### GitHub branch and CI (verified)

- Repository: `Coding-warrior212/Project-Vault`; development branch head before this review: `5422a0400ea1f8d018bc36ae669cfc33d712f1e0`.
- Branch comparison: **290 ahead / 3 behind `main`**, status `diverged`; merge base `67cd33b0a003c7590c12f5d18a5b2a316167a1ea`.
- Checked-in migrations before this review: **14 development / 10 main**.
- GitHub Actions run [#45119603654](https://github.com/Coding-warrior212/Project-Vault/actions/runs/45119603654) completed successfully on head `5422a040`; both application and PostgreSQL 17 jobs passed. This includes the claim-update RLS no-op handling and ISO review timestamp commits. It does not validate managed Supabase behavior.
- Branch protection is disabled. PR #3 (Google OAuth startup error handling) remains open; no PR was merged in this review.

### Fresh connected Supabase read-only snapshot

Project `asjxqshuvepjsqzttafc` is `ACTIVE_HEALTHY`, PostgreSQL `17.11.0.019`, region `ap-northeast-2`. The connected project was queried read-only; no DDL, DML, configuration, Auth, Storage, or secret changes were made.

- Hosted migration history has **11 entries**: the ten migrations matching the main branch plus `restrict_security_definer_function_execution`, whose exact SQL is not present in either branch.
- The hosted public schema has **14 application tables; RLS is enabled on 14/14**. `FORCE ROW LEVEL SECURITY` is false on all 14; API-role access still goes through RLS, while owner/service-role operations must be reviewed separately.
- All 14 application tables are owned by `postgres`; the read-only migration session reports `current_user = postgres`. The current role is not a member of `supabase_admin`.
- Hosted ACL still grants `anon` SELECT on all 14 public application tables, and ten SELECT policies still list `anon, authenticated`. At the same time, anon EXECUTE is denied on every public SECURITY DEFINER function. The previous `SET ROLE anon` read of `public.workspaces` failed with SQLSTATE `42501` on `is_workspace_member`; this is an inconsistent, failing anonymous path, not evidence of data disclosure. Development migration `20261122120000_revoke_anonymous_workspace_table_access.sql` addresses existing table grants/policies, but it has not been applied to hosted Supabase.
- Private schema usage is denied to anon/authenticated/service_role; `private.operation_capabilities` has no API-role table access.
- Hosted public SECURITY DEFINER functions are postgres-owned with fixed search paths. The reviewed execution matrix is: nine functions executable by authenticated; ten by service_role (including server-only invite redemption and workspace-delete broadcast); none by anon. Security Advisor reports the expected nine authenticated SECURITY DEFINER warnings, which remain subject to per-function review.
- Hosted `workspace_members` DELETE policy still permits self-removal and owner/admin removal. Its installed `enforce_workspace_member_guards()` definition does not contain the development-only `OWNER_DELETE_REQUIRES_TRANSFER` guard. The AFTER trigger counts remaining owners but does not itself prove safe two-session serialization. The owner-guard migration is not hosted; concurrent owner-removal/transfer remains a critical managed acceptance gate.
- The hosted `supabase_realtime` publication contains 11 public tables. The private per-user membership-revocation Broadcast migration/trigger from development is not in hosted migration history; actual revocation delivery remains unverified.
- The `projectvault-sources` bucket is private, 50 MiB maximum, and allows PDF, Markdown, plain text, and octet-stream. Its object policies allow member reads, owner/admin/editor inserts and deletes, and deny UPDATE. Actual Storage API lifecycle tests remain pending.
- Security Advisor: 9 authenticated SECURITY DEFINER warnings; 1 leaked-password-protection warning; 1 informational private-table/no-policy finding (expected for the inaccessible capability table).
- Performance Advisor: 15 unindexed foreign keys and 9 unused indexes. These are informational; do not drop indexes solely from low usage in this small project.
- Health Advisor: no lints.

### New critical migration-compatibility finding: default privileges

The hosted `pg_default_acl` for role `postgres` in schema `public` grants `anon`, `authenticated`, and `service_role` broad default privileges on future tables and sequences, plus EXECUTE on future functions. This is directly relevant because all 14 application tables are owned by `postgres` and the migration session is `postgres`.

The existing development migrations revoke current anon SELECT grants and two helper-function grants, but do not remove the postgres-owned default ACLs. As a result, future public tables/functions/sequences created by later migrations could inherit API-role privileges even after the current-object hardening. The local bootstrap also previously did not emulate Supabase's default ACLs, so the local assertions could not detect this compatibility gap.

### Development-only remediation committed

This review adds `20261124110000_restrict_public_default_privileges.sql` to `round3-development`:

- Revokes default table, sequence, and function privileges for PUBLIC/anon/authenticated/service_role from future `postgres`-owned public objects.
- Normalizes existing public SECURITY DEFINER functions to the observed hosted allowlist: nine authenticated helpers/RPCs, ten service_role functions, no anon execution.
- Leaves Supabase-managed `supabase_admin` defaults untouched; the current migration owner is `postgres` and is not a member of `supabase_admin`.

The local bootstrap now seeds Supabase-style postgres/public default grants before migrations. Schema assertions verify those defaults are removed and that the SECURITY DEFINER allowlist is preserved. The local runbook documents the new fail-closed default.

This migration is **development-only**. No hosted migration was applied. The next GitHub Actions run must pass before this change is called locally verified; managed PostgREST, Auth, Storage, Realtime, role/tenant, invite and two-session owner-concurrency tests remain open.

### Updated migration reconciliation

After this review's new migration: **15 development files / 10 main files / 11 hosted migration records**. Five development migrations are not represented in hosted history: owner guard, membership-revocation Broadcast, anonymous helper/table ACL hardening, and public default-privilege hardening. Hosted history still has the extra `restrict_security_definer_function_execution` entry with unavailable SQL. Do not replay or apply anything to hosted Supabase to reconcile this automatically.

### Milestone disposition

- M1: substantial implementation and green CI; branch divergence and disabled protection remain governance risks.
- M2: **OPEN — no sign-off**. The default-ACL gap is now covered by a development migration/test, but managed migration history, PostgREST capability behavior, full role/tenant matrix, invite replay/expiry/concurrency, Storage, Realtime and owner concurrency remain.
- M3: auth/RBAC implementation exists; hosted Google OAuth/email and all-role acceptance remain.
- M4: cloud persistence/Realtime implementation exists; managed Storage/Realtime and local-to-cloud import acceptance remain.
- M5: shared workspace, public GitHub sync and evidence graph exist; private GitHub OAuth/background sync and automatic impact propagation remain.
- M6: interactive browser-local Judge Demo isolation is verified; it is not read-only.
- M7: CI passed on `5422a040`; managed security/E2E matrix remains.
- M8: not ready; final managed acceptance evidence, PDF, improvements/technical notes and verified team contributions remain.

No production migration, live schema/data change, deployment, merge, secret change, or paid resource was used. No user action is required for today's development-branch work.


## 2026-11-24 CI verification follow-up

- The first run after adding the default-ACL regression coverage, [#45335729240](https://github.com/Coding-warrior212/Project-Vault/actions/runs/45335729240), failed before applying migrations because the local bootstrap role declarations had malformed single-dollar PL/pgSQL delimiters. This was a test-fixture syntax defect, not a migration failure.
- Corrected the bootstrap delimiters in commit `6bc4709a81b8794fb56dac1746f2c1d560c2c737`.
- The fresh run [#45335837432](https://github.com/Coding-warrior212/Project-Vault/actions/runs/45335837432) then completed **successfully on the current code-bearing branch head**. Both jobs passed:
  - PostgreSQL 17: all 15 development migrations applied; schema assertions (including Supabase-style default ACL revocation and the SECURITY DEFINER allowlist) and adversarial smoke tests passed.
  - Application: server security tests, TypeScript type-check, production build, and Playwright E2E passed (4/4 browser tests).
- This is a green local/disposable PostgreSQL and application CI result. It is **not** managed Supabase/PostgREST/Auth/Storage/Realtime acceptance.
- Current branch comparison: **292 ahead / 3 behind `main`**, diverged; merge base `67cd33b0a003c7590c12f5d18a5b2a316167a1ea`. Development has 15 migration files, `main` has 10, hosted history has 11.
- Milestone 2 remains **OPEN — not signed off**. No hosted migration, live schema/data/Auth/Storage change, deployment, merge, secret change, or paid resource was performed.


## 2026-11-24 final CI rerun — current branch test fixture

A later documentation-only commit `2ec3048c35d7ebfd7fe715b44ea0b2107a24b09e` was assembled from an earlier tree and inadvertently restored the malformed single-dollar role-block delimiters in `supabase/tests/local-bootstrap.sql`. Its database job failed at bootstrap before migrations; the overall run was subsequently cancelled when the corrected follow-up push superseded it. The fixture was corrected again on the actual current branch tip in commit `c8a78b998ec29ef90962bed2c05ee33a71b33f23`.

Run [#45336112302](https://github.com/Coding-warrior212/Project-Vault/actions/runs/45336112302) completed successfully on `c8a78b9`: both jobs passed, including the Supabase-default-ACL-seeded PostgreSQL 17 migration/assertion/adversarial suite and the application security tests, TypeScript, build, and Playwright browser tests. This is the latest verified code/test snapshot. The documentation follow-up itself is separate and does not change application or SQL behavior.

The branch remains diverged from `main`; Milestone 2 remains **OPEN — no managed Supabase sign-off**. The hosted default ACLs and 11-entry migration history remain unchanged because no hosted migration was applied.


## Latest automated review — 2026-11-25

### Repository and CI — verified

- `round3-development` head: `22c23fcff1d1329b0a119c82d611686e9c4596e6` (documentation commit; parent `9a6f2e1`). Branch protection is disabled.
- GitHub compare: **296 ahead / 3 behind `main`**, diverged; merge base `67cd33b0a003c7590c12f5d18a5b2a316167a1ea`.
- Migration files: **15** on development, **10** on main, **11** in hosted migration history. Ten migration names are shared. Five development-only files are: `require_atomic_owner_membership_changes`, `membership_revocation_broadcast`, `revoke_anon_execute_from_security_helpers`, `revoke_anonymous_workspace_table_access`, and `restrict_public_default_privileges`. Hosted history has an additional `restrict_security_definer_function_execution` entry (version `20261116131735`) whose source SQL is not present in either branch.
- Latest branch-head workflow [#45336401118](https://github.com/Coding-warrior212/Project-Vault/actions/runs/45336401118) completed successfully on 2026-11-24: both the PostgreSQL 17 migration/adversarial job and the application security/typecheck/build/Playwright job passed. This is disposable local PostgreSQL and browser CI, not managed Supabase acceptance.
- PR #1, #2 and #4 are merged. PR #3 is open, targeting `main` from `fix/oauth-invite-reliability`; it is not the `round3-development` branch. No PR was merged in this review.

### Hosted Supabase — read-only, 2026-11-25

Project `asjxqshuvepjsqzttafc` is `ACTIVE_HEALTHY`, PostgreSQL 17.11.0.019, region `ap-northeast-2`.

- 14 public application tables; RLS enabled on 14/14; 56 public policies; hosted migration history has 11 entries.
- `anon` has table-level SELECT privilege on all 14 application tables. RLS still governs row visibility; this ACL fact alone is not proof of cross-workspace data disclosure. A prior read-only `SET ROLE anon` read of `public.workspaces` failed with SQLSTATE 42501 because `is_workspace_member` was not executable by anon.
- Postgres-owned `public` default ACLs currently grant broad table privileges to `anon`, `authenticated`, and `service_role`; sequence SELECT/UPDATE/USAGE to the same API roles; and function EXECUTE to the same roles. No global default ACL entries were returned. The development migration `20261124110000_restrict_public_default_privileges.sql` targets these observed schema-scoped defaults; it has not been applied to the hosted project.
- 23 public SECURITY DEFINER functions; 0 are executable by anon, 9 by authenticated, and 10 by service_role. No SECURITY DEFINER procedures were found. The nine authenticated functions are the intended workspace helper/RPC surface but remain under review.
- API roles have no USAGE on the `private` schema. The `projectvault-sources` Storage bucket is private, with a 50 MiB limit and PDF/Markdown/plain-text/octet-stream MIME allowlist. Storage API lifecycle behavior was not exercised.
- The `supabase_realtime` publication contains 11 tables. The development membership-revocation Broadcast migration is not in hosted history; actual WebSocket delivery remains unverified.

### Confirmed hosted owner-removal gap — high priority

The hosted `workspace_members_delete_policy` does **not** contain the branch's `role <> 'owner'` restriction. The hosted `enforce_workspace_member_guards()` definition does **not** contain `OWNER_DELETE_REQUIRES_TRANSFER`. The hosted `enforce_owner_minimum_after_change()` counts owners after the row change without taking a parent-workspace lock. The hosted `transfer_workspace_ownership_atomic()` does lock membership rows in deterministic order, but that does not replace the missing hosted direct-owner-delete guard. This leaves a static concurrent-owner-removal risk; it has not been reproduced with two live sessions.

Development migration `20261117110000_require_atomic_owner_membership_changes.sql` adds both the owner-excluding DELETE policy and the trigger-level guard. The local adversarial suite verifies sequential direct-owner deletion denial and transfer, but does not yet prove the two-session race is closed. Do not apply the migration to the hosted project in this automation.

### Current Advisor snapshot — 2026-11-25

- Security: 9 authenticated SECURITY DEFINER warnings; 1 leaked-password-protection warning; 1 informational RLS/no-policy finding for the private capability table.
- Performance: 15 unindexed foreign keys and 9 unused-index notices.
- Health: no lints.
- Leaked-password protection remains a free-tier limitation; do not upgrade or incur paid costs.

### Disposition

Milestone 2 remains **OPEN — not signed off**. The hosted anonymous/default ACLs, owner-removal policy/trigger gap, migration-history mismatch, and missing managed Auth/Storage/Realtime/PostgREST/concurrency tests remain blockers. No hosted schema/data/Auth/Storage setting, deployment, merge, secret, or paid resource was changed.


## Current review — 2026-11-26

### Repository and CI

- Repository metadata confirms public repo `Coding-warrior212/Project-Vault`, default branch `main`, and write permission for the connected GitHub integration.
- The branch remains diverged from `main`; exact ahead/behind counts are available from the live branch comparison. Latest code-bearing head `38f57d0` passed run #45763275149; review commits after it update documentation only. Branch protection remains disabled.
- PR #1, #2 and #4 are merged. PR #3 remains open, targets `main`, and originates from `fix/oauth-invite-reliability`. Its Google OAuth thrown-error handling patch is already present in `round3-development`; do not merge the PR as part of this review.
- CI run [#45763275149](https://github.com/Coding-warrior212/Project-Vault/actions/runs/45763275149) passed both jobs on the current code head. The database job applied all 16 development migrations on disposable PostgreSQL 17 and passed schema assertions/adversarial smoke tests. The application job passed server tests, TypeScript, production build, Chromium installation and Playwright E2E.

### Hosted Supabase — fresh read-only checks

- Project is `ACTIVE_HEALTHY`, PostgreSQL 17.11.0.019, region `ap-northeast-2`.
- 14 public application tables, RLS 14/14, 56 policies; `private.operation_capabilities` remains inaccessible to API roles.
- Hosted migration history: 11 entries. Development migration files: 16. Main migration files: 10. Hosted-only history name `restrict_security_definer_function_execution` (version `20261116131735`) still has no source SQL in either branch.
- Anon retains SELECT on all 14 application tables; anon EXECUTE on public SECURITY DEFINER functions is zero. Authenticated EXECUTE count is 9; service_role count is 10.
- Postgres-owned `public` default ACLs still grant anon/authenticated/service_role privileges on future tables, sequences and functions.
- Hosted `workspace_members_delete_policy` has no owner exclusion; hosted `enforce_workspace_member_guards()` lacks `OWNER_DELETE_REQUIRES_TRANSFER`. The hosted owner-count trigger does not serialize direct owner deletion. This is a static race/access-control risk, not a two-session exploit reproduced against live.
- Hosted service_role can currently execute `create_workspace_atomic` and `transfer_workspace_ownership_atomic`; their service-role branches trust supplied actor IDs. Development now revokes those two grants because the browser calls workspace creation with the user's JWT and no inspected server route uses either service-role path.
- Private source bucket: 50 MiB, PDF/Markdown/plain-text/octet-stream. Realtime publication: 11 tables. Membership-revocation Broadcast migration remains development-only.
- Advisors: 9 authenticated SECURITY DEFINER warnings, 1 leaked-password protection warning (free-tier limitation; no upgrade), 1 informational private-table finding; 15 unindexed foreign keys and 9 unused indexes; Health Advisor returned no lints.

### Development-only fix committed during this review

- `20261126110000_revoke_service_role_workspace_owner_rpcs.sql` revokes service_role EXECUTE on the user-actor workspace creation and ownership-transfer RPCs while preserving authenticated execution.
- `supabase/tests/round3_schema_assertions.sql` now asserts that authenticated retains these RPCs and service_role cannot execute them.
- Commits: `6a8108a` (migration) and `38f57d0` (assertions). Run #45763275149 passed the new migration and assertion in the disposable harness.
- No hosted migration or other live change was performed.

### Gemini authorization status

The historical unauthenticated Gemini endpoint finding is superseded by current code: both Gemini routes call `authorizeGeminiWorkspace`; the server validates the bearer session with Supabase Auth, rejects anonymous users, looks up membership with the user JWT/RLS, and checks route-specific role allowlists. The current unit test covers only the non-anonymous user-shape helper; full mocked Auth/membership negative tests and managed verification remain.

### User action and safety

No code/database action is required from the user today. If available, the original SQL for the hosted-only `restrict_security_definer_function_execution` migration would unblock exact migration reconciliation. Render read-only recheck still needs workspace confirmation for **Sakshamm's workspace**.

No hosted migration, DDL/DML, Auth/Storage setting, secret change, deployment, merge, or paid resource was used. Keep Milestone 2 open.


## Automation review — 2026-11-28

### GitHub and code changes

- Current branch head: `262548465dfd1675ff7fa5c2e5d2aa717781f072` — `fix(cloud): fail closed on partial workspace upserts`.
- Three commits after the previously verified head `60b42c6800b722a6d9b2f09e6c9569cbde92cac9`:
  - `0afaba9c2e35db7a04d61d7256ddd3f539571380` — extend `assertAffectedRows` to require an exact expected row count.
  - `789641a84d11bca0bb78392eef8cba48e13c6682` — test complete and partial batch results.
  - `262548465dfd1675ff7fa5c2e5d2aa717781f072` — make source, conflict, missing-information and question upserts return IDs and fail closed on zero/partial results.
- The tests are included in `npm run test:server`. GitHub Actions run #45949510921 is green for the prior head only; CI for the new head is pending/unavailable in this review. No local checkout was available, so no local test result is claimed.
- GitHub compare: 313 ahead / 3 behind main, diverged. PR #3 remains open and targets main. No merge, reset or rebase was performed.

### Fresh hosted Supabase catalog checks

- Project `asjxqshuvepjsqzttafc`: ACTIVE_HEALTHY, PostgreSQL 17.11.0.019, region `ap-northeast-2`.
- 14 public application tables; RLS 14/14; 56 public policies; hosted migration history 11.
- Catalog aggregate: anon has SELECT on 14/14 public application tables; 10 public SELECT policies include anon.
- `pg_default_acl` confirms schema-scoped postgres defaults grant API roles table/sequence/function privileges in `public`. The built-in global function default ACL still contains PUBLIC EXECUTE (`{=X/postgres,postgres=X/postgres}`). The development migration `20261124110000_restrict_public_default_privileges.sql` explicitly revokes this global default and the schema-scoped API-role defaults; it has not been applied to hosted.
- Hosted `workspace_members_delete_policy` still permits owner rows; `enforce_workspace_member_guards()` lacks `OWNER_DELETE_REQUIRES_TRANSFER`; hosted owner-count trigger is not a two-session concurrency proof.
- Hosted `service_role` still has EXECUTE on `create_workspace_atomic(text,text,text,text,uuid)` and `transfer_workspace_ownership_atomic(text,uuid,text,uuid)`. Development migration `20261126110000_revoke_service_role_workspace_owner_rpcs.sql` has not been applied.
- Realtime publication contains 11 public tables. Private `projectvault-sources` bucket exists; four Storage object policies are present. Actual Storage API and WebSocket delivery remain untested.
- Advisors: Security — 9 authenticated SECURITY DEFINER warnings, 1 leaked-password-protection warning and 1 informational private-table finding; Performance — 15 unindexed foreign keys and 9 unused indexes; Health — no lints. Keep the free-only constraint; do not upgrade for leaked-password protection.

### Additional code risk recorded (not changed today)

`deleteWorkspaceSource` removes Storage objects before deleting the source row. If the subsequent database DELETE fails, metadata can remain while the object is already gone. This cross-service operation is not atomic. Design a recoverable deletion workflow (for example, a soft-delete/outbox or explicit compensation strategy) and add failure-injection tests before changing ordering; do not claim this is a reproduced incident.

### Milestone status

- M1: branch governance/history reconciliation open.
- M2: OPEN — hosted ACL/default privileges, owner guard, service-role RPC ACL, hosted-only migration source and managed acceptance matrix outstanding.
- M3: managed Auth/OAuth/email/invite and full five-role tests outstanding.
- M4: Storage lifecycle, import preservation, Broadcast delivery/reconnect outstanding.
- M5: private GitHub OAuth/background sync and automated dependency/change-impact propagation outstanding.
- M6: interactive browser-local Judge Demo isolation remains verified; it is not read-only or managed-backend evidence.
- M7: prior CI green; newest code commits pending fresh CI; managed adversarial tests outstanding.
- M8: not ready; deployment/submission evidence and final contributions remain outstanding.

### User action and safety

No immediate user action is required for safe development work. The original SQL for hosted-only migration `20261116131735 restrict_security_definer_function_execution` would help exact reconciliation if available. Render read-only monitoring still requires confirmation of the workspace `Sakshamm's workspace`.

Only GitHub and read-only Supabase project/catalog/Advisor calls were used. No live schema/data/Auth/Storage changes, migrations, deployments, merges, secret changes, or paid resources were used.


## Review addendum — 2026-11-29

### Repository and CI
- Verified branch head at code review: `eed61ea115f0a60ba144b5632ddaa798f6b7f678`; branch is 317 commits ahead and 3 behind `main`, merge base `67cd33b0a003c7590c12f5d18a5b2a316167a1ea`. Branch protection is disabled.
- Code-bearing CI [#46229530248](https://github.com/Coding-warrior212/Project-Vault/actions/runs/46229530248) passed both jobs. PostgreSQL 17 applied all 18 development migrations and passed schema/adversarial checks; application server tests, typecheck, build, and Playwright E2E passed.
- PR #3 remains open against `main`; no merge, rebase, deployment, or branch-protection change was made.

### Migration-history recovery and reconciliation
- The hosted `supabase_migrations.schema_migrations` table contains a `statements` column. The exact SQL for hosted version `20261116131735`, `restrict_security_definer_function_execution`, was recovered read-only from that ledger and committed as `supabase/migrations/20261116131735_restrict_security_definer_function_execution.sql`.
- All ten other hosted migration statement arrays were compared with the branch file matching each migration name. All ten matched byte-for-byte, with identical character lengths.
- Development now contains 18 migration files; hosted history has 11 records; `main` has 10 migration files. The 11 hosted SQL sources are present in development, plus seven development-only migrations.
- **Version mapping is not yet CLI-reconciled:** the first ten development filenames have timestamp prefixes different from their hosted history versions, despite exact SQL equality. Do not run `supabase db push` or apply any migration to the connected project. A deliberate filename/version reconciliation is still required before any future managed migration workflow.

### Additional least-privilege correction
- The hosted `change_workspace_member_role_atomic` function requires `auth.uid()` and a non-demo authenticated session. The only current application call is from `SettingsPage.tsx` through the authenticated browser Supabase client; no server route uses it.
- Development migration `20261129110000_revoke_service_role_member_role_rpc.sql` removes the unnecessary `service_role` EXECUTE grant. `round3_schema_assertions.sql` now asserts that service_role cannot execute it. This is development-only and CI-verified.
- The earlier migration `20261126110000_revoke_service_role_workspace_owner_rpcs.sql` continues to revoke service_role from the actor-ID workspace creation and ownership-transfer RPCs.

### Fresh hosted read-only facts
- Project `asjxqshuvepjsqzttafc`: `ACTIVE_HEALTHY`, PostgreSQL 17.11.0.019.
- Public application tables: 14; RLS enabled: 14/14. Anonymous SELECT grants remain on 14/14; ten SELECT policies still include `anon`.
- Effective built-in function defaults for objects created by `postgres` remain `{=X/postgres,postgres=X/postgres}`, i.e. global PUBLIC EXECUTE is still inherited. The explicit public-schema function default also grants EXECUTE to `anon`, `authenticated`, and `service_role`. The development migration revokes both scopes.
- Hosted `workspace_members_delete_policy` still permits owner rows; hosted `enforce_workspace_member_guards()` lacks `OWNER_DELETE_REQUIRES_TRANSFER`. The two-session race remains a static risk, not a reproduced live exploit.
- Hosted `service_role` still has EXECUTE on `create_workspace_atomic`, `transfer_workspace_ownership_atomic`, and `change_workspace_member_role_atomic`; the development branch contains revocations for all three.
- Storage bucket `projectvault-sources` is private, 50 MiB, with PDF/Markdown/plain-text/octet-stream MIME types. Storage UPDATE policy is `false`. Realtime publication contains 11 public tables.
- Advisors: 9 authenticated SECURITY DEFINER warnings, 1 leaked-password-protection warning (free-tier limitation), 1 informational private-table finding; performance 15 unindexed foreign keys and 9 unused indexes; health 0 lints.

**Milestone 2 remains OPEN.** Managed PostgREST/Auth/Storage/Realtime behavior, five-role/tenant isolation, invite lifecycle, owner concurrency, and migration version reconciliation are still required. No live schema/data, Auth/Storage settings, secrets, deployments, merges, or paid resources were changed.

**User action:** no action is needed for the recovered migration SQL; it was retrieved from the connected migration ledger. Render read-only monitoring still awaits confirmation of the workspace `Sakshamm's workspace`.
