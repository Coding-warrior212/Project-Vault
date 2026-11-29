# ProjectVault Daily Engineering Review — 2026-11-29

**Repository:** `Coding-warrior212/Project-Vault`  
**Branch:** `round3-development`  
**Code-bearing head reviewed:** `eed61ea115f0a60ba144b5632ddaa798f6b7f678`  
**Release constraints:** free-only; no live Supabase changes, production migrations, deployments, merges, secret changes, or paid resources.

## Executive result

<badge>Do not sign off Milestone 2</badge>

Two development-only SQL changes were committed, the missing hosted migration source was recovered exactly from Supabase's migration ledger, and the new code head passed both CI jobs. The connected Supabase project still has the previously identified hosted ACL and owner-guard mismatches.

## Verified repository and CI

- Branch: 317 commits ahead / 3 behind `main`; merge base `67cd33b0a003c7590c12f5d18a5b2a316167a1ea`; branch protection disabled.
- Main head: `5f3657cffe0fada2ebb22a32814492dd1c48965c`.
- PR #3 remains open against `main` from `fix/oauth-invite-reliability`.
- Code head `eed61ea` passed [Actions run #46229530248](https://github.com/Coding-warrior212/Project-Vault/actions/runs/46229530248), both jobs:
  - PostgreSQL 17 applied all 18 development migrations; schema assertions and adversarial smoke tests passed.
  - Server tests, TypeScript, production build, Chromium setup, and Playwright E2E passed.
- The earlier documentation head `904a8aa` passed [run #46111562404](https://github.com/Coding-warrior212/Project-Vault/actions/runs/46111562404).

## Changes committed

1. Restored `20261116131735_restrict_security_definer_function_execution.sql` using the exact SQL stored in the hosted `supabase_migrations.schema_migrations.statements` row. No SQL was guessed.
2. Added `20261129110000_revoke_service_role_member_role_rpc.sql`. The member-role RPC is called from the authenticated Settings UI, requires `auth.uid()`, and has no inspected server-side service-role caller. The unnecessary service-role grant is now revoked in development.
3. Updated `round3_schema_assertions.sql` to assert that service_role cannot execute the member-role RPC.

## Migration reconciliation — significant progress

- Hosted history: 11 migrations.
- Main branch: 10 migration files.
- Development branch: 18 migration files.
- All ten hosted migration statement arrays with existing branch files were compared by name and matched byte-for-byte.
- The eleventh hosted migration's exact statement was recovered and added to development.
- Seven development-only migrations remain.

**Unresolved:** the first ten development filenames use timestamp prefixes different from their hosted migration version IDs. SQL content is identical, but Supabase CLI version matching is not reconciled. Do not run `supabase db push` or apply anything to the live project until a deliberate version mapping is reviewed.

## Connected Supabase — read-only findings

Project `asjxqshuvepjsqzttafc` is `ACTIVE_HEALTHY`, PostgreSQL 17.11.0.019.

- 14 public application tables; RLS enabled on 14/14.
- Anonymous SELECT grant on all 14 application tables; ten SELECT policies include anon.
- Effective built-in global function default is `{=X/postgres,postgres=X/postgres}`, which includes PUBLIC EXECUTE. Explicit public-schema function defaults also grant EXECUTE to anon/authenticated/service_role.
- Hosted owner DELETE policy does not exclude owner rows; hosted membership guard lacks `OWNER_DELETE_REQUIRES_TRANSFER`.
- Hosted service_role still has EXECUTE on `create_workspace_atomic`, `transfer_workspace_ownership_atomic`, and `change_workspace_member_role_atomic`; development migrations revoke these grants.
- Private `projectvault-sources` bucket, 50 MiB; Storage UPDATE policy is false; Realtime publication has 11 public tables.
- Advisors: 9 authenticated SECURITY DEFINER warnings, 1 leaked-password-protection warning (free-tier limitation), 1 private-table informational finding; 15 unindexed foreign keys, 9 unused indexes; health 0 lints.

These are configuration/authorization findings. No cross-workspace data disclosure or concurrent owner-removal exploit was reproduced against the live project.

## Eight-milestone status

| Milestone | Status | Remaining gates |
|---|---|---|
| M1 — Development foundation | In progress | Branch divergence, protection/governance, final main reconciliation |
| M2 — Supabase foundation | **Open** | Hosted ACL/defaults, owner guard, version mapping, PostgREST capability, role/tenant, invite, Storage, Realtime, two-session tests |
| M3 — Authentication & RBAC | Partial | Live OAuth/email, invite lifecycle, five-role negative tests |
| M4 — Cloud persistence & Realtime | Partial | Storage lifecycle/recovery, real membership-revocation delivery, import preservation |
| M5 — Three promised improvements | Partial | Private GitHub sync and automatic change-impact/staleness propagation |
| M6 — Judge Demo | Browser isolation verified | Maintain regression; demo is interactive and local, not read-only |
| M7 — Security & E2E | CI passed | Managed adversarial acceptance remains |
| M8 — Final submission | Not ready | Deployment approval after gates, final PDF/evidence/contributions |

## Risks and next actions

1. Design a deliberate filename/version reconciliation for the ten exact-matching migrations; do not push.
2. Run the owner-transfer and concurrent-removal tests in a disposable/local environment with two sessions.
3. Complete the five-role/cross-workspace and PostgREST capability matrix.
4. Verify invite expiry, replay, revocation, and concurrent max-use behavior.
5. Test real Storage upload/download/delete and Realtime delivery on a disposable environment.
6. Keep the hosted project untouched until a separate, explicit release authorization.

### M4 failure-path risk — source deletion is not yet recoverable
- `deleteWorkspaceSource()` reads `source_files`, removes Storage objects first, then deletes the `sources` row without selecting/validating an affected row. A PostgREST RLS-filtered DELETE can return no error and zero rows; after Storage removal the source metadata may remain while its object is gone.
- The hosted FK `source_files(workspace_id, source_id) -> sources(workspace_id, id)` is `ON DELETE CASCADE`. Reversing the order blindly would instead risk orphaning private Storage objects if cleanup fails after the database deletion.
- This is a code-path consistency risk, not a reproduced live incident. The safe follow-up is a durable cleanup/outbox or explicit compensation design with failure-injection tests; do not make a simple reorder-only patch.


## User action

No action is needed for migration recovery; the exact SQL was retrieved from the connected migration ledger. Render read-only monitoring remains paused pending confirmation of the workspace `Sakshamm's workspace`.

**Safety:** only the GitHub development branch was changed. No hosted schema/data, Auth/Storage settings, secrets, deployment, merge, or paid resource was touched.
