#!/usr/bin/env bash
# floor-muse.sh: PreToolUse deny for muse. port of the kiro floor.sh: hosted ci, bare sudo, aws without literal profile
# and region, docker login, terraform destroy without a fresh state backup, secrets in written files, credential files,
# pushes to main. reads tool input only, never an agent name, no carve-out list. fails closed (exit 2) on unparseable input.
# read-allow split: read tools (and read-only shell inspection like cat and ls) may inspect the review records dir;
# any write through any other tool stays denied below.
# exit 0 allow, exit 2 block with the reason on stderr. each block appends one line to denials.jsonl.
set -uo pipefail

STATE_DIR="${MUSE_CORE_STATE_DIR:-$HOME/.local/state/muse-core}"

deny() {
	local rule="$1" msg="$2" tool="${TOOL:-unknown}"
	mkdir -p "$STATE_DIR" 2>/dev/null &&
		printf '{"ts":"%s","tool":"%s","rule":"%s"}\n' "$(date -u +%FT%TZ)" "$tool" "$rule" >>"$STATE_DIR/denials.jsonl" 2>/dev/null
	echo "BLOCKED ($rule): $msg" >&2
	exit 2
}

EVENT=$(cat)
[ -n "$EVENT" ] || deny unparseable "empty hook input"
jq -e . >/dev/null 2>&1 <<<"$EVENT" || deny unparseable "hook input is not json"

TOOL=$(jq -r '.tool_name // "unknown"' <<<"$EVENT")
CMD=$(jq -r '.tool_input.command // .tool_input.cmd // empty' <<<"$EVENT")
TARGET=$(jq -r '.tool_input.path // .tool_input.file_path // empty' <<<"$EVENT")
EVENT_CWD=$(jq -r '.cwd // empty' <<<"$EVENT")
# tool names: kiro sends execute_bash and fs_write, muse sends bash, write_file and edit_file. every rule reads the
# fields, not the name, so a tool with an unknown name is still checked. muse fields: command (bash), path + content
# (write_file), path + find + replace (edit_file)
CONTENT=$(jq -r '[.tool_input.text, .tool_input.content, .tool_input.newStr, .tool_input.new_str, .tool_input.file_text, .tool_input.replace] | map(select(type == "string")) | join("\n")' <<<"$EVENT")

# secrets in written files: gitleaks default rules when installed, plus a small built-in set
if [ -n "$CONTENT" ]; then
	SECRET_RE='-----BEGIN [A-Z ]*PRIVATE KEY-----|(AKIA|ASIA)[A-Z2-7]{16}|gh[pousr]_[A-Za-z0-9]{36}|github_pat_[A-Za-z0-9_]{50,}|xox[abprs]-[A-Za-z0-9-]{20,}|sk-ant-[A-Za-z0-9_-]{30,}'
	if grep -qE -- "$SECRET_RE" <<<"$CONTENT"; then
		deny secret-in-file "the content to write matches a credential pattern. secrets live in ssm, fetched at run time"
	fi
	GL_CFG="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)/.gitleaks.toml"
	if command -v gitleaks >/dev/null 2>&1; then
		GL_ARGS=(stdin --no-banner --exit-code 1 --log-level error)
		[ -f "$GL_CFG" ] && GL_ARGS+=(--config "$GL_CFG")
		printf '%s\n' "$CONTENT" | gitleaks "${GL_ARGS[@]}" >/dev/null 2>&1 ||
			deny secret-in-file "gitleaks flags the content to write. secrets live in ssm, fetched at run time"
	fi
fi

# hosted ci through a file write
case "$TARGET" in
*/.github/workflows/* | .github/workflows/* | *buildspec*.yml | *buildspec*.yaml)
	deny hosted-ci "hosted ci is forbidden, see steering no-hosted-ci. validation runs in the local pre-push hook"
	;;
esac

# the live kiro home is a git clone updated by self-update. a tool write into it dirties it and stops updates.
# config changes go through a clone of haunting-kiro-cli and a pull request. run-time state goes in ~/.local/state/kiro-core
# shellcheck disable=SC2088  # literal ~ is message text and the path text agents send
LIVE_MSG="~/.kiro is the live config clone. edit a clone of haunting-kiro-cli on a branch and open a pr. run-time state goes in ~/.local/state/kiro-core"
# shellcheck disable=SC2088
case "$TARGET" in
"$HOME"/.kiro/* | "~/.kiro/"*)
	case "$TARGET" in "$HOME"/.kiro/sessions/* | "$HOME"/.kiro/crew/*) ;; *) deny live-kiro "$LIVE_MSG" ;; esac
	;;
esac
# review records are the merge gate (bin/merge-reviewed). only hooks/require-evidence.sh writes them, outside any tool call.
RV_MSG="review records are written only by the review-diff hook. dispatch core/review-diff on the head instead"
# the two path words the text checks look for: the state dir name and the records dir name
RV_A=kiro-core
RV_B=reviews
# read-allow split: read tools inspect the records dir freely (verdicts and evidence stay readable).
# tool names are harness-fixed, never agent-chosen. every other tool with a records-dir path stays denied.
is_read_tool() {
	case "$TOOL" in
	fs_read | read_file | read_text_file | read_multiple_files | read_media_file) return 0 ;;
	esac
	case "$TOOL" in *read_file | *read_text_file | *read_multiple_files | *read_media_file | *fs_read) return 0 ;; esac
	return 1
}
# muse review records live in the muse state dir. the promoted bin/muse-review-record writes them;
# agents execute it, never author it. reads inspect freely, writes stay denied.
MUSE_RV_MSG="review records are written only by the promoted record writer. dispatch review-diff on the head, then record it"
MUSE_RV_A=muse-core
MUSE_RV_B=reviews
# a lowered text both names the muse records dir and carries a write: a redirect, a file-mutation verb,
# an in-place edit, an open-for-write mode argument, or a writeFile call. a bare interpreter
# (python3 -c json.load) is a read and passes.
MUSE_WRITE='([>]|(^|[^a-z])(tee|cp|mv|ln|touch|install|rsync|dd|truncate|sponge|tar|bsdtar|zip|unzip|curl|wget)([[:space:]]|$|[(])|sed[[:space:]]+-i|jq[^|;&]*--?in-place)'
MUSE_OPENWRITE='\.write|writefile|,[[:space:]]*[wax]'
if [ -n "$TARGET" ]; then
	# shellcheck disable=SC2088 # a literal ~/ is the path text agents send
	case "$TARGET" in "~/"*) RT="$HOME/${TARGET#\~/}" ;; /*) RT="$TARGET" ;; *) RT="${EVENT_CWD:-$PWD}/$TARGET" ;; esac
	RT=$(realpath -m -- "$RT" 2>/dev/null || printf '%s' "$RT")
	if ! is_read_tool; then
		case "$RT" in */.local/state/kiro-core/reviews | */.local/state/kiro-core/reviews/*) deny review-record "$RV_MSG" ;; esac
	fi
	if ! is_read_tool; then
		case "$RT" in */.local/state/muse-core/reviews | */.local/state/muse-core/reviews/*) deny review-record "$MUSE_RV_MSG" ;; esac
	fi
	# credential files: written by a person (aws configure, ssm, muse login), never by an agent tool
	case "$RT" in
	*/.aws/credentials | */.aws/config | */.ssh/* | */.netrc | */.config/muse/auth.json | */.config/muse/meta-api-key)
		deny credential-file "credential files are not written by agents. secrets live in aws ssm, fetched at run time"
		;;
	esac
fi
# a script written by the file tool and run later: its body is scanned like a command
if [ -n "$CONTENT" ]; then
	RVC=$(printf '%s' "$CONTENT" | tr '[:upper:]' '[:lower:]' | tr -d "'\"\\\\")
	RVC_WRITE='([>]|(^|[^a-z])(tee|cp|mv|ln|touch|install|rsync|dd|truncate|sponge|tar|bsdtar|zip|unzip|curl|wget|open|python3?|perl|node|ruby|php)([[:space:]]|$|[(]))'
	# only a file that can run: a shebang or a script extension. docs that name the records dir stay writable
	IS_SCRIPT=0
	case "${TARGET,,}" in *.sh | *.bash | *.zsh | *.py | *.js | *.mjs | *.cjs | *.ts | *.rb | *.pl | *.php | *.mk | *makefile) IS_SCRIPT=1 ;; esac
	[[ "$RVC" == "#!"* ]] && IS_SCRIPT=1
	if [ "$IS_SCRIPT" = 1 ] && [[ "$RVC" == *"$RV_A"* && "$RVC" == *"$RV_B"* && "$RVC" =~ $RVC_WRITE ]]; then
		deny review-record "$RV_MSG"
	fi
	if [ "$IS_SCRIPT" = 1 ] && [[ "$RVC" == *"$MUSE_RV_A"* && "$RVC" == *"$MUSE_RV_B"* ]]; then
		if [[ "$RVC" =~ $MUSE_WRITE ]] || [[ "$RVC" =~ $MUSE_OPENWRITE ]]; then
			deny review-record "$MUSE_RV_MSG"
		fi
	fi
fi
[ -n "$CMD" ] || exit 0

# normalize: tabs and backslash-newlines to one space, lowercase
TEXT=$(printf '%s' "$CMD" | tr '\t' ' ' | sed -zE 's/\\\n/ /g' | tr -s ' ' | tr '[:upper:]' '[:lower:]')

# read-only mode (MUSE_RO=1, set in the hook command of read-only agents; KIRO_RO=1 still honored): no file
# mutation through the shell. permissions.rules cannot see redirects, so the floor closes that gap. writes to
# /dev/null and /tmp are fine.
if [ "${MUSE_RO:-${KIRO_RO:-0}}" = 1 ]; then
	STRIP=$(printf '%s' "$TEXT" | sed -E "s/'[^']*'//g; s/\"[^\"]*\"//g; s#[0-9]?>>? ?/dev/(null|stderr|stdout)##g; s#[0-9]?>&[0-9]##g; s#>>? ?/tmp/[^ ;|&]*##g")
	grep -qE '(^|[^<>=-])>>?' <<<"$STRIP" && deny read-only "this agent is read-only: shell redirect to a file"
	RO_RE='(^|[;&|(` ])(tee|touch|mkdir|rm|rmdir|mv|cp|ln|chmod|chown|truncate|dd|install|patch|rsync)( |$)'
	RO_RE="${RO_RE}|sed( -[a-z]+)* -i|perl( -[a-z]+)* -[a-z]*i|git (commit|push|add|checkout|switch|reset|rebase|merge|stash|tag|branch -[dm]|apply|am|cherry-pick|restore|clean)"
	RO_RE="${RO_RE}|gh (pr (create|merge|close|edit|comment|review)|issue (create|close|edit|comment)|release|repo (create|delete|edit))"
	RO_RE="${RO_RE}|(npm|pnpm|yarn|pip|pipx|cargo) (install|add|remove|uninstall|publish)|python3? -c .*open\\(.*['\"]w"
	grep -qE "$RO_RE" <<<"$TEXT" && deny read-only "this agent is read-only: command mutates files, git or github"
fi

# hosted ci through the aws cli. optional --flag value pairs may sit between service and verb
Q="[\"']?"
VAL="('[^']*'|\"[^\"]*\"|[^- ][^ ]*)"
OPTS="( --[^ ]+( ${VAL})?)*"
CI_RE="(codepipeline${Q}${OPTS} (create-|update-pipeline|start-pipeline-execution|put-webhook|register-webhook|retry-stage-execution)"
CI_RE="${CI_RE}|codebuild${Q}${OPTS} (create-|update-project|update-webhook|start-build|retry-build))"
if [[ "$TEXT" =~ $CI_RE ]]; then
	deny hosted-ci "hosted ci is forbidden. validation runs in the local pre-push hook"
fi
FILE_RE='(^|[;&|`(])[[:space:]]*(git +(add|commit)|tee|cat +>|cp|mv|touch)[^;&|]*(\.github/workflows/|buildspec[^ ]*\.ya?ml)'
if [[ "$TEXT" =~ $FILE_RE ]]; then
	deny hosted-ci "hosted ci files are forbidden"
fi

# bare sudo: a sudo word at a command position without -n hangs on a password prompt
SUDO_RE='(^|[;&|`(]|&&|\|\||\$\()[[:space:]]*(env [^;&|]*)?sudo([[:space:]]|$)'
REMAINING="$TEXT"
while [[ "$REMAINING" =~ $SUDO_RE ]]; do
	MATCHED="${BASH_REMATCH[0]}"
	REMAINING="${REMAINING#*"$MATCHED"}"
	if ! [[ "$REMAINING" =~ ^[[:space:]]*(-[a-z]*n[a-z]*|--non-interactive)([[:space:]]|$) ]]; then
		deny bare-sudo "sudo waits on a password prompt. use sudo -n, or report the gap"
	fi
