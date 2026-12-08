# Daily Engineering Review — 2026-12-08

## Repository and CI (verified against GitHub)

- Repository: `Coding-warrior212/Project-Vault`; branch: `round3-development`.
- Exact branch HEAD: `ee458255f070fd7c3e8c82cf9e3a01a8cb7c7d55`.
- Compare against `main`: diverged, **335 ahead / 3 behind**; merge base `67cd33b0a003c7590c12f5d18a5b2a316167a1ea`.
- Branch-protection and PR state were not re-queried in this run; do not carry forward old claims as fresh facts.
- HEAD workflow run [#47760027141](https://github.com/Coding-warrior212/Project-Vault/actions/runs/47760027141) completed successfully. Both jobs passed: disposable PostgreSQL 17 migration/adversarial smoke tests; server tests, TypeScript, production build, Chromium setup and Playwright E2E.
- No code change was made in this review. This commit is documentation only.

## Workspace pagination — still a confirmed code gap

The current branch file `src/services/workspaceCloud.ts` implements `loadWorkspaceData()` with six parallel Supabase queries against `sources`, `claims`, `conflicts`, `missing_info`, `questions`, and `activity_events`. Each query filters by workspace and orders by `created_at DESC`, but none uses `.range()`, a cursor, or a page loop. Add deterministic tie-breaking (unique ID), bounded page retrieval, and tests covering >1 page, equal timestamps, empty terminal page, and mid-page errors. The hosted effective PostgREST row cap was not established in this review; truncation in production is therefore a risk, not a reproduced incident.

## Connected Supabase — read-only facts

Project `asjxqshuvepjsqzttafc` is `ACTIVE_HEALTHY`, PostgreSQL 17.11, region `ap-northeast-2`.

A direct read-only aggregate query returned:
- 14 public base tables;
- RLS enabled on 14/14;
- anon SELECT table grants on 14 tables;
- 11 rows in `supabase_migrations.schema_migrations`.

The hosted migration ledger lists these 11 versions: `20261116131337`, `20261116131347`, `20261116131412`, `20261116131415`, `20261116131418`, `20261116131422`, `20261116131429`, `20261116131432`, `20261116131443`, `20261116131446`, and `20261116131735`.

The current Supabase Issues response reports nine authenticated SECURITY DEFINER function warnings and one leaked-password-protection warning. The latter is a free-tier limitation; do not recommend a paid upgrade.

### Owner-removal finding — precise interpretation

Read-only inspection of the hosted `workspace_members_delete_policy` shows the predicate allows a row when `user_id = auth.uid()`, or the actor has owner role, or an admin deletes a non-owner/non-admin row. Thus self-delete is allowed by the RLS predicate.

The hosted `enforce_workspace_member_guards()` trigger only performs actor-role checks for deletion of another user's row. It does not contain the explicit owner-row rejection present in the development migration `20261117110000_require_atomic_owner_membership_changes.sql`.

The hosted AFTER trigger `enforce_owner_minimum_after_change()` checks the remaining owner count, but that alone is not proof of serialized concurrent owner removal. No destructive test was run against hosted data. Treat direct owner self-removal as an authorization-policy/guard mismatch; do not claim a live exploit or a demonstrated race.

The development migration explicitly rejects owner DELETE unless the internal owner-management capability or actor-bound workspace-deletion capability is active, and replaces the RLS policy with `role <> 'owner'`. It has passed the disposable PostgreSQL 17 CI suite at the current HEAD. Hosted migration history does not contain this migration version.

### Default privileges / RPC ACL

The development migration `20261124110000_restrict_public_default_privileges.sql` revokes global PUBLIC function EXECUTE and broad postgres-owned public-schema defaults, then re-grants an explicit function allowlist. A later development migration revokes `service_role` from actor-ID workspace owner-management RPCs. These are branch changes only; no hosted DDL was run.

## Eight milestones

1. **M1 Development foundation — in progress:** branch diverged 335 ahead / 3 behind; governance/history reconciliation remains.
2. **M2 Supabase compatibility/security — OPEN:** hosted ACL/default privileges, owner-delete policy/trigger alignment, RPC ACL alignment, and managed PostgREST/Auth/Storage/Realtime acceptance remain. Do not apply migrations to hosted project.
3. **M3 Auth & RBAC — in progress:** browser auth, Google OAuth initiation, recovery, workspace gate and server-side invite/Gemini boundaries exist; live provider/email and full five-role/integration acceptance remain.
4. **M4 Cloud persistence & Realtime — partial:** workspace persistence, private Storage and subscriptions exist; pagination, recoverable cross-service source deletion, managed Storage lifecycle and Broadcast/revocation tests remain.
5. **M5 Promised improvements — partial:** public GitHub snapshot/manual sync and source-claim graph exist; private GitHub OAuth/background sync and automatic graph staleness/impact propagation remain.
6. **M6 Judge Demo — browser-local isolation previously CI-verified:** this is not managed-backend security evidence.
7. **M7 Security/E2E — current HEAD CI passed:** managed adversarial/Auth/Storage/Realtime acceptance remains.
8. **M8 Final submission — not ready:** release evidence and final acceptance gates remain.

## User action and safety

No user action is required for today's safe repository review. Render read-only status is not part of this check.

Only GitHub reads/writes for this documentation file and read-only Supabase project/catalog/issues queries were used. No hosted migration, DDL/DML, Auth/Storage setting change, secret modification, deployment, merge, or paid resource was used. Keep Milestone 2 open.
