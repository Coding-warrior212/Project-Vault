# ProjectVault Daily Engineering Review — 2026-12-26

## Scope and safety
Repository: `Coding-warrior212/Project-Vault`
Branch: `round3-development`
Connected Supabase project: `asjxqshuvepjsqzttafc`
All hosted database operations in this review were SELECT-only. No live schema/data changes, migrations, deployment, merge, secret changes, branch-protection changes, or paid operations were performed.

## GitHub — verified
- Branch exists: `round3-development`.
- The latest report already present on the branch before today's report is `docs/round3/DAILY-ENGINEERING-REVIEW-2026-12-25.md`, whose recorded tip is `b47d217bf40cc8754285f2a4579de37b44df1d0f`.
- Fetched commit `b47d217...` confirms message `docs: record December 24 ProjectVault engineering review`.
- Exact push workflow for `b47d217...`: run `51517512014`, Round 3 verification, completed successfully.
- Today's exact branch tip was not independently exposed by the branch-search endpoint (it returns branch names only); do not infer the ref SHA from the prior report.
- Prior branch comparison recorded 351 ahead / 3 behind main, merge base `67cd33b0a003c7590c12f5d18a5b2a316167a1ea`. A fresh comparison was not available in this run.
- Branch protection state was not re-queried.

## Supabase — fresh read-only verification
- Project `asjxqshuvepjsqzttafc`: ACTIVE_HEALTHY; PostgreSQL 17.11.0.019; ap-northeast-2.
- Hosted migration ledger: 11 versions, latest `20261116131735`.
- Public tables: 14; RLS enabled on 14/14.
- `workspace_members_delete_policy` still lacks `role <> 'owner'`; its predicate permits self-deletion and owner-authorized membership deletion. The development migration `20261117110000_require_atomic_owner_membership_changes.sql` adds the owner exclusion and a trigger guard. This confirms a hosted-vs-development policy mismatch.
- `create_workspace_atomic`, `transfer_workspace_ownership_atomic`, and `change_workspace_member_role_atomic` are SECURITY DEFINER; anon EXECUTE is false, authenticated EXECUTE true, service_role EXECUTE true. Each has `search_path=pg_catalog, public, auth, storage`.
- Current Security Advisor (observed 2026-12-26): 9 authenticated-callable SECURITY DEFINER findings; 1 leaked-password-protection warning; 1 informational RLS-enabled/no-policy finding for `private.operation_capabilities`.
- Performance Advisor: 15 unindexed-FK findings and 9 unused-index findings.
- Default ACL query shows broad API-role defaults owned by both `postgres` and `supabase_admin`. IMPORTANT: current Supabase KB (updated 2026-11-04) says `supabase_admin` defaults are internally managed and cannot be changed by project `postgres`; these apply only to objects created by `supabase_admin`. Do not attempt to alter them. The branch migration `20261124110000_restrict_public_default_privileges.sql` correctly scopes its default-privilege changes to `postgres`.
- Supabase docs updated 2026-12-22 describe `supabase_admin` as the internal superuser and recommend RLS for application access. SECURITY DEFINER review should follow current guidance: prefer invoker; if definer is required, pin search_path (ideally empty where compatible), schema-qualify objects, verify caller authorization and narrow EXECUTE grants.

## Development migration review
Fetched and inspected the seven development-only migration files listed in `docs/round3/MIGRATION-VERSION-RECONCILIATION.md`. The 11 hosted versions remain the ledger; seven later migrations remain pending and were not applied:
1. `20261117110000_require_atomic_owner_membership_changes.sql`
2. `20261118100000_membership_revocation_broadcast.sql`
3. `20261122110000_revoke_anon_execute_from_security_helpers.sql`
4. `20261122120000_revoke_anonymous_workspace_table_access.sql`
5. `20261124110000_restrict_public_default_privileges.sql`
6. `20261126110000_revoke_service_role_workspace_owner_rpcs.sql`
7. `20261129110000_revoke_service_role_member_role_rpc.sql`

Notable compatibility review points:
- Migration 20261118100000 creates a SELECT policy on `realtime.messages` for a private membership-revocation Broadcast topic and a SECURITY DEFINER trigger calling `realtime.send`; managed Realtime authorization/delivery still needs testing.
- Migration 20261122120000 revokes anon SELECT from 14 public tables and changes ten SELECT policies to authenticated. Validate all demo and unauthenticated flows remain browser-local as documented.
- Migration 20261124110000 changes postgres-owned defaults, revokes broad function EXECUTE and re-grants an explicit allowlist. Review every dependency/caller before release; do not alter Supabase-managed supabase_admin defaults.
- Migrations 20261126110000 and 20261129110000 revoke service_role EXECUTE from three browser-authenticated workspace RPCs. Fresh hosted query confirms those service_role grants still exist.
- Owner-protection migration uses a SECURITY DEFINER trigger with `search_path=pg_catalog, public, auth, storage`, transaction-scoped operation capabilities, and explicit `role <> 'owner'` DELETE policy. Validate its capability paths and concurrency behavior on disposable PostgreSQL.

## Application code — verified
Fetched current `src/services/workspaceCloud.ts` from the branch:
- `loadWorkspaceData()` performs six unbounded queries (sources, claims, conflicts, missing_info, questions, activity_events), each ordered only by `created_at DESC`; no stable unique tie-breaker or page limit/cursor.
- `deleteWorkspaceSource()` removes Storage objects before deleting the source row. A later database failure can leave metadata pointing to missing objects.
- `uploadWorkspaceSourceFile()` ignores errors from Storage removal and source-row deletion during compensation, risking orphaned objects/rows.
- Realtime subscribes to INSERT/UPDATE on seven tables and a private workspace-delete Broadcast. Managed authorization, delivery, reconnect and membership-revocation acceptance remain unverified.

## Eight-milestone status
1. M1 Development foundation: partial; branch exists, but fresh ahead/behind and branch-protection verification unavailable today.
2. M2 Supabase compatibility/security: NOT signed off. Hosted owner DELETE predicate differs from development; seven migrations remain pending; service_role retains three RPC grants; nine SECURITY DEFINER functions need caller-by-caller review; managed Auth/PostgREST/Storage/Realtime acceptance outstanding. Supabase-managed supabase_admin defaults are not an app migration defect.
3. M3 Authentication & RBAC: role/invitation/provider/session-revocation acceptance pending.
4. M4 Cloud persistence & Realtime: six unbounded reads; Storage deletion/compensation reliability and managed Realtime tests pending.
5. M5 Promised improvements: GitHub sync and graph propagation end-to-end acceptance pending.
6. M6 Judge Demo: prior validation exists; current release/browser-isolation revalidation pending.
7. M7 Security & E2E: exact prior branch-tip CI passed; current new-report commit CI pending; managed adversarial tests pending.
8. M8 Final submission: acceptance evidence and release review pending.

## Next safe engineering actions
- Implement deterministic bounded cursor pagination for all six collections using `created_at,id`; add multi-page, tie-break, empty-page and error tests.
- Design Storage cleanup as a recoverable/idempotent workflow; failure-inject Storage remove, DB delete, metadata insert and compensation errors.
- Review all nine SECURITY DEFINER functions against actual application callers, auth invariants, schema qualification, search_path and minimum EXECUTE grants.
- Validate the seven pending migrations in order on disposable PostgreSQL 17; include owner self-delete, owner-by-owner delete, RLS-bypass trigger, transfer concurrency, anon API denial, helper invocation from RLS, and Realtime authorization tests.
- Reconcile migration ledger only via read-only checks; no hosted migration push/repair.

## User action
No user action required today. Any hosted migration, Auth setting change, or other production operation remains outside this review's authorization and requires a separate reviewed decision.