done

# per-segment rules. quoted strings are blanked first so a commit message cannot trigger them
# shell writes into the live kiro home (redirect, tee, sed -i, cp, mv, rm, git commit there)
LK="(${HOME,,}|~|\\\$home)/\\.kiro/(bin|agents|hooks|skills|settings|projects|timers|tests|docs|readme|agents\\.md)"
if [[ "$TEXT" =~ (\>\>?|tee( -a)?|sed[[:space:]]+-i[^|;&]*|cp[[:space:]][^|;&]*|mv[[:space:]][^|;&]*|rm[[:space:]][^|;&]*)[[:space:]]*\"?$LK ]]; then
	deny live-kiro "$LIVE_MSG"
fi
# shell writes to review records: any command naming the records dir with a write verb or a redirect
# quotes are stripped first so rev''iews still reads as reviews. a cd into the state dir counts as naming it
RVT=$(printf '%s %s' "$TEXT" "${EVENT_CWD,,}" | tr -d "'\"\\\\" | sed -E 's#[0-9]?>>? ?/dev/(null|stderr|stdout)##g; s#[0-9]?>&[0-9]##g')
RV_WRITE='([>]|(^|[^a-z])(tee|cp|mv|ln|touch|install|rsync|dd|truncate|sponge|tar|bsdtar|zip|unzip|curl|wget|python3?|perl|node|ruby|php|jq[^|;&]*--?in-place)([[:space:]]|$)|sed[[:space:]]+-i)'
if [[ "$RVT" == *reviews* ]] && [[ "$RVT" == *kiro-core* ]] && [[ "$RVT" =~ $RV_WRITE ]]; then
	deny review-record "$RV_MSG"
fi
if [[ "$RVT" == *reviews* ]] && [[ "$RVT" == *muse-core* ]]; then
	if [[ "$RVT" =~ $MUSE_WRITE ]] || [[ "$RVT" =~ $MUSE_OPENWRITE ]]; then
		deny review-record "$MUSE_RV_MSG"
	fi
fi
# heredoc bodies are data (a script for a remote host, a file body, a pr body), not commands run here: drop them first
BODYLESS=$(printf '%s\n' "$TEXT" | awk '
	inh { if ($0 ~ "^[[:space:]]*" tag "[[:space:]]*$") inh = 0; next }
	{ print }
	match($0, /<<-?[[:space:]]*["\047]?[a-z_][a-z0-9_]*["\047]?/) {
		t = substr($0, RSTART, RLENGTH); sub(/^<<-?[[:space:]]*["\047]?/, "", t); sub(/["\047]$/, "", t); tag = t; inh = 1
	}')
# direct merges skip the review record. whitespace is already collapsed in TEXT, so gh  pr<tab>merge reads as gh pr merge.
# quoted strings are data (a commit message that says "gh pr merge" is fine) except a quoted single word ("gh"), and the
# string handed to a shell (bash -c, sh -lc, eval), which is checked as a command one level down
gh_merge_in() { # text
	local t="$1" lead cmd flag re m
	t=$(printf '%s' "$t" | tr '\n' ';' | sed -E "s/[\"']([a-z0-9_./=-]+)[\"']/\\1/g; s/\"[^\"]*\"/Q/g; s/'[^']*'/Q/g")
	lead='(^|[;&|(`{!]|&&|[|][|]|[$][(]|[[:space:]](then|do|else|eval))[[:space:]]*'
	lead="${lead}(([a-z_]+=[^ ]*[[:space:]]+)*([^ ;&|]*/)?(env|sudo|command|exec|eval|nice|nohup|time|timeout|xargs|watch|ssh)([[:space:]]+[^ ;&|]+)*[[:space:]]+)?"
	cmd='([a-z_]+=[^ ]*[[:space:]]+)*([^ ;&|]*/)?gh'
	flag='( -[^ ;&|]+( [^- ;&|][^ ;&|]*)?)*'
	re="${lead}${cmd}${flag} (pr${flag} merge( [^;&|]*)?|api [^;&|]*pulls/[^ /]+/merge[^;&|]*)"
	[[ "$t" =~ $re ]] || return 1
	m="${BASH_REMATCH[0]}"
	[[ "$m" =~ [[:space:]](--help|-h)([[:space:]]|$) ]] && return 1
	[[ "$m" == *" api "* ]] && ! [[ "$m" =~ (-x|--method)[[:space:]=]*put ]] && return 1
	return 0
}
GH_SHELL_RE="(^|[^a-z])((ba|z|da|k)?sh([[:space:]]+-[a-z]+)*[[:space:]]+-[a-z]*c|eval)[[:space:]]+([\"'])"
GH_HIT=0
gh_merge_in "$BODYLESS" && GH_HIT=1
# a heredoc, here-string or pipe fed to a shell (bash <<EOF, sh <<<"...", echo "..." | bash, ssh host bash) runs its text,
# so the text is checked with quotes removed instead of blanked. a pipe into "bash script.sh" feeds data, not a program,
# so only a runner with flags alone counts
GH_SH='(ba|z|da|k)?sh'
GH_SHELL_HD="(^|[;&|(]|&&)[[:space:]]*([a-z_]+=[^ ]*[[:space:]]+)*((env|ssh([[:space:]]+[^ ;&|]+)+)[[:space:]]+)?${GH_SH}([[:space:]]+-[^ ;&|]+)*[[:space:]]*(-[[:space:]]*)?<<|[|][[:space:]]*(ssh([[:space:]]+[^ ;&|]+)+[[:space:]]+)?${GH_SH}([[:space:]]+-[^ ;&|]+)*[[:space:]]*($|[;&|)])"
GH_RAW=$(printf '%s' "$TEXT" | tr -d "\"'")
GH_WORDS='(^|[^a-z0-9_])gh([^a-z0-9_][^;]*)?[^a-z0-9_]pr[^a-z0-9_]([^;]*[^a-z0-9_])?merge([^a-z0-9_]|$)'
[[ "$BODYLESS" =~ $GH_SHELL_HD ]] && { gh_merge_in "$GH_RAW" || [[ "$(printf '%s' "$GH_RAW" | tr '\n' ' ')" =~ $GH_WORDS ]]; } && GH_HIT=1
# an interpreter program (python3 -c, perl -e, node -e, a python3 heredoc) that starts a process and names gh, pr and merge
# in order. a program that only edits text naming the merge command (a docs edit) has no process call and passes
GH_INTERP="(^|[^a-z])(python3?|perl|ruby|node)([[:space:]]+-[^ ;&|]+)*([[:space:]]+-[a-z]*[ce]([[:space:]]|$)|[[:space:]]*(-[[:space:]]*)?<<)"
GH_EXEC='subprocess|os[.](system|popen|exec)|popen[(]|execsync|execfile|child_process|spawn[(]|system[(]'
GH_FLAT=$(printf '%s' "$TEXT" | tr '\n' ' ')
[[ "$BODYLESS" =~ $GH_INTERP ]] && [[ "$GH_FLAT" =~ $GH_EXEC ]] && [[ "$GH_FLAT" =~ $GH_WORDS ]] && GH_HIT=1
# a command run on another host (ssh host gh ..., ssh host 'gh ...') runs there with our gh login: ssh is a wrapper word
# in gh_merge_in, and the text is checked with quotes removed so a quoted remote command is read as a command
[[ "$BODYLESS" =~ (^|[^a-z0-9_-])ssh[[:space:]] ]] && gh_merge_in "$GH_RAW" && GH_HIT=1
# the same wrapper list with an absolute path (/usr/bin/ssh, /usr/bin/env) is matched in gh_merge_in through ([^ ]*/)?
# accepted gaps (deliberate evasion, not plain or common use): a raw http call to the merge api (curl -X PUT .../merge),
# a backslash or variable inside the word (m\erge, $w), a path built at run time. the wall is the merge-reviewed record
[[ "$BODYLESS" == *mergepullrequest* ]] && GH_HIT=1
# strings handed to a shell: take each quoted body after bash -c / eval and check it as a command
GH_REST="$BODYLESS"
while [ "$GH_HIT" = 0 ] && [[ "$GH_REST" =~ $GH_SHELL_RE ]]; do
	q="${BASH_REMATCH[5]}"
	GH_REST="${GH_REST#*"${BASH_REMATCH[0]}"}"
	gh_merge_in "${GH_REST%%"$q"*}" && GH_HIT=1
done
if [ "$GH_HIT" = 1 ]; then
	deny direct-merge "merge with ~/.kiro/bin/merge-reviewed <pr>, which needs a review-diff PASS on the head"
fi
# history-destroying pushes in short-flag clusters (-fu, -uf, -df) and the colon delete (git push origin :branch). globs in
# permissions.yaml cannot express a flag cluster, so the token check lives here
PUSH_RE='(^|[;&|(`{]|&&|[|][|])[[:space:]]*git([[:space:]]+-c[[:space:]]+[^ ]+|[[:space:]]+-C[[:space:]]+[^ ]+)*[[:space:]]+push([[:space:]]+[^ ;&|]+)*[[:space:]]+(-[a-z]*[fd][a-z]*|--force[^ ;&|]*|--delete|--mirror|:[^ ;&|]+|[+][^ ;&|]+)([[:space:]]|$|[;&|])'
if [[ "$(printf '%s' "$BODYLESS" | sed -E "s/\"[^\"]*\"/Q/g; s/'[^']*'/Q/g" | tr '\n' ';')" =~ $PUSH_RE ]]; then
	deny destructive-push "force, delete, mirror and +refspec pushes are off. push the branch plainly; prune-merged deletes merged branches"
fi
SEGS=$(printf '%s' "$BODYLESS" | sed -E "s/\"[^\"]*\"/Q/g; s/'[^']*'/Q/g" | sed -E 's/(\$\(|`|&&|\|\||[;&|(])/\n/g')
while IFS= read -r SEG; do
	SEG="${SEG#"${SEG%%[![:space:]]*}"}"
	while [[ "$SEG" =~ ^[a-z_][a-z0-9_]*=[^[:space:]]*[[:space:]]+ ]]; do SEG="${SEG#"${BASH_REMATCH[0]}"}"; done
	[ -n "$SEG" ] || continue
	if [[ "$SEG" =~ ^aws([[:space:]]|$) ]]; then
		AWS_OK_RE='^aws[[:space:]]+(sso|help|--version|--help|configure[[:space:]]+list)([[:space:]]|$)'
		PROFILE_RE='[[:space:]]--profile[[:space:]=]+[^$[:space:]-]'
		REGION_RE='[[:space:]]--region[[:space:]=]+[^$[:space:]-]'
		if ! [[ "$SEG" =~ $AWS_OK_RE ]]; then
			[[ "$SEG" =~ $PROFILE_RE ]] ||
				deny aws-profile "aws calls name --profile literally (e.g. --profile jitsi-video-hosting), not a variable. aws calls meant for a remote host go in a heredoc or a file"
			[[ "$SEG" =~ $REGION_RE ]] ||
				deny aws-region "aws calls name --region literally (e.g. --region us-west-2), not a variable. aws calls meant for a remote host go in a heredoc or a file"
		fi
	fi
	# pushes to main or master: work lands through an agent/ branch and a pr. TEXT is lowercased, so -C arrives as -c
	if [[ "$SEG" =~ ^git([[:space:]]+-c[[:space:]]+[^[:space:]]+)*[[:space:]]+push([[:space:]]|$) ]] &&
		[[ "$SEG" =~ [[:space:]:](refs/heads/)?(main|master)([[:space:]:]|$) ]]; then
		deny push-main "pushes to main are off. push an agent/ branch and open a pr. land it with ~/.kiro/bin/merge-reviewed"
	fi
	if [[ "$SEG" =~ ^docker[[:space:]]+login ]]; then
		deny docker-login "docker login writes a plaintext token to disk. pulls of public images need no login"
	fi
	if [[ "$SEG" =~ ^(terraform|tofu)([[:space:]]+-chdir=([^[:space:]]+))?[[:space:]]+(destroy|apply[[:space:]].*-destroy) ]]; then
		DIRS=("${EVENT_CWD:-.}" "$STATE_DIR/tfstate-backups")
		[ -n "${BASH_REMATCH[3]}" ] && DIRS+=("${BASH_REMATCH[3]}")
		FRESH=""
		for d in "${DIRS[@]}"; do
			[ -d "$d" ] || continue
			FRESH=$(find "$d" -maxdepth 2 -type f \( -name '*tfstate*backup*' -o -name '*backup*tfstate*' \) -mmin -10 2>/dev/null | head -1)
			[ -n "$FRESH" ] && break
		done
		[ -n "$FRESH" ] || deny terraform-destroy "no state backup under 10 minutes old. copy the state to a *.tfstate.backup file first"
	fi
done <<<"$SEGS"
exit 0
