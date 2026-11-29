-- Member-role changes are initiated from SettingsPage with the authenticated
-- browser session. The RPC requires auth.uid() and a non-demo user; no server
-- route uses service_role for this operation. Keep it unavailable to the
-- service-role key rather than retaining an unusable privileged grant.
--
-- Development-branch hardening only. Do not apply to the connected live project.

BEGIN;

REVOKE EXECUTE ON FUNCTION public.change_workspace_member_role_atomic(text, uuid, text)
  FROM service_role;

COMMIT;
