# ProjectVault Daily Engineering Review — 2026-12-05

## Verified repository state

- Repository: `Coding-warrior212/Project-Vault`; development branch: `round3-development`.
- GitHub comparison against `main`: 332 commits ahead, 3 behind; status diverged; merge base `67cd33b0a003c7590c12f5d18a5b2a316167a1ea`.
- The source-deletion fix commit `b130f8394aed31af268b8e6fa4944054547e5b0f` exists in the branch comparison and its push workflow [#47271511703](https://github.com/Coding-warrior212/Project-Vault/actions/runs/47271511703) completed successfully.
- Fix in `src/services/workspaceCloud.ts`: source DELETE now requests `.select('id')` and calls `assertAffectedRows`, preventing a zero-row RLS-filtered deletion from being reported as success.
- This does not solve partial Storage cleanup: Storage objects are still removed before the source row, so recoverable cleanup/compensation remains an M4 requirement.
- PR #3 remains open and unmerged.

## Connected Supabase — read-only checks (2026-12-05)

Project `asjxqshuvepjsqzttafc` is ACTIVE_HEALTHY on PostgreSQL 17.11.0.019. Hosted migration ledger contains 11 versions.

Fresh catalog queries returned:
- 14 public application tables; RLS enabled on all 14.
- 14 anonymous SELECT table grants and 10 anonymous SELECT/ALL policies.
- Three named SECURITY DEFINER RPCs retain service_role EXECUTE: `create_workspace_atomic`, `transfer_workspace_ownership_atomic`, `change_workspace_member_role_atomic`. All three are executable by authenticated and not anon.
- Global function default ACL is `{=X/postgres,postgres=X/postgres}` (PUBLIC EXECUTE); explicit public-schema function defaults grant EXECUTE to anon, authenticated and service_role.

### Important precision correction: hosted owner DELETE policy

The exact hosted `workspace_members_delete_policy` qual was inspected. It explicitly permits a workspace owner to delete membership rows through `has_workspace_role(workspace_id, ARRAY['owner'])`; admins are restricted from deleting owner/admin rows. Therefore it is inaccurate to say the policy simply lacks an owner mention or owner restriction. The unresolved safety issue is that owner self-deletion is allowed by the policy and the hosted `enforce_workspace_member_guards()` trigger definition does not contain `OWNER_DELETE_REQUIRES_TRANSFER`. This must be evaluated against the intended owner-transfer workflow and tested for direct DELETE and concurrent removal in a disposable database before any hosted change.

The trigger definition was read only. No hosted DDL or data was changed.

## Milestones

- M1 — Development foundation: partial; branch remains 332 ahead / 3 behind and diverged; branch governance unresolved.
- M2 — Supabase compatibility/security: OPEN, no sign-off. Hosted anonymous grants/policies, broad function defaults, three service-role RPC grants, owner-removal guard and managed PostgREST/Auth/Storage/Realtime acceptance remain.
- M3 — Authentication/RBAC: partial; full five-role, provider/email, invite lifecycle and Gemini integration acceptance pending.
- M4 — Cloud persistence/Realtime: partial; source deletion now detects zero-row DB deletes, but recoverable Storage cleanup, bounded pagination and managed Broadcast acceptance remain.
- M5 — Promised improvements: partial; private GitHub sync and automatic dependency/impact propagation require acceptance evidence.
- M6 — Judge Demo: browser isolation previously verified; keep separate from managed-backend evidence.
- M7 — Security/E2E: disposable CI evidence exists; managed negative tests and integration acceptance remain.
- M8 — Final submission: not ready until acceptance evidence and release review are complete.

## Safety and next actions

No production migrations, live schema/data changes, deployments, merges, secret changes or paid resources were used.

Next: add failure-injection tests for the source deletion/Storage compensation workflow; test direct and concurrent owner removal in disposable PostgreSQL; continue managed acceptance planning. Do not push migrations to hosted Supabase until Milestone 2's reviewed acceptance gates are met.
