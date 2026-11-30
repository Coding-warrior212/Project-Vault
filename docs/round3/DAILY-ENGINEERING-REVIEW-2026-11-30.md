# ProjectVault — Daily Engineering Review

**Date:** 2026-11-30  
**Repository:** `Coding-warrior212/Project-Vault`  
**Branch:** `round3-development`

## Verified repository state

- Branch head before this review: `e811240c979e6be44263eac6bd7ae0d79318d8cd`.
- Comparison with `main`: 319 commits ahead, 3 behind; merge base `67cd33b0a003c7590c12f5d18a5b2a316167a1ea`.
- Branch protection is disabled.
- PR #3 remains open against `main` from `fix/oauth-invite-reliability`.
- Existing branch-head workflow run [#46229939655](https://github.com/Coding-warrior212/Project-Vault/actions/runs/46229939655) completed successfully: database and application jobs both passed.
- Latest code-bearing commit `eed61ea115f0a60ba144b5632ddaa798f6b7f678` is covered by the successful verification history; the latest head before this review was documentation-only. The migration path reconciliation is committed as `58ef1e8455c01478fec60cc74dc7829b9f45942c`.

## Work completed in this review

- Renamed ten migration files so their version prefixes match the corresponding hosted migration-ledger versions.
- Preserved the original SQL blobs; this is a path-only repository change.
- Kept the recovered hosted migration `20261116131735_restrict_security_definer_function_execution.sql`.
- Added a migration-version mapping document and refreshed the milestone/security status documents.
- Updated historical documentation links that referenced the old migration filenames.

The development directory now contains 18 migrations: all 11 hosted version prefixes are present, plus 7 development-only migrations. GitHub Actions [#46363160421](https://github.com/Coding-warrior212/Project-Vault/actions/runs/46363160421) passed both jobs after the rename.

## Connected Supabase — read-only findings

Project `asjxqshuvepjsqzttafc` is `ACTIVE_HEALTHY`, PostgreSQL 17.11.0.019.

- 14 public application tables; RLS enabled on 14/14.
- 56 public policies.
- 11 hosted migration-history entries.
- 11 tables in `supabase_realtime`.
- `projectvault-sources` bucket is private, 50 MiB limit, with PDF/Markdown/plain-text/octet-stream MIME types.
- Anonymous role has SELECT table privileges on 14/14 public tables; ten SELECT policies include `anon`.
- Hosted `workspace_members_delete_policy` does not exclude `role = 'owner'`.
- Hosted `enforce_workspace_member_guards()` does not contain the development-only `OWNER_DELETE_REQUIRES_TRANSFER` guard.
- Hosted `enforce_owner_minimum_after_change()` counts remaining owners without serializing concurrent owner removals.
- Hosted `service_role` retains EXECUTE on `change_workspace_member_role_atomic`, `create_workspace_atomic`, and `transfer_workspace_ownership_atomic`.
- Built-in global function default ACL for `postgres` is `{=X/postgres,postgres=X/postgres}`; explicit public-schema defaults also grant API-role privileges on future objects.
- Security Advisor: 9 authenticated SECURITY DEFINER warnings, 1 leaked-password protection warning, 1 informational private-table/no-policy finding. Performance Advisor: 15 unindexed foreign keys and 9 unused indexes. Health Advisor: no lints.

No hosted schema, data, migration history, Auth/Storage configuration, secrets, or deployments were changed.

## Eight-milestone status

| Milestone | Status | Outstanding gate |
|---|---|---|
| M1 — Development foundation | In progress | Branch divergence and disabled protection/governance |
| M2 — Supabase foundation | **Open — no sign-off** | Hosted ACLs, owner guard, PostgREST/Auth/Storage/Realtime, role/tenant isolation, invite lifecycle, concurrency |
| M3 — Authentication & RBAC | Partial | Live OAuth/email, all five roles, invite expiry/replay/concurrency |
| M4 — Cloud persistence & Realtime | Partial | Recoverable Storage/source deletion, real Broadcast delivery, import preservation |
| M5 — Three promised improvements | Partial | Private GitHub OAuth/background sync and automatic impact/staleness propagation |
| M6 — Judge Demo | Browser isolation verified | Preserve regression; demo is interactive and browser-local, not read-only |
| M7 — Security & E2E | CI verified | Managed adversarial acceptance remains |
| M8 — Final deployment/submission | Not ready | Final evidence, contribution verification and separately authorized release |

## Exact remaining work

1. Verify the path-only migration rename in a fresh CI run.
2. Recheck hosted migration versions read-only after the rename; do not push.
3. Test owner transfer/removal concurrency in a disposable PostgreSQL environment.
4. Complete authenticated/anon/service-role and five-role cross-workspace negative tests.
5. Verify PostgREST transaction-bound capability behavior.
6. Verify real Auth, invite, Storage and Realtime behavior.
7. Design a recoverable source-file deletion/outbox flow with failure-injection tests.
8. Keep all seven development-only migrations unapplied to the hosted project until a separate release review.

## User action

No immediate user action is required. The original hosted-only migration SQL was recovered from the migration ledger. Render monitoring remains paused until the Render workspace `Sakshamm's workspace` is explicitly confirmed.

## Safety

No production/hosted migrations, live schema/data changes, deployments, merges, secret changes, or paid resources were used. Milestone 2 is not signed off.
