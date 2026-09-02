# muse-code-handbook

Field notes for **Muse Spark**, **Glimmer** (local delegate), and **Muse Code CLI** — setup, skills hygiene, MCP fleet, and operational lessons from `rocm-aibox`.

Public, PHI-redacted mirror of local runbook. Private ops detail stays in `heraldstack`/`secure-access` repos.

- **Muse Spark** — hosted model `muse-spark-1.2-contributor` via `~/.config/muse/settings.json` (`provider=meta`)
- **Glimmer** — local 30b delegate at `http://127.0.0.1:8181/v1`, supervised by `heraldstack-firecracker/muse-code/glimmer/glimmer_supervisor.py` (cold-start ~8s, idle 300s, shares `gpu_lock` with fc-pool)
- **Muse Code CLI** — `~/.local/bin/muse` → `muse-bin-<version>`, skills in `.agents/skills`, MCP bridges in `heraldstack-mcp/launchers`

## quick links

- [Architecture — Muse Spark + Glimmer](docs/architecture/muse-spark-glimmer.md)
- [MCP fleet](docs/architecture/mcp-fleet.md)
- [Skills hygiene — shadow dedup + vitals fix](docs/lessons/2026-09-02-skills-hygiene.md)
- [Runbook — skills list & cleanup](docs/runbooks/skills-cleanup.md)

## repo layout

```
docs/
  architecture/   # spark/glimmer/mcp, session memory, host layout
  lessons/        # dated field notes (what broke, what fixed, why)
  runbooks/       # repeatable checklists
```

## local paths (rocm-aibox)

| What               | Path                                                                                 |
| ------------------ | ------------------------------------------------------------------------------------ |
| Muse binary        | `~/.local/bin/muse`                                                                  |
| Settings           | `~/.config/muse/settings.json`                                                       |
| Skills (project)   | `.agents/skills` (workspace root)                                                    |
| Skills (personal)  | `~/.agents/skills` — same dir as above when workspace is `$HOME`                     |
| Skills (Claude)    | `~/.claude/skills`                                                                   |
| Workshop KB        | `~/.config/muse/knowledge/braket-workshop/`                                          |
| Session memory     | `~/.kiro/session-memory/muse-code-orchestrator.md`                                   |
| Glimmer supervisor | `~/code/heraldstack/heraldstack-firecracker/muse-code/glimmer/glimmer_supervisor.py` |
| MCP launchers      | `~/code/heraldstack/heraldstack-mcp/launchers/`                                      |

## visibility

Public repo — no PHI, no secrets, no account numbers, no SSNs. Account IDs shown as `<redacted>` or `chasko-labs` org. Secrets live in AWS SSM (`/heraldstack/shared/*`), never on disk. Before publishing a lesson, `rg -n "946179428633|AKIA|arn:aws" docs/` must be clean.

## contributing

Lessons are dated `YYYY-MM-DD-slug.md` with: Context → Symptom → Root cause → Fix → Verification → Takeaway. One lesson per change. Reference `muse skills list --source all` output for skills claims.

## license

MIT — see `LICENSE`
