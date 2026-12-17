# ProjectVault Daily Engineering Review — 2026-12-17

## Scope and safety
Reviewed the live GitHub branch, current workspace-loading code, owner-protection migration, hosted migration ledger, PostgreSQL grants/default ACLs, RLS status, and Supabase Security Issues. Database operations were SELECT-only. No production migrations, schema/data writes, deployments, merges, secret changes, branch-protection changes, or paid resources were used.

## GitHub state — verified
- Branch: `round3-development`
- Exact HEAD: `e6d02a4483d9d1c6b87ddce853bcec98e098ee59`
- Commit message: `docs: add ProjectVault daily engineering review for 2026-12-16`
- Comparison against `main`: 343 ahead, 3 behind; status `diverged`; merge base `67cd33b0a003c7590c12f5d18a5b2a316167a1ea`.
- Branch protection is disabled; required status-check enforcement is off.
- GitHub Actions push run #49728909288 for the exact HEAD completed successfully (conclusion: success).

## Application code — verified
Inspected `src/services/workspaceCloud.ts`, blob `a9bb89fb943f2d6a9b314117b654d9ba14b7a1f3`.
- `loadWorkspaceData()` issues six workspace-filtered queries (sources, claims, conflicts, missing_info, questions, activity_events) in Promise.all.
- Each orders only by `created_at DESC`; none uses `.range()` or another bounded pagination mechanism, and there is no unique secondary ordering key. This is a verified scalability/completeness risk, not proof of observed production truncation.
- Source deletion reads source_files, removes Storage objects first, then deletes the source row. A failure after Storage removal but before database deletion can leave metadata referring to missing objects. The inverse failure modes also need an explicit recoverable cleanup design. This is a verified ordering risk; no live deletion was attempted.
- Realtime code subscribes to INSERT/UPDATE Postgres Changes for seven tables and a private Broadcast `workspace_delete` event; end-to-end managed Broadcast behavior remains unverified.

## Development owner-protection migration — verified
Inspected `supabase/migrations/20261117110000_require_atomic_owner_membership_changes.sql`.
- Trigger rejects direct DELETE of an owner membership unless the owner-management RPC capability or actor-bound workspace-delete capability is active.
- Ordinary authenticated DELETE policy excludes owner rows.
- This migration is not present in the hosted migration ledger.

## Connected Supabase — read-only verified
Project `asjxqshuvepjsqzttafc`:
- Hosted migration ledger contains 11 versions; latest is `20261116131735`.
- 14 public tables; RLS enabled on all 14.
- Hosted `workspace_members_delete_policy` still contains the self-membership path `user_id = (SELECT auth.uid())` and does not constrain it with `role <> 'owner'`; it differs from the development migration.
- `service_role` has EXECUTE on `create_workspace_atomic`, `transfer_workspace_ownership_atomic`, and `change_workspace_member_role_atomic`. `anon` has no EXECUTE on these three; `authenticated` does.
- PostgreSQL `pg_default_acl` shows function EXECUTE defaults for anon, authenticated and service_role for both postgres and supabase_admin owners. These are defaults for subsequently created functions, not by themselves proof of grants on every existing function.
- Supabase Security Issues reports 9 authenticated-callable SECURITY DEFINER functions and 1 leaked-password-protection warning. The nine functions require individual caller-contract, search_path and authorization review; do not blanket-revoke. Leaked-password protection is a warning; no paid upgrade is proposed.
- No destructive or authenticated-as-user exploit test was performed.

## Eight-milestone status
1. M1 Development foundation — partial; branch diverged and branch protection/status enforcement disabled.
2. M2 Supabase compatibility/security — NOT signed off; hosted owner DELETE policy differs from development; service_role RPC grants and function default ACLs require intentional reconciliation; nine SECURITY DEFINER functions need individual review; hosted Auth/PostgREST/Storage/Realtime acceptance remains.
3. M3 Authentication & RBAC — implementation exists; five-role, provider and invitation end-to-end acceptance remains unverified.
4. M4 Cloud persistence & Realtime — six unpaginated queries and non-recoverable Storage/DB deletion ordering remain; managed Broadcast acceptance unverified.
5. M5 Promised improvements — public GitHub snapshot/knowledge graph/invitation code exists; private GitHub OAuth/background sync and automatic graph propagation remain acceptance gaps.
6. M6 Judge Demo — previously reported browser-isolation evidence; revalidate against current release candidate.
7. M7 Security & E2E — exact current HEAD push workflow passed; managed adversarial tests remain.
8. M8 Final submission — not ready for sign-off until prior acceptance evidence and release checks are complete.

## Next engineering actions
1. Implement bounded, deterministic pagination for all six collections using `(created_at, id)`, with terminal-page/error handling and multi-page fixtures.
2. Add disposable-PostgreSQL adversarial tests for owner self-delete, removing another owner, concurrent ownership changes, authorized transfer and workspace deletion capability.
3. Review every SECURITY DEFINER function's intended caller, authorization checks and fixed search_path; preserve required authenticated entry points.
4. Document trusted server execution contracts before changing service_role RPC grants or default privileges.
5. Design durable, idempotent Storage cleanup (deletion intent/outbox, retry and reconciliation) and failure-injection tests.
6. Validate Auth, PostgREST/RLS, signed Storage URLs/deletion, and Realtime Broadcast in a safe non-production environment.

## User action
No immediate user action is required for this read-only audit. Production migration application or hosted settings changes are explicitly outside this automation's authority and remain untouched.
