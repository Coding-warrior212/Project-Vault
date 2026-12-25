# ProjectVault Daily Engineering Review — 2026-12-25

## Scope and safety
Repository: `Coding-warrior212/Project-Vault`
Branch: `round3-development`
Supabase project: `asjxqshuvepjsqzttafc`
Read-only Supabase checks only. No live schema/data changes, migrations, deployment, merge, secret changes, or paid resources.

## GitHub — verified
- Branch tip: `b47d217bf40cc8754285f2a4579de37b44df1d0f`.
- Parent: `c3b5032a98bf7df7fadd18ac804c9d6be5fc9e9c`.
- Compare against main: diverged, 351 commits ahead and 3 behind; merge base `67cd33b0a003c7590c12f5d18a5b2a316167a1ea`.
- Branch protection disabled; required status checks enforcement off.
- Push workflow for exact branch tip returned run `51517512014`, Round 3 verification, completed successfully.
- No newer commit than the December 24 review was present at audit time.

## Supabase — verified
- Project status ACTIVE_HEALTHY; PostgreSQL 17.11.0.019; region ap-northeast-2.
- Hosted migration ledger contains 11 migrations, latest `20261116131735`.
- Fresh read-only `pg_default_acl` query confirms defaults owned by both `postgres` and `supabase_admin`. The `postgres` defaults grant broad table, sequence and function privileges to API roles; `supabase_admin` defaults do too.
- IMPORTANT CORRECTION to the December 24 report: the `supabase_admin` default ACLs are Supabase-managed and cannot be altered by the project `postgres` role. Supabase KB explicitly documents that these defaults apply only to objects created by `supabase_admin`; they are not a project migration gap to "fix". Control project-created objects through `postgres` default privileges, and keep extensions out of `public` where appropriate. Do not attempt to revoke or alter Supabase-managed defaults.
- Current security issues: leaked-password protection disabled (1 warning); 9 authenticated-callable SECURITY DEFINER functions; private `operation_capabilities` table has RLS enabled with no policies (informational).
- Hosted migration ledger remains 11 entries. The seven later development migrations remain unverified as applied to hosted Supabase; do not apply them to production as part of this audit.

## Repository code — verified
Current `src/services/workspaceCloud.ts` still loads six collections using unbounded queries ordered only by `created_at DESC`: sources, claims, conflicts, missing_info, questions, activity_events. Add stable secondary ordering by id and bounded cursor pagination before treating large workspaces as supported. Storage deletion/compensation and Realtime authorization/reconnect still require dedicated failure-injection and managed acceptance tests.

## Eight-milestone status
1. M1 Development foundation: partial; branch diverged 351 ahead / 3 behind; protection disabled.
2. M2 Supabase security/compatibility: NOT signed off. Hosted migration alignment, owner-delete policy, RPC privilege intent and function-level SECURITY DEFINER review remain open. Supabase-managed `supabase_admin` default ACLs are not a fixable app migration gap.
3. M3 Auth/RBAC: acceptance tests for roles, invitations and provider flows pending.
4. M4 Cloud persistence/Realtime: six unbounded queries; Storage compensation and managed Realtime tests pending.
5. M5 Promised improvements: GitHub sync and graph propagation acceptance pending.
6. M6 Judge demo: prior validation exists; current release-state revalidation pending.
7. M7 Security/E2E: exact branch-tip CI passed, but adversarial managed Auth/PostgREST/Storage/Realtime tests pending.
8. M8 Final submission: final acceptance evidence pending.

## Next safe engineering actions
- Replace six unbounded workspace reads with bounded cursor pagination, deterministic `created_at,id` ordering and regression tests.
- Inspect exact owner-delete policy migration and all seven pending migrations in order; validate on disposable/local PostgreSQL before any production consideration.
- Review each of the nine SECURITY DEFINER functions against its callers, authorization checks, fixed search_path and least-privilege execution grants.
- Add failure-injection tests for Storage cleanup and upload compensation.
- Do not alter Supabase-managed `supabase_admin` defaults.

## User action
No user action required today. No production operations performed.
