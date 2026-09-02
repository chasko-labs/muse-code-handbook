# Runbook — skills cleanup

Repeatable checks for Muse skill hygiene.

## list

```bash
muse skills list --source all 2>&1 | cat
# check Diagnostics at bottom
```

## diagnose shadows

```bash
ls -1 .agents/skills ~/.agents/skills ~/.claude/skills 2>&1
ls -i .agents/skills/amazon-bedrock/SKILL.md ~/.agents/skills/amazon-bedrock/SKILL.md 2>&1
# same inode => $HOME is workspace, self-shadow expected
realpath ~/.agents; realpath .agents 2>&1  # both → $HOME/.agents when workspace is $HOME
diff -qr .agents/skills ~/.claude/skills 2>&1 | head
```

## fix missing frontmatter

```bash
head -5 ~/.claude/skills/<skill>/SKILL.md
# must start with:
# ---
# name: <skill>
# description: ...
# version: 1
# ---
```

## dedupe (safe)

```bash
# keep .agents/skills canonical, remove dupes from .claude/skills
ls ~/.claude/skills
rm -rf ~/.claude/skills/<skill>  # one per shadowed skill, keep vitals etc.
muse skills list --source all 2>&1 | tail
```

Do **not** `rm -rf ~/.agents/skills/*` when workspace is `$HOME` — that's the same dir as `.agents/skills`.

## zero-shadow option

Move Muse workspace out of `$HOME`:

```bash
mkdir -p ~/code/my-project
cd ~/code/my-project
# .agents/skills here is distinct from ~/.agents/skills
```

Or symlink:

```bash
rm -rf ~/.claude/skills/amazon-bedrock  # etc.
ln -s ~/.agents/skills/amazon-bedrock ~/.claude/skills/amazon-bedrock
```
