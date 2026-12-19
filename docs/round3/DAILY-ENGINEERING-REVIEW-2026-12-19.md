# ProjectVault Daily Engineering Review — 2026-12-19

## Scope and safety
Reviewed the live GitHub branch, current workspace cloud service, owner-protection migration, GitHub push workflow, and connected Supabase project. Supabase queries were SELECT-only. No production migrations, schema/data writes, deployments, merges, secret changes, branch-protection changes, or paid resources.

## GitHub — verified
- Repository: `Coding-warrior212/Project-Vault`; branch: `round3-development`.
- Exact branch HEAD at review start: `d27ea9197aad1a1aaaf44669162a4c9ff6de84c7`.
- Compare against main: 345 ahead, 3 behind; status `diverged`.
- Merge base: `67cd33b0a003c7590c12f5d18a5b2a316167a1ea`.
- Branch protection disabled; required status checks enforcement off.
- Push workflow run #50231939446 for exact HEAD `d27ea91` completed successfully.

## Application code — verified at branch HEAD
Inspected `src/services/workspaceCloud.ts`.
- `loadWorkspaceData()` issues six workspace-filtered queries (sources, claims, conflicts, missing_info, questions, activity_events) in Promise.all. Each sorts only by `created_at DESC`; none has bounded pagination or unique secondary ordering. Completeness/scalability risk; no evidence that rows have already been truncated.
- `deleteWorkspaceSource()` removes each Storage object before deleting the source row. If the subsequent database delete fails, metadata can refer to removed objects. The code has no durable deletion intent/outbox/reconciliation path.
- `uploadWorkspaceSourceFile()` ignores the returned errors from cleanup Storage removal and source-row deletion in compensation paths (session missing / metadata insert failure). Cleanup success is therefore not verified and orphaned/inconsistent state can remain.
- Realtime subscribes to INSERT/UPDATE for seven tables and private Broadcast `workspace_delete`; managed delivery/authorization/reconnect acceptance remains unverified.

## Development owner-protection migration — verified
Inspected `supabase/migrations/20261117110000_require_atomic_owner_membership_changes.sql`.
- Trigger rejects direct owner membership deletion unless authorized operation capability is active.
- Authenticated DELETE policy explicitly includes `role <> 'owner'`.
- This migration is absent from hosted migration ledger.

## Connected Supabase — read-only verified
Project `asjxqshuvepjsqzttafc` is `ACTIVE_HEALTHY`, PostgreSQL 17.11.0.019, region ap-northeast-2.
- Hosted migration ledger: 11 versions; latest `20261116131735`.
- Public tables: 14; RLS enabled on all 14; 56 public policies.
- Hosted `workspace_members_delete_policy` lacks `role <> 'owner'` and retains self-delete predicate `user_id = auth.uid()`; confirmed directly from `pg_policies`.
- `create_workspace_atomic`, `transfer_workspace_ownership_atomic`, `change_workspace_member_role_atomic`: anon EXECUTE false; authenticated true; service_role true.
- No user-context exploit test or destructive operation was performed.

## Eight-milestone status
1. M1 Development foundation — partial; branch diverged 345 ahead/3 behind; branch protection and required checks disabled.
2. M2 Supabase compatibility/security — NOT signed off; hosted owner DELETE policy differs from branch migration; three service_role EXECUTE grants remain; managed Auth/PostgREST/Storage/Realtime acceptance outstanding.
3. M3 Authentication & RBAC — implementation exists; five-role, provider and invitation end-to-end acceptance unverified.
4. M4 Cloud persistence & Realtime — six unpaginated queries; non-durable Storage deletion sequence; upload compensation ignores cleanup errors; managed Broadcast acceptance unverified.
5. M5 Promised improvements — private GitHub OAuth/background sync and automatic graph propagation acceptance gaps remain.
6. M6 Judge Demo — prior browser-isolation evidence exists; revalidate current release candidate.
7. M7 Security & E2E — exact current HEAD CI passed; managed adversarial tests remain.
8. M8 Final submission — not ready for sign-off pending complete acceptance and release evidence.

## Next engineering actions
1. Implement bounded pagination for all six collections with stable `(created_at, id)` ordering, terminal-page/error handling and multi-page tests.
2. Design durable, idempotent Storage deletion intent/outbox, retry and reconciliation; add failure-injection tests.
3. Make upload compensation failures observable and retryable; verify both Storage and database cleanup results.
4. Add disposable-PostgreSQL tests for owner self-delete, owner-to-owner removal, concurrent transfer, authorized transfer and workspace-delete capability.
5. Review each SECURITY DEFINER function's caller contract, authorization checks and fixed search_path; do not blanket-revoke.
6. Document trusted server RPC caller contracts before changing service_role grants/default ACLs.
7. Validate Auth, PostgREST/RLS, signed Storage URLs/deletion and Realtime Broadcast in a safe non-production environment.

## User action
No immediate user action required for this read-only review. Hosted migration application and production settings changes remain outside this automation's authority and untouched.
