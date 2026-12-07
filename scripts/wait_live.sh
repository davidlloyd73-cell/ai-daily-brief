#!/usr/bin/env bash
# After a push: loop on verify_live.sh with backoff until the edition is live,
# for up to 10 minutes. If it never verifies, append the failing check output
# to INCIDENTS.md and exit non-zero.
#
# Usage: scripts/wait_live.sh YYYY-MM-DD
#
# Exit codes: 0 verified live, 1 not live after the time limit (incident
#             logged), 2 bad usage.
#
# Environment: WAIT_LIVE_MAX_SECONDS (default 600).
set -u

DATE="${1:-}"
if ! [[ "$DATE" =~ ^[0-9]{4}-[0-9]{2}-[0-9]{2}$ ]]; then
  echo "usage: $0 YYYY-MM-DD" >&2
  exit 2
fi
DIR="$(cd "$(dirname "$0")" && pwd)"
MAX="${WAIT_LIVE_MAX_SECONDS:-600}"
OUT="$(mktemp)"
trap 'rm -f "$OUT"' EXIT

START="$(date +%s)"
ATTEMPT=0
for DELAY in 0 15 30 45 60 90 120 120 120 120 120; do
  NOW="$(date +%s)"
  LEFT=$((MAX - (NOW - START)))
  if [ "$DELAY" -gt 0 ]; then
    [ "$LEFT" -le 0 ] && break
    [ "$DELAY" -gt "$LEFT" ] && DELAY="$LEFT"
    echo "Not live yet; waiting ${DELAY}s before attempt $((ATTEMPT + 1))"
    sleep "$DELAY"
  fi
  ATTEMPT=$((ATTEMPT + 1))
  if "$DIR/verify_live.sh" "$DATE" >"$OUT" 2>&1; then
    cat "$OUT"
    echo "Verified live on attempt $ATTEMPT, $(( $(date +%s) - START ))s after the first check"
    exit 0
  fi
  grep -E '^(FAIL|RESULT)' "$OUT" | sed 's/^/  /'
done

ELAPSED=$(( $(date +%s) - START ))
{
  echo "verify_live.sh $DATE still failing after $ATTEMPT attempts over ${ELAPSED}s. Last output:"
  echo
  cat "$OUT"
} | "$DIR/log_incident.sh" "Edition $DATE pushed but NOT verified live"
echo "RESULT: NOT LIVE ($DATE failed verification for ${ELAPSED}s; see INCIDENTS.md)"
exit 1
