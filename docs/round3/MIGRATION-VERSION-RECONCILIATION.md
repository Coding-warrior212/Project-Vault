# ProjectVault migration-version reconciliation

**Reviewed:** 2026-11-30  
**Repository:** `Coding-warrior212/Project-Vault`  
**Branch:** `round3-development`  
**Hosted project:** `asjxqshuvepjsqzttafc`  
**Safety boundary:** repository-only changes; no hosted migrations or schema changes.

## Result

The 10 original development migrations whose SQL had already been matched against hosted migration statements have been renamed to use the exact version prefixes recorded in `supabase_migrations.schema_migrations`. The recovered hosted-only migration remains at its hosted version. The rename preserves each original Git blob; no SQL contents were edited.

The development directory therefore contains **11 filename versions matching the 11 hosted migration-history versions**, plus **7 development-only migrations**. This resolves the filename/version mismatch that would otherwise make the Supabase CLI treat already-applied hosted migrations as pending.

The local CI harness applies every SQL file in lexical order to a disposable PostgreSQL 17 database. GitHub Actions [#46363160421](https://github.com/Coding-warrior212/Project-Vault/actions/runs/46363160421) passed after the rename: the database job applied all 18 migrations and passed schema/adversarial tests, and the application job passed server tests, type-check, production build and Playwright E2E.

## Hosted migration mapping

| Hosted version | Development migration filename |
|---|---|
| `20261116131337` | `20261116131337_projectvault_round3.sql` |
| `20261116131347` | `20261116131347_atomic_workspace_deletion.sql` |
| `20261116131412` | `20261116131412_allow_workspace_delete_capability.sql` |
| `20261116131415` | `20261116131415_atomic_workspace_member_role_change.sql` |
| `20261116131418` | `20261116131418_preserve_append_only_activity_references.sql` |
| `20261116131422` | `20261116131422_workspace_delete_broadcast.sql` |
| `20261116131429` | `20261116131429_harden_trigger_function_search_paths.sql` |
| `20261116131432` | `20261116131432_optimize_auth_rls_policies.sql` |
| `20261116131443` | `20261116131443_add_important_foreign_key_indexes.sql` |
| `20261116131446` | `20261116131446_reconcile_activity_event_reference_validation.sql` |
| `20261116131735` | `20261116131735_restrict_security_definer_function_execution.sql` |

The first ten SQL sources were previously compared with the hosted migration ledger and recorded as exact matches. The final migration was recovered from the hosted ledger and checked against its stored statement. The path-only rename keeps their blob contents unchanged.

## Development-only migrations still pending on hosted

These seven migrations are present in the development branch but not in the current hosted migration ledger:

1. `20261117110000_require_atomic_owner_membership_changes.sql`
2. `20261118100000_membership_revocation_broadcast.sql`
3. `20261122110000_revoke_anon_execute_from_security_helpers.sql`
4. `20261122120000_revoke_anonymous_workspace_table_access.sql`
5. `20261124110000_restrict_public_default_privileges.sql`
6. `20261126110000_revoke_service_role_workspace_owner_rpcs.sql`
7. `20261129110000_revoke_service_role_member_role_rpc.sql`

These are intentionally not applied to the connected hosted project by this review.

## Verification and release rules

- Hosted ledger was read with a SELECT-only query; it currently contains 11 versions.
- Current hosted database remains untouched.
- `bash scripts/validate-db-local.sh` applies all migration files in lexical order to a disposable PostgreSQL 17 container; the next CI run must pass after this rename.
- Once CI passes, `supabase migration list --linked` may be used as a read-only reconciliation check when an authorized operator has the CLI linked to the intended project.
- **Do not run `supabase db push`, `supabase migration repair`, or any DDL against the hosted project as part of this workflow.** Seven development-only migrations remain pending and require a separately reviewed release plan and explicit authorization.
- Filename alignment does not constitute Milestone 2 sign-off. Hosted ACLs, owner-removal protection, PostgREST/Auth/Storage/Realtime behavior, role/tenant isolation, invite lifecycle, and concurrency tests remain open.
