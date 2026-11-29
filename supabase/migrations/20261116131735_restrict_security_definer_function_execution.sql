BEGIN;

-- Trigger functions are invoked by PostgreSQL through their attached triggers.
-- They are not application RPC endpoints and must not be callable through PostgREST.
REVOKE ALL ON FUNCTION public.cleanup_deleted_claim_refs() FROM PUBLIC, anon, authenticated, service_role;
REVOKE ALL ON FUNCTION public.enforce_activity_events_trust() FROM PUBLIC, anon, authenticated, service_role;
REVOKE ALL ON FUNCTION public.enforce_claims_rbac() FROM PUBLIC, anon, authenticated, service_role;
REVOKE ALL ON FUNCTION public.enforce_conflicts_rbac() FROM PUBLIC, anon, authenticated, service_role;
REVOKE ALL ON FUNCTION public.enforce_handovers_rbac() FROM PUBLIC, anon, authenticated, service_role;
REVOKE ALL ON FUNCTION public.enforce_missing_info_rbac() FROM PUBLIC, anon, authenticated, service_role;
REVOKE ALL ON FUNCTION public.enforce_owner_minimum_after_change() FROM PUBLIC, anon, authenticated, service_role;
REVOKE ALL ON FUNCTION public.enforce_questions_rbac() FROM PUBLIC, anon, authenticated, service_role;
REVOKE ALL ON FUNCTION public.enforce_workspace_invite_lifecycle() FROM PUBLIC, anon, authenticated, service_role;
REVOKE ALL ON FUNCTION public.enforce_workspace_member_guards() FROM PUBLIC, anon, authenticated, service_role;
REVOKE ALL ON FUNCTION public.guard_demo_workspace_immutability() FROM PUBLIC, anon, authenticated, service_role;
REVOKE ALL ON FUNCTION public.handle_new_user() FROM PUBLIC, anon, authenticated, service_role;

-- These helper functions are intentionally used by authenticated RLS policies.
-- Remove anonymous/public execution while retaining authenticated execution.
REVOKE ALL ON FUNCTION public.get_workspace_role(text) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.get_workspace_role(text) TO authenticated;
REVOKE ALL ON FUNCTION public.has_workspace_role(text, text[]) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.has_workspace_role(text, text[]) TO authenticated;
REVOKE ALL ON FUNCTION public.is_authenticated_non_demo() FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.is_authenticated_non_demo() TO authenticated;
REVOKE ALL ON FUNCTION public.is_demo_workspace(text) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.is_demo_workspace(text) TO authenticated;
REVOKE ALL ON FUNCTION public.is_workspace_member(text) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.is_workspace_member(text) TO authenticated;

COMMIT;