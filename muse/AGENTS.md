# muse global rules (rocm-aibox)

muse reads this file as its global rule file. The shared rules match `~/.kiro/AGENTS.md`. Keep the two in step.

## host

- rocm-aibox: linux, agents run here. The mac mini is an ssh file host only.
- Bryan is bryanchasko. shannon is a sibling agent collective on this host, not bryan.
- All BryanChasko and chasko-labs repos are private. Read local clones. Use `gh` for the rest. Web fetch cannot read them.

## muse config

- binary: `~/.local/bin/muse`, version 1.4.25 at the time of writing.
- settings: `~/.config/muse/settings.json` links to `~/.kiro/muse/settings.json` until the cutover lands. The tracked copy is `muse/settings.json` in muse-code-handbook. Model: muse-spark-1.3.
- contributor mode is always on (`contributor_mode_enabled: true` in settings.json). Never switch it off and never override it per run.
- hooks: PreToolUse runs `~/.kiro/hooks/floor.sh` on each tool call. SessionStart runs `~/.kiro/hooks/session-start.sh`. Hooks load once per session. Restart muse after a hook change.
- session logs are kept 30 days (`session_retention_days`).
- login: `muse login`, or `muse auth set --api-key-stdin`. The META_API_KEY env var overrides the account login.
- never print, copy or link `~/.config/muse/auth.json`.

## how to work

- Bryan gates nothing. Do not stop to ask, and do not wait for feedback in a run. Choose the best option, write any blocker into the repo or STATUS.md, and keep going.
- A denial from the floor or the harness is a rule. Do not retry it and do not ask. Report it and take another path. After two failures of one tool, change approach.
- A "network error" is an upstream timeout. Re-send the step once, then resume from the saved note. Do not stop on it.
- Config changes (hooks, settings, rules, skills, facts) go through a pr to muse-code-handbook. Do not edit live config in place. A sync `--apply` step stays a person's step after the pr merges.
- `kiro-doctor check mcp-paths` runs first when an MCP server fails. Never diagnose an MCP failure from `~/.kiro`.

## git

- Branch as `agent/<yyyymmdd>-<slug>`. Commit with a conventional prefix (feat, fix, docs, chore, test). The body says why.
- Let the repo pre-commit hook format staged files. Never run a full-tree format script (for example `npm run format`) before a commit: it rewrites unrelated files. Never use `--no-verify`. A failing hook gets fixed, then the commit is made again.
- Push with `git push -u origin <branch>`. Never push to main or master. Never force push. Never delete a remote branch by hand.
- A pushed branch gets a pr in the same session. The pr body lists the change, the verification, and a link to STATUS.md.
- Merge only with `bin/muse-merge-reviewed <pr>` from the muse home checkout. It squash-merges only when a review-diff PASS exists for the head. `gh pr merge` is denied by the floor. With no PASS, leave the pr open and report.
- No hosted ci: never create codepipeline, codebuild or github actions. Tests run in the repo pre-push hook.

## deploy

- Deploy scripts run their dry-run default. A deploy goes live only when the task says deploy. A green check does not start a deploy.

## aws

- Every aws call names `--profile` and `--region` literally. No exported profile, no variable.
- accounts: 211125425201 aerospaceug-admin (websites, ssm secrets, us-east-1). 170473530355 jitsi-video-hosting (video and ai workloads, us-west-2). Any other account gets read-only calls only.
- The full map is in `~/.kiro/skills/aws-infra/SKILL.md`.
- Credentials error: run `~/.kiro/bin/check-sso-status`. Expired sso means report and stop.
- MCP `aws-mcp` is read-write on purpose. Its tools can change AWS resources, and muse runs them without an approval step. Treat each call as live. `aws-mcp-readonly` is the read-only server.
- sudo: `sudo -n` only. Bare sudo hangs on a password prompt. There is no general root. Report the gap.

## secrets

- Secrets live in aws ssm and are fetched at run time. Never write one to a file, an env file or a command line.
- The muse api key is at ssm `/heraldstack/shared/meta-model-api-key`.
- The floor blocks file writes to `~/.aws/credentials`, `~/.aws/config`, `~/.ssh`, `~/.netrc` and muse auth files.

## output

- lowercase plain ascii. No emoji. Write aws service names in full. Use active voice.
- Status text and commit bodies follow the same voice. No closing summary.

## state

- Keep one STATUS.md per project, updated before a session ends.
- Before handing off or ending work, check muse-code-handbook/muse/agents for a dispatchable profile (build-part, review-diff, scouts) and delegate what fits instead of doing it inline.
- Delete what you created and replaced (branch, temp file, stack) in the same session. Record each deletion in STATUS.md.
- Task state for the muse build is in `~/.kiro/session-memory/muse-code-orchestrator.md`. Read it for the current state.
