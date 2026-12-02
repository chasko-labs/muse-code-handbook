#!/usr/bin/env bash
# test-muse-sync.sh: bin/muse-sync reports diffs, exits 1 only on --check with a differing or missing live file or skill link,
# refuses to link without a matching source clone, refuses on dirty tracked source files, backs up before linking,
# is idempotent, never touches auth or trust files.
# covers the shared skill links (~/.kiro/skills), the agent links (muse/agents/*.md) and the launcher link (muse/mcp-filesystem-muse.sh).
# shellcheck disable=SC2015
set -uo pipefail
REPO="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
T="$(mktemp -d)"
trap 'rm -rf "$T"' EXIT
# every path the script can touch lives under this temp HOME
export HOME="$T/home"
mkdir -p "$HOME"
SYNC="$REPO/bin/muse-sync"
LIVE="$HOME/.config/muse"
SRCBASE="$HOME/.local/share/muse/home"
SRC="$SRCBASE/muse"
KSK="$HOME/.kiro/skills"
BK="$HOME/.local/state/muse-core/muse-backups"
fail=0
ok() { echo "PASS $*"; }
bad() {
	echo "FAIL $*"
	fail=1
}

# tracked files: settings.json as a real copy, the launcher, and every repo agent as links
TRACKED=(settings.json AGENTS.md approval-policy.json mcp-filesystem-muse.sh)
shopt -s nullglob
for a in "$REPO"/muse/agents/*.md; do TRACKED+=("agents/$(basename "$a")"); done
shopt -u nullglob
NTRACK=${#TRACKED[@]}
[ "$NTRACK" -ge 9 ] && ok "repo tracks $NTRACK files (4 config files and 5+ agents)" || bad "tracked count $NTRACK"

# a temp shared skills dir with two skills
for id in alpha beta; do
	mkdir -p "$KSK/$id"
	printf -- '---\nname: %s\ndescription: test skill\n---\n' "$id" >"$KSK/$id/SKILL.md"
done
NSK=2

copy_live() {
	mkdir -p "$LIVE/agents" "$LIVE/skills"
	for f in "${TRACKED[@]}"; do cp -p "$REPO/muse/$f" "$LIVE/$f"; done
	for id in alpha beta; do ln -sfn "$KSK/$id" "$LIVE/skills/$id"; done
}
copy_src() {
	mkdir -p "$SRC/agents"
	for f in "${TRACKED[@]}"; do cp -p "$REPO/muse/$f" "$SRC/$f"; done
}

# 1. repo copies are valid and the live config and skill links match them
copy_live
out="$(bash "$SYNC" --check)"
rc=$?
[ "$rc" = 0 ] && ok "check: identical live config and skill links exit 0" || bad "check identical rc=$rc: $out"
[ "$(grep -c '^same ' <<<"$out")" = "$((NTRACK + NSK))" ] && ok "check: same lines for every tracked file and skill" || bad "same lines: $out"

# 2. default mode reports a diff and exits 0 without writing
printf 'extra line\n' >>"$LIVE/AGENTS.md"
out="$(bash "$SYNC")"
rc=$?
[ "$rc" = 0 ] && ok "report: exits 0 with a diff" || bad "report rc=$rc"
grep -q '^differs  AGENTS.md' <<<"$out" && grep -q '^+extra line' <<<"$out" && ok "report: shows the diff" || bad "report diff: $out"
if [ ! -L "$LIVE/AGENTS.md" ] && [ "$(tail -n 1 "$LIVE/AGENTS.md")" = "extra line" ] && [ ! -e "$BK" ]; then
	ok "report: writes nothing"
else
	bad "report wrote state"
fi

# 3. check exits 1 on a differing file
bash "$SYNC" --check >/dev/null
[ $? = 1 ] && ok "check: differing file exits 1" || bad "check differing rc"
cp "$REPO/muse/AGENTS.md" "$LIVE/AGENTS.md"

# 4. check exits 1 on a missing file
rm -f "$LIVE/approval-policy.json"
out="$(bash "$SYNC" --check)"
rc=$?
[ "$rc" = 1 ] && grep -q '^missing  ' <<<"$out" && ok "check: missing file exits 1" || bad "missing rc=$rc: $out"
cp "$REPO/muse/approval-policy.json" "$LIVE/approval-policy.json"

# 4b. check exits 1 on a missing skill link, and reports it
rm -f "$LIVE/skills/beta"
out="$(bash "$SYNC" --check)"
rc=$?
[ "$rc" = 1 ] && grep -q '^missing  .*skills/beta' <<<"$out" && ok "check: missing skill link exits 1" || bad "missing skill rc=$rc: $out"
ln -sfn "$KSK/beta" "$LIVE/skills/beta"

# 5. apply refuses when the source clone has no matching copy, and changes nothing
printf 'extra line\n' >>"$LIVE/AGENTS.md"
bash "$SYNC" --apply >/dev/null 2>&1
rc=$?
[ "$rc" = 1 ] && ok "apply: missing source clone target exits 1" || bad "apply no target rc=$rc"
[ ! -L "$LIVE/AGENTS.md" ] && [ ! -e "$BK" ] && ok "apply: refusal links and backs up nothing" || bad "apply refusal changed state"

# 5b. apply refuses when the source copy exists but differs from the repo copy
copy_src
printf 'stale\n' >>"$SRC/settings.json"
bash "$SYNC" --apply >/dev/null 2>&1
rc=$?
[ "$rc" = 1 ] && [ ! -L "$LIVE/settings.json" ] && [ ! -e "$BK" ] && ok "apply: differing source copy refused, nothing changed" || bad "apply differing target rc=$rc"
rm -rf "$SRC"

# 5c. apply refuses when the source clone has uncommitted tracked changes, and changes nothing
copy_src
git -C "$SRCBASE" init -q
git -C "$SRCBASE" -c user.email=test@test -c user.name=test add muse/ >/dev/null
git -C "$SRCBASE" -c user.email=test@test -c user.name=test commit -qm init
printf 'dirty\n' >>"$SRC/settings.json"
bash "$SYNC" --apply >/dev/null 2>&1
rc=$?
[ "$rc" = 1 ] && [ ! -L "$LIVE/settings.json" ] && [ ! -e "$BK" ] && ok "apply: dirty source clone refused, nothing changed" || bad "apply dirty rc=$rc"
git -C "$SRCBASE" checkout -q -- muse/settings.json
bash "$SYNC" --apply >/dev/null 2>&1
rc=$?
[ "$rc" = 0 ] && [ ! -L "$LIVE/settings.json" ] && ok "apply: clean source clone proceeds" || bad "apply after clean rc=$rc"
rm -rf "$LIVE" "$BK"
mkdir -p "$LIVE"
copy_live
printf 'extra line\n' >>"$LIVE/AGENTS.md"

# 6. apply with a matching source clone backs up the differing file and links every tracked file
bash "$SYNC" --apply >/dev/null
rc=$?
[ "$rc" = 0 ] && ok "apply: exits 0" || bad "apply rc=$rc"
for f in "${TRACKED[@]}"; do
	if [ "$f" = settings.json ]; then
		[ -f "$LIVE/$f" ] && [ ! -L "$LIVE/$f" ] && cmp -s "$LIVE/$f" "$SRC/$f" || bad "apply: settings.json not a real copy"
	else
		[ -L "$LIVE/$f" ] && [ "$(readlink "$LIVE/$f")" = "$SRC/$f" ] || bad "apply: $f not linked"
	fi
done
shopt -s nullglob
agents_bk=("$BK"/AGENTS.md.*)
settings_bk=("$BK"/settings.json.*)
shopt -u nullglob
[ "${#agents_bk[@]}" = 1 ] && grep -q '^extra line$' "${agents_bk[0]}" && ok "apply: backup keeps the live content" || bad "apply: no backup of AGENTS.md"
[ "${#settings_bk[@]}" = 0 ] && [ ! -L "$LIVE/settings.json" ] && ok "apply: settings.json json-equal, kept as a real copy, no backup" || bad "apply: settings.json backup or link"

# 7. second apply and check are no-ops
out="$(bash "$SYNC" --apply)"
[ "$(grep -c '^linked   .*(already)' <<<"$out")" = "$((NTRACK + NSK - 1))" ] && grep -q '^copied   settings.json (already)' <<<"$out" && ok "apply: second run is a no-op" || bad "apply not idempotent: $out"

# 7b. muse rewriting settings.json with other whitespace stays same; a symlinked settings.json becomes a copy
jq -c . "$LIVE/settings.json" >"$LIVE/settings.json.tmp" && mv "$LIVE/settings.json.tmp" "$LIVE/settings.json"
bash "$SYNC" --check >/dev/null 2>&1 && ok "check: reformatted settings.json counts as same" || bad "check: reformatted settings.json"
rm -f "$LIVE/settings.json" && ln -s "$SRC/settings.json" "$LIVE/settings.json"
bash "$SYNC" --check >/dev/null 2>&1 && bad "check: symlinked settings.json passed" || ok "check: symlinked settings.json reported"
bash "$SYNC" --apply >/dev/null 2>&1
[ -f "$LIVE/settings.json" ] && [ ! -L "$LIVE/settings.json" ] && cmp -s "$LIVE/settings.json" "$SRC/settings.json" && ok "apply: symlinked settings.json replaced by a copy" || bad "apply: symlink not converted"
out="$(bash "$SYNC" --check)"
rc=$?
[ "$rc" = 0 ] && [ "$(grep -c '^same ' <<<"$out")" = "$((NTRACK + NSK))" ] && ok "check: linked files and skills count as same" || bad "check after apply rc=$rc: $out"

# 8. auth and trust files are never read, linked or backed up
printf 'SENTINEL-NOT-A-SECRET\n' >"$LIVE/auth.json"
printf 'SENTINEL-NOT-A-SECRET\n' >"$LIVE/trust.json"
bash "$SYNC" --apply >/dev/null
[ -f "$LIVE/auth.json" ] && [ ! -L "$LIVE/auth.json" ] && [ -f "$LIVE/trust.json" ] && [ ! -L "$LIVE/trust.json" ] &&
	ok "auth and trust files untouched" || bad "auth or trust touched"
shopt -s nullglob
secret_bk=("$BK"/auth* "$BK"/trust* "$BK"/meta*)
shopt -u nullglob
[ "${#secret_bk[@]}" = 0 ] && ok "no secret backups" || bad "secret backup written"

# 9. a settings.json without schema_version 1 blocks every mode
R="$T/repo"
mkdir -p "$R/bin" "$R/muse"
cp "$SYNC" "$R/bin/muse-sync"
for f in settings.json AGENTS.md approval-policy.json; do cp "$REPO/muse/$f" "$R/muse/$f"; done
jq '.schema_version = 2' "$REPO/muse/settings.json" >"$R/muse/settings.json"
bash "$R/bin/muse-sync" --check >/dev/null 2>&1
[ $? = 1 ] && ok "schema_version 2 blocks check" || bad "schema check not enforced"

# 10. bad usage exits 2
bash "$SYNC" --check --apply >/dev/null 2>&1
[ $? = 2 ] && ok "usage: two flags exit 2" || bad "usage two flags"
bash "$SYNC" --bogus >/dev/null 2>&1
[ $? = 2 ] && ok "usage: unknown flag exits 2" || bad "usage unknown flag"

# 11. fresh live dir: a real skill dir is skipped and kept, the other skills and every tracked file are linked
L2="$T/live2"
mkdir -p "$L2/skills/beta"
printf 'keep me\n' >"$L2/skills/beta/notes.txt"
out="$(MUSE_HOME="$L2" MUSE_BACKUP_DIR="$BK" bash "$SYNC" --check)"
rc=$?
[ "$rc" = 1 ] && grep -q '^skip     skills/beta' <<<"$out" && grep -q "^missing  $L2/skills/alpha" <<<"$out" &&
	ok "check: real skill dir is skipped, missing skill reported" || bad "fresh check rc=$rc: $out"
out="$(MUSE_HOME="$L2" MUSE_BACKUP_DIR="$BK" bash "$SYNC" --apply)"
rc=$?
[ "$rc" = 0 ] && ok "apply fresh: exits 0" || bad "apply fresh rc=$rc: $out"
[ -L "$L2/skills/alpha" ] && [ "$(readlink "$L2/skills/alpha")" = "$KSK/alpha" ] && ok "apply: skill alpha linked to the shared skills" || bad "alpha not linked"
[ -d "$L2/skills/beta" ] && [ ! -L "$L2/skills/beta" ] && [ "$(cat "$L2/skills/beta/notes.txt")" = "keep me" ] &&
	ok "apply: real skill dir beta kept intact" || bad "beta replaced"
shopt -s nullglob
beta_bk=("$BK"/skills__beta*)
shopt -u nullglob
[ "${#beta_bk[@]}" = 0 ] && ok "apply: no backup for real skill dir" || bad "beta backed up"
for a in "${TRACKED[@]}"; do
	case "$a" in agents/*) ;; *) continue ;; esac
	[ -L "$L2/$a" ] && [ "$(readlink "$L2/$a")" = "$SRC/$a" ] || bad "agent $a not linked"
done
[ -L "$L2/mcp-filesystem-muse.sh" ] && [ -x "$L2/mcp-filesystem-muse.sh" ] && cmp -s "$L2/mcp-filesystem-muse.sh" "$REPO/muse/mcp-filesystem-muse.sh" &&
	ok "launcher: linked, executable, byte equal to muse/" || bad "launcher link"
out="$(MUSE_HOME="$L2" MUSE_BACKUP_DIR="$BK" bash "$SYNC" --check)"
rc=$?
[ "$rc" = 0 ] && ok "check: fresh link set exits 0 with beta skipped" || bad "fresh recheck rc=$rc: $out"

# 12. a skill link pointing somewhere else is reported, then relinked with its old target backed up
ln -sfn "$T/elsewhere" "$L2/skills/alpha"
out="$(MUSE_HOME="$L2" MUSE_BACKUP_DIR="$BK" bash "$SYNC" --check)"
rc=$?
[ "$rc" = 1 ] && grep -q '^differs  skills/alpha' <<<"$out" && ok "check: stale skill link exits 1" || bad "stale skill check rc=$rc: $out"
MUSE_HOME="$L2" MUSE_BACKUP_DIR="$BK" bash "$SYNC" --apply >/dev/null
rc=$?
shopt -s nullglob
alpha_bk=("$BK"/skills__alpha.*.link)
shopt -u nullglob
[ "$rc" = 0 ] && [ "$(readlink "$L2/skills/alpha")" = "$KSK/alpha" ] && [ "${#alpha_bk[@]}" = 1 ] &&
	grep -qx "$T/elsewhere" "${alpha_bk[0]}" && ok "apply: stale skill link relinked, old target backed up" || bad "stale skill apply rc=$rc"

# 13. a missing agent in the source clone blocks apply, nothing is linked
L3="$T/live3"
rm -f "$SRC/agents/review-diff.md"
MUSE_HOME="$L3" MUSE_BACKUP_DIR="$BK" bash "$SYNC" --apply >/dev/null 2>&1
rc=$?
[ "$rc" = 1 ] && [ ! -e "$L3/settings.json" ] && [ ! -e "$L3/skills" ] && ok "apply: missing agent in source clone refuses, nothing linked" || bad "missing agent apply rc=$rc"
cp -p "$REPO/muse/agents/review-diff.md" "$SRC/agents/review-diff.md"
git -C "$SRCBASE" checkout -q -- muse/agents/review-diff.md 2>/dev/null || true

# 14. no skill under the shared skills dir blocks apply
K2="$T/kiro2"
mkdir -p "$K2/skills-unused/muse/agents"
for f in "${TRACKED[@]}"; do cp -p "$REPO/muse/$f" "$K2/skills-unused/muse/$f"; done
MUSE_SKILLS_SRC="$K2/empty-skills" MUSE_SRC_DIR="$K2/skills-unused" MUSE_HOME="$T/live4" MUSE_BACKUP_DIR="$BK" bash "$SYNC" --apply >/dev/null 2>&1
rc=$?
[ "$rc" = 1 ] && [ ! -e "$T/live4/settings.json" ] && ok "apply: no shared skills refuses" || bad "no skills apply rc=$rc"

# 15. every repo agent has yaml frontmatter with a description and a tools list
for a in "$REPO"/muse/agents/*.md; do
	name="$(basename "$a")"
	head -n 1 "$a" | grep -qx -- '---' && grep -q '^description: ' "$a" && grep -q '^tools:' "$a" &&
		ok "agent $name: frontmatter with description and tools" || bad "agent $name frontmatter"
done

exit "$fail"
