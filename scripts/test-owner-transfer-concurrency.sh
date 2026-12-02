#!/usr/bin/env bash
set -euo pipefail

CONTAINER="${1:?Pass the disposable PostgreSQL container name}"
OWNER_ID="22222222-2222-4222-8222-222222222222"
TARGET_A="33333333-3333-4333-8333-333333333333"
TARGET_B="44444444-4444-4444-8444-444444444444"
TMP_DIR="$(mktemp -d)"
cleanup() { rm -rf "$TMP_DIR"; }
trap cleanup EXIT

psql() {
  docker exec -i "$CONTAINER" psql -X -v ON_ERROR_STOP=1 -U postgres -d postgres "$@"
}

WORKSPACE_ID="$(docker exec "$CONTAINER" psql -X -At -v ON_ERROR_STOP=1 -U postgres -d postgres \
  -c "SELECT id FROM public.workspaces WHERE code='INVREPLAY';" | tr -d '\r')"

if [[ -z "$WORKSPACE_ID" ]]; then
  echo "FAIL: INVREPLAY workspace fixture was not found."
  exit 1
fi

# The regular adversarial smoke test leaves TARGET OWNER_ID as the sole owner.
# Add two competing targets as ordinary editors, using the current owner's JWT
# identity so the normal membership guard is exercised.
psql <<SQL
INSERT INTO auth.users (id, email, raw_user_meta_data)
VALUES
  ('$TARGET_A', 'owner-race-a@example.test', '{"full_name":"Owner Race A"}'::jsonb),
  ('$TARGET_B', 'owner-race-b@example.test', '{"full_name":"Owner Race B"}'::jsonb)
ON CONFLICT (id) DO NOTHING;

SELECT set_config('request.jwt.claim.sub', '$OWNER_ID', false);

INSERT INTO public.workspace_members (workspace_id, user_id, role, added_by)
VALUES
  ('$WORKSPACE_ID', '$TARGET_A', 'editor', '$OWNER_ID'),
  ('$WORKSPACE_ID', '$TARGET_B', 'editor', '$OWNER_ID')
ON CONFLICT (workspace_id, user_id) DO NOTHING;

-- A test-only delay runs after the RPC has acquired its deterministic
-- membership-row locks. It gives the second session a reliable overlap window.
CREATE OR REPLACE FUNCTION public.test_pause_owner_promotion()
RETURNS trigger
LANGUAGE plpgsql
AS \$\$
BEGIN
  IF NEW.role = 'owner' AND OLD.role IS DISTINCT FROM NEW.role THEN
    PERFORM pg_sleep(5);
  END IF;
  RETURN NEW;
END;
\$\$;

DROP TRIGGER IF EXISTS zzz_test_pause_owner_promotion ON public.workspace_members;
CREATE TRIGGER zzz_test_pause_owner_promotion
BEFORE UPDATE ON public.workspace_members
FOR EACH ROW EXECUTE FUNCTION public.test_pause_owner_promotion();
SQL

run_transfer() {
  local target_id="$1"
  docker exec -i "$CONTAINER" psql -X -v ON_ERROR_STOP=1 -U postgres -d postgres <<SQL
BEGIN;
SET LOCAL ROLE authenticated;
SELECT set_config('request.jwt.claim.sub', '$OWNER_ID', true);
SELECT * FROM public.transfer_workspace_ownership_atomic(
  '$WORKSPACE_ID', '$target_id', 'admin', NULL
);
COMMIT;
SQL
}

run_transfer "$TARGET_A" >"$TMP_DIR/first.log" 2>&1 &
FIRST_PID=$!

# Wait until session A is inside the deliberate trigger sleep. This proves it
# has entered the transfer after acquiring the workspace membership row locks.
FIRST_SLEEP_SEEN=0
for _ in $(seq 1 120); do
  ACTIVE="$(docker exec "$CONTAINER" psql -X -At -U postgres -d postgres \
    -c "SELECT count(*) FROM pg_stat_activity
        WHERE pid <> pg_backend_pid()
          AND state = 'active'
          AND wait_event = 'PgSleep'
          AND query ILIKE '%transfer_workspace_ownership_atomic%';" 2>/dev/null || true)"
  if [[ "$ACTIVE" =~ ^[1-9][0-9]*$ ]]; then
    FIRST_SLEEP_SEEN=1
    break
  fi
  sleep 0.05
done

if [[ "$FIRST_SLEEP_SEEN" -ne 1 ]]; then
  echo "FAIL: first ownership transfer never reached the controlled lock-holding window."
  cat "$TMP_DIR/first.log"
  exit 1
fi

run_transfer "$TARGET_B" >"$TMP_DIR/second.log" 2>&1 &
SECOND_PID=$!

# Require the second session to be genuinely blocked on a database lock before
# allowing the first transfer to finish. A merely sequential test is not enough.
SECOND_LOCK_SEEN=0
for _ in $(seq 1 100); do
  BLOCKED="$(docker exec "$CONTAINER" psql -X -At -U postgres -d postgres \
    -c "SELECT count(*) FROM pg_stat_activity
        WHERE pid <> pg_backend_pid()
          AND state = 'active'
          AND wait_event_type = 'Lock'
          AND query ILIKE '%transfer_workspace_ownership_atomic%';" 2>/dev/null || true)"
  if [[ "$BLOCKED" =~ ^[1-9][0-9]*$ ]]; then
    SECOND_LOCK_SEEN=1
    break
  fi
  sleep 0.05
done

set +e
wait "$FIRST_PID"
FIRST_STATUS=$?
wait "$SECOND_PID"
SECOND_STATUS=$?
set -e

if [[ "$SECOND_LOCK_SEEN" -ne 1 ]]; then
  echo "FAIL: second ownership transfer did not block behind the first transaction."
  cat "$TMP_DIR/first.log"
  cat "$TMP_DIR/second.log"
  exit 1
fi

if [[ "$FIRST_STATUS" -ne 0 ]]; then
  echo "FAIL: first ownership transfer should succeed."
  cat "$TMP_DIR/first.log"
  exit 1
fi

if [[ "$SECOND_STATUS" -eq 0 ]] || ! grep -q "OWNER_ONLY" "$TMP_DIR/second.log"; then
  echo "FAIL: second transfer should be rejected after the acting owner was demoted."
  cat "$TMP_DIR/second.log"
  exit 1
fi

FINAL_STATE="$(docker exec "$CONTAINER" psql -X -At -U postgres -d postgres \
  -c "SELECT count(*) FILTER (WHERE role='owner') || ':' ||
             count(*) FILTER (WHERE role='owner' AND user_id='$TARGET_A') || ':' ||
             count(*) FILTER (WHERE role='owner' AND user_id='$TARGET_B')
      FROM public.workspace_members
      WHERE workspace_id='$WORKSPACE_ID';" | tr -d '\r')"

if [[ "$FINAL_STATE" != "1:1:0" ]]; then
  echo "FAIL: expected exactly one owner (TARGET_A); got $FINAL_STATE."
  exit 1
fi

psql -c "DROP TRIGGER IF EXISTS zzz_test_pause_owner_promotion ON public.workspace_members;
         DROP FUNCTION IF EXISTS public.test_pause_owner_promotion();"

echo "PASS: concurrent ownership transfers serialize; exactly one succeeds and the demoted actor cannot transfer again."
