# ProjectVault Daily Engineering Review — 2026-12-24

## Scope and safety
Repository: Coding-warrior212/Project-Vault
Branch: round3-development
Connected Supabase project: asjxqshuvepjsqzttafc
All hosted database inspection in this review was read-only. No migration, DDL, DML, deployment, merge, secret change, branch-protection change, or paid operation was performed.

## GitHub state
- GitHub compare `main...round3-development`: diverged, 350 ahead / 3 behind.
- Merge base: `67cd33b0a003c7590c12f5d18a5b2a316167a1ea`.
- The compare connector did not expose the exact branch-tip SHA in its response; do not infer it from a prior report.
- Branch protection and required status checks were not re-queried in this run.
- The branch exists. The current exact branch-head workflow run could not be reliably associated because the available compare result omitted the head SHA.
- Current public repository commit search surfaced default-branch history, not a trustworthy branch-tip identifier; do not use it as the development head.

## Repository code and migration review
Fetched `src/services/workspaceCloud.ts` from `round3-development`:
- `loadWorkspaceData()` issues six parallel workspace-filtered queries (sources, claims, conflicts, missing_info, questions, activity_events), ordered only by `created_at DESC`; no bounded pagination or unique tie-breaker is present.
- `deleteWorkspaceSource()` removes Storage objects before deleting the source row. If the database deletion fails, metadata may point to removed objects.
- `uploadWorkspaceSourceFile()` ignores Storage-remove and source-row-delete errors during compensation after upload/session/metadata failures. This can leave orphaned objects or records; failure-injection tests and a retry/reconciliation design are needed.
- Realtime subscribes to INSERT/UPDATE for seven tables and a private workspace-delete Broadcast. Managed authorization, delivery, reconnect and membership-revocation behavior remain unverified.

Fetched the current owner-protection migration `20261117110000_require_atomic_owner_membership_changes.sql`:
- Installs a SECURITY DEFINER membership trigger with pinned `search_path = pg_catalog, public, auth, storage`.
- Blocks direct owner membership DELETE unless a transaction-scoped capability permits controlled workspace deletion or atomic owner management.
- Recreates DELETE RLS policy with explicit `role <> 'owner'`.
- This file is in development, not in the hosted migration ledger.

Fetched migration reconciliation documentation and all seven development-only migrations. The branch contains 18 migration files: 11 version-matched to the hosted ledger plus 7 development-only migrations:
1. `20261117110000_require_atomic_owner_membership_changes.sql`
2. `20261118100000_membership_revocation_broadcast.sql`
3. `20261122110000_revoke_anon_execute_from_security_helpers.sql`
4. `20261122120000_revoke_anonymous_workspace_table_access.sql`
5. `20261124110000_restrict_public_default_privileges.sql`
6. `20261126110000_revoke_service_role_workspace_owner_rpcs.sql`
7. `20261129110000_revoke_service_role_member_role_rpc.sql`

## Connected Supabase — fresh read-only verification
- Project status: ACTIVE_HEALTHY; PostgreSQL 17.11.0.019; ap-northeast-2.
- Hosted migration ledger: 11 versions, latest `20261116131735`.
- Public application tables: 14; RLS enabled on 14/14; public policies: 56.
- Hosted `workspace_members_delete_policy` still allows owner-role deletion via `has_workspace_role(workspace_id, ARRAY['owner'])`; predicate lacks `role <> 'owner'`. This confirms the owner-protection migration has not been applied.
- `create_workspace_atomic`, `transfer_workspace_ownership_atomic`, `change_workspace_member_role_atomic`: SECURITY DEFINER; EXECUTE denied to anon, granted to authenticated and service_role. Function config is `search_path=pg_catalog, public, auth, storage`.
- Fresh default-ACL query: both `postgres` and `supabase_admin` still have public-schema defaults granting anon/authenticated/service_role table and sequence privileges and function EXECUTE. The branch default-privilege migration explicitly targets postgres only and does not alter supabase_admin defaults. Hosted ACL state therefore still differs from the branch migration intent; review carefully before designing a reconciliation that is compatible with Supabase-managed ownership.
- Security Advisor (observed 2026-12-24): 9 authenticated-callable SECURITY DEFINER functions; 1 leaked-password protection warning. The latter is a plan/feature limitation; do not recommend paid infrastructure.
- Performance Advisor: 15 unindexed foreign keys and 9 unused-index findings. These are informational/performance items; assess actual workload before index changes.
- Private `operation_capabilities` has RLS enabled and no policies (informational); intended private-schema access model needs documentation.

