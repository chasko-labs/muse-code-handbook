#!/usr/bin/env bash
# test-muse-sessions-prune: dry run lists only stale caches, --apply removes them, live and fresh dirs stay
set -uo pipefail
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
T=$(mktemp -d)
trap 'rm -rf "$T"' EXIT
R="$T/sessions"
fail=0

old() {
	mkdir -p "$1"
	touch -d '40 days ago' "$1"
}
new() {
	mkdir -p "$1"
}

old "$R/2026/01/05"
new "$R/2026/12/02"
old "$R/.msp-view-g12/old-uuid"
new "$R/.msp-view-g12/new-uuid"
old "$R/.msp-view-g12/locked-uuid"
touch "$R/.msp-view-g12/locked-uuid/.session.lock"
touch -d '40 days ago' "$R/.msp-view-g12/locked-uuid"
old "$R/other"

out="$(MUSE_RETENTION_DAYS=30 bash "$HERE/bin/muse-sessions-prune" --days 30 "$R" 2>&1)"
rc=$?
if [ "$rc" != 0 ]; then
	echo "FAIL dry run rc $rc"
	fail=1
fi
for want in "2026/01/05" "old-uuid"; do
	if ! grep -q "would remove: .*$want" <<<"$out"; then
		echo "FAIL dry run missing $want"
		fail=1
	fi
done
for keep in "2026/12/02" "new-uuid" "locked-uuid"; do
	if grep -q "would remove: .*$keep" <<<"$out"; then
		echo "FAIL dry run lists fresh/live $keep as removable"
		fail=1
	fi
done
if ! grep -q "kept: .*locked-uuid (live lock present)" <<<"$out"; then
	echo "FAIL dry run does not report the lock keep"
	fail=1
fi
if grep -q "other" <<<"$out"; then
	echo "FAIL dry run touches unrelated dir"
	fail=1
fi
if [ ! -d "$R/2026/01/05" ]; then
	echo "FAIL dry run removed a dir"
	fail=1
fi

MUSE_RETENTION_DAYS=30 bash "$HERE/bin/muse-sessions-prune" --days 30 --apply "$R" >/dev/null 2>&1
if [ -e "$R/2026/01/05" ]; then
	echo "FAIL apply kept stale day dir"
	fail=1
fi
if [ -e "$R/.msp-view-g12/old-uuid" ]; then
	echo "FAIL apply kept stale view dir"
	fail=1
fi
if [ ! -d "$R/2026/12/02" ]; then
	echo "FAIL apply removed fresh day dir"
	fail=1
fi
if [ ! -d "$R/.msp-view-g12/new-uuid" ]; then
	echo "FAIL apply removed fresh view dir"
	fail=1
fi
if [ ! -d "$R/.msp-view-g12/locked-uuid" ]; then
	echo "FAIL apply removed locked view dir"
	fail=1
fi
if [ ! -d "$R/other" ]; then
	echo "FAIL apply removed unrelated dir"
	fail=1
fi

if bash "$HERE/bin/muse-sessions-prune" --days 0 "$R" >/dev/null 2>&1; then
	echo "FAIL --days 0 accepted"
	fail=1
fi
if ! bash "$HERE/bin/muse-sessions-prune" "$T/nonexistent" >/dev/null 2>&1; then
	echo "FAIL bad root is not a soft skip"
	fail=1
fi

if [ "$fail" = 0 ]; then
	echo "PASS muse-sessions-prune (12 checks)"
fi
exit "$fail"
