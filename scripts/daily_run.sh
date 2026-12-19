#!/bin/bash
# launchd entry point for the daily AI Daily Brief run.
#
# Syncs the repo, looks for missing editions, and only if there are some
# starts a headless Claude Code run (`claude -p`) that follows the "Headless
# runbook" in CLAUDE.md. Afterwards it re-checks every date itself, so a run
# that died half way is still logged in INCIDENTS.md rather than passing
# silently.
set -u

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
cd "$ROOT" || exit 1
export PATH="$HOME/.local/bin:/opt/homebrew/bin:/usr/local/bin:/usr/bin:/bin:/usr/sbin:/sbin:$PATH"

echo "=== Daily run started $(date '+%Y-%m-%d %H:%M:%S %Z') in $ROOT ==="

if ! command -v claude >/dev/null 2>&1; then
  echo "claude not found on PATH ($PATH)" | scripts/log_incident.sh "Daily run could not start: claude CLI not found"
  exit 1
fi

if ! git pull --rebase --autostash origin main >/tmp/adb-pull.$$ 2>&1; then
  scripts/log_incident.sh "Daily run could not sync with origin" /tmp/adb-pull.$$
  rm -f /tmp/adb-pull.$$
  exit 1
fi
rm -f /tmp/adb-pull.$$

MISSING="$(scripts/find_missing.sh --buildable 2>/tmp/adb-missing.$$)"
RC=$?
if [ "$RC" -ne 0 ]; then
  scripts/log_incident.sh "Daily run could not read the podcast feed (find_missing exit $RC)" /tmp/adb-missing.$$
  rm -f /tmp/adb-missing.$$
  MISSING=""
  FEED_FAILED=1
fi
rm -f /tmp/adb-missing.$$

if [ -z "$MISSING" ] && [ -z "${FEED_FAILED:-}" ]; then
  echo "Nothing new: no buildable edition is missing."
  exit 0
fi

if [ -n "$MISSING" ]; then
  echo "Missing editions: $(echo $MISSING)"
  python3 -m pip install -q --user edge-tts >/dev/null 2>&1 || true

  claude -p "Unattended daily run. Follow the 'Headless runbook (daily run)' section of CLAUDE.md in this repository exactly, from step 1 to step 7. The missing buildable dates found a moment ago were: $(echo $MISSING). Do not claim an edition is published unless scripts/wait_live.sh exited 0 for it." \
    --permission-mode acceptEdits \
    --allowedTools "Read" "Write" "Edit" "Glob" "Grep" "WebSearch" \
      "Bash(git *)" "Bash(python3 *)" "Bash(curl *)" "Bash(scripts/*)" \
      "Bash(ls *)" "Bash(mkdir -p .work)" "Bash(date)" \
    --max-budget-usd 15
  echo "claude exited with status $?"

  # Backstop: check every date ourselves, whatever the run reported.
  TODAY="$(date -u '+%Y-%m-%d')"
  for D in $MISSING; do
    if scripts/verify_live.sh "$D" >/tmp/adb-verify.$$ 2>&1; then
      echo "Verified live: $D"
    elif grep -q "^## $TODAY .*$D" INCIDENTS.md 2>/dev/null; then
      echo "NOT live: $D (already logged in INCIDENTS.md today)"
    else
      scripts/log_incident.sh "Edition $D NOT live at the end of the daily run" /tmp/adb-verify.$$
    fi
    rm -f /tmp/adb-verify.$$
  done
fi

# Publish any incident entries so the log on GitHub is the record.
if [ -n "$(git status --porcelain INCIDENTS.md)" ]; then
  git add INCIDENTS.md
  git commit -q -m "Incident log $(date '+%Y-%m-%d')"
  git pull --rebase origin main >/dev/null 2>&1
  git push origin HEAD:main || echo "Could not push INCIDENTS.md; it is committed locally."
fi

echo "=== Daily run finished $(date '+%Y-%m-%d %H:%M:%S %Z') ==="
