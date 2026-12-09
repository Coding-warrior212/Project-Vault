# Daily Engineering Review — 2026-12-09

## Repository and branch (verified against GitHub)

- Repository: `Coding-warrior212/Project-Vault`; branch: `round3-development`.
- Exact HEAD at review start: `5daff009c9d3d04a08226c1dec5c23fc53929515`.
- Comparison with `main`: diverged, **336 ahead / 3 behind**; merge base `67cd33b0a003c7590c12f5d18a5b2a316167a1ea`.
- Branch protection is disabled; required status checks are not enforced.
- PR #3 remains open and unmerged; hosted OAuth provider configuration and end-to-end sign-in remain unverified.
- Push-triggered workflow for HEAD `5daff009`: run #47991472745 completed successfully. Today's documentation commit is not covered until its own workflow runs.

## Application code review

The fetched `src/services/workspaceCloud.ts` confirms `loadWorkspaceData()` still issues six parallel workspace-filtered queries without `.range()` or cursor pagination: `sources`, `claims`, `conflicts`, `missing_info`, `questions`, and `activity_events`. Each sorts only by `created_at DESC`. A safe fix needs bounded page retrieval, deterministic unique-ID tie-breaking, and tests for multiple pages, equal timestamps, terminal empty page, and a mid-page error. No production truncation has been reproduced; the effective hosted PostgREST cap remains unverified.

The source deletion zero-row guard is present in the branch (previous CI evidence exists), but Storage-first / database-second deletion still needs recoverable cleanup or compensation.

## Development SQL audit

The owner-protection migration `20261117110000_require_atomic_owner_membership_changes.sql` replaces the authenticated DELETE policy with `role <> 'owner'` and adds owner-delete protection in the trigger, while preserving the capability path for atomic workspace deletion. This is branch-only and is not in the hosted migration ledger.

The default-privilege migration `20261124110000_restrict_public_default_privileges.sql` revokes global PUBLIC function EXECUTE for postgres-owned functions, revokes broad postgres-owned public-schema defaults, and re-grants a reviewed allowlist. Subsequent migrations revoke `service_role` from the three browser-initiated workspace owner/member RPCs.

## Connected Supabase — read-only checks

Project `asjxqshuvepjsqzttafc` is `ACTIVE_HEALTHY`, PostgreSQL 17.11.0.019, region `ap-northeast-2`.

A read-only aggregate query returned 14 public base tables and RLS enabled on all 14. Hosted migration ledger contains 11 versions, ending at `20261116131735`; it does not include the owner-protection migration or later ACL hardening migrations.

Direct `pg_policies` inspection of hosted `workspace_members_delete_policy` confirms the predicate allows deletion when `user_id = auth.uid()`, or actor has owner role, or an admin deletes a non-owner/non-admin. Thus self-delete is allowed by RLS.

Important precision: the hosted AFTER-change owner-count check rejects removal of the final owner, but it does not enforce the development branch's explicit prohibition on deleting any owner row through ordinary membership DELETE. No destructive hosted test was performed, and no live exploit or concurrency race is claimed.

Direct `has_function_privilege` checks show `service_role` EXECUTE remains true for:
- `create_workspace_atomic(text,text,text,text,uuid)`
- `transfer_workspace_ownership_atomic(text,uuid,text,uuid)`
- `change_workspace_member_role_atomic(text,uuid,text)`

All three remain executable by authenticated and not executable by anon. Hosted ACLs lag the branch's least-privilege corrections.

Supabase Issues currently reports nine authenticated SECURITY DEFINER warnings and one leaked-password-protection warning. The latter is a free-tier limitation; do not recommend paid infrastructure. Advisor warnings are review items, not automatic proof of exploitable defects.

No hosted DDL/DML, migrations, Auth/Storage setting changes, deployments, secret changes, or paid resources were used.

## Eight-milestone status

1. **M1 Development foundation — in progress:** branch remains diverged 336 ahead / 3 behind; protection and required checks disabled.
2. **M2 Supabase compatibility/security — OPEN:** hosted owner DELETE policy and RPC ACLs differ from branch; hosted migration ledger is behind; managed PostgREST/Auth/Storage/Realtime acceptance outstanding.
3. **M3 Auth & RBAC — in progress:** browser auth, OAuth initiation, recovery, workspace gate, invitation and Gemini server boundaries exist; live provider/email and complete five-role integration acceptance remain.
4. **M4 Cloud persistence & Realtime — partial:** cloud persistence and subscriptions exist; six unpaginated reads, recoverable source deletion, managed Storage lifecycle and Broadcast/revocation acceptance remain.
5. **M5 Promised improvements — partial:** public GitHub snapshot/manual sync and knowledge graph exist; private GitHub OAuth/background sync and automatic graph staleness/impact propagation remain.
6. **M6 Judge Demo — browser-local isolation previously CI-verified:** not evidence of managed backend security.
7. **M7 Security/E2E — CI passed at current starting HEAD:** managed adversarial/Auth/Storage/Realtime acceptance remains.
8. **M8 Final submission — not ready:** release evidence and final acceptance gates remain.

## User action and next steps

No user action is required for today's safe review. Continue preparing pagination tests, recoverable Storage cleanup design, owner-removal adversarial cases, and a hosted compatibility acceptance matrix without applying anything to the connected project. Keep Milestone 2 open until hosted state is deliberately reconciled under an explicitly approved, separately controlled change window.
