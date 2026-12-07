#!/usr/bin/env bash
# Verify that an edition is really live on the public site.
#
# Usage: scripts/verify_live.sh YYYY-MM-DD
#
# Fetches the live page with a cache-busting query string and exits non-zero
# unless ALL of these hold:
#   1. the page is that date's edition (title and dateline both name the date)
#   2. the Zitron section is present: "The Other Side" + "The Truth Beneath",
#      or the explicit "No fresh counter-source this edition." notice that
#      build.py prints when zitron/<date>.json says {"match": false}
#   3. the page has an audio link and the audio file itself returns HTTP 200
#   4. (newest edition only) the home page is showing this edition
#
# Exit codes: 0 all checks passed, 1 a check failed, 2 bad usage.
#
# Environment:
#   BRIEF_SITE_URL    override the site (default https://davids-ai-brief.netlify.app)
#   STRICT_ZITRON=1   fail on the "no counter-source" notice (a real Zitron
#                     section is then required)
set -u

DATE="${1:-}"
if ! [[ "$DATE" =~ ^[0-9]{4}-[0-9]{2}-[0-9]{2}$ ]]; then
  echo "usage: $0 YYYY-MM-DD" >&2
  exit 2
fi

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
BASE="${BRIEF_SITE_URL:-https://davids-ai-brief.netlify.app}"
BASE="${BASE%/}"
UA="davids-daily-brief-verify/1.0"
CB="cb=$(date +%s)$RANDOM"
TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT

NICE="$(python3 -c 'import sys,datetime; print(datetime.datetime.strptime(sys.argv[1],"%Y-%m-%d").strftime("%A %d %B %Y"))' "$DATE" 2>/dev/null)"
if [ -z "$NICE" ]; then
  echo "usage: $0 YYYY-MM-DD ($DATE is not a real date)" >&2
  exit 2
fi

FAILS=0
pass() { echo "PASS  $1"; }
fail() { echo "FAIL  $1"; FAILS=$((FAILS + 1)); }

# fetch URL FILE -> prints the HTTP status (000 if the request itself failed)
fetch() {
  curl -sS -L -m 60 -A "$UA" -H 'Cache-Control: no-cache' -o "$2" -w '%{http_code}' "$1" 2>"$TMP/curl.err" || true
}

echo "Verifying edition $DATE on $BASE at $(date -u '+%Y-%m-%d %H:%M:%S') UTC"

# --- 1. edition page and its heading ---------------------------------------
PAGE_URL="$BASE/a/$DATE.html?$CB"
CODE="$(fetch "$PAGE_URL" "$TMP/page.html")"
if [ "$CODE" != "200" ]; then
  fail "edition page: HTTP $CODE from $PAGE_URL $(tr '\n' ' ' <"$TMP/curl.err")"
  echo "RESULT: FAILED ($DATE is not live; remaining checks skipped)"
  exit 1
fi
pass "edition page: HTTP 200 from $PAGE_URL"

if grep -q "<title>[^<]*$DATE</title>" "$TMP/page.html" && grep -qF "$NICE" "$TMP/page.html"; then
  pass "edition heading: title names $DATE and dateline reads \"$NICE\""
else
  fail "edition heading: expected title ending \"$DATE\" and dateline \"$NICE\"; got title: $(grep -o '<title>[^<]*</title>' "$TMP/page.html" | head -1)"
fi

# --- 2. Zitron section -----------------------------------------------------
if grep -qF "The Other Side" "$TMP/page.html" && grep -qF "The Truth Beneath" "$TMP/page.html"; then
  pass "Zitron section: \"The Other Side\" and \"The Truth Beneath\" present"
elif grep -qF "No fresh counter-source this edition." "$TMP/page.html"; then
  if [ "${STRICT_ZITRON:-0}" = "1" ]; then
    fail "Zitron section: only the \"No fresh counter-source\" notice is present (STRICT_ZITRON=1)"
  else
    pass "Zitron section: explicit \"No fresh counter-source this edition.\" notice present (no relevant Zitron piece)"
  fi
else
  fail "Zitron section: neither \"The Other Side\"/\"The Truth Beneath\" nor the \"No fresh counter-source\" notice is on the page"
fi

# --- 3. audio link and audio file ------------------------------------------
AUDIO_PATH="$(grep -o "<audio[^>]*src=['\"][^'\"]*['\"]" "$TMP/page.html" | head -1 | sed -E "s/.*src=['\"]([^'\"]*)['\"].*/\1/")"
if [ -z "$AUDIO_PATH" ]; then
  fail "audio link: no <audio src=...> on the page"
else
  case "$AUDIO_PATH" in
    http*) AUDIO_URL="$AUDIO_PATH" ;;
    /*)    AUDIO_URL="$BASE$AUDIO_PATH" ;;
    *)     AUDIO_URL="$BASE/a/$AUDIO_PATH" ;;
  esac
  case "$AUDIO_PATH" in
    *"$DATE"*) : ;;
    *) fail "audio link: points at $AUDIO_PATH, which is not this edition's file" ;;
  esac
  ACODE="$(curl -sS -L -m 180 -A "$UA" -H 'Cache-Control: no-cache' -o "$TMP/audio.bin" -w '%{http_code} %{content_type}' "$AUDIO_URL?$CB" 2>"$TMP/curl.err" || true)"
  ASIZE="$(wc -c <"$TMP/audio.bin" 2>/dev/null | tr -d ' ')"
  ASIZE="${ASIZE:-0}"
  if [ "${ACODE%% *}" != "200" ]; then
    fail "audio file: HTTP ${ACODE%% *} from $AUDIO_URL?$CB $(tr '\n' ' ' <"$TMP/curl.err")"
  elif [ "$ASIZE" -lt 100000 ]; then
    fail "audio file: HTTP 200 but only $ASIZE bytes from $AUDIO_URL (truncated or not audio)"
  else
    pass "audio file: HTTP 200, $ASIZE bytes, ${ACODE#* } from $AUDIO_URL"
  fi
fi

# --- 4. home page, when this is the newest edition -------------------------
LATEST="$(python3 -c 'import json,sys; m=json.load(open(sys.argv[1])); print(max(e["date"] for e in m))' "$ROOT/data/editions.json" 2>/dev/null || true)"
if [ "$LATEST" = "$DATE" ]; then
  HCODE="$(fetch "$BASE/?$CB" "$TMP/home.html")"
  if [ "$HCODE" = "200" ] && grep -q "<title>[^<]*$DATE</title>" "$TMP/home.html"; then
    pass "home page: showing $DATE (the newest edition)"
  else
    fail "home page: HTTP $HCODE, expected the newest edition $DATE; got title: $(grep -o '<title>[^<]*</title>' "$TMP/home.html" 2>/dev/null | head -1)"
  fi
else
  echo "SKIP  home page: $DATE is not the newest edition in data/editions.json (newest: ${LATEST:-unknown})"
fi

if [ "$FAILS" -gt 0 ]; then
  echo "RESULT: FAILED ($FAILS check(s) failed for $DATE)"
  exit 1
fi
echo "RESULT: LIVE ($DATE verified)"
exit 0
