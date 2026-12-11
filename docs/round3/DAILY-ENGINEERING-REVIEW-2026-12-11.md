# ProjectVault Daily Engineering Review — 2026-12-11

## Scope and evidence

Repository: `Coding-warrior212/Project-Vault`  
Branch inspected: `round3-development`  
Connected Supabase project: `asjxqshuvepjsqzttafc`  
Review date: 2026-12-11

This review used GitHub branch comparison and branch-pinned file reads, plus read-only Supabase project, migration, SQL privilege, RLS, and issue checks. No hosted writes were performed.

## GitHub state

- Comparison `main...round3-development`: 337 commits ahead, 3 behind; status `diverged`.
- Merge base: `67cd33b0a003c7590c12f5d18a5b2a316167a1ea`.
- Branch protection and required checks were not re-verified in this run.
- The connector did not provide an authoritative branch-tip SHA. A commit search returned `5f3657cffe0fada2ebb22a32814492dd1c48965c`, but this is not treated as the development branch HEAD.
- Push workflow lookup for that searched commit returned no runs; because the SHA is not established as the branch tip, this is not evidence that the branch has no CI.
- The prior daily report path for 2026-12-10 was not found at the requested location; historical report continuity should not be assumed from that path.

## Verified application finding — pagination

Branch-pinned `src/services/workspaceCloud.ts` was fetched (blob `a9bb89fb943f2d6a9b314117b654d9ba14b7a1f3`).

`loadWorkspaceData()` executes six parallel workspace-filtered queries for:
- sources
- claims
- conflicts
- missing_info
- questions
- activity_events

Each orders by `created_at DESC`; none uses `.range()`. The fetched file contains zero `.range(` calls. The six queries also lack a unique secondary ordering key. This confirms the pagination implementation gap; it does not prove production data is currently truncated.

Required correction: bounded pagination, stable ordering with a unique tie-breaker, safe handling of partial-page failures, and multi-page tests for all six collections.

## Verified hosted Supabase state

Project status: `ACTIVE_HEALTHY`; PostgreSQL `17.11.0.019`.

The hosted migration ledger contains 11 versions, ending at `20261116131735`.

All 14 listed public application tables have RLS enabled:
`activity_events, claims, conflicts, graph_edges, graph_nodes, handovers, missing_info, profiles, questions, source_files, sources, workspace_invites, workspace_members, workspaces`.

### Workspace membership policy

The actual hosted `workspace_members_delete_policy` expression permits deletion when `user_id = auth.uid()`, or the actor has owner role, or the admin restriction branch applies. This is a policy-level finding; no destructive membership test was run.

The branch migration `20261117110000_require_atomic_owner_membership_changes.sql` was fetched and inspected. It excludes owner rows from the normal authenticated DELETE policy and adds an explicit trigger rejection for owner deletion unless the owner-management or authorized workspace-delete capability is active. This migration is not in the hosted 11-version ledger.

### RPC EXECUTE privileges

Fresh `has_function_privilege` results:

| Function | anon | authenticated | service_role | postgres |
|---|---:|---:|---:|---:|
| create_workspace_atomic | false | true | true | true |
| transfer_workspace_ownership_atomic | false | true | true | true |
| change_workspace_member_role_atomic | false | true | true | true |

The three service-role grants remain present in hosted Supabase. Anonymous execution is denied. Authenticated execution is currently granted; this is reported as a configuration fact, not automatically a vulnerability, because the RPCs are intended authenticated entry points and require function-level authorization review.

### Supabase Issues

The current Issues response reports:
- 9 authenticated-callable SECURITY DEFINER function warnings.
- 1 leaked-password-protection warning.
- Security, performance and health check categories reported as complete.

Review each SECURITY DEFINER function against its intended API contract before revoking authenticated execution. Do not indiscriminately revoke required RPC access. Leaked-password protection is a dashboard Auth setting and remains a pending security acceptance item; preserve the free-only constraint.

## Eight-milestone status

| Milestone | Status | Evidence / blocker |
|---|---|---|
| M1 — Development foundation | In progress | Branch diverged 337 ahead / 3 behind; exact tip and governance state not verified |
| M2 — Supabase compatibility/security | Blocked | Hosted migration ledger stops before owner-protection migration; hosted membership policy still allows self-delete; three service_role EXECUTE grants remain; SECURITY DEFINER contracts and Auth setting require review |
| M3 — Authentication & RBAC | In progress | Authenticated RPCs and five-role/provider flows require complete acceptance tests |
| M4 — Cloud persistence & Realtime | Blocked | Six workspace collection queries are unpaginated; source-file cleanup recovery and Realtime acceptance remain open |
| M5 — Promised improvements | In progress | Public GitHub snapshot/sync and graph features exist in branch history; private OAuth and automatic impact propagation remain unverified |
| M6 — Judge Demo | Previously reported verified | Reconfirm against current branch before release |
| M7 — Security & E2E | In progress | No current authoritative branch-tip CI result obtained in this run |
| M8 — Final submission | Blocked | Requires M2–M7 acceptance evidence and release checklist |

## Actions

### Safe development work
1. Implement/test bounded pagination in the development branch.
2. Add local disposable-PostgreSQL regression cases for direct owner deletion, ownership transfer, workspace deletion capability, and concurrent ownership changes.
3. Review each SECURITY DEFINER function's caller contract and privilege matrix.
4. Add explicit CI evidence collection for the exact branch SHA.

### User action
None required today. No production migration, hosted schema/data modification, deployment, merge, secret change, or paid resource was used.

## Sign-off decision

**Milestone 2 is NOT signed off.** The connected hosted project has not received the owner-protection migration, and hosted ACL/default-privilege alignment plus end-to-end managed Auth/PostgREST/Storage/Realtime acceptance remain outstanding.
