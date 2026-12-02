# runbook — live cutover to the handbook muse home

moves live `~/.config/muse` off the `~/.kiro/muse` symlinks and onto the handbook source clone. run once, in order. nothing here deletes: the old links stay until the phase-4 gate clears.

## 1. source clone

```bash
git clone git@github.com:chasko-labs/muse-code-handbook.git ~/.local/share/muse/home
```

if the clone already exists, update it instead, clean tree required:

```bash
git -C ~/.local/share/muse/home pull --ff-only
```

## 2. apply

```bash
bash ~/.local/share/muse/home/bin/muse-sync --apply
```

backs up every replaced live file under `~/.local/state/muse-core/muse-backups/<utc-stamp>/` first. refuses when the source clone has uncommitted tracked changes.

## 3. restart and verify

restart muse, then in a fresh session:

```bash
muse skills list
jq -r .contributor_mode_enabled ~/.config/muse/settings.json
test ! -L ~/.config/muse/settings.json && echo settings-is-copy
```

expect: skills list loads with no errors, `true`, `settings-is-copy`.

## 4. rollback

copy the stamped backup back over `~/.config/muse`, restart muse. the old `~/.kiro/muse` links are untouched by this runbook, so rollback is a file copy plus a restart.
