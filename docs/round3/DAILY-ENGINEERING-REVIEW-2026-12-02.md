# ProjectVault — Daily Engineering Review

**Date:** 2026-12-02  
**Repository:** `Coding-warrior212/Project-Vault`  
**Branch:** `round3-development`  
**Safety boundary:** GitHub development-branch commits and read-only Supabase catalog queries; all concurrency testing ran in disposable PostgreSQL 17.

## Executive result

Added a deterministic two-session ownership-transfer concurrency regression to the local database harness. The first transfer holds the workspace membership locks; the second session is verified waiting on a database lock. The first transfer commits, the second is rejected because the acting user is no longer an owner, and the final state contains exactly one owner.

The database job passed in GitHub Actions [#46820910396](https://github.com/Coding-warrior212/Project-Vault/actions/runs/46820910396). The application job also passed server tests, typecheck, production build and Playwright E2E.

**Milestone 2 remains OPEN — no managed Supabase compatibility/security sign-off.**

## GitHub — verified state

- Branch HEAD: `bf5b8a144d75c040db31523df6b7544cb6b47963`.
- Compare with `main`: 329 ahead / 3 behind; merge base `67cd33b0a003c7590c12f5d18a5b2a316167a1ea`.
- Branch protection is disabled; required status checks are off.
- Latest branch-head workflow [#46820910396](https://github.com/Coding-warrior212/Project-Vault/actions/runs/46820910396) passed both jobs.
- PR #3 remains open, unmerged, from `fix/oauth-invite-reliability` into `main`.
- No merge, rebase, reset, deployment or secret operation was performed.

## Safe engineering work completed

### Two-session owner-transfer concurrency regression

Added:
- `scripts/test-owner-transfer-concurrency.sh`
- Updated `scripts/validate-db-local.sh` to invoke it after the sequential adversarial smoke tests.

The script:
1. Reuses the disposable `INVREPLAY` fixture after the existing smoke suite leaves user 2 as the sole owner.
2. Creates two ordinary editor targets.
3. Installs a test-only trigger that pauses the first owner promotion after the transfer RPC has acquired membership-row locks.
4. Starts the first transfer in one `psql` process.
5. Waits until the first session is in `PgSleep`, then starts a second transfer from the same acting owner to a different target.
6. Requires the second session to be observed waiting on a database lock.
7. Asserts the first succeeds, the second fails with `OWNER_ONLY`, and exactly one owner remains.

The first two CI attempts exposed harness-only issues (shell argument expansion and unescaped SQL dollar quotes); both were corrected. The final database job passed and its log explicitly reports:

`PASS: concurrent ownership transfers serialize; exactly one succeeds and the demoted actor cannot transfer again.`

This proves competing transfer serialization in disposable PostgreSQL 17. It does not prove managed Supabase concurrency or concurrent direct DELETE behavior.

## Migration reconciliation

- Development: 18 SQL migration files.
- Hosted ledger: 11 versions.
- All 11 hosted versions have matching version-prefixed files in development.
- Seven development-only migrations remain unapplied.
- The hosted migration ledger was read only; no migration push or repair was performed.

## Connected Supabase — fresh read-only results

Project `asjxqshuvepjsqzttafc` is `ACTIVE_HEALTHY`, PostgreSQL 17.11.0.019, `ap-northeast-2`.

- 14 public application tables; RLS enabled on 14/14; 56 public policies.
- 11 hosted migration versions; 11 public tables in `supabase_realtime`.
- `projectvault-sources` is private, 50 MiB maximum, allowing PDF, Markdown, plain text and octet-stream.
- `anon` has SELECT table privileges on all 14 public application tables; ten SELECT policies include `anon`.
- The hosted workspace-members DELETE policy allows owner rows; the hosted guard function lacks `OWNER_DELETE_REQUIRES_TRANSFER`.
- Hosted `service_role` still has EXECUTE on the three workspace/member RPCs that development restricts.
- Global function defaults still include PUBLIC EXECUTE: `{=X/postgres,postgres=X/postgres}`. Explicit public defaults grant API-role privileges on future tables, sequences and functions.
- Storage DELETE is limited to authenticated owner/admin/editor membership derived from the workspace folder prefix; UPDATE is denied.
- Realtime messages policy is authenticated-only and membership-scoped to private workspace topics. Actual managed Broadcast/revocation delivery remains untested.
- Hosted `pgrst.db_max_rows` is not exposed by the current setting query; local `supabase/config.toml` sets `api.max_rows = 1000`.

### Advisor results

- Security: 9 authenticated SECURITY DEFINER warnings, 1 leaked-password-protection warning, 1 informational private capability-table finding.
- Performance: 15 unindexed foreign keys, 9 unused indexes.
- Health: 0 findings.

The leaked-password feature remains a free-tier limitation; no paid upgrade is proposed.

## Application risks still open

- `deleteWorkspaceSource()` deletes Storage objects before deleting the source row and does not verify the affected row count. A recoverable cleanup/outbox or compensation design remains required.
- `loadWorkspaceData()` issues six unpaginated queries; add pagination and a high-volume test.
- Gemini route tests do not yet exercise the complete Auth/membership/role path.
- Managed Auth, invite, Storage, Realtime and cross-workspace negative tests remain outstanding.

## Eight-milestone status

| Milestone | Status | Remaining gate |
|---|---|---|
| M1 — Development foundation | In progress | 329-ahead/3-behind divergence; branch protection disabled |
| M2 — Supabase foundation | **Open — no sign-off** | Hosted ACLs/default privileges, owner guard, service-role grants and managed acceptance |
| M3 — Authentication & RBAC | Partial | Live Google/email, five-role matrix, invite and Gemini integration |
| M4 — Cloud persistence & Realtime | Partial | Recoverable Storage cleanup, pagination, managed Storage/Broadcast |
| M5 — Promised improvements | Partial | Private GitHub OAuth/background sync and automatic graph propagation |
| M6 — Judge Demo | Browser isolation verified | Preserve local-demo isolation |
| M7 — Security & E2E | CI verified | Managed adversarial and integration acceptance |
| M8 — Final submission/deployment | Not ready | Final acceptance evidence and separately authorized release |

## User action

No action is required today. The missing migration SQL and migration-version mapping are already reconciled. No Render workspace confirmation is needed for this review.

## Next safe priorities

1. Add a deterministic high-volume pagination test and implement bounded pagination for workspace reads.
2. Design a durable source-file cleanup/outbox workflow with failure-injection tests.
3. Add full mocked Gemini Auth/membership/role integration tests.
4. Continue preparing the managed Supabase acceptance matrix without applying migrations or changing live settings.
5. Keep the seven development-only migrations isolated pending a separate release review and explicit authorization.

