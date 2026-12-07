#!/usr/bin/env bash
# Append an entry to INCIDENTS.md.
#
# Usage: scripts/log_incident.sh "<one-line summary>" [file-with-output]
#        some-command 2>&1 | scripts/log_incident.sh "<one-line summary>"
#
# The failing output (from the file, or stdin) is recorded verbatim.
set -u

SUMMARY="${1:-}"
if [ -z "$SUMMARY" ]; then
  echo "usage: $0 \"<one-line summary>\" [file-with-output]" >&2
  exit 2
fi
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
LOG="$ROOT/INCIDENTS.md"

if [ ! -f "$LOG" ]; then
  printf '# Incidents\n\nRuns that did not finish cleanly, newest last. Each entry is appended by\n`scripts/log_incident.sh` with the output of the failing check.\n' >"$LOG"
fi

if [ -n "${2:-}" ]; then OUTPUT="$(cat "$2")"; else OUTPUT="$(cat)"; fi
COMMIT="$(git -C "$ROOT" rev-parse --short HEAD 2>/dev/null || echo unknown)"

{
  printf '\n## %s UTC: %s\n\n' "$(date -u '+%Y-%m-%d %H:%M')" "$SUMMARY"
  printf -- '- Status: NOT DONE\n- Commit at the time: `%s`\n- Host: %s\n\n' "$COMMIT" "$(hostname 2>/dev/null || echo unknown)"
  printf '```\n%s\n```\n' "$OUTPUT"
} >>"$LOG"
echo "Incident logged in INCIDENTS.md: $SUMMARY"