## Supabase security guidance checked
Current Supabase docs recommend SECURITY INVOKER by default; for SECURITY DEFINER, set `search_path = ''`, schema-qualify referenced objects, and narrow EXECUTE grants. A linter warning alone is not proof of exploitability: inspect each function's caller contract, authorization checks, schema exposure and exact privileges before changes.
References:
- https://supabase.com/docs/guides/database/functions
- https://supabase.com/docs/guides/database/postgres/row-level-security
- https://supabase.com/docs/guides/observability/advisors
- https://supabase.com/docs/guides/api/securing-your-api

## Eight-milestone status
1. M1 Development foundation — partial; branch diverged 350 ahead / 3 behind; exact branch tip and current protection state not established in this run.
2. M2 Supabase compatibility/security — NOT signed off. Hosted owner DELETE policy differs from branch; 7 development-only migrations remain pending; hosted default ACLs still include API roles for both postgres and supabase_admin; three SECURITY DEFINER RPCs remain executable by service_role; managed Auth/PostgREST/Storage/Realtime acceptance remains outstanding.
3. M3 Authentication & RBAC — partial; verify all five roles, invitation lifecycle, provider callbacks and session revocation in managed acceptance.
4. M4 Cloud persistence & Realtime — partial; six unpaginated collections, non-atomic Storage/source deletion ordering and unchecked upload compensation; managed Realtime tests pending.
5. M5 Promised improvements — graph and public GitHub snapshot functionality exist in repository history; end-to-end/private GitHub sync and automatic graph propagation acceptance still need evidence.
6. M6 Judge Demo — previous isolated-demo evidence exists; release/browser isolation revalidation remains required.
7. M7 Security & E2E — local CI evidence exists historically, but exact current HEAD CI could not be verified in this run; managed adversarial tests remain pending.
8. M8 Final submission — not ready for sign-off until acceptance evidence and release review are complete.

## Unverified assumptions / risks
- No live-user adversarial test or production data experiment was performed.
- No evidence that pagination has already caused truncation; incomplete loading at scale is a code-path risk.
- The service_role grants should be removed only after confirming caller paths; the development branch has later migrations that revoke these grants.
- The postgres-only default privilege migration does not reconcile supabase_admin defaults; the hosted query proves both owner default ACL sets remain permissive.
- No exact development branch-tip SHA or CI result was available from the connector response in this run.

## Exact next actions
1. In disposable PostgreSQL, run owner self-delete, owner-by-owner delete, RLS-bypass trigger, atomic transfer and concurrent ownership tests.
2. Review the seven pending migrations as one ordered release set; specifically design safe handling for supabase_admin default ACLs without changing Supabase-managed defaults unintentionally.
3. Trace all nine SECURITY DEFINER functions to application callers; document intended caller, authorization invariant, schema qualification, search_path and minimum EXECUTE grants.
4. Implement deterministic bounded pagination with `created_at, id` ordering and multi-page/error tests for all six collections.
5. Failure-inject source deletion and upload compensation; implement idempotent cleanup/reconciliation only after tests.
6. Re-establish exact branch-tip SHA and CI status before relying on current branch verification.
7. Complete managed Auth, PostgREST, Storage and Realtime acceptance separately from any production migration operation.

## User action
No user action is required for today's read-only review. Any hosted migration, Auth/Storage setting change, or other production operation remains outside this automation's authorization and requires a separately reviewed, explicit decision.
