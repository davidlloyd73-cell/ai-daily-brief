#!/usr/bin/env bash
# List every date from the last 14 days that has no edition in this repo.
#
# Usage: scripts/find_missing.sh [--buildable] [--days N]
#
# A date counts as missing when a/<date>.html or audio/<date>.mp3 is absent.
# Missing dates are printed oldest first, one per line, on stdout; the reason
# for each goes to stderr, so the output can be looped over directly.
#
# The window is the N days (default 14) ending today.
#
# --buildable  only list dates the podcast has actually published as a daily
#              edition (checked against https://aidailybrief.ai/agent.json).
#              The podcast does not publish every day and its edition data
#              appears some hours after the show airs, so without this flag
#              the list also contains days that can never be built.
#
# Exit codes: 0 success (even when nothing is missing), 2 bad usage,
#             3 the podcast feed could not be read (only with --buildable).
set -u

BUILDABLE=0
DAYS=14
while [ $# -gt 0 ]; do
  case "$1" in
    --buildable) BUILDABLE=1 ;;
    --days) shift; DAYS="${1:-}" ;;
    *) echo "usage: $0 [--buildable] [--days N]" >&2; exit 2 ;;
  esac
  shift
done
if ! [[ "$DAYS" =~ ^[0-9]+$ ]] || [ "$DAYS" -lt 1 ]; then
  echo "usage: $0 [--buildable] [--days N]" >&2
  exit 2
fi

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
FEED=""
if [ "$BUILDABLE" = "1" ]; then
  FEED="$(mktemp)"
  trap 'rm -f "$FEED"' EXIT
  if ! curl -sS -f -m 60 -A "davids-daily-brief/1.0" -o "$FEED" "https://aidailybrief.ai/agent.json"; then
    echo "find_missing: could not read https://aidailybrief.ai/agent.json" >&2
    exit 3
  fi
fi

python3 - "$ROOT" "$DAYS" "$FEED" <<'PY'
import datetime
import json
import os
import sys

root, days, feed = sys.argv[1], int(sys.argv[2]), sys.argv[3]
published = None
if feed:
    try:
        published = {e.get("date") for e in json.load(open(feed))["editions"]
                     if e.get("type") == "daily"}
    except Exception as exc:
        sys.stderr.write(f"find_missing: podcast feed is not in the expected shape ({exc})\n")
        sys.exit(3)

today = datetime.date.today()
for back in range(days - 1, -1, -1):
    d = (today - datetime.timedelta(days=back)).isoformat()
    lacks = [name for name, path in (("page", f"a/{d}.html"), ("audio", f"audio/{d}.mp3"))
             if not os.path.isfile(os.path.join(root, path))]
    if not lacks:
        continue
    if published is not None and d not in published:
        continue
    sys.stderr.write(f"{d}: no {' or '.join(lacks)} in the repo\n")
    print(d)
PY
