# ProjectVault Daily Engineering Review — 2026-12-07

## Scope and evidence

Reviewed the live GitHub branch `round3-development` through the GitHub connector, current repository files, and read-only queries against connected Supabase project `asjxqshuvepjsqzttafc`. No hosted writes, migrations, deployments, secret changes, merges, or paid resources were used.

## GitHub branch

- Branch exists: `round3-development`.
- Compare against `main`: **334 ahead / 3 behind**, status `diverged`; merge base `67cd33b0a003c7590c12f5d18a5b2a316167a1ea`.
- The connector's compare response did not expose the branch HEAD SHA. The latest commit search result was not branch-scoped, so it was not treated as branch-head evidence.
- Branch protection and required checks were reported disabled in the 2026-12-02 status snapshot; this setting was not independently refreshed today.
- Current branch file content SHA for `src/services/workspaceCloud.ts`: `a9bb89fb943f2d6a9b314117b654d9ba14b7a1f3`.
- The branch contains the documented concurrency test, invitation boundary, public GitHub snapshot connector, knowledge graph and judge-demo isolation work. This is more advanced than the stale top-level milestone snapshot dated 2026-12-02.
- A branch-head CI run could not be identified because the connector did not return the branch HEAD SHA. Earlier CI links in the docs are historical evidence only, not proof of today's branch-head status.

## Application findings

### M4 — workspace pagination remains open

Current `src/services/workspaceCloud.ts` still executes six unbounded queries in `loadWorkspaceData()`:

- `sources`
- `claims`
- `conflicts`
- `missing_info`
- `questions`
- `activity_events`

Each filters by `workspace_id` and orders only by `created_at DESC`; no `.range()`, keyset cursor, or deterministic unique tie-breaker is present. The local Supabase config's row cap is not proof of the hosted PostgREST cap. No truncation has been demonstrated. Required fix: bounded pagination with stable ordering (created_at plus unique id), page-boundary/error tests, equal-timestamp coverage, and a high-volume test for all six collections.

### M5 — capability is partial, not absent

The branch includes a public GitHub repository snapshot implementation. It rejects private repositories, reads public README/Markdown files, pins snapshots to a commit SHA, and caps the included file set/content. The repository also contains graph page and graph persistence/sync code. The remaining gap is specifically private GitHub OAuth/background synchronization and automatic graph dependency/staleness propagation; do not describe all GitHub sync or the graph as unimplemented.

### M4 — source deletion recovery

The current milestone findings document still describes Storage-first deletion and the need for a recoverable cleanup/outbox or compensation flow. The previous source deletion zero-row fix must be checked against current branch source before claiming it is present; today's fetched source excerpt was focused on the loader and did not independently verify that mutation path.

## Connected Supabase — read-only verified

Project is `ACTIVE_HEALTHY`, PostgreSQL 17.11.0.019, region `ap-northeast-2`.

- 14 public application tables; all 14 have RLS enabled.
- 14 anonymous SELECT table grants.
- Ten public SELECT policies include `anon` (the demo/member predicates still apply; grants alone do not prove data exposure).
- Hosted migration ledger contains 11 versions.
- The `workspace_members_delete_policy` is materially permissive: its predicate allows `user_id = auth.uid()` OR owner role OR limited admin role. Thus a member can delete their own membership; an owner can therefore delete their own owner row through this policy.
- The hosted `enforce_workspace_member_guards()` trigger checks owner-role changes on UPDATE but has no explicit owner-row protection on DELETE. In its DELETE branch, role checks are only applied when deleting another user's row. This leaves direct owner self-removal / last-owner deletion insufficiently guarded. This is a confirmed policy/trigger design gap; no destructive test was run against hosted data.
- `service_role` still has EXECUTE on `create_workspace_atomic`, `transfer_workspace_ownership_atomic`, and `change_workspace_member_role_atomic`; `anon` does not.
- Supabase issues API reports 9 authenticated SECURITY DEFINER warnings, 1 leaked-password protection warning, 1 informational private capability-table finding, 15 unindexed foreign keys, and 9 unused indexes; health checks complete with no health lint. The leaked-password setting remains a free-tier limitation; no paid upgrade is proposed.
- Hosted migration versions remain 11 versus 18 development SQL files in the current documented reconciliation. Seven development-only migrations remain unapplied. No migration push is authorized.

## Eight-milestone snapshot

| Milestone | Status | Current gate |
|---|---|---|
| M1 — Development foundation | Partial | 334-ahead/3-behind divergence; refresh branch governance and PR snapshot |
| M2 — Supabase compatibility/security | OPEN | Anonymous grants/policies review, owner self-removal guard, service-role RPC grants, default ACLs, managed PostgREST/Auth/Storage/Realtime and tenant-role acceptance |
| M3 — Authentication & RBAC | Partial | Verify provider/email configuration, all five roles, invite lifecycle and full Gemini auth integration |
| M4 — Cloud persistence & Realtime | Partial | Pagination, recoverable Storage cleanup, managed Storage and Broadcast/revocation tests |
| M5 — promised improvements | Partial | Private GitHub OAuth/background sync and automatic graph impact/staleness propagation |
| M6 — Judge Demo | Local isolation previously verified | Retain browser-storage isolation regression; demo is not managed-backend evidence |
| M7 — Security & E2E | Partial | Identify current branch-head CI; managed negative tests and role/tenant/Auth acceptance remain |
| M8 — Final submission | Not ready | Evidence package, contribution statements, release acceptance; no deployment authorized |

## Exact next actions

1. Add disposable-PostgreSQL tests proving a direct owner self-delete and concurrent owner removals cannot leave zero owners; ensure the corrective migration blocks the path without breaking explicit ownership transfer or workspace deletion capability.
2. Add deterministic bounded pagination to all six workspace reads and tests for page boundaries, equal timestamps, failures, and >1,000 records.
3. Design idempotent Storage cleanup with durable retry/compensation; do not merely reverse delete order.
4. Add full Gemini Auth/membership/role integration tests and invite lifecycle acceptance.
5. Refresh branch-head CI, PR and protection status using an authoritative branch-head SHA.
6. Continue managed Supabase compatibility preparation only. Any migration application, live data/schema/config mutation, deployment, merge, secret change, or paid resource remains prohibited.

## Sign-off decision

**Milestone 2: OPEN — not signed off.** Local PostgreSQL tests and catalog inspection do not substitute for managed Supabase PostgREST/Auth/Storage/Realtime acceptance. Hosted project remains unchanged.
