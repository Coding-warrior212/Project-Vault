# ProjectVault Daily Engineering Review — 2026-12-23

## Scope and safety
Repository: Coding-warrior212/Project-Vault
Branch: round3-development
Connected Supabase project: asjxqshuvepjsqzttafc
Supabase inspection was read-only. No migrations, DDL, data writes, deployment, merge, secret changes, branch-protection changes, or paid operations were performed.

## GitHub state (verified)
- Branch HEAD: `4c63f85ef7ee8031aa4f3da45bf9b1a3f271a754`.
- Parent: `f7f143e88cb4f974ba66da6a82465736b6ec6d07`.
- Comparison against main: 349 ahead, 3 behind; merge base `67cd33b0a003c7590c12f5d18a5b2a316167a1ea`.
- Branch protection disabled; required status-check enforcement off.
- Push workflow for exact HEAD 4c63f85: run #50984928478, completed successfully.
- No application-code commit was made during this audit; current source findings are recorded below.

## Current code inspection
Fetched `src/services/workspaceCloud.ts` at the verified branch HEAD. `loadWorkspaceData` issues six parallel workspace-filtered Supabase queries for sources, claims, conflicts, missing_info, questions, and activity_events. Each orders only by `created_at DESC`; no bounded pagination or unique tie-breaker is present in this function.
Fetched `20261117110000_require_atomic_owner_membership_changes.sql`. It installs a SECURITY DEFINER membership guard with `search_path = pg_catalog, public, auth, storage`, revokes direct execution from PUBLIC/anon/authenticated/service_role, and recreates the DELETE policy with `role <> 'owner'`. Its trigger is intended to protect owner rows even for RLS-bypass callers, while actor-bound workspace deletion and owner-management capabilities provide controlled exceptions.
The visible source deletion function removes Storage objects before deleting the source row. Upload compensation logic is present later in the file; full failure-injection tests are still required to establish cleanup behavior under each partial-failure sequence.

## Supabase live read-only verification
- Project status: ACTIVE_HEALTHY; PostgreSQL 17.11.0.019; ap-northeast-2.
- Hosted migration ledger contains 11 migrations, latest `20261116131735`.
- Hosted `workspace_members_delete_policy` still permits the owner-role path via `has_workspace_role(workspace_id, ARRAY['owner'])`; the predicate does not include `role <> 'owner'`. This is a confirmed mismatch with the branch migration.
- `create_workspace_atomic`, `transfer_workspace_ownership_atomic`, and `change_workspace_member_role_atomic`: EXECUTE denied to anon; granted to authenticated and service_role. All three are SECURITY DEFINER and have `search_path=pg_catalog, public, auth, storage`.
- Supabase Issues checks completed. Findings surfaced: 9 authenticated-callable SECURITY DEFINER functions; leaked-password protection warning; one informational RLS-enabled/no-policy finding on `private.operation_capabilities`; 15 unindexed foreign keys; 9 unused-index findings.
- Do not blanket-revoke SECURITY DEFINER functions. Review each function's caller contract, authorization checks, schema qualification, and search_path; reconcile ACLs only after tracing application call paths.
- The hosted migration ledger does not include the later branch migration set. No hosted migration was applied.

## Eight-milestone status
1. M1 Development foundation — partial; branch diverged 349 ahead / 3 behind and protection is disabled.
2. M2 Supabase compatibility/security — NOT signed off. Hosted owner DELETE predicate differs from branch migration; RPC grants and SECURITY DEFINER exposure need caller-contract review; full managed compatibility acceptance is not demonstrated.
3. M3 Authentication & RBAC — acceptance pending; role/provider/invitation flows require managed tests.
4. M4 Cloud persistence & Realtime — six-query pagination gap verified; Storage deletion ordering is a code-path risk; failure-injection and managed Realtime tests remain pending.
5. M5 Promised improvements — private GitHub sync and graph propagation acceptance pending.
6. M6 Judge Demo — prior evidence exists; current release/browser-isolation revalidation pending.
7. M7 Security & E2E — current HEAD CI passed; managed adversarial acceptance remains pending.
8. M8 Final submission — final acceptance evidence pending.

## Unverified assumptions and blockers
- No hosted adversarial test was run against real users or production records.
- No evidence today that pagination has caused actual data loss; risk is incomplete loading at scale.
- Service-role RPC EXECUTE grants must be evaluated against actual trusted server-side call paths before changing.
- The SECURITY DEFINER helper search_path includes public/auth/storage; assess whether every function requires these schemas and whether all non-system objects are explicitly qualified.
- CI success does not gate pushes because branch protection and required checks are disabled.

## Exact next actions
1. In disposable/local PostgreSQL, test owner self-delete, owner-by-owner delete, admin restrictions, atomic transfer, concurrent transfer, workspace deletion capability, and RLS-bypass trigger behavior.
2. Trace all nine SECURITY DEFINER functions to application callers; document intended role, authorization invariant, search_path, and minimum EXECUTE grants.
3. Implement deterministic bounded pagination (created_at plus id tie-breaker) and multi-page/error tests for all six collections.
4. Failure-inject Storage deletion and upload compensation; design idempotent retry/reconciliation before changing operation ordering.
5. Complete managed Auth, PostgREST, Storage, and Realtime acceptance without changing production during this review.

## User action
No user action is required for this read-only audit. Any eventual hosted migration or setting change must remain a separately reviewed and explicitly authorized operation.
