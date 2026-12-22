# ProjectVault Daily Engineering Review — 2026-12-22

## Scope and safety
Repository: Coding-warrior212/Project-Vault
Branch: round3-development
Connected Supabase project: asjxqshuvepjsqzttafc
All Supabase operations in this review were read-only. No migration, DDL, data write, deployment, merge, secret change, branch-protection change, or paid operation was performed.

## GitHub state (verified)
- Branch HEAD: `f7f143e88cb4f974ba66da6a82465736b6ec6d07`.
- Parent: `bd3999c70109ca06ff08ba33e40ca37617d7e1f4`.
- Comparison against main: 348 ahead, 3 behind; merge base `67cd33b0a003c7590c12f5d18a5b2a316167a1ea`.
- Branch protection disabled; required status-check enforcement off.
- Push workflow for HEAD f7f143e: run #50738693283, completed successfully.
- Important correction to prior daily notes: Dec 21 report commit f7f143e is the current branch HEAD. Earlier summaries that named bd3999c as the starting HEAD or reported a different ahead count were inaccurate. GitHub's branch and compare endpoints are authoritative.

## Current code inspection
Fetched `src/services/workspaceCloud.ts` from round3-development. `loadWorkspaceData` issues six parallel Supabase queries for sources, claims, conflicts, missing_info, questions, and activity_events; each filters by workspace and orders only by created_at descending. No bounded pagination or unique secondary ordering is present in this function.
Fetched `20261117110000_require_atomic_owner_membership_changes.sql`. It replaces the membership guard trigger and recreates the DELETE policy with `role <> 'owner'`, plus explicit role constraints.

## Supabase live read-only verification
Project status: ACTIVE_HEALTHY; PostgreSQL 17.11.0.019; region ap-northeast-2.
Hosted migration ledger contains 11 migrations, latest `20261116131735`.
Public schema: 14 ordinary tables; all 14 have RLS enabled.
Actual hosted `workspace_members_delete_policy` predicate still allows the owner-role path through `has_workspace_role(workspace_id, ARRAY['owner'])`, and the self-delete path; it does not contain the development migration's `role <> 'owner'` restriction.
The three RPCs `create_workspace_atomic`, `transfer_workspace_ownership_atomic`, and `change_workspace_member_role_atomic` have EXECUTE denied to anon and granted to authenticated and service_role.
Supabase Issues checks completed. Findings: 9 authenticated-callable SECURITY DEFINER functions; leaked-password protection disabled; one informational RLS-enabled/no-policy finding on private.operation_capabilities; 15 unindexed foreign keys; 9 unused-index findings. The SECURITY DEFINER warnings require per-function caller and search_path review, not blanket revocation. The private table finding is informational and must be assessed against intended access through security-definer routines.

## Eight-milestone status
1. M1 Development foundation — partial; branch is diverged 348 ahead / 3 behind and protection is disabled.
2. M2 Supabase compatibility/security — NOT signed off. Hosted migration drift and owner-policy mismatch remain; RPC grants and nine SECURITY DEFINER findings need caller-contract review; full managed acceptance not demonstrated.
3. M3 Authentication & RBAC — acceptance pending; role/provider/invitation flows require managed tests.
4. M4 Cloud persistence & Realtime — pagination gap verified; earlier audit identified Storage deletion ordering and upload-compensation error handling as code-path risks; managed Realtime behavior remains unverified.
5. M5 Promised improvements — private GitHub sync and graph propagation acceptance pending.
6. M6 Judge Demo — prior evidence exists; current release-state/browser-isolation revalidation pending.
7. M7 Security & E2E — HEAD CI passed, but hosted adversarial acceptance remains pending.
8. M8 Final submission — final acceptance evidence pending.

## Unverified assumptions and blockers
- No hosted adversarial test was run against real users or production records.
- No evidence today that pagination omissions have caused actual data loss; risk is incomplete loading at scale.
- Service-role RPC EXECUTE grants must be judged against actual server-side call paths before changing.
- Hosted migration ledger is older than the development migration set; no hosted migration was applied.
- Branch protection remains disabled, so CI success is not enforced by GitHub.

## Exact next actions
1. In disposable/local PostgreSQL, run owner self-delete, owner-by-owner delete, admin restrictions, atomic transfer, concurrent transfer, workspace deletion capability, and RLS-bypass trigger tests.
2. Review each of the nine SECURITY DEFINER functions for required caller, fixed search_path, authorization checks, and exposure; reconcile ACL migrations only after this review.
3. Implement deterministic bounded pagination (created_at plus id tie-breaker) and multi-page/error tests for all six collections.
4. Design idempotent Storage cleanup and verified upload compensation with durable retry/reconciliation; test failures locally.
5. Complete managed Auth, PostgREST, Storage, and Realtime acceptance without changing production during this review.

## User action
No user action is required for this read-only audit. Any eventual hosted migration or setting change must remain a separately reviewed, explicitly authorized operation; it was not performed here.
