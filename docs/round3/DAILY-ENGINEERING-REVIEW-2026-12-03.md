# ProjectVault Daily Engineering Review — 2026-12-03

## Verified repository state

- Repository: `Coding-warrior212/Project-Vault`, branch `round3-development`.
- GitHub branch search confirms the branch exists.
- GitHub compare against `main`: **330 commits ahead / 3 behind**, status `diverged`; merge base `67cd33b0a003c7590c12f5d18a5b2a316167a1ea`.
- The latest verified code-bearing commit remains `bf5b8a144d75c040db31523df6b7544cb6b47963`; its push workflow [#46820910396](https://github.com/Coding-warrior212/Project-Vault/actions/runs/46820910396) completed successfully.
- Documentation verification [#46821151280](https://github.com/Coding-warrior212/Project-Vault/actions/runs/46821151280) is now complete: both PostgreSQL migration/adversarial and application tests/typecheck/build/Playwright jobs succeeded.
- Branch protection and required checks were reported disabled in the latest repository status document. No merge, rebase, reset, deployment, or branch-protection change was made.

## Code and SQL review

- Re-read `scripts/test-owner-transfer-concurrency.sh`, `scripts/validate-db-local.sh`, the owner-guard migration, `src/services/workspaceCloud.ts`, and package scripts from the development branch.
- The owner concurrency test uses two independent psql sessions, deliberately pauses the first transfer after its membership locks are acquired, observes the second session waiting on a PostgreSQL lock, then verifies the first transfer succeeds, the second returns `OWNER_ONLY`, and exactly one owner remains.
- The test is integrated into the disposable PostgreSQL 17 validation harness. CI success verifies that harness. It does **not** test direct concurrent DELETE or the managed Supabase project.
- The owner-guard migration has both an RLS owner-row exclusion and a trigger-level `OWNER_DELETE_REQUIRES_TRANSFER` check. This migration remains development-only.
- Confirmed in `workspaceCloud.ts`: `loadWorkspaceData()` performs six unpaginated `select('*')` queries ordered by `created_at`. Add bounded pagination and a high-volume regression before relying on this for larger workspaces.
- Confirmed `deleteWorkspaceSource()` reads file metadata, deletes Storage objects, then deletes the source row; it does not request/verify affected rows. This remains a cross-service partial-failure risk. Do not simply reverse the order; design recoverable cleanup/outbox or compensation and failure-injection tests first.
- Package scripts include server tests, TypeScript checking, build, Playwright E2E, and the disposable database harness. No local execution is claimed in this review; verification cited here is GitHub Actions.

## Fresh connected Supabase read-only checks

Project `asjxqshuvepjsqzttafc` is `ACTIVE_HEALTHY`, PostgreSQL 17.11.

- Hosted migration ledger: **11** versions.
- Public tables: **14**; RLS enabled: **14/14**.
- Current read-only catalog query confirms `anon` has SELECT table privileges on **14/14** public application tables and **10** SELECT policies include `anon`.
- Hosted `workspace_members_delete_policy` does not exclude owner rows.
- Hosted `enforce_workspace_member_guards()` does not contain `OWNER_DELETE_REQUIRES_TRANSFER`.
- Hosted `service_role` retains EXECUTE on `create_workspace_atomic`, `transfer_workspace_ownership_atomic`, and `change_workspace_member_role_atomic`.
- Postgres-owned `public` default ACLs still grant anon/authenticated/service_role privileges on future tables, sequences and functions.
- Supabase issues API reports 9 authenticated SECURITY DEFINER warnings, 1 leaked-password-protection warning, 1 informational private capability-table finding, 15 unindexed foreign keys, 9 unused indexes, and no health lints. Authenticated SECURITY DEFINER findings require function-by-function intent review; they are not automatically proof of a vulnerability. Leaked-password protection remains a free-tier limitation; no paid upgrade is proposed.

All SQL executed against hosted Supabase during this review was read-only SELECT/catalog inspection.

## Eight-milestone status

| Milestone | Status | Remaining gates |
|---|---|---|
| M1 — Development foundation | In progress | 330-ahead/3-behind divergence; branch protection and required checks disabled |
| M2 — Supabase foundation | **OPEN — no sign-off** | Hosted ACL/default privilege alignment, owner guard, service-role grants, managed PostgREST/Auth/Storage/Realtime and role/tenant acceptance |
| M3 — Authentication & RBAC | Partial | Live Google provider/callback and email delivery; five-role matrix; invite lifecycle; Gemini Auth/membership/role integration |
| M4 — Cloud persistence & Realtime | Partial | Recoverable Storage cleanup; bounded pagination; managed Storage lifecycle and Broadcast/revocation tests |
| M5 — Promised improvements | Partial | Private GitHub OAuth/background sync and automatic graph dependency/staleness propagation |
| M6 — Judge Demo | Browser isolation verified | Preserve local-demo isolation; do not present it as managed-backend evidence |
| M7 — Security & E2E | CI verified | Managed adversarial tests, role/tenant isolation, invite concurrency and Auth/Gemini integration |
| M8 — Final submission/deployment | Not ready | Acceptance evidence, contribution statements and separately authorized release |

## Exact next safe work

1. Implement bounded pagination for all six workspace reads, preserving stable ordering with a deterministic tie-breaker; add tests spanning page boundaries and more than the configured local 1,000-row limit.
2. Design a recoverable source-file deletion workflow (outbox/soft-delete or compensation) and test Storage-success/DB-failure and DB-success/Storage-failure paths.
3. Expand Gemini tests to exercise invalid/expired sessions, anonymous users, non-members, insufficient roles, and authorized roles through the full authorization path.
4. Prepare a managed acceptance matrix for PostgREST transaction-bound capabilities, five roles, tenant isolation, invites, Storage and Realtime revocation.
5. Keep all seven development-only migrations unapplied to hosted Supabase pending separate release approval.

## Safety and user action

No user action is required today. No hosted migration, live schema/data/Auth/Storage setting change, deployment, merge, secret change, paid branch, or paid infrastructure was used. Keep the free-only constraint. Milestone 2 is not signed off.
