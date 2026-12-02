#!/usr/bin/env bash
# test-muse-merge-reviewed: the merge gate takes a pr number and an optional --repo, refuses anything
# else before it calls gh, merges only on a PASS record for the exact head, and never merges on a
# stale or missing record
set -uo pipefail
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
T=$(mktemp -d)
trap 'rm -rf "$T"' EXIT
mkdir -p "$T/bin"
# stub gh records every call and reports no head sha, so an accepted call stops at "cannot read head sha"
printf '#!/usr/bin/env bash\necho "$*" >>"%s/gh.log"\n' "$T" >"$T/bin/gh"
chmod +x "$T/bin/gh"
# stub getent reports a scratch passwd home, so records land in the fixture
printf '#!/usr/bin/env bash\necho "u:x:%s:%s::%s:/bin/bash"\n' "$(id -u)" "$(id -g)" "$T/home" >"$T/bin/getent"
chmod +x "$T/bin/getent"
fail=0
run() {
	PATH="$T/bin:$PATH" "$HERE/bin/muse-merge-reviewed" "$@" >/dev/null 2>&1
}
for bad in "" "abc" "28 --admin" "28 --auto" "28 --repo" "28 --repo a/b --admin" "28 --repo a/b/c" "28 --repo a;b/c" "--admin 28"; do
	: >"$T/gh.log"
	# shellcheck disable=SC2086 # split on purpose: each case is an argument list
	run $bad
	rc=$?
	if [ "$rc" != 2 ] || [ -s "$T/gh.log" ]; then
		echo "FAIL '$bad' accepted (rc $rc, gh calls: $(cat "$T/gh.log"))"
		fail=1
	fi
done
sha=0123456789abcdef0123456789abcdef01234567
printf '#!/usr/bin/env bash\necho "$*" >>"%s/gh.log"\ncase "$*" in "pr view"*) echo %s ;; esac\n' "$T" "$sha" >"$T/bin/gh"
for good in "28" "28 --repo chasko-labs/muse-code-handbook"; do
	: >"$T/gh.log"
	# shellcheck disable=SC2086
	run $good
	rc=$?
	if [ "$rc" != 1 ] || ! grep -q '^pr view 28' "$T/gh.log"; then
		echo "FAIL '$good' rejected (rc $rc)"
		fail=1
	fi
	if grep -q '^pr merge' "$T/gh.log"; then
		echo "FAIL '$good' merged without a record"
		fail=1
	fi
done
# a PASS record for another sha does not count
mkdir -p "$T/home/.local/state/muse-core/reviews"
echo '{"verdict":"PASS","head":"ffffffffffffffffffffffffffffffffffffffff"}' >"$T/home/.local/state/muse-core/reviews/ffffffffffffffffffffffffffffffffffffffff.json"
: >"$T/gh.log"
run 28 >/dev/null 2>&1
if grep -q '^pr merge' "$T/gh.log"; then
	echo "FAIL a stale PASS record merged"
	fail=1
fi
# a PASS record for the exact head merges with a lease on that sha
echo "{\"verdict\":\"PASS\",\"head\":\"$sha\"}" >"$T/home/.local/state/muse-core/reviews/$sha.json"
: >"$T/gh.log"
run 28 >/dev/null 2>&1
if ! grep -q "^pr merge 28 --squash --match-head-commit $sha$" "$T/gh.log"; then
	echo "FAIL a PASS record for the head did not merge: $(cat "$T/gh.log")"
	fail=1
fi
[ "$fail" = 0 ] && echo "PASS muse-merge-reviewed (15 checks)"
exit "$fail"
