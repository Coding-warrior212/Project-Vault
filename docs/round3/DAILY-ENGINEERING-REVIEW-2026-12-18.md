# ProjectVault Daily Engineering Review — 2026-12-18

## Scope and safety
Reviewed the current `round3-development` branch, workspace cloud service, owner-protection migration, hosted Supabase migration ledger, selected RLS/EXECUTE state, and current Supabase Security Issues. Supabase database queries were SELECT-only. No production migrations, schema/data writes, deployments, merges, secret changes, branch-protection changes, or paid resources were used.

## GitHub state — verified
- Repository: `Coding-warrior212/Project-Vault`
- Branch: `round3-development`
- Comparison against `main`: 344 ahead, 3 behind; status `diverged`.
- Merge base: `67cd33b0a003c7590c12f5d18a5b2a316167a1ea`.
- Branch search confirms `round3-development` exists.
- The last known branch report commit is `d24cd32fb5e1597c07dd5f66d8db3a05919f530b`; do not infer a newer SHA from ahead/behind counts alone.
- Push workflow run #49987171993 for `d24cd32` completed successfully (conclusion: success).

## Application code — verified from branch
Inspected `src/services/workspaceCloud.ts`.
- `loadWorkspaceData()` issues six workspace-filtered queries for sources, claims, conflicts, missing_info, questions and activity_events in a Promise.all.
- All six order only by `created_at DESC`; none uses `.range()` or another bounded pagination mechanism, and there is no unique secondary ordering key. This is a completeness/scalability risk, not proof that hosted rows have already been truncated.
- `deleteWorkspaceSource()` reads source_files, removes Storage objects one by one, then deletes the source row. If Storage removal succeeds and the database delete subsequently fails, metadata can reference missing objects. There is no durable deletion intent/outbox/reconciliation in this function. No live deletion was attempted.
- Upload cleanup is best-effort: on metadata/session failure it attempts Storage removal and source-row deletion but does not verify the cleanup operations' results.
- Realtime subscribes to INSERT/UPDATE Postgres Changes for seven tables (including handovers) and a private Broadcast `workspace_delete` event. Managed end-to-end Broadcast delivery and authorization remain unverified.

## Development owner-protection migration — verified
Inspected `supabase/migrations/20261117110000_require_atomic_owner_membership_changes.sql`.
- Trigger rejects direct owner membership deletion unless an authorized RPC capability or actor-bound workspace-delete capability is active.
- Ordinary authenticated DELETE policy excludes owner rows.
- This migration is not in the hosted migration ledger.

## Connected Supabase — read-only verified
Project `asjxqshuvepjsqzttafc`:
- Project status `ACTIVE_HEALTHY`; PostgreSQL 17.11.0.019.
- Hosted migration ledger contains 11 versions; latest `20261116131735`.
- 14 public tables; RLS enabled on all 14.
- Hosted `workspace_members_delete_policy` still permits the self-membership path `user_id = auth.uid()` without a `role <> 'owner'` predicate; it differs from the development migration.
- `service_role` has EXECUTE on `create_workspace_atomic`, `transfer_workspace_ownership_atomic`, and `change_workspace_member_role_atomic`; `anon` does not; `authenticated` does.
- Supabase Security Issues currently reports 9 authenticated-callable SECURITY DEFINER functions and 1 leaked-password-protection warning. Review each function's intended caller, authorization checks and fixed search_path; do not blanket-revoke. Leaked-password protection is a warning; no paid upgrade is proposed.
- No authenticated-as-user exploit test or destructive operation was performed.

## Eight-milestone status
1. M1 Development foundation — partial; branch is diverged (344 ahead/3 behind) and branch protection/status enforcement remains disabled per prior verified review; recheck settings before release.
2. M2 Supabase compatibility/security — NOT signed off; hosted owner DELETE policy differs from development; three service_role RPC grants and default-ACL compatibility need intentional reconciliation; nine SECURITY DEFINER functions need individual review; hosted Auth/PostgREST/Storage/Realtime acceptance remains.
3. M3 Authentication & RBAC — implementation exists; five-role, provider and invitation end-to-end acceptance remains unverified.
4. M4 Cloud persistence & Realtime — six unpaginated queries; non-durable Storage/database deletion cleanup; upload cleanup ignores cleanup-result failures; managed Broadcast acceptance unverified.
5. M5 Promised improvements — public GitHub snapshot/knowledge graph/invitation code exists; private GitHub OAuth/background sync and automatic graph propagation remain acceptance gaps.
6. M6 Judge Demo — prior browser-isolation evidence exists; revalidate against the current release candidate.
7. M7 Security & E2E — exact last-known branch report commit workflow passed; managed adversarial tests remain.
8. M8 Final submission — not ready for sign-off until prior acceptance evidence and release checks are complete.

## Next engineering actions
1. Implement bounded deterministic pagination for all six collections using stable `(created_at, id)` ordering, terminal-page/error handling and multi-page fixtures.
2. Design durable, idempotent Storage deletion (deletion intent/outbox, retry, reconciliation) and failure-injection tests; make upload compensation failures observable/retryable.
3. Add disposable-PostgreSQL adversarial tests for owner self-delete, removing another owner, concurrent ownership changes, authorized transfer and workspace-delete capability.
4. Review each SECURITY DEFINER function's caller contract, authorization and fixed search_path.
5. Document trusted server execution contracts before changing service_role RPC grants or default privileges.
6. Validate Auth, PostgREST/RLS, signed Storage URLs/deletion, and Realtime Broadcast in a safe non-production environment.

## User action
No immediate user action is required for this read-only audit. Hosted migration application and settings changes are outside this automation's authority and remain untouched.
