+-[ muse-code-handbook ]-------------------------------+
| field notes for muse spark glimmer and muse code |
+------------------------------------------------------+

field notes for muse spark glimmer local delegate and muse code cli — setup skills hygiene mcp fleet and operational lessons from rocm-aibox

public phi-redacted mirror of local runbook — private ops stays in heraldstack and secure-access repos

## document control

| field          | value                                                     |
| -------------- | --------------------------------------------------------- |
| doc id         | hs-muse-handbook-readme                                   |
| version        | 0.2.0                                                     |
| owner          | bryanchasko + heraldstack                                 |
| classification | public — phi redacted                                     |
| last reviewed  | 2026-09-02                                                |
| review cycle   | 30 days                                                   |
| canonical      | https://github.com/chasko-labs/muse-code-handbook         |
| compliance     | heraldstack STYLE_GUIDE.md + iso 9001 doc control pattern |

## compliance — read this first

this repo ships under heraldstack writing and naming standards from day one — iso doc control lives at the top so every later lesson builds on it

- writing — [heraldstack style guide](docs/compliance/writing-standards.md) mirrors `heraldstack-mcp/STYLE_GUIDE.md` — ascii headers lowercase plain ascii future-facing tense no banned words
- naming — [naming conventions](docs/compliance/naming-conventions.md) mirrors `heraldstack/docs/adr/0002-slug-standard-hs-prefix.md` — `hs-<collective>-<tier>-<persona>-<role>` and file slug rules
- doc control — [iso document control](docs/compliance/iso-document-control.md) — id version owner classification review cycle and phi redaction gate
- no github actions — blocked by global pre-commit hook — ci lives on aws codebuild per heraldstack policy

before publishing any lesson run `rg -n "946179|AKIA|arn:aws" docs/` — must be clean

## what this is

- muse spark — hosted model `muse-spark-1.2-contributor` via `~/.config/muse/settings.json` (`provider=meta`)
- glimmer — local 30b delegate at `http://127.0.0.1:8181/v1` supervised by `heraldstack-firecracker/muse-code/glimmer/glimmer_supervisor.py` — cold-start ~8s idle teardown 300s shares `gpu_lock` with fc-pool
- muse code cli — `~/.local/bin/muse` launcher skills in `.agents/skills` mcp bridges in `heraldstack-mcp/launchers`

## quick links

- [compliance — iso doc control](docs/compliance/iso-document-control.md)
- [compliance — naming conventions](docs/compliance/naming-conventions.md)
- [compliance — writing standards](docs/compliance/writing-standards.md)
- [architecture — muse spark + glimmer](docs/architecture/muse-spark-glimmer.md)
- [architecture — mcp fleet](docs/architecture/mcp-fleet.md)
- [lesson — 2026-09-02 skills hygiene](docs/lessons/2026-09-02-skills-hygiene.md)
- [runbook — skills cleanup](docs/runbooks/skills-cleanup.md)

## repo layout

```
docs/
  compliance/     # iso doc control naming writing — read first
  architecture/   # spark glimmer mcp host layout
  lessons/        # dated field notes — YYYY-MM-DD-slug.md
  runbooks/       # repeatable checklists
```

## local paths — rocm-aibox

| what               | path                                                                                 |
| ------------------ | ------------------------------------------------------------------------------------ |
| muse binary        | `~/.local/bin/muse`                                                                  |
| settings           | `~/.config/muse/settings.json`                                                       |
| skills project     | `.agents/skills` — workspace root                                                    |
| skills personal    | `~/.agents/skills` — same dir as above when workspace is `$HOME`                     |
| skills claude      | `~/.claude/skills`                                                                   |
| workshop kb        | `~/.config/muse/knowledge/braket-workshop/`                                          |
| session memory     | `~/.kiro/session-memory/muse-code-orchestrator.md`                                   |
| glimmer supervisor | `~/code/heraldstack/heraldstack-firecracker/muse-code/glimmer/glimmer_supervisor.py` |
| mcp launchers      | `~/code/heraldstack/heraldstack-mcp/launchers/`                                      |

## visibility

public — no phi no secrets no account numbers no ssns — account ids shown as `<redacted>` — secrets live in aws ssm `/heraldstack/shared/*` never on disk

## contributing

lessons are dated `YYYY-MM-DD-slug.md` with context symptom root cause fix verification takeaway — one lesson per change — reference `muse skills list --source all` output for skills claims — every doc carries a control block at top

## license

mit — see `LICENSE`
