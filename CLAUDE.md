# CLAUDE.md

David's AI Daily Brief: a static site (Netlify, auto-deploys from `main`) at
https://davids-ai-brief.netlify.app. Each edition is a personal distillation of
one episode of The AI Daily Brief podcast, with an opposing view from Ed Zitron
and a spoken audio version. The Morning Rush (`rush/`) and the share prices
(`data/prices.json`) are separate jobs that also push to `main`; leave them alone.

## Ground rules

- Never report an edition as published until `scripts/wait_live.sh <date>` has
  exited 0 for it. Either it is built and verified live, or it is logged in
  `INCIDENTS.md` as not done. Never say something "follows shortly".
- Never invent or extrapolate a Zitron view. If he published nothing relevant,
  or his site could not be read, the edition says so (`{"match": false}`).
- UK English, plain prose, no hype, no emojis.

## Scripts

| Script | What it does |
| --- | --- |
| `scripts/find_missing.sh [--buildable]` | Lists dates in the last 14 days with no edition in the repo, oldest first. `--buildable` keeps only dates the podcast has published. |
| `python3 scripts/tts.py <date>` | Makes `audio/<date>.mp3` from `audio/scripts/<date>.txt`. |
| `python3 build.py <date>` | Builds the pages, archive, feed and manifest for one edition. |
| `scripts/test_local.sh <date>` | Local tests for one built edition. Must pass before committing. |
| `scripts/verify_live.sh <date>` | One cache-busted check of the live site: edition heading, Zitron section, audio link returning HTTP 200. Non-zero exit on any failure. |
| `scripts/wait_live.sh <date>` | Loops on `verify_live.sh` with backoff for up to 10 minutes. On failure it appends the failing output to `INCIDENTS.md` and exits 1. |
| `scripts/log_incident.sh "<summary>" [file]` | Appends an entry to `INCIDENTS.md` (output from the file or stdin). |
| `scripts/daily_run.sh` | The launchd entry point: syncs, checks for work, starts the headless run below, then re-verifies and logs anything left undone. |

## Headless runbook (daily run)

This is what `claude -p` follows when started by `scripts/daily_run.sh`. Nobody
is present: never ask a question, never wait for approval, never loop on a
failure beyond what a step allows.

Shell rules for every command, so nothing stalls on a permission check: run
from the repository root; one plain command per Bash call; no heredocs, no
`$( )` or backticks, no pipes into a shell; create and change files only with
the Write and Edit tools; commit messages are one line with a single `-m`.
Put fetched working files in `.work/` (git-ignored).

### 1. Sync

- `git status --short`. If it lists leftovers from an interrupted run:
  `git stash --include-untracked`.
- `git pull --rebase origin main`. If this fails, pipe the error into
  `scripts/log_incident.sh "Daily run could not sync with origin"` and stop.

### 2. Find the work

- `scripts/find_missing.sh --buildable` prints the dates to build, oldest
  first. Take at most 6. If it prints nothing, reply "nothing new" and stop.
  If it exits 3 (podcast feed unreadable), log an incident and stop.

### 3. For each missing date, oldest first

Do 3a to 3i for one date before starting the next. If a step fails beyond its
allowed retry, log an incident naming the date and the step with the failing
output, discard that date's uncommitted work with `git reset --hard HEAD` then
`git clean -fd`, and move on to the next date.

a. **Edition data.** `mkdir -p .work`, then
   `curl -sS -f -m 60 -A "davids-daily-brief/1.0" -o .work/e-<date>.json https://aidailybrief.ai/e/<date>.json`.
   Read it carefully: thesis, takes, every nugget. A 404 means the source is
   lagging: skip the date without logging an incident.

