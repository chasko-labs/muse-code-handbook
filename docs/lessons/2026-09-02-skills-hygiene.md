# 2026-09-02 — Skills hygiene: shadow dedup + vitals frontmatter

## context

`muse skills list --source all` reported 26 `skill-shadowed` + 1 `invalid-skill-package`:

```
project (13): amazon-bedrock, aws-billing-and-cost-management, aws-blocks, aws-cdk,
  aws-cloudformation, aws-containers, aws-messaging-and-streaming, aws-observability,
  aws-sdk-js-v3-usage, aws-sdk-python-usage, aws-sdk-swift-usage, aws-serverless,
  signing-in-to-aws  → .agents/skills
built-in (15): browser-app-delivery, create-plugin, create-skill, doctor, git,
  greenfield-project-scaffolding, grill, grill-and-record, import, manage-settings,
  plan, python-env, read-session, table-fit, taste
diagnostics:
  invalid-skill-package: .claude/skills/vitals/SKILL.md malformed (missing YAML frontmatter)
  skill-shadowed x26: each of 13 skills shadowed in both .claude/skills + $HOME/.agents/skills
```

## symptom

- `vitals` skill not loaded (malformed `SKILL.md`)
- Every project skill shadowed twice — noisy diagnostics, no functional breakage (project scope wins)

## root cause

1. **Vitals frontmatter missing** — file started with `# /vitals` instead of `---` YAML block. Muse requires `name`/`description`/`version` header.

2. **Duplicate skill trees** — same 13 AWS skills installed in three physical locations:
   - `.agents/skills` (project scope, workspace root `$HOME`) — canonical, active
   - `~/.agents/skills` (personal scope) — **same inode** as above when workspace is `$HOME` (`ls -i` confirms identical)
   - `~/.claude/skills` (Claude Code scope) — separate copy, 13 dupes + `vitals`

   Muse counts `~/.agents` and `.agents` as distinct scopes even when they resolve to the same directory (`$HOME` as workspace). So 13 skills × 2 lower-priority scopes = 26 shadow warnings. After removing `.claude` dupes, 13 self-shadows remain (expected quirk).

   ```bash
   ls -i .agents/skills/amazon-bedrock/SKILL.md ~/.agents/skills/amazon-bedrock/SKILL.md
   # 6954466  same file
   diff -qr .agents/skills ~/.agents/skills  # no diff
   diff -qr .agents/skills ~/.claude/skills  # only vitals differs
   ```

## fix

### 1. Fix vitals frontmatter

```diff
-# /vitals — System Health Dashboard
+---
+name: vitals
+description: System health dashboard — GPU temperature, RAM/disk usage, docker containers, ollama models, MCP service health
+version: 1
+---
+
+# /vitals — System Health Dashboard
```

File: `~/.claude/skills/vitals/SKILL.md` — now loads as `vitals project on`.

### 2. Dedupe `.claude/skills`

Removed 13 dupes, kept `vitals`:

```bash
rm -rf ~/.claude/skills/{amazon-bedrock,aws-billing-and-cost-management,aws-blocks,aws-cdk,aws-cloudformation,aws-containers,aws-messaging-and-streaming,aws-observability,aws-sdk-js-v3-usage,aws-sdk-python-usage,aws-sdk-swift-usage,aws-serverless,signing-in-to-aws}
ls ~/.claude/skills  # vitals
```

`~/.agents` self-shadow left intentionally — deleting it would delete the canonical `.agents/skills` (same dir).

## verification

```bash
muse skills list --source all 2>&1 | tail -n 20
# vitals  project  on  System health dashboard …  .claude/skills/vitals/SKILL.md   ← now present, no invalid
# Diagnostics: 13 skill-shadowed ($HOME/.agents/skills/*) — down from 26
```

Before: `invalid x1 + shadowed x26` → After: `shadowed x13` (self-shadow only). Vitals loads.

## takeaways

- **One canonical skill tree for Muse**: `.agents/skills` (which is `~/.agents/skills` when workspace is `$HOME`). Don't duplicate into `~/.claude/skills` unless Claude needs a separate lifecycle — and then expect shadows (harmless, project wins).
- **All `SKILL.md` need YAML frontmatter** — `muse` rejects without `---` block. Lint: `head -1 SKILL.md | grep -q "^---$" || echo "missing frontmatter"`.
- **Don't use `$HOME` as Muse workspace** if zero-shadow diagnostics matter — personal vs project will always collide. A dedicated workspace dir (`~/code/heraldstack` or `~/code/<project>`) avoids the self-shadow. Current `rocm-aibox` uses `$HOME` as workspace; accepted as known quirk.
- **Options considered**: delete `.claude` dupes (chosen), keep both (harmless), symlink `.claude/skills → .agents/skills` (single source, both CLIs share). Symlink left as future option if Claude needs the AWS skills.

## references

- Command: `muse skills list --source all`
- Files: `~/.claude/skills/vitals/SKILL.md`, `~/.agents/skills/*`, `.agents/skills/*`
- Inode check: `ls -i`, `realpath ~/.agents` == `/home/<user>/.agents` when workspace is `$HOME`
