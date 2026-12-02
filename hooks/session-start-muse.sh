#!/usr/bin/env bash
# session-start-muse.sh: SessionStart hook for muse top-level agents. port of the kiro session-start.sh.
# stdout becomes session context.
# 1. prints projects/<slug>.md for the git repo of the session cwd (slug from projects/index.tsv: remote url, then dir basename)
# 2. one-line warnings: the repo carries .kiro/agents or .kiro/AGENTS.md (workspace shadowing of the global config)
# 3. keeps the muse home current via bin/muse-self-update (pulls when on main, clean and behind, else a warning line)
# never blocks: always exit 0. facts are capped at 4000 bytes (about 1000 tokens).
# env: MUSE_SRC_DIR (default: the repo this hook lives in)
set -uo pipefail
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
KH="${MUSE_SRC_DIR:-$HERE}"
EVENT=""
[ -t 0 ] || EVENT="$(timeout 2 cat 2>/dev/null || true)"
CWD="$(jq -r '.cwd // empty' <<<"$EVENT" 2>/dev/null || true)"
[ -n "$CWD" ] && [ -d "$CWD" ] || CWD="$PWD"

ROOT="$(git -C "$CWD" rev-parse --show-toplevel 2>/dev/null || echo "$CWD")"
# main checkout dir of a linked worktree, for the basename fallback
COMMON="$(git -C "$CWD" rev-parse --path-format=absolute --git-common-dir 2>/dev/null || true)"
MAIN_DIR="$ROOT"
[ -n "$COMMON" ] && [ "$(basename "$COMMON")" = .git ] && MAIN_DIR="$(dirname "$COMMON")"

norm() { # git remote url -> github.com/owner/repo, lowercase
	local u="$1"
	u="${u#*://}"
	u="${u#*@}"
	u="${u/:/\/}"
	u="${u%.git}"
	u="${u%/}"
	printf '%s' "${u,,}"
}
lookup() { awk -F'\t' -v k="$2" -v kind="$1" '$1==kind && $2==k {print $3; exit}' "$KH/projects/index.tsv" 2>/dev/null; }

SLUG=""
URL="$(git -C "$ROOT" remote get-url origin 2>/dev/null || true)"
[ -z "$URL" ] || SLUG="$(lookup remote "$(norm "$URL")")"
[ -n "$SLUG" ] || SLUG="$(lookup dir "$(basename "$MAIN_DIR" | tr '[:upper:]' '[:lower:]')")"
[ -n "$SLUG" ] || SLUG="$(lookup dir "$(basename "$ROOT" | tr '[:upper:]' '[:lower:]')")"
if [ -n "$SLUG" ] && [ -f "$KH/projects/$SLUG.md" ]; then
	printf '[project facts: %s]\n' "$SLUG"
	head -c 4000 "$KH/projects/$SLUG.md"
	echo
fi

KH_REAL="$(cd "$KH" 2>/dev/null && pwd -P || echo "$KH")"
ROOT_REAL="$(cd "$ROOT" 2>/dev/null && pwd -P || echo "$ROOT")"
if [ "$ROOT_REAL" != "$KH_REAL" ]; then
	for p in .kiro/agents .kiro/AGENTS.md; do
		if [ -f "$ROOT/$p" ] || { [ -d "$ROOT/$p" ] && [ -n "$(ls -A "$ROOT/$p" 2>/dev/null)" ]; }; then
			echo "WARNING: $ROOT/$p shadows the global kiro config. all agents, skills and facts live in $KH. remove it from this repo (git rm -r $p)"
		fi
	done
fi
"$KH/bin/muse-self-update" 2>/dev/null || true
exit 0