b. **Zitron counter-source.** Once per run:
   `curl -sS -m 60 -A "davids-daily-brief/1.0" -o .work/zitron-home.html https://www.wheresyoured.at/`
   and Read it (the home page lists recent posts with dates). Find the most
   recent post that is topically relevant to this edition's One Idea (often a
   few days old), fetch it the same way into `.work/` and Read it. Then write
   `zitron/<date>.json`:
   - Relevant post found: `{"match": true, "source_title", "source_url",
     "source_date": "YYYY-MM-DD", "same_day": <true if source_date equals the
     edition date>, "other_side", "truth_beneath"}`.
     - `other_side`: 2 to 4 sentences paraphrasing his actual argument against
       this edition's lead. Any quote under 15 words, attributed.
     - `truth_beneath`: 120 to 180 words. Name the single variable both men
       orbit; separate what both accept as fact, the empirical question that
       will resolve (and the observable that settles it), and the pure
       worldview residue; say what would have to be true for each to be
       vindicated, not who is right; say plainly that both are polemicists
       with incentives (NLW bullish and anti-doom, Zitron bubble-certain and
       anti-hype) and that the signal is where they agree despite opposite
       priors; end with the one thing to watch next.
   - Nothing relevant, or the site could not be read: `{"match": false}`.

c. **GP's Corner.** Write `notes/<date>.json` as
   `{"items": [{"title": "...", "body": "..."}]}`: 2 or 3 short notes for UK
   general practice and the NHS, reasoning from both positions where there is
   a contrast. Concrete; if there is little healthcare relevance, say so.

d. **Calibration ledger.** `claims.json` is large: never rewrite it. Read its
   last 15 lines first (the Edit tool refuses a file it has not read), then
   with the Edit tool append to the end of its `claims` array one falsifiable claim
   from NLW and, when match is true, one from Zitron, using the keys the
   existing entries use (`edition`, `side`, `claim`, `source_url`, `resolution`,
   `check_by`, `status` "open").

e. **Audio script.** Write `audio/scripts/<date>.txt`, 450 to 550 words. Open
   "David's AI brief for [weekday], the [spoken date]."; the One Idea; if
   match is true, a 2 to 3 sentence "Now, the other side..." passage; then the
   GP's Corner thoughts; close "That's the brief. Source, The AI Daily Brief."
   Flowing prose, figures expanded for speech, calm British register, no URLs.

f. **Audio.** `python3 scripts/tts.py <date>`, then `ls -l audio/<date>.mp3`.
   The file must be larger than 800000 bytes; if it is smaller or missing, run
   `tts.py` once more. An edition without working audio is not published:
   treat a second failure as a failed step.

g. **Build.** `python3 build.py <date>`.

h. **Local tests.** `scripts/test_local.sh <date>` must exit 0. If it fails,
   fix the cause once, rebuild and re-run. A second failure is a failed step.

i. **Commit.** `git add -A`, then
   `git commit -q -m "Edition <date>"`. Do not push yet.

### 4. Push to main

- `git push origin HEAD:main`. If it is rejected because `main` moved, run
  `git pull --rebase origin main` once and push again.
- `git ls-remote origin refs/heads/main` and `git rev-parse HEAD` must print
  the same hash. If they differ, the push failed whatever it said: log an
  incident with the push output and stop. Never open a pull request and never
  push another branch.

### 5. Verify live

- For each date committed in this run: `scripts/wait_live.sh <date>` (allow it
  11 minutes). Exit 0 means that edition is live and verified.
- Exit 1 means it is NOT done. The script has already appended the failing
  check output to `INCIDENTS.md`. Do not retry beyond the script's own loop.

### 6. Record incidents

- If `git status --short` shows `INCIDENTS.md` changed:
  `git add INCIDENTS.md`, `git commit -q -m "Incident log <today's date>"`,
  `git push origin HEAD:main`.

### 7. Report

One line per date: the date and title, Zitron counter-source yes or no (with
its date), and either "live and verified" or "NOT DONE: <step>, logged in
INCIDENTS.md". Never describe a date as published unless its `wait_live.sh`
exited 0.

## Other scheduled work on this repo

The cloud scheduled task "AI daily brief site (cloud)" (06:20 UK time), which
used to build editions, was disabled on 7 December 2026. The launchd run above
is now the only job that builds editions. If the cloud task is ever re-enabled,
the two are safe together: each starts from a fresh pull and only builds dates
still missing.
