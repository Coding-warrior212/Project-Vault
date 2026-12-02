# ProjectVault Round 3 — Supabase Compatibility Findings

## Current read-only verification — 2026-12-02

The current `round3-development` head is `bf5b8a144d75c040db31523df6b7544cb6b47963`; GitHub reports **329 commits ahead / 3 behind** `main`, merge base `67cd33b0a003c7590c12f5d18a5b2a316167a1ea`. Branch protection is disabled and required status checks are off. Latest branch-head workflow [#46820910396](https://github.com/Coding-warrior212/Project-Vault/actions/runs/46820910396) passed both jobs.

The connected project `asjxqshuvepjsqzttafc` is `ACTIVE_HEALTHY`, PostgreSQL 17.11.0.019, region `ap-northeast-2`. Fresh SELECT-only checks confirm:

- 14 public application tables, RLS enabled on 14/14, and 56 public policies.
- Hosted migration ledger contains 11 versions; development contains 18 migration files with all 11 hosted version prefixes plus 7 development-only migrations.
- `anon` has SELECT privileges on all 14 application tables; ten SELECT policies include `anon`.
- `workspace_members_delete_policy` allows owner rows; hosted `enforce_workspace_member_guards()` lacks `OWNER_DELETE_REQUIRES_TRANSFER`.
- The hosted AFTER-trigger owner count does not serialize distinct concurrent owner removals.
- Hosted `service_role` retains EXECUTE on `create_workspace_atomic`, `transfer_workspace_ownership_atomic`, and `change_workspace_member_role_atomic`.
- `acldefault('f','postgres'::regrole)` returns `{=X/postgres,postgres=X/postgres}`, so PostgreSQL's implicit global PUBLIC EXECUTE default remains. Explicit public-schema default ACL rows also grant anon/authenticated/service_role privileges on future tables, sequences and functions.
- The private `projectvault-sources` bucket is 50 MiB maximum with PDF/Markdown/plain-text/octet-stream MIME types. Storage UPDATE policy is false; Storage DELETE is authenticated owner/admin/editor based on the workspace folder prefix.
- The Realtime messages SELECT policy is authenticated-only and checks private `pv-workspace:<workspace>:(app|handover)` topics against current membership; 11 public tables are in the publication. This does not prove managed WebSocket delivery or immediate revocation.
- Hosted `current_setting('pgrst.db_max_rows', true)` returned NULL. Repository `supabase/config.toml` sets local `api.max_rows = 1000`; the effective hosted PostgREST cap remains unknown.

### Owner-concurrency test coverage

The development `transfer_workspace_ownership_atomic` locks all workspace membership rows in deterministic order with `FOR UPDATE`, then re-checks that the acting user is still an owner.

Added `scripts/test-owner-transfer-concurrency.sh`, invoked by `scripts/validate-db-local.sh`. It creates two competing editor targets in the disposable database, installs a test-only delay trigger, starts two independent `psql` sessions, verifies the second transfer is blocked on a database lock, and checks that the first succeeds while the second fails with `OWNER_ONLY`. The final assertion requires exactly one owner. The database job in [CI #46820910396](https://github.com/Coding-warrior212/Project-Vault/actions/runs/46820910396) passed, including the new concurrent test.

This verifies competing ownership-transfer serialization in disposable PostgreSQL 17. It does **not** prove concurrent direct DELETE behavior, managed Supabase concurrency, PostgREST transaction semantics, or the hosted owner guard (which is still absent).

### Application reliability and integration

- `deleteWorkspaceSource()` still removes Storage objects before deleting the source row and does not request/verify an affected row. The Storage DELETE policy is based on the workspace folder prefix and current owner/admin/editor membership, not on the `source_files` row. A DB-first deletion could therefore still authorize Storage cleanup, but a subsequent Storage failure would leave an orphaned private object; a durable cleanup/outbox or compensation workflow remains the safer design.
- `loadWorkspaceData()` issues six workspace queries without pagination. The local API config has `max_rows = 1000`; hosted max-row behavior is not exposed by the current read-only setting query. Add pagination and a high-volume regression before relying on large workspaces.
- Gemini routes validate Supabase Auth, reject anonymous users, check workspace membership through the caller JWT/RLS, enforce route-specific roles, and fetch source/claim data server-side. `geminiAuth.test.ts` still covers only the non-anonymous user-shape helper; full mocked Auth/membership/role integration and live managed acceptance remain open.
- The current CI workflow runs server tests, typecheck, production build, Playwright E2E and disposable PostgreSQL 17 migration/adversarial tests. It does not connect to the managed Supabase project.

### Supabase Advisors

Security issues: 9 authenticated SECURITY DEFINER warnings, 1 leaked-password-protection warning, and 1 informational private capability-table/no-policy finding. Performance issues: 15 unindexed foreign keys and 9 unused indexes. Health issues: 0. Leaked-password protection remains a free-tier limitation; no paid upgrade is proposed.

**Milestone 2 remains OPEN.** No live schema/data, migration history, Auth/Storage configuration, secrets or deployments were changed.

## Current read-only review — 2026-11-30

The hosted project remains unchanged. Current catalog checks confirm 14 public tables with RLS enabled on all 14, 56 public policies, 11 migration-history versions, and 11 Realtime publication tables. The private `projectvault-sources` bucket is limited to 50 MiB and the documented MIME types.

Hosted authorization mismatches remain:
- `anon` has SELECT table privileges on all 14 public application tables; ten SELECT policies include `anon`.
- `workspace_members_delete_policy` lacks `role <> 'owner'`.
- `enforce_workspace_member_guards()` lacks the development-only owner-delete guard; the after-trigger owner count is not serialized against concurrent owner removals.
- `service_role` retains EXECUTE on `change_workspace_member_role_atomic`, `create_workspace_atomic`, and `transfer_workspace_ownership_atomic`.
- PostgreSQL's built-in global function default ACL for `postgres` grants EXECUTE to PUBLIC; explicit public-schema defaults also grant API-role privileges on future objects.

The 10 existing hosted SQL sources were matched to development, and the recovered hosted-only migration is retained. The first ten development migration paths now use the corresponding hosted version prefixes without changing their SQL blobs. The branch has 11 hosted-version-aligned files plus 7 development-only migrations. See [the mapping](MIGRATION-VERSION-RECONCILIATION.md).

CI run [#46363160421](https://github.com/Coding-warrior212/Project-Vault/actions/runs/46363160421) passed both jobs after the rename: all 18 files applied in disposable PostgreSQL 17 and the application tests/build/E2E passed.

Security Advisor: 9 authenticated SECURITY DEFINER warnings, 1 leaked-password protection warning, and 1 informational private-table/no-policy finding. Performance Advisor: 15 unindexed foreign keys and 9 unused indexes. Health Advisor: no lints.

**Milestone 2 remains OPEN.** Local PostgreSQL CI is not managed Supabase acceptance. No hosted migrations, schema/data changes, Auth/Storage settings, secrets or deployments were changed.

## Verified local result

The user ran `bash scripts/validate-db-local.sh` from the repository root and received:

```
PASS: local PostgreSQL 17 migration and smoke-test run completed.
NOTE: this does not replace testing on a real Supabase project.
```

This verifies the migration and the checks included in the disposable PostgreSQL 17 harness. The harness explicitly uses Auth/Storage stubs and does not verify managed Supabase, PostgREST, Auth, Realtime or Storage service behavior.

## Server-side invite redemption boundary added; integration remains pending

The branch now contains `server/supabaseInvite.ts`, mounted before the large-document JSON parser, plus focused tests in `server/supabaseInvite.test.ts`. The route:
- accepts only a normalized `PV-XXXX-XXXX` code and a Bearer session token;
- asks Supabase Auth's `/auth/v1/user` endpoint to validate the session, requires `is_anonymous === false`, and derives the UUID from that response (request-body user IDs are ignored);
- hashes the normalized code with SHA-256 server-side;
- calls the service-role-only RPC using `SUPABASE_SECRET_KEY` on the `apikey` header only (never as a Bearer token);
- applies a bounded in-memory per-IP attempt limit, a 2 KB route body limit, and 10-second upstream request timeouts;
- returns sanitized error messages and does not expose raw Postgres/Auth response bodies.

The test command is `npm run test:server`. **It has been committed but has not yet been executed in this environment**, so behavior is not marked tested. The endpoint is not yet connected to a sign-in UI, and it cannot work until the server environment contains `SUPABASE_URL`, `SUPABASE_PUBLISHABLE_KEY`, and `SUPABASE_SECRET_KEY`. The secret must remain server-only.

Supabase's current JWT documentation recommends validating HS256 user sessions through the Auth `/auth/v1/user` endpoint when the server does not use a JWT verification SDK; the new publishable/secret key guidance says secret keys belong in backend code and should be sent on the `apikey` header, not as a Bearer token. See https://supabase.com/docs/guides/auth/jwts and https://supabase.com/docs/guides/getting-started/migrating-to-new-api-keys.

**Remaining integration work:** run the automated tests and TypeScript/build checks, wire a real browser Auth flow, and verify the route against a disposable Supabase environment after explicit approval. Do not expose the service key to the browser or accept a user ID supplied by the client.

## Storage update semantics require a product decision and matching test

The migration creates a private `projectvault-sources` bucket. Its Storage UPDATE policy is `USING (false)`, so authenticated users cannot update existing objects through the Storage API. This is fail-closed, but may make replacement or `upsert: true` uploads fail.

Before changing the policy, confirm the intended behavior:
- If source files are immutable and every replacement gets a new object key, keep updates denied and test the upload flow with `upsert: false`.
- If replacing an object at the same key is required, design a narrowly scoped UPDATE policy that validates bucket, workspace membership, editor-level role, demo lock, and old/new object paths. Do not simply allow all updates.

## Additional hosted-Supabase gates still open

1. Apply the migration only to a disposable Supabase validation project/branch after explicit cost and execution approval; no hosted migration has been run.
2. Run `round3_schema_assertions.sql` on that environment.
3. Exercise actual `anon`, `authenticated`, and `service_role` JWT/API contexts. SQL Editor as postgres is not a substitute.
4. Verify transaction-bound capability behavior under PostgREST request transactions and function ownership/grants.
5. Test Google/email Auth, verified actor derivation, invite replay/expiry/revocation/concurrency, every workspace role, cross-workspace isolation, and last-owner concurrency.
6. Test real Storage upload/download/delete and intended replacement semantics.
7. Verify Realtime publication membership and event visibility.
8. Review Supabase Security, Performance, and Health Advisors after the schema exists.

## Current decision

**Local PostgreSQL 17 validation: PASS.**  
**Managed Supabase compatibility: NOT VERIFIED.**  
**Milestone 2: OPEN — not signed off.**  
**Hosted database: unchanged; do not apply the migration or merge the draft PR yet.**

The next safe implementation work is to design the Express/Supabase authentication boundary and a precise Storage object lifecycle, then add tests before any hosted migration.

## Review addendum — 2026-11-14

### Supabase-specific Storage semantics

The current Storage policy set has a SELECT policy for workspace members, an INSERT policy for owner/admin/editor, an UPDATE policy with `USING (false)`, and a DELETE policy for owner/admin/editor. This deliberately prevents updates. Supabase Storage upsert/replacement requires the caller to have the relevant SELECT, INSERT, and UPDATE permissions; therefore same-key upsert is not supported by this policy set. This is a confirmed functional restriction, not automatically a security defect.

**Decision still required from product behavior:** whether source objects are immutable and replacements use a new object key, or whether same-key replacement is a supported workflow. Until decided, preserve the deny-by-default UPDATE policy. If replacement is required, design a constrained UPDATE policy and test both old-row and new-row path checks; do not broadly enable updates.

### API and client integration state

The checked `package.json` still contains no `@supabase/supabase-js` dependency; the new invite endpoint uses Supabase Auth and PostgREST HTTP endpoints directly with Node's built-in `fetch`. `server.ts` now mounts the verified invite route. The app itself still has no Supabase sign-in UI or Supabase-backed persistence route; its existing persistence remains browser-side IndexedDB/localStorage. Consequently, the SQL migration is only partially connected to the running application.

### Validation scope clarification

The user's successful local run proves that the migration executes in the local PostgreSQL 17 harness and that the harness's included assertions/smoke checks pass. The smoke SQL currently verifies seeded demo data, capability cleanup, and resistance to a forged seed-mode GUC in its local role setup. It is not a complete adversarial matrix for all five workspace roles, invite concurrency, Storage API operations, PostgREST request transaction behavior, or Realtime authorization.

### Safe next implementation sequence

1. Run `npm run test:server`, `npm run lint`, and `npm run build`; fix any failures.
2. Wire browser Supabase Auth (Google and email/password) to the new invite endpoint without ever exposing the secret key.
3. Define immutable-source-file versus same-key replacement behavior, then align Storage policy and upload code.
4. Add tests for the storage lifecycle and actual role/tenant isolation.
5. Verify the invite route, RLS, RPC grants, and Storage against a disposable Supabase environment only after explicit execution/cost approval.
6. Keep Milestone 2 open until all required Supabase-specific gates are verified. No hosted migration, deployment, merge, or secret change is authorized by this review.


## Invite replay correctness fix — 2026-11-14

A further code review found an idempotency edge case in the original SQL RPC: it checked `uses_count >= max_uses` before checking whether the authenticated user was already a workspace member. If the first redemption committed at the final allowed use but the HTTP response was lost, a retry by that same user returned `INVITE_EXHAUSTED` instead of the existing membership result.

The development migration now checks existing membership before enforcing the use limit (while still rejecting unknown, revoked, expired, and demo-workspace invites). The local adversarial smoke SQL now creates a one-use invite, redeems it once, retries as the same user, and asserts that the second call is idempotent and the counter remains exactly one.

**Verification status:** code and regression test are committed; the updated local PostgreSQL script has **not yet been rerun** after this change. Do not treat this fix as runtime-verified until that rerun passes.

The invite route also fails closed for anonymous Auth users: Supabase's verified user response must explicitly report `is_anonymous: false`. The test suite now includes an anonymous-user denial case. Reference: https://supabase.com/docs/guides/auth/users.

## High-priority application security gap: Gemini endpoints remain unauthenticated

The current `server.ts` still exposes `POST /api/gemini/extract-knowledge` and `POST /api/gemini/analyze-conflicts` without a Supabase session or workspace-role check. These handlers use the server-side Gemini API key. A publicly reachable endpoint can therefore consume the project's Gemini quota and process caller-supplied content without proving workspace membership.

The new invite route does not solve this. Before the app is treated as a secure multi-user deployment, add a shared Supabase-authenticated middleware, reject anonymous/demo sessions for live AI operations, derive the actor from the verified Auth response, and enforce the relevant workspace contributor role using a trusted workspace ID. Update the frontend to send the session token and workspace ID. Keep the read-only Judge Demo path away from Gemini calls. Add negative tests for missing/expired/anonymous sessions and non-member/viewer roles.

This is an application integration blocker; it is separate from the database RLS review.


## 2026-11-15 review — migration-set and append-only audit follow-up

The hosted Supabase project was rechecked read-only on 2026-11-15:
- PostgreSQL 17.11.
- `supabase_realtime` publication exists.
- No application tables in `public` or `private`; migration history remains empty.
- Security, Performance and Health Advisors return no lints on the empty schema. This is not a schema security sign-off.
- `pgrst.db_schemas` is NULL from the read-only setting query; Dashboard Data API exposure configuration remains unknown.

The migration-set review found that the original local runner applied only the first SQL file. The runner now applies all migration files in lexical order. GitHub Actions run [#43681066786](https://github.com/Coding-warrior212/Project-Vault/actions/runs/43681066786) passed the application job and the PostgreSQL 17 job using the full migration set and updated schema assertions.

Migration `20261116131418_preserve_append_only_activity_references.sql` now:
- drops the source, claim and actor-user `ON DELETE SET NULL` foreign keys that would otherwise try to UPDATE append-only activity rows;
- preserves those identifiers as immutable historical audit references; and
- validates newly inserted source/claim references against the event's workspace.

The cloud Realtime subscription now includes `activity_events`, which is loaded by the cloud adapter but was previously omitted from the subscription list.

Commit `47b085b` adds local adversarial checks that valid same-workspace references can be inserted, cross-workspace source/claim references are rejected, and deleting a referenced source/claim does not rewrite the immutable event. These checks passed in GitHub Actions run [#43681406630](https://github.com/Coding-warrior212/Project-Vault/actions/runs/43681406630). The same run includes commit `c7bd137`, which adjusts the invite-route tests to exercise the route's own 2 KB parser and confirms an oversized payload is rejected before any Supabase request.

**Milestone 2 remains OPEN.** The CI PostgreSQL harness is not managed Supabase. PostgREST transaction-bound capability behavior, managed function ownership/grants, Auth, Storage API, Realtime delivery, full role/tenant isolation, and concurrency remain unverified. The hosted database was not modified.

## Review addendum — 2026-11-16

### Latest confirmed verification

GitHub Actions run [#43758917330](https://github.com/Coding-warrior212/Project-Vault/actions/runs/43758917330) is confirmed complete with both jobs successful. The application job completed invite/server tests, TypeScript type-check, production build, Chromium install, and browser E2E. The database job completed the local PostgreSQL 17 runner that applies every migration. This is still stubbed local validation, not managed Supabase sign-off.

The PR currently contains 58 changed paths. No submitted review records or inline review threads were returned by the GitHub review APIs. The two Render IP-throttling commits described below were created after run #43758917330, so they still require a new CI result.

### Render-aware invite throttling fix

The route previously fell back to `req.socket.remoteAddress` unless `PROJECTVAULT_TRUST_CF_CONNECTING_IP=true` was explicitly configured. Render's current documentation says inbound web-service traffic passes through Cloudflare and recommends using a client-IP header; Cloudflare documents `CF-Connecting-IP` as a single-address header for requests from its edge to an origin. Using the socket peer as the default on Render risks putting unrelated visitors into the same rate-limit bucket. The router now defaults to a validated `CF-Connecting-IP` when `RENDER=true`, keeps the explicit `PROJECTVAULT_TRUST_CF_CONNECTING_IP` override, and continues to ignore `X-Forwarded-For`.

- Code commit: `ef3962306984903a124e0f7010dc551bffc0967c`
- Regression-test commit: `065faf5b2c37fc03be2203b438975a660724142a`
- CI for these commits: **pending at review time**.
- The rate limiter remains in-memory and process-local; it is not a distributed limiter for a multi-process/multi-instance deployment. No paid Redis/Key Value service is proposed.

References: [Render DDoS and client-IP guidance](https://render.com/articles/how-render-handles-ddos-attacks), [Render default environment variables](https://render.com/docs/environment-variables), and [Cloudflare HTTP headers](https://developers.cloudflare.com/fundamentals/reference/http-headers/).

### Potential last-owner race — open security blocker

Static review found that the owner-minimum AFTER trigger counts remaining owners but does not lock the parent workspace row first. The direct membership DELETE policy permits an owner to remove another membership (and permits self-removal). Two concurrent transactions deleting different owner rows may each observe the other transaction's uncommitted owner row, pass the count check, and commit, leaving zero owners. This has not been reproduced with two live sessions; treat it as a high-priority potential race until tested.

Recommended correction: serialize owner membership removal/demotion on the parent workspace row before evaluating the final owner count, or disallow direct owner membership deletion and require a single atomic RPC with a consistent lock order. Add a two-session regression test that attempts concurrent owner removals and asserts that one transaction fails and exactly one owner remains. Do not mark owner-minimum protection verified until that test passes.

### Membership revocation session-staleness risk

The AuthGate re-queries memberships when session/workspace access is refreshed, but the workspace Realtime subscription currently covers application data tables and does not include `workspace_members`. If a member is removed while their app is open, the active workspace selection and already-loaded client-side records may remain visible until refresh, although RLS should reject subsequent reads/writes. This is a static integration risk; a revocation-in-an-open-session browser test and an explicit client state-clearing path are still required.

### Hosted Supabase status — read-only recheck

- PostgreSQL 17.11; `supabase_realtime` publication present.
- Zero application tables in `public` and `private`; Supabase migration-list API returned zero entries.
- Security, Performance, and Health Advisors returned no lints on the empty schema.
- No hosted database, Auth, Storage, secret, or deployment changes were made.

**Milestone 2 remains OPEN.** The latest local CI run is green, but managed Supabase roles/ownership, PostgREST transaction-bound capability behavior, actual JWT/RLS matrix, Auth, Storage, Realtime, concurrency, and post-migration advisors remain unverified. The owner-removal race and membership-revocation session behavior must also be closed before the security sign-off.


### CI follow-up — 2026-11-16

Run [#43813310350](https://github.com/Coding-warrior212/Project-Vault/actions/runs/43813310350) completed successfully on the current branch head. Both the application and database jobs passed, including server tests, typecheck, build, Chromium Playwright E2E, and the complete local PostgreSQL 17 migration/assertion/adversarial harness. This run includes the Render-aware invite-throttling code and regression test. Wait for the full application job before treating the current branch head as green.


## 2026-11-17 review — application integration and owner lifecycle

### Current application integration (verified from the development branch)

The earlier sections above describe earlier development snapshots and are superseded where they say that the app has no Supabase client/Auth UI/cloud persistence or that Gemini endpoints are unauthenticated.

- Browser integration uses `@supabase/supabase-js` with only `VITE_SUPABASE_URL` and `VITE_SUPABASE_PUBLISHABLE_KEY`.
- `AuthGate` provides email/password sign-up/sign-in, Google OAuth initiation, password recovery, session restoration, workspace membership lookup, workspace creation, invite redemption, and an isolated interactive local Judge Demo.
- `workspaceCloud.ts` persists workspace data through the user's Supabase client/JWT and provides private Storage upload/download/delete plus Realtime subscriptions.
- `server/supabaseInvite.ts` validates sessions through Supabase Auth, derives the user ID from Auth, hashes invite codes server-side, and calls the service-role-only redemption RPC with the server-only secret key.
- `server/geminiAuth.ts` validates the session with `auth.getUser`, checks membership through the user's JWT/RLS, and enforces route-specific roles. The guard now requires `is_anonymous === false`; the new unit test is included in `npm run test:server`.
- The Gemini routes read source/claim data with the user's JWT. Availability still depends on the server-side Gemini key and managed-backend behavior; no live route verification was performed in this run.

### Storage object lifecycle clarified

The current upload code uses a random UUID in every object path and `upsert: false`. A replacement is uploaded as a new object key and a new `source_files` metadata row; downloads select the newest metadata row, while source deletion removes all associated object paths. The SQL UPDATE policy that denies same-key updates therefore does not block the implemented upload/replacement path. Same-key upsert remains unsupported by design. Real Storage API behavior and cleanup failure handling still need managed testing.

### Last-owner race mitigation committed

Static review confirmed that the previous membership DELETE policy allowed an owner to delete their own owner row, while the AFTER trigger only counted remaining owners. The new migration `20261117110000_require_atomic_owner_membership_changes.sql` closes the direct owner DELETE path in both RLS and the membership trigger. Owner changes must use the capability-gated ownership-transfer RPC, which locks membership rows in a deterministic order; workspace deletion uses its dedicated capability.

The schema assertions and local smoke tests now cover:
1. RLS denial of direct owner self-deletion;
2. trigger denial when a privileged SQL role attempts a direct owner delete without the atomic capability;
3. successful atomic transfer and demotion of the previous owner; and
4. former-owner departure after transfer while the new owner remains.

These tests are committed but require a fresh CI result. They do not replace a managed two-session/PostgREST concurrency test.

### Membership-revocation client handling

The main-branch AuthGate fix has been backported to the development branch. A membership lookup failure now clears the selected workspace, and a Realtime event on the current user's `workspace_members` rows triggers a fresh membership lookup. This improves stale UI state handling; delivery of membership DELETE events under managed Realtime/RLS remains unverified.

### Migration-history discrepancy and hosted-state limitation

At the start of this review, the development repository contained ten migration files. PR #1's current description and the submission draft report eleven hosted migrations, including a follow-up security-permissions migration that is not identifiable among those ten files. This review adds an owner-guard migration, but it is not that previously reported security-permissions migration. Do not infer that the hosted history is reconciled from migration counts alone.

The 2026-11-15 read-only snapshot reported zero hosted application tables and zero migration records. Later PR/release notes report fourteen tables and eleven migrations. The Supabase skill was not available from the connected skill registry in this run, so no current hosted Supabase calls were made. Current hosted state, migration history, table/RLS state, advisors, Auth, Storage and Realtime must be treated as **unverified**.

### Verification status

- Development branch head before today's changes: `7d0360f8f949ae27bba40b0c1afc6450eef8a260`.
- Branch run [#43813583777](https://github.com/Coding-warrior212/Project-Vault/actions/runs/43813583777) passed both jobs before today's new migration/tests/Auth changes.
- Submission-preparation run [#43880847494](https://github.com/Coding-warrior212/Project-Vault/actions/runs/43880847494) has both jobs recorded as successful.
- The owner-guard migration, AuthGate backport, strict Gemini identity test and updated docs need a new CI run.
- Milestone 2 remains **OPEN — not signed off**. No hosted migration, deployment, merge, secret change or paid service was used.

## 2026-11-17 follow-up — owner lifecycle and CI result

### Owner-membership lifecycle

The current branch includes `20261117110000_require_atomic_owner_membership_changes.sql`. It replaces the earlier direct-owner-removal exposure with two layers:
- the authenticated DELETE policy excludes rows whose role is `owner`;
- the SECURITY DEFINER membership trigger rejects owner-row deletion unless the transaction has the expected internal capability.

The existing ownership-transfer RPC locks all membership rows for the workspace in deterministic order before checking the caller and changing roles. Workspace deletion uses its separate authenticated, actor-bound capability path and locks invites/memberships before deleting the workspace.

The local smoke test verifies direct owner self-delete is denied by RLS, a privileged SQL path without the capability is rejected by the trigger, atomic transfer demotes the previous owner, and the former owner can subsequently leave while the new owner remains. The final state assertion must run outside the former owner's RLS context; otherwise RLS correctly hides the remaining membership after departure.

### Test defects found and corrected

Two consecutive CI failures exposed defects in the smoke test:
1. Several PL/pgSQL blocks used a single-dollar delimiter (`DO $` / `$;`), which PostgreSQL rejects. These were corrected to `$$`.
2. The former-owner departure test attempted to verify the new owner's row before resetting the former owner's role. That query was filtered by RLS, producing a false failure even though the transfer had succeeded. The test now performs the DELETE under the former owner's JWT, resets the role/claim, then inspects final membership state as the local database owner.

**Verification:** CI run [#44028139080](https://github.com/Coding-warrior212/Project-Vault/actions/runs/44028139080) passed both jobs on branch commit `08369cbe56ad5b9a790b6bcf16ac3945b50f11cd`, including the complete eleven-migration PostgreSQL 17 harness and application E2E job.

This proves the local harness path only. It does not prove a two-session managed concurrency test or PostgREST request behavior.

### Application-side revocation and Storage findings

- AuthGate has a filtered Realtime subscription to the signed-in user's `workspace_members` rows. A membership event triggers a fresh RLS-authorized membership query; no membership or a query failure clears the active workspace. Managed DELETE event delivery still needs live validation.
- File upload uses `<workspace>/<source>/<uuid>-<safe filename>` with `upsert: false`; replacement uses a new object key. The Storage UPDATE policy remains deny-all and does not block the current upload path. Managed Storage API behavior and cleanup-failure recovery remain unverified.

### Current hosted-state limitation

The repository now contains eleven migration files. PR/release documentation reports eleven hosted migrations and fourteen public tables with RLS, while the last independently verified hosted snapshot (2026-11-15) reported zero application tables and zero migration records. The connected Supabase skill was unavailable during this review, so no current hosted calls were made. The exact hosted migration history and current tables/advisors/Auth/Storage/Realtime state remain **unverified**. Do not apply or replay any migration on the hosted project based on this report.

### Release gates still open

1. Reconcile the exact hosted migration history with all checked-in SQL files and identify the reported follow-up security-permissions migration.
2. Verify function owners, grants and transaction-bound capability behavior through real PostgREST/API role contexts.
3. Test all five workspace roles and cross-workspace isolation with real JWTs.
4. Test invite expiry/revocation/replay/concurrency and the invite endpoint's service-role boundary.
5. Test Storage upload/download/delete and membership revocation through managed Realtime.
6. Run a managed two-session owner-transfer/removal concurrency test.
7. Review Security, Performance and Health Advisors against the actual populated schema.

**Milestone 2 remains OPEN — not signed off.**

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
## 2026-11-20 review — branch-head CI and Realtime broadcast caveat

### CI verification state

- The latest development commit before this review was `ce659f3d55ecc40f83f0f77b8062a3e19c25dfad`, confirmed identical to the `round3-development` ref.
- The retrieved workflow run `44244690750` failed in both application and PostgreSQL jobs. Three test-syntax fixes are present in later commits, but no CI status is exposed for the branch head by the available connected GitHub tools. Static checks are not runtime validation.
- The development branch compares to `main` as 260 ahead and 3 behind. The 12 development migration files are not all present on `main` (10 migration files).

### Database Broadcast partition caveat

Supabase's current Broadcast guide and troubleshooting article document that database `realtime.send()` inserts into a daily partition of `realtime.messages`, but the function itself does not create that partition. WebSocket client connections create the rolling partitions. If no current-day partition exists, the broadcast insert is dropped with `WarnSendingBroadcastMessage`. The membership-revocation Broadcast therefore remains a best-effort invalidation signal. It must never be used as authorization proof; clients and all subsequent data access must revalidate membership through RLS. Managed delivery and behavior when the target is offline or partitions are absent remain untested.

References:
- https://supabase.com/docs/guides/realtime/broadcast
- https://supabase.com/kb/troubleshooting/realtime-warn-sending-broadcast-message

Milestone 2 remains OPEN. No connected Supabase read-only query was run because the Supabase skill registry returned no available skill. No hosted migration, schema/data/Auth/Storage change, deployment, merge, secret change, or paid resource was performed.


## 2026-11-21 review — current local acceptance evidence

- The branch CI run [#44870786326](https://github.com/Coding-warrior212/Project-Vault/actions/runs/44870786326) passed both jobs on code-bearing commit `83194cdbd2bd4a68521c4ba73d0b0fd25751d3d2`.
- The disposable PostgreSQL 17 job applied all migration files, ran schema assertions and adversarial smoke tests, and passed. The earlier private membership Broadcast test was split into a privileged trigger-recording assertion and an authenticated topic/RLS visibility assertion to isolate failures without relaxing policies.
- The application job passed the server security tests, type-check, production build and Playwright E2E.
- The membership Realtime unit test now asserts the SDK's nested private channel config shape (`config.private`).
- Branch protection is disabled and the development branch is diverged (268 ahead / 3 behind). The branch head is `83194cdbd2bd4a68521c4ba73d0b0fd25751d3d2`.

These results verify the code-bearing snapshot in the CI harness only. **They do not sign off managed Supabase**: current hosted migration history/schema, function ownership/grants, PostgREST capabilities, Auth, Storage, actual private Broadcast delivery, concurrency and populated-schema advisors remain unverified. The Supabase skill is unavailable, so no fresh connected read-only query was run.

Render read-only configuration confirms the free service deploys from `main`; its latest live deployment is `5f3657cffe0fada2ebb22a32814492dd1c48965c`. The development branch is not live.

No production migration, data/schema/Auth/Storage change, secret change, merge, deployment, or paid resource was made. No user action is required today.

## 2026-11-22 review — populated hosted audit and function ACL reconciliation

### Fresh read-only hosted state

Read-only queries were run against project `asjxqshuvepjsqzttafc` through the connected Supabase tools on 2026-11-22. No DDL/DML or configuration changes were performed.


- Migration history: **11 entries**. Versions/names returned by the migration-list API:
  - `20261116131337 projectvault_round3`
  - `20261116131347 atomic_workspace_deletion`
  - `20261116131412 allow_workspace_delete_capability`
  - `20261116131415 atomic_workspace_member_role_change`
  - `20261116131418 preserve_append_only_activity_references`
  - `20261116131422 workspace_delete_broadcast`
  - `20261116131429 harden_trigger_function_search_paths`
  - `20261116131432 optimize_auth_rls_policies`
  - `20261116131443 add_important_foreign_key_indexes`
  - `20261116131446 reconcile_activity_event_reference_validation`
  - `20261116131735 restrict_security_definer_function_execution`
- Schema: **14 public application tables, all RLS enabled**, plus `private.operation_capabilities` with RLS enabled. This supersedes the historical 2026-11-15 empty-schema snapshot.
- API roles `anon`, `authenticated`, and `service_role` have no `USAGE` on `private`. The private capability table has no grants to API roles (only `postgres` privileges were listed). The RLS-enabled/no-policy advisor INFO on this table is expected from this inaccessible private table; it is not treated as a public exposure.
- Public SECURITY DEFINER functions are owned by `postgres` and all have a fixed `search_path`. The ACL snapshot shows no anon EXECUTE on any public SECURITY DEFINER function. Authenticated EXECUTE is granted to nine functions: five helpers (`get_workspace_role`, `has_workspace_role`, `is_authenticated_non_demo`, `is_demo_workspace`, `is_workspace_member`) and four authorized RPCs (`change_workspace_member_role_atomic`, `create_workspace_atomic`, `delete_workspace_atomic`, `transfer_workspace_ownership_atomic`). The helper functions are used in RLS expressions; the RPCs are designed to enforce caller/role checks. Advisor warnings remain and full adversarial function tests are still required.
- The `supabase_realtime` publication currently contains 11 public tables: `workspaces`, `workspace_members`, `sources`, `claims`, `conflicts`, `missing_info`, `questions`, `handovers`, `activity_events`, `graph_nodes`, and `graph_edges`. `profiles`, `workspace_invites`, and `source_files` are not in the publication. Confirm that this matches the intended client subscription scope during Milestone 4 acceptance.

### Advisor findings (fresh)

**Security**
- 9 WARNs: authenticated can execute the nine SECURITY DEFINER functions listed above. These are required helper/RPC surface candidates, but the warning is not waived; verify each exposed function's caller/role checks and decide whether some helpers should be moved to a non-exposed schema in a future design.
- 1 WARN: leaked-password protection disabled. Supabase documentation says this HaveIBeenPwned-based feature is available on Pro and above; preserve the free-only constraint and do not upgrade. Other free password-strength/confirmation controls have not been read-only verified.
- 1 INFO: `private.operation_capabilities` has RLS enabled but no policy; API schema usage/table grants are denied, which is the intended isolation.

**Performance**
- 15 unindexed foreign keys: `claims_created_by_fkey`, `claims_flagged_by_user_id_fkey`, `claims_last_reviewed_by_user_id_fkey`, `conflicts_created_by_fkey`, `conflicts_resolved_by_user_id_fkey`, `handovers_approved_by_user_id_fkey`, `missing_info_created_by_fkey`, `missing_info_resolved_by_user_id_fkey`, `questions_answered_by_user_id_fkey`, `questions_created_by_fkey`, `source_files_created_by_fkey`, `sources_created_by_fkey`, `workspace_invites_created_by_fkey`, `workspace_members_added_by_fkey`, and `workspaces_created_by_fkey`.
- 9 unused indexes: `idx_graph_nodes_ws_claim`, `idx_graph_nodes_ws_source`, `idx_workspaces_is_demo`, `idx_workspace_invites_ws`, `idx_workspace_members_ws_role`, `idx_claims_ws_status`, `idx_graph_nodes_ws_type`, `idx_graph_edges_ws_from`, and `idx_graph_edges_ws_to`. With the small observed data set, usage statistics alone are not grounds to drop indexes. Review later; do not change live indexes in this audit.

**Health:** no lints returned.


### Migration-history reconciliation

At review start, development had 12 migration files, `main` had 10, and hosted history had 11. The two then-existing development-only migrations were `20261117110000_require_atomic_owner_membership_changes` and `20261118100000_membership_revocation_broadcast`. The current development branch now has four migration files absent from hosted history: those two plus `20261122110000_revoke_anon_execute_from_security_helpers` and `20261122120000_revoke_anonymous_workspace_table_access`. Hosted history contains `restrict_security_definer_function_execution`, which is not present as a migration file on either branch. The exact SQL of that hosted migration is unavailable through the migration-list API; do not infer exact equivalence from its name.


The initial development migration grants anon EXECUTE on `public.is_authenticated_non_demo()` and `public.is_demo_workspace(text)`, while the observed hosted ACL denies anon EXECUTE on both and on every other public SECURITY DEFINER function. A development-only reconciliation migration was added:

- `supabase/migrations/20261122110000_revoke_anon_execute_from_security_helpers.sql`
- It revokes anon from only the two helper functions, retaining authenticated execution for RLS.
- `supabase/tests/round3_schema_assertions.sql` now verifies that anon cannot execute public SECURITY DEFINER functions and authenticated can execute the two RLS helpers.

Run [#44989418918](https://github.com/Coding-warrior212/Project-Vault/actions/runs/44989418918) passed both jobs on review head `7a6787d`, including both new anonymous-access migrations, schema assertions/smoke tests on PostgreSQL 17, server security tests, typecheck, build, and Playwright E2E.

This reconciliation aligns the observed anonymous-execute ACL, but it does **not** reconstruct the exact SQL of the hosted `restrict_security_definer_function_execution` migration. The migration history remains divergent.

### Current disposition and required gates

Milestone 2 remains **OPEN — no sign-off**. The populated hosted schema is now verified, but the migration history is still not reproducible from the development branch. Remaining gates: PostgREST transaction-bound capability behavior; authenticated/anon/service-role and five-role/cross-workspace matrix; invite expiry/revocation/replay/concurrency; Storage lifecycle; real Realtime private Broadcast delivery and revocation; owner concurrency; and review of advisor warnings/remediation. The free-only leaked-password protection limitation is recorded, not waived.

No hosted schema/data, Auth/Storage setting, secret, merge, deployment, or paid resource was changed. No user action is required for this ACL migration/test work. Render status is not freshly checked because the connector requires explicit workspace confirmation; the listed workspace is `Sakshamm's workspace`.

### Anonymous public-table access mismatch confirmed; development hardening added

The hosted read-only ACL snapshot still grants `anon` SELECT on all 14 public application tables and ten SELECT policies list both `anon` and `authenticated`. However, the same snapshot denies anon EXECUTE on RLS helper functions. A read-only role simulation (`SET ROLE anon; SELECT count(*) FROM public.workspaces`) returned SQLSTATE `42501`, `permission denied for function is_workspace_member`. This is a broken anonymous-read path, not evidence of data leakage.

The development branch assumes the Judge Demo is browser-local and does not require anonymous database reads. Migration `20261122120000_revoke_anonymous_workspace_table_access.sql` revokes anon SELECT from all 14 application tables and changes ten SELECT policies to `authenticated` only. The schema assertions now check that anon has no application-table SELECT privilege, no SELECT policy role, and no public SECURITY DEFINER EXECUTE. Run [#44989418918](https://github.com/Coding-warrior212/Project-Vault/actions/runs/44989418918) passed both jobs on review head `7a6787d`, validating this migration and assertions in the disposable PostgreSQL 17 harness.


This is a development-branch correction only. The hosted project still has the anonymous SELECT grants and policies and was not modified. If public anonymous demo access is intended instead, the policy/function grant design must be deliberately rebuilt and tested; do not silently re-enable anon helper execution.

## 2026-11-23 application persistence review

The workspace review write path was checked against its caller. `App.tsx` awaits `updateWorkspaceClaim()` before accepting local review state and rolls back on an exception. The adapter now selects the updated row ID and throws if no row is returned, so an RLS-filtered zero-row update is no longer silently treated as successful. The database timestamp is generated as an ISO value rather than persisting the UI label `Just now`.

Commits: `1af01e1b82021ea80adeb5ccb1b931bd2e6f625b` and `761d2e77c1d246dbabd8b8458b555d9873d5cc18`.

Static source review verified the code on GitHub, but no dedicated test or local runtime validation was available in this automation environment. CI status for the new commits has not been returned. This is an application write-correctness fix; it does not close any managed Supabase compatibility/security gate.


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


## Latest connected Supabase audit — 2026-11-25

This section supersedes older statements in this file about the hosted project being empty. The connected project is currently active and populated; no write operation was performed.

### Hosted project facts

- Project: `asjxqshuvepjsqzttafc`; status `ACTIVE_HEALTHY`; PostgreSQL 17.11.0.019; region `ap-northeast-2`.
- 14 public application tables, all 14 with RLS enabled; 56 public policies; 11 hosted migration-history entries.
- `anon` has SELECT grants on all 14 application tables. RLS remains the row-level control; the grant alone does not prove cross-workspace disclosure. A previous read-only anonymous workspace query failed with SQLSTATE 42501 because the policy path invokes `is_workspace_member`, which anon cannot execute.
- `pg_default_acl` shows postgres-owned, schema-scoped `public` defaults granting broad table privileges, sequence SELECT/UPDATE/USAGE, and function EXECUTE to anon/authenticated/service_role. No global default ACL rows were returned. These defaults remain live because no migration was applied.
- 23 public SECURITY DEFINER functions; anon EXECUTE count 0; authenticated EXECUTE count 9; service_role EXECUTE count 10; no SECURITY DEFINER procedures. Private schema USAGE is denied to anon, authenticated, and service_role.
- Realtime publication contains 11 tables. The source bucket `projectvault-sources` is private, capped at 50 MiB, and allows PDF, Markdown, plain text, and octet-stream MIME types.
- Current advisors: 9 authenticated SECURITY DEFINER warnings, 1 leaked-password-protection warning, 1 informational private-table/no-policy finding; 15 unindexed foreign keys; 9 unused-index notices; no Health Advisor lints.

### Hosted owner-removal policy mismatch

The hosted `workspace_members_delete_policy` currently has no `role <> 'owner'` predicate. The hosted `enforce_workspace_member_guards()` lacks the explicit `OWNER_DELETE_REQUIRES_TRANSFER` guard present in development migration `20261117110000_require_atomic_owner_membership_changes.sql`. The hosted after-change owner-count trigger performs a count without locking the parent workspace. The hosted ownership-transfer RPC locks membership rows in deterministic order, but the missing hosted guard leaves a static concurrent owner-removal risk. This has not been reproduced with two live sessions.

The development migration adds both the RLS exclusion and trigger-level rejection, and the local smoke test covers sequential direct-owner-delete denial and successful transfer. A two-session concurrent regression is still required before sign-off. Do not apply this migration to the live project in this workflow.

### Migration reconciliation

- Development branch: 15 migration files.
- Main branch: 10 migration files.
- Hosted migration history: 11 entries.
- Development-only migrations: atomic owner-membership guard; membership-revocation Broadcast; anon helper EXECUTE revocation; anon application-table access revocation; public default-privilege restriction.
- Hosted-only history name: `restrict_security_definer_function_execution` (version `20261116131735`); its exact SQL is not present in the repository. The current branch ACL migration is a reviewed reconciliation, not proof of byte-for-byte historical equivalence.

### CI and acceptance boundary

Branch head `22c23fcff1d1329b0a119c82d611686e9c4596e6` passed workflow [#45336401118](https://github.com/Coding-warrior212/Project-Vault/actions/runs/45336401118), including all 15 development migrations against disposable PostgreSQL 17 and the application test/typecheck/build/Playwright job. The local harness explicitly uses Auth/Storage/Realtime stand-ins; it does not verify managed PostgREST, Auth, Storage API, WebSocket delivery, or two-session concurrency.

**Milestone 2 remains OPEN.** No live schema/data/Auth/Storage changes, deployment, merge, secret change, or paid resource was performed.


## 2026-11-26 review — hosted owner guard and service-role actor boundary

### Fresh connected project status

Read-only project metadata confirms project `asjxqshuvepjsqzttafc` is `ACTIVE_HEALTHY`, PostgreSQL `17.11.0.019`, region `ap-northeast-2`.

Read-only catalog checks confirm:

- 14 public application tables; RLS enabled on 14/14; 56 public policies.
- `private.operation_capabilities` exists with RLS enabled and no policies. API roles have no `USAGE` on `private` and no table access to the capability table.
- Hosted migration history remains 11 entries; the hosted-only `restrict_security_definer_function_execution` version `20261116131735` has no corresponding SQL file in either branch.
- `anon` retains SELECT privilege on all 14 public application tables; anon EXECUTE on public SECURITY DEFINER functions is zero.
- Public SECURITY DEFINER EXECUTE counts remain authenticated=9 and service_role=10.
- Postgres-owned `public` default ACLs still grant anon/authenticated/service_role privileges on future tables, sequences, and functions.
- The private `projectvault-sources` bucket remains private, capped at 50 MiB, and allows PDF, Markdown, plain text, and octet-stream.
- `supabase_realtime` currently publishes 11 public tables. The development membership-revocation Broadcast migration is not in hosted history.

### Confirmed hosted owner-membership mismatch

The current hosted `workspace_members_delete_policy` is granted to `authenticated` and its USING expression does **not** exclude `role = 'owner'`. It permits self-removal and owner/admin-driven removal paths. The installed `public.enforce_workspace_member_guards()` does not contain the development-only `OWNER_DELETE_REQUIRES_TRANSFER` check.

The hosted AFTER-trigger owner-count function counts remaining owners but does not lock the parent workspace or otherwise serialize distinct concurrent owner deletions. The ownership-transfer RPC locks membership rows deterministically, but this does not close the separate direct-delete path. This is a static concurrency/access-control risk; no two-session race was run against the live project.

Development migration `20261117110000_require_atomic_owner_membership_changes.sql` already adds the owner-row RLS exclusion and trigger-level guard. It remains development-only and has not been applied to the connected project.

### New least-privilege fix: remove unnecessary service-role access to user-actor RPCs

A branch review found that `create_workspace_atomic(..., p_owner_id)` and `transfer_workspace_ownership_atomic(..., p_acting_owner_id)` contain service-role branches that trust the supplied actor ID. The current application calls workspace creation from `AuthGate` using the user's authenticated browser client and passes `p_owner_id: null`; `SettingsPage` has no ownership-transfer UI, and no inspected Express route calls either RPC. The separate invite-redemption service route validates the bearer session with Supabase Auth and derives the user ID server-side.

To follow the trusted-actor design and remove unused privilege, development now includes:

- `supabase/migrations/20261126110000_revoke_service_role_workspace_owner_rpcs.sql` — revokes `service_role` EXECUTE on workspace creation and ownership-transfer RPCs while preserving authenticated execution.
- `supabase/tests/round3_schema_assertions.sql` — asserts authenticated execution remains and service_role execution is denied for both actor-ID RPCs.

This does not change the connected project. It also does not replace the need for an authenticated owner-transfer UI/managed concurrency acceptance test.

### Gemini authorization status corrected

The earlier historical finding that Gemini extraction/conflict endpoints were unauthenticated is superseded by the current branch code. Both `server.ts` routes call `authorizeGeminiWorkspace`; `server/geminiAuth.ts` validates the bearer token with Supabase Auth `getUser`, rejects anonymous users, queries membership with the user's JWT (therefore RLS), and enforces route-specific role allowlists. The browser supplies identifiers rather than arbitrary document/claim content.

The current `server/geminiAuth.test.ts` tests the non-anonymous user-shape helper only; it does not yet exercise the complete Auth API + membership-query boundary. Managed Auth configuration and end-to-end role-negative tests remain open. Do not continue reporting the endpoints as unauthenticated in current-branch status; report them as code-gated with managed verification pending.

### Current verification and disposition

- The current branch includes documentation-only audit follow-ups after code-bearing head `38f57d0687c9d48e81f9395223aed1d17b174c32`, which passed run #45763275149.
- The branch remains diverged from `main`; merge base `67cd33b0a003c7590c12f5d18a5b2a316167a1ea`; branch protection remains disabled. Use the live branch page for exact moving commit counts.
- Migration files: 16 development / 10 main / 11 hosted migration records.
- GitHub Actions run [#45763275149](https://github.com/Coding-warrior212/Project-Vault/actions/runs/45763275149) passed both jobs on the current head. PostgreSQL 17 applied all 16 development migrations and passed schema assertions/adversarial smoke tests; server tests, TypeScript, production build, Chromium setup, and Playwright E2E passed.
- Security Advisor: 9 authenticated SECURITY DEFINER warnings, 1 leaked-password-protection warning (free-tier limitation; no upgrade), and 1 informational finding for the inaccessible private capability table. Performance Advisor: 15 unindexed foreign keys and 9 unused indexes. Health Advisor: no lints.

**Milestone 2 remains OPEN — no managed Supabase compatibility/security sign-off.** Hosted ACL/default-privilege drift, hosted owner guard, exact migration-history reconciliation, PostgREST transaction-bound capability behavior, all-role/tenant isolation, invite concurrency, Storage API lifecycle, real Realtime revocation, and two-session owner concurrency remain unverified. No hosted migration, DDL/DML, Auth/Storage configuration change, secret change, deployment, merge, or paid resource was used.


## Read-only audit and migration recovery — 2026-11-29

### Exact hosted migration source recovered
The hosted migration ledger exposes `supabase_migrations.schema_migrations.statements`. A read-only query retrieved the exact single SQL statement for version `20261116131735`, name `restrict_security_definer_function_execution`. That exact SQL has been restored to the development branch as:

`supabase/migrations/20261116131735_restrict_security_definer_function_execution.sql`

A content comparison was also run for the other ten hosted migration records: each hosted `statements` value matched the branch migration file with the corresponding name byte-for-byte. This resolves the missing-source question; no user-supplied SQL is required.

**Important remaining distinction:** the first ten branch migration filenames have timestamp prefixes different from their hosted version IDs, even though their SQL contents match exactly. Development currently has 18 files, hosted history has 11 records, and `main` has 10 files. Seven development-only migrations remain. Do not run `supabase db push` or apply any migration to the connected project until the version-prefix mapping is deliberately reconciled and reviewed.

### Service-role RPC least-privilege review
The hosted `change_workspace_member_role_atomic(text,uuid,text)` function requires a real authenticated non-demo user and derives the actor from `auth.uid()`. The only inspected application call is from `SettingsPage.tsx` using the authenticated browser Supabase client; no server route uses service-role execution for this RPC.

Development migration `20261129110000_revoke_service_role_member_role_rpc.sql` revokes the unnecessary service-role grant. `supabase/tests/round3_schema_assertions.sql` now checks that the service role cannot execute it. The migration is included in the successful PostgreSQL 17 CI run. The live project remains unchanged.

### Effective hosted default ACLs
Read-only PostgreSQL catalog checks show:
- Public-schema default tables and sequences grant privileges to `anon`, `authenticated`, and `service_role`.
- Explicit public-schema function defaults grant EXECUTE to those API roles.
- PostgreSQL's built-in global function default remains `{=X/postgres,postgres=X/postgres}`; the empty grantee is PUBLIC. A schema-specific REVOKE cannot cancel this global default.
- Development migration `20261124110000_restrict_public_default_privileges.sql` revokes the global PUBLIC function default and the public-schema API-role defaults. It has not been applied to the hosted project.

### Current hosted owner and access controls
- `workspace_members_delete_policy` still does not exclude `role='owner'`.
- Hosted `enforce_workspace_member_guards()` lacks `OWNER_DELETE_REQUIRES_TRANSFER`.
- Hosted `service_role` still has EXECUTE on the two actor-ID workspace RPCs and the browser-authenticated member-role RPC; development revokes all three.
- The project remains `ACTIVE_HEALTHY`, PostgreSQL 17.11.0.019, with 14/14 public application tables RLS-enabled, 14 anon SELECT grants, ten anon SELECT policies, a private 50 MiB source bucket, and 11 Realtime publication tables.

### CI evidence
Code-bearing head `eed61ea115f0a60ba144b5632ddaa798f6b7f678` passed [GitHub Actions #46229530248](https://github.com/Coding-warrior212/Project-Vault/actions/runs/46229530248): both PostgreSQL 17 and application jobs succeeded, including all 18 development migrations, schema/adversarial assertions, server tests, typecheck, production build, and Playwright E2E.

**Milestone 2 remains OPEN — no managed Supabase compatibility/security sign-off.** No hosted DDL/DML, migration, Auth/Storage setting, secret, deployment, merge, or paid resource was changed.
