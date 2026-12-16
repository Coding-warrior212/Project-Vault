# ProjectVault Daily Engineering Review — 2026-12-16

## Scope and safety
Reviewed `round3-development`, relevant application and SQL files, and the connected Supabase project using read-only database queries. No production migrations, schema/data writes, deployments, merges, secret changes, branch-protection changes, or paid resources were used.

## GitHub state (verified)
- Branch: `round3-development`
- HEAD: `bb403723b75d7e9be8d1c3bae04311580a39b2ab`
- HEAD commit: `docs: add ProjectVault daily engineering review for 2026-12-15`
- Compare against main: 342 commits ahead, 3 behind; merge base `67cd33b0a003c7590c12f5d18a5b2a316167a1ea`.
- Branch protection disabled; required status checks enforcement off.
- GitHub Actions run #49468340105 for this exact HEAD completed successfully (push event, conclusion success).

## Application audit
Inspected `src/services/workspaceCloud.ts`, blob `a9bb89fb943f2d6a9b314117b654d9ba14b7a1f3`.
`loadWorkspaceData()` maps six tables (sources, claims, conflicts, missing_info, questions, activity_events) into a single `Promise.all`. Each query filters by workspace and orders by `created_at DESC`; none uses bounded pagination or a unique secondary order. This is a verified scalability/completeness risk, not proof that hosted rows are currently truncated.
The source upload/delete flow also performs Storage removal before/alongside database cleanup in several failure paths; a durable recoverable cleanup/outbox design still needs review and tests.

## Development owner-protection migration
Inspected `supabase/migrations/20261117110000_require_atomic_owner_membership_changes.sql`.
It rejects direct deletion of owner membership rows in the trigger unless the actor-bound workspace-delete capability or owner-management RPC capability is active, and changes the DELETE policy to require `role <> 'owner'` for ordinary authenticated deletion. This migration is not present in the hosted migration ledger.

## Connected Supabase — read-only verified
Project `asjxqshuvepjsqzttafc` is `ACTIVE_HEALTHY`, PostgreSQL 17.11.0.019, region ap-northeast-2.
Hosted migration ledger contains 11 versions, latest `20261116131735`; it does not include the owner-protection migration above.
Actual hosted `workspace_members_delete_policy` predicate still includes the self-membership path `user_id = (SELECT auth.uid())` without `role <> 'owner'`. The owner branch and admin restrictions are also present. This differs from the development migration.
Read-only privilege checks confirm `service_role` can EXECUTE the following SECURITY DEFINER RPCs: `create_workspace_atomic`, `transfer_workspace_ownership_atomic`, `change_workspace_member_role_atomic`. `anon` cannot execute these; `authenticated` can. Whether the service_role grants are unnecessary must be reconciled against the intended operational contract before revocation.
Supabase Issues reports 9 authenticated-callable SECURITY DEFINER warnings and 1 leaked-password-protection warning. These require function-by-function review; warnings are not automatically vulnerabilities. No claim is made here about global default ACLs because today's query inspected function ACLs, not `pg_default_acl`.

## Eight-milestone status
1. M1 Development foundation — partial; branch is diverged and branch protection is disabled.
2. M2 Supabase compatibility/security — NOT signed off; hosted owner DELETE policy differs from development; service_role RPC grants and nine SECURITY DEFINER findings need contract review; managed Auth/PostgREST/Storage/Realtime acceptance remains.
3. M3 Authentication & RBAC — implementation exists; five-role and provider/invitation acceptance remains unverified.
4. M4 Cloud persistence & Realtime — pagination and recoverable Storage cleanup remain; managed Realtime/Broadcast acceptance unverified.
5. M5 Promised improvements — public GitHub snapshot/graph/invitation work exists in branch history; private GitHub OAuth/background sync and automatic graph propagation remain acceptance gaps.
6. M6 Judge Demo — previously reported browser isolation evidence; revalidate against current release candidate.
7. M7 Security & E2E — exact current HEAD workflow passed; managed adversarial tests remain.
8. M8 Final submission — not ready for sign-off until preceding acceptance evidence and release checks are complete.

## Required next work
1. Design and test pagination with deterministic `(created_at, id)` ordering, bounded pages, terminal-page handling, and multi-page fixtures for all six tables.
2. Add disposable-PostgreSQL tests for owner self-delete, removing another owner, concurrent ownership changes, authorized transfer, and workspace deletion capability.
3. Review each SECURITY DEFINER function's caller contract and search_path; do not blanket-revoke authenticated access needed by policies/RPC workflows.
4. Reconcile service_role grants only after documenting whether any trusted server path uses them.
5. Design recoverable Storage cleanup (durable deletion intent/outbox + idempotent worker/retry) and failure tests.
6. Obtain managed acceptance evidence for Auth, PostgREST/RLS, Storage signed URLs/deletion, and Realtime Broadcast.

## User action
No immediate user action is required for this read-only audit. Hosted migration application or settings changes are intentionally not performed; any eventual production rollout must remain a separate, explicitly approved operation after disposable-environment validation.
