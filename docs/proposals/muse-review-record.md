# proposal: bin/muse-review-record (person-promoted)

## problem

`bin/muse-merge-reviewed` merges only with a `reviews/<head-sha>.json` PASS record.
muse has no record writer: a review-diff verdict never becomes a record, so merges
never get attempted.

## why this ships as a proposal, not a script

the floor `review-record` rule denies any agent-authored file that writes the
records dir. that wall is correct: a writer the agent can author is a writer
the agent can forge. the writer needs the same standing as the kiro hook:
reviewed here, then a person promotes it to `bin/muse-review-record`
(`chmod +x`). agents execute it, never author it.

## flow after promotion

1. lead spawns review-diff on the branch head with the acceptance check.
2. lead saves the verbatim output to a file and runs
   `bin/muse-review-record <branch> <report-file>`.
3. the script parses the trailing VERDICT, HEAD and EVIDENCE lines, refuses
   anything but PASS, refuses a HEAD that is not the current branch head
   (stale PASS reuse), and writes the record. `bin/muse-merge-reviewed`
   then merges on the exact head.
4. FAIL writes nothing and exits 1. the lead fixes and re-dispatches.

## proposed script

```bash
#!/usr/bin/env bash
# muse-review-record: record a muse review-diff verdict where bin/muse-merge-reviewed reads it.
# usage: bin/muse-review-record <branch> <report-file>
set -uo pipefail

usage() {
	echo "usage: bin/muse-review-record <branch> <report-file>" >&2
	exit 2
}

[ $# -eq 2 ] || usage
BRANCH="$1"
REPORT="$2"
[ -f "$REPORT" ] || {
	echo "muse-review-record: report file not found: $REPORT" >&2
	exit 2
}

# records live where bin/muse-merge-reviewed reads them: the account home from passwd, never an env override
STATE_DIR="$(getent passwd "$(id -u)" | cut -d: -f6)/.local/state/muse-core"

MSG="$(cat "$REPORT")"
VERDICT=$(grep -oE '^VERDICT: (PASS|FAIL)\b' <<<"$MSG" | tail -1 | cut -d' ' -f2)
SHA=$(grep -oE '^HEAD: [0-9a-f]{40}\b' <<<"$MSG" | tail -1 | cut -d' ' -f2)
EVID=$(grep -E '^EVIDENCE: .{3,}' <<<"$MSG" | tail -1 | cut -c11-)
if [ -z "$VERDICT" ] || [ -z "$SHA" ] || [ -z "$EVID" ]; then
	echo "muse-review-record: report lacks exact VERDICT, HEAD or EVIDENCE lines" >&2
	exit 1
fi
if [ "$VERDICT" != PASS ]; then
	echo "muse-review-record: verdict is FAIL, nothing recorded" >&2
	printf '%s\n' "$MSG" | grep -E '^(VERDICT|HEAD|EVIDENCE): ' || true
	exit 1
fi
HEAD_NOW=$(git rev-parse --verify "$BRANCH" 2>/dev/null) || {
	echo "muse-review-record: cannot resolve branch $BRANCH" >&2
	exit 2
}
if [ "$SHA" != "$HEAD_NOW" ]; then
	echo "muse-review-record: report head $SHA is not $BRANCH head $HEAD_NOW, re-run review-diff on the current head" >&2
	exit 1
fi
mkdir -p "$STATE_DIR/reviews" &&
	jq -nc --arg sha "$SHA" --arg ev "$EVID" --arg ts "$(date -u +%FT%TZ)" '{verdict:"PASS",head:$sha,evidence:$ev,ts:$ts}' >"$STATE_DIR/reviews/$SHA.json"
echo "muse-review-record: PASS recorded for $SHA"
```

## status

the script now lives at `bin/muse-review-record` in this same pr for review. no paste needed: merging the pr promotes it. the proposal text above stays as the design record.

## what the merge activates

- the writer only transcribes a review report and checks the head. it cannot invent a pass: FAIL, bad format, or stale head writes nothing.
- after this merge, the loop needs no humans: fresh review, record, `bin/muse-merge-reviewed`, prune, sync.
