#!/usr/bin/env bash
# Local tests for one built edition. Run after build.py and before committing.
#
# Usage: scripts/test_local.sh YYYY-MM-DD
#
# Exits non-zero unless the edition's files are complete and well formed.
set -u

DATE="${1:-}"
if ! [[ "$DATE" =~ ^[0-9]{4}-[0-9]{2}-[0-9]{2}$ ]]; then
  echo "usage: $0 YYYY-MM-DD" >&2
  exit 2
fi
ROOT="$(cd "$(dirname "$0")/.." && pwd)"

python3 - "$ROOT" "$DATE" <<'PY'
import datetime
import json
import os
import sys
import xml.dom.minidom

root, date = sys.argv[1], sys.argv[2]
fails = 0


def check(ok, label, detail=""):
    global fails
    print(("PASS  " if ok else "FAIL  ") + label + (f": {detail}" if detail and not ok else ""))
    if not ok:
        fails += 1


def read(rel):
    try:
        with open(os.path.join(root, rel), encoding="utf-8") as fh:
            return fh.read()
    except OSError:
        return None


def load(rel):
    text = read(rel)
    if text is None:
        return None, "file missing"
    try:
        return json.loads(text), ""
    except ValueError as exc:
        return None, f"not valid JSON ({exc})"


nice = datetime.datetime.strptime(date, "%Y-%m-%d").strftime("%A %d %B %Y")

# Source material written by the run
z, err = load(f"zitron/{date}.json")
check(z is not None and "match" in z, f"zitron/{date}.json exists with a match flag", err)
if z and z.get("match"):
    missing = [k for k in ("source_title", "source_url", "source_date", "same_day",
                           "other_side", "truth_beneath") if not z.get(k) and z.get(k) is not False]
    check(not missing, "zitron match has every field", "missing " + ", ".join(missing))
    check(str(z.get("source_url", "")).startswith("https://www.wheresyoured.at/"),
          "zitron source_url is on wheresyoured.at", str(z.get("source_url")))

notes, err = load(f"notes/{date}.json")
items = (notes or {}).get("items") or []
check(bool(items) and all(i.get("title") and i.get("body") for i in items),
      f"notes/{date}.json has GP's Corner items", err or "no items, or an item lacks title/body")

script = read(f"audio/scripts/{date}.txt")
words = len(script.split()) if script else 0
check(400 <= words <= 600, f"audio/scripts/{date}.txt is a 400-600 word script", f"{words} words")

mp3 = os.path.join(root, "audio", f"{date}.mp3")
size = os.path.getsize(mp3) if os.path.isfile(mp3) else 0
check(size > 800000, f"audio/{date}.mp3 is a full recording (> 800000 bytes)", f"{size} bytes")
if size:
    with open(mp3, "rb") as fh:
        head = fh.read(3)
    check(head == b"ID3" or (head[0] == 0xFF and head[1] & 0xE0 == 0xE0),
          f"audio/{date}.mp3 starts like an MP3", repr(head))

# Built pages
page = read(f"a/{date}.html")
check(page is not None, f"a/{date}.html exists")
if page:
    check(f"{date}</title>" in page and nice in page, "page heading names the date",
          f"expected title ending {date} and dateline {nice}")
    has_z = "The Other Side" in page and "The Truth Beneath" in page
    has_notice = "No fresh counter-source this edition." in page
    if z and z.get("match"):
        check(has_z, "page shows The Other Side and The Truth Beneath")
    else:
        check(has_notice and not has_z, "page shows the no-counter-source notice (match is false)")
    check(f"src='/audio/{date}.mp3'" in page, "page has the audio player for this date")
    check("GP&rsquo;s Corner" in page, "page has GP's Corner")
    check("The One Idea" in page, "page has The One Idea")

md = read(f"a/{date}.md")
check(md is not None and f"date: {date}" in md, f"a/{date}.md exists for this date")

manifest, err = load("data/editions.json")
dates = [e.get("date") for e in manifest or []]
check(date in dates, "data/editions.json lists the edition", err)
check(dates == sorted(dates) and len(dates) == len(set(dates)),
      "data/editions.json is sorted with no duplicate dates")

archive = read("archive.html") or ""
check(f"/a/{date}.html" in archive, "archive.html links the edition")

feed = read("feed.xml") or ""
try:
    xml.dom.minidom.parseString(feed.encode("utf-8"))
    feed_ok = True
    err = ""
except Exception as exc:  # malformed feed
    feed_ok, err = False, str(exc)
check(feed_ok, "feed.xml is well-formed XML", err)
check(f"/audio/{date}.mp3" in feed, "feed.xml has the edition's audio enclosure")

if dates and date == max(dates):
    index = read("index.html") or ""
    check(f"{date}</title>" in index, "index.html is this edition (it is the newest)")
    brief, err = load("brief.json")
    check(bool(brief) and brief.get("date") == date and bool(brief.get("audio")),
          "brief.json is this edition and carries the audio link", err)

claims, err = load("claims.json")
entries = (claims or {}).get("claims") or []
check(claims is not None, "claims.json is valid JSON", err)
check(any(c.get("edition") == date for c in entries), "claims.json has a claim for this edition")

print(f"RESULT: {'FAILED' if fails else 'OK'} ({fails} failure(s) for {date})")
sys.exit(1 if fails else 0)
PY
