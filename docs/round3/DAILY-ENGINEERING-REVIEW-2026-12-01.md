# ProjectVault — Daily Engineering Review

**Date:** 2026-12-01  
**Repository:** `Coding-warrior212/Project-Vault`  
**Branch:** `round3-development`  
**Safety boundary:** GitHub read-only review and documentation-only branch commits; Supabase catalog queries were SELECT-only.

## Executive result

Milestone 2 remains **OPEN — no managed Supabase compatibility/security sign-off**. The migration filename/version mapping is complete, but seven development-only migrations remain unapplied and the hosted authorization/default-ACL gaps remain.

## GitHub — verified current state

- Branch API reports head `bd8cded8743882934e07bb134480044a76d735c5`, commit message `docs: refresh migration reconciliation verification`, timestamp 2026-11-30 06:03:38 UTC.
- Branch protection is disabled; required status-check enforcement is off.
- Comparison with `main`: 321 ahead / 3 behind; merge base `67cd33b0a003c7590c12f5d18a5b2a316167a1ea`.
- Latest branch-head Actions run [#46363712162](https://github.com/Coding-warrior212/Project-Vault/actions/runs/46363712162) completed successfully. Both jobs passed: disposable PostgreSQL 17 migration/adversarial tests and application server tests/typecheck/build/Playwright.
- PR #3 remains open and unmerged, from `fix/oauth-invite-reliability` into `main`.
- No merge, rebase, reset, deployment or secret operation was performed.

## Migration reconciliation

- The repository directory contains 18 SQL migration files.
- Hosted Supabase migration history contains 11 versions.
- All 11 hosted versions have matching version-prefixed files in development.
- Seven development-only migrations remain unapplied:
  - `20261117110000_require_atomic_owner_membership_changes.sql`
  - `20261118100000_membership_revocation_broadcast.sql`
  - `20261122110000_revoke_anon_execute_from_security_helpers.sql`
  - `20261122120000_revoke_anonymous_workspace_table_access.sql`
  - `20261124110000_restrict_public_default_privileges.sql`
  - `20261126110000_revoke_service_role_workspace_owner_rpcs.sql`
  - `20261129110000_revoke_service_role_member_role_rpc.sql`

The filename/version reconciliation is complete in GitHub; it is not permission to run `supabase db push`, `migration repair`, or hosted DDL.

## Connected Supabase — read-only findings

Project `asjxqshuvepjsqzttafc` is `ACTIVE_HEALTHY`, PostgreSQL 17.11.0.019, region ap-northeast-2.

- 14 public application tables; RLS enabled on 14/14; 56 public policies.
- 11 hosted migrations; 11 public tables in `supabase_realtime`.
- `projectvault-sources` is private, 50 MiB maximum, with PDF/Markdown/plain-text/octet-stream MIME types.
- `anon` has SELECT privileges on all 14 public application tables; ten SELECT policies include `anon`.
- `workspace_members_delete_policy` does not exclude owner rows.
- Hosted `enforce_workspace_member_guards()` lacks `OWNER_DELETE_REQUIRES_TRANSFER`; the AFTER-trigger owner count does not serialize concurrent owner removals.
- Hosted `service_role` retains EXECUTE on `create_workspace_atomic`, `transfer_workspace_ownership_atomic`, and `change_workspace_member_role_atomic`.
- `acldefault('f','postgres')` confirms the implicit global PUBLIC EXECUTE default. Explicit public-schema default ACL rows also grant anon/authenticated/service_role privileges on future tables, sequences and functions.
- Security Advisor: 9 authenticated SECURITY DEFINER warnings, 1 leaked-password protection warning, 1 informational private-table/no-policy finding. Performance Advisor: 15 unindexed foreign keys and 9 unused indexes.

No live schema/data, migration history, Auth/Storage settings, secrets or deployments were changed.

## Code and test review

### Owner transfer and concurrency

The development `transfer_workspace_ownership_atomic` function locks all membership rows for the workspace in deterministic order with `FOR UPDATE`, checks that the caller remains an owner, then performs the transfer. The local smoke test verifies direct owner-delete denial and a sequential ownership transfer, but no two-session concurrency test is present. A disposable concurrent regression remains required.

### Source deletion

`src/services/workspaceCloud.ts` deletes Storage objects before deleting the source row, and the final database DELETE does not request/verify affected rows. If RLS filters the row deletion after object removal, source metadata can point to missing objects. A recoverable cleanup/outbox design is required; blindly reversing operation order risks orphaned Storage objects.

### Gemini authorization

The server endpoints validate Supabase Auth, reject anonymous users, verify workspace membership using the caller's JWT/RLS, enforce role-specific access, and fetch source/claim data server-side. The server requires `GEMINI_API_KEY`; live key availability was not checked. `geminiAuth.test.ts` only tests the non-anonymous user-shape helper, so full mocked Auth/membership/role integration tests and managed acceptance remain open.

### Workspace loading

`loadWorkspaceData()` issues six workspace queries without pagination. `current_setting('pgrst.db_max_rows', true)` returned NULL, so the effective PostgREST row cap was not established. This is an unverified scale/truncation risk, not a confirmed data-loss issue; add a high-volume pagination test.

## Eight-milestone status

| Milestone | Status | Verified progress | Remaining gate |
|---|---|---|---|
| M1 — Development foundation | In progress | Development branch and CI are active | 321-ahead/3-behind divergence; branch protection disabled |
| M2 — Supabase foundation | **Open — no sign-off** | 11 hosted migration versions aligned; 18 migrations pass disposable CI | Hosted ACLs, owner guard, service-role grants, PostgREST/Auth/Storage/Realtime, role/tenant and concurrency acceptance |
| M3 — Authentication & RBAC | Partial | AuthGate, email/password, recovery, OAuth initiation, server-side Gemini authorization and invite route exist | Google provider/callback and email delivery; five-role matrix; full Auth/membership integration tests |
| M4 — Cloud persistence & Realtime | Partial | Workspace-scoped persistence, private Storage, signed downloads and subscriptions exist | Recoverable source deletion, managed Storage lifecycle and real Broadcast delivery |
| M5 — Promised improvements | Partial | Public GitHub commit-pinned snapshots/manual sync and derived evidence graph exist | Private GitHub OAuth/background sync and automatic dependency/staleness propagation |
| M6 — Judge Demo | Browser isolation verified | Interactive browser-local demo and Playwright isolation coverage | Preserve isolation regression; not read-only and not managed-backend proof |
| M7 — Security & E2E | CI verified | Latest branch-head CI passed both jobs | Managed negative tests, concurrent owner/invite tests, Auth/Gemini integration |
| M8 — Final submission/deployment | Not ready | Submission draft and live Render URL documented | Final acceptance evidence, contribution statements and separately authorized release |

## Documentation changes made today

- Added this daily review.
- Updated the current milestone snapshot with the live branch head, branch divergence, latest CI run and current hosted catalog facts.
- Updated Milestone 2 findings with exact implicit-global versus explicit-schema default ACL evidence and the missing concurrency test.
- Corrected README's AI availability wording: endpoints are Auth/workspace/role gated; the server key and managed acceptance remain unverified. Added the test-coverage limitation.

## User action

No user action is required today. No credentials, provider settings, live schema/data, production migrations, deployments, merges or paid resources were touched.

## Next safe engineering priorities

1. Add a deterministic two-session owner-transfer/owner-removal test to the disposable PostgreSQL harness.
2. Design a recoverable source-file deletion cleanup queue and failure-injection tests.
3. Add full mocked Gemini Auth/membership/role integration tests.
4. Add paginated workspace loading and a high-volume regression test.
5. Keep the seven development-only migrations isolated until a separate release review and explicit authorization.
