#!/usr/bin/env bash
# test-prune-contained: only fully backed-up local branches go, each with its proof; everything else stays
set -uo pipefail
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
T=$(mktemp -d)
trap 'rm -rf "$T"' EXIT
export GIT_AUTHOR_NAME=t GIT_AUTHOR_EMAIL=t@t GIT_COMMITTER_NAME=t GIT_COMMITTER_EMAIL=t@t
fail=0

git init -qb main --bare "$T/origin.git"
git clone "$T/origin.git" "$T/w" 2>/dev/null
cd "$T/w" || exit 1
git checkout -qb main
echo base >f.txt && git add f.txt && git commit -qm base && git push -q origin main
git checkout -qb feat-pushed && echo a >a.txt && git add a.txt && git commit -qm feat && git push -q origin feat-pushed && git checkout -q main
git checkout -qb feat-squashed && echo b >b.txt && git add b.txt && git commit -qm squashed-change && git checkout -q main
git checkout -qb feat-unique && echo c >c.txt && git add c.txt && git commit -qm unique-work && git checkout -q main
# same patch as feat-squashed lands on main under another hash (a squash merge does this)
git checkout -qb squash-tmp feat-squashed && git checkout -q main && git cherry-pick -n feat-squashed && git commit -qm squashed-landing && git push -q origin main && git branch -q -D squash-tmp

out=$(bash "$HERE/bin/prune-contained" feat-pushed feat-squashed feat-unique main nosuch 2>&1)
rc=$?
[ "$rc" = 0 ] || {
	echo "FAIL exit $rc"
	fail=1
}
echo "$out" | grep -q '^pruned feat-pushed (every commit reachable from origin)$' || {
	echo "FAIL pushed branch not pruned: $out"
	fail=1
}
[ -z "$(git branch --list feat-pushed)" ] || {
	echo "FAIL pushed branch still local"
	fail=1
}
git ls-remote --exit-code "$T/origin.git" refs/heads/feat-pushed >/dev/null 2>&1 || {
	echo "FAIL origin ref touched (local-only violated)"
	fail=1
}
echo "$out" | grep -q '^pruned feat-squashed (1 local-only commits, every patch already in origin/main)$' || {
	echo "FAIL squash-merged content not pruned: $out"
	fail=1
}
[ -z "$(git branch --list feat-squashed)" ] || {
	echo "FAIL squashed branch still local"
	fail=1
}
echo "$out" | grep -q '^kept feat-unique: commit .* is not on origin and its patch is not in origin/main$' || {
	echo "FAIL unique branch not kept with proof: $out"
	fail=1
}
[ -n "$(git branch --list feat-unique)" ] || {
	echo "FAIL unique branch deleted"
	fail=1
}
[ -n "$(git branch --list main)" ] || {
	echo "FAIL main touched"
	fail=1
}
echo "$out" | grep -q '^kept nosuch: no such branch here$' || {
	echo "FAIL missing branch reason: $out"
	fail=1
}

git checkout -q feat-unique
out=$(bash "$HERE/bin/prune-contained" feat-unique 2>&1)
echo "$out" | grep -q '^kept feat-unique: current branch here$' || {
	echo "FAIL current branch not guarded: $out"
	fail=1
}
[ -n "$(git branch --list feat-unique)" ] || {
	echo "FAIL current branch deleted"
	fail=1
}

if [ "$fail" = 0 ]; then
	echo "PASS prune-contained (12 checks)"
fi
exit "$fail"
