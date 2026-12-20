# ProjectVault Daily Engineering Review — 2026-12-20

## Scope and safety
Reviewed `Coding-warrior212/Project-Vault` branch `round3-development` and connected Supabase project `asjxqshuvepjsqzttafc`. Supabase checks were SELECT/catalog reads only. No migrations, writes, deployments, merges, secret changes, or paid resources.

## GitHub branch — verified
- Branch HEAD: `b33977765b13bb1ccf923991adb0f73433f3ae15`.
- Comparison against `main`: diverged, 346 ahead and 3 behind.
- Merge base: `67cd33b0a003c7590c12f5d18a5b2a316167a1ea`.
- Branch protection disabled; required status-check enforcement off.
- Push workflow for HEAD `b339777`: run `50448845282`, Round 3 verification, completed successfully.
- No application changes made in this review.

## Supabase — verified read-only findings
- Project status: ACTIVE_HEALTHY; PostgreSQL 17.11.0.019; region ap-northeast-2.
- Hosted migration ledger contains 11 versions, latest `20261116131735`.
- All 14 listed public tables have RLS enabled.
- Hosted `workspace_members_delete_policy` permits self-delete via `user_id = auth.uid()`; it also allows owners to delete members. It does not exclude owner rows from the self-delete path.
- Development migration `20261117110000_require_atomic_owner_membership_changes.sql` adds trigger-level owner-delete protection and a DELETE predicate requiring `role <> 'owner'`. It is not in the hosted migration ledger.
- `has_function_privilege` confirms anon EXECUTE=false, authenticated=true, service_role=true for `create_workspace_atomic`, `transfer_workspace_ownership_atomic`, and `change_workspace_member_role_atomic`.
- Later development migrations exist for service-role RPC revocation, anonymous table access, default privileges and membership-revocation broadcasts, but they are beyond the hosted ledger's latest version. They must be reviewed and tested before any hosted application.
- Catalog/policy inspection does not by itself prove effective access for every user class; managed JWT/RLS adversarial tests remain required.

## Application code — verified
File: `src/services/workspaceCloud.ts` at the reviewed branch HEAD.
- `loadWorkspaceData` issues six workspace-scoped queries (sources, claims, conflicts, missing_info, questions, activity_events), ordered only by `created_at DESC`, with no bounded pagination or unique tie-breaker.
- `deleteWorkspaceSource` removes Storage objects before deleting the source row. A later DB failure can leave source metadata without its object.
- `uploadWorkspaceSourceFile` attempts Storage/source cleanup after metadata/auth failures but does not inspect cleanup errors; failed compensation can leave orphaned objects/rows.
- Realtime subscription code covers INSERT/UPDATE on seven tables and a private `workspace_delete` Broadcast channel. Managed authorization, delivery and reconnect behavior remain unverified.

## Eight-milestone status
1. M1 Foundation: partial; branch diverged and protection/check enforcement disabled.
2. M2 Supabase compatibility/security: NOT SIGNED OFF. Hosted migration drift, owner self-delete policy, RPC service-role grants and later ACL migrations require reconciliation and managed tests.
3. M3 Auth/RBAC: implementation exists; five-role/invitation/provider adversarial acceptance pending.
4. M4 Persistence/Realtime: pagination and recoverable Storage cleanup blockers; managed Realtime tests pending.
5. M5 Improvements: private GitHub sync and automatic graph propagation acceptance pending.
6. M6 Judge demo: prior isolation evidence exists; current-release revalidation pending.
7. M7 Security/E2E: exact current HEAD CI passed; managed adversarial suite and broader acceptance pending.
8. M8 Submission: final acceptance evidence pending.

## Required next actions
1. Prepare disposable-Postgres regression tests for owner self-delete, owner removal by another owner, concurrent ownership transfer, and workspace deletion capability.
2. Implement deterministic bounded pagination for all six collections with multi-page tests.
3. Replace best-effort upload/delete compensation with an idempotent durable cleanup/reconciliation design.
4. Review later ACL migrations as a sequence, including trusted server callers, before any production application.
5. Test Auth, PostgREST/RLS, Storage and private Realtime behavior with managed identities.
6. Keep hosted Supabase unchanged until reviewed migration plan and explicit authorization exist.

## User action
None required for today's read-only audit. Hosted migration application is intentionally not requested or performed.
