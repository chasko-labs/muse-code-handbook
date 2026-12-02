# 2026-12-02 — muse harness split: kiro repo holds kiro config, handbook holds muse config

## context

muse config lived as `muse/` inside haunting-kiro-cli, the kiro repo, linked live into `~/.config/muse`. every muse agent listed `bash_input` instead of `bash`, so no muse agent could run a check, own git, or record a review. the kiro floor also denied agents authoring anything touching the review records, including the repair.

## symptom

- `muse/sync` drift: live `~/.config/muse` mixes real files, 30 skill links, and 11 symlinks into `~/.kiro/muse`
- kiro-side `git branch -D` deny plus a `prune-merged` that only handles merged prs left a never-merged redundant branch with no sanctioned cleanup path; the owning agent parked a destructive one-liner in the human inbox on an unproved "loses nothing" claim
- test fixtures that push to a local `main` trip the floor `push-main` deny at the tool-call layer (it cannot tell a scratch file:// remote from origin), so fixture pushes live inside scripts, never as bare tool commands

## root cause

one repo dictated two runtimes. kiro rules (`agents/core/build-lead.md` deny list, `permissions.yaml`, floor.sh, `merge-reviewed`, `prune-merged`) are kiro's; muse agents, settings, and retention are muse's. sharing a home forced each side's guardrails onto the other.

## change

- muse home is chasko-labs/muse-code-handbook: `muse/` (agents with the `bash` tool, always-on contributor mode, staged-only formatter), `bin/` (`prune-contained`, `muse-sessions-prune`), `tests/`, `docs/proposals/muse-review-record.md`
- kiro side keeps `hooks/floor.sh`, `agents/core/*`, `bin/merge-reviewed`, `bin/prune-merged`. no muse edits there.
- `bin/prune-contained` deletes a local branch only on proof: every commit reachable from an origin ref, or every unique patch already in `origin/main` per `git cherry`. a bare "is in main" never counts.
- the review-record writer ships as a proposal for person promotion: agents execute it, never author it.

## evidence

- `tests/test-prune-contained.sh`: 12 checks (pushed, squash-merged, unique, current-branch, missing, main cases)
- `tests/test-muse-sessions-prune.sh`: 12 checks, reclaimed 174 MB of 30-day-stale session caches on first apply
- `tests/test-floor-equivalence.sh` plus `docs/proposals/floor-review-read.md` stay with the kiro repo change they belong to
