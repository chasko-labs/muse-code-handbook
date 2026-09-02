# Muse Spark + Glimmer architecture (rocm-aibox, 2026-09-02)

## host

- `rocm-aibox` — Threadripper 1920X 24T, RX 6700 XT 12GB, 62GB RAM
- `mac-mini` (macOS, m-series) over ssh — Bryan's dev machine
- `rocm-aibox` is the execution host; `mac-mini` is the editor host

## Muse Spark (hosted)

- Provider `meta`, model `muse-spark-1.2-contributor` — set in `~/.config/muse/settings.json`
- Login: `muse login` (browser) or `muse auth set --api-key-stdin`; `META_API_KEY` env overrides; target SSM path `/heraldstack/shared/meta-model-api-key`
- Skills loaded per `settings.json` → `.agents/skills`, `~/.agents/skills`, built-ins, `~/.claude/skills`
- Knowledge context `braket-workshop` (id `f9c512b5`) — 108 rendered Braket docs under `~/.config/muse/knowledge/braket-workshop/`

## Glimmer (local delegate)

- Local OpenAI-compat endpoint `http://127.0.0.1:8181/v1`
- Supervisor: `~/code/heraldstack/heraldstack-firecracker/muse-code/glimmer/glimmer_supervisor.py`
- Model: bartowski Q4_K_M, `-ngl 13 -c 4096`
- Lifecycle: cold-start ~8s, idle teardown 300s
- GPU arbitration: acquires same `gpu_lock` key in Valkey as `fc-pool` (Firecracker pool)
- Valkey endpoints: `:16379` for `gpu_lock` coordination, `:8110` for MCP-facing Valkey

## Muse Code CLI

- Binary: `~/.local/bin/muse` (launcher) → `~/.local/bin/muse-bin-<version>` — on PATH via `~/.zshrc` + `~/.profile`
- Session logs: `${XDG_DATA_HOME:-$HOME/.local/share}/muse/sessions/YYYY/MM/DD/<id>/session.jsonl`
- Session memory (shared with Kiro): `~/.kiro/session-memory/muse-code-orchestrator.md`
- Workspace trust: trusted; project instructions in `.agents/` are eligible to load

## fc-pool context

- `~/code/heraldstack/heraldstack-firecracker/crates/fc-pool` — Rust microVM pool for stateless MCPs
- Serializes on `gpu_lock` — Glimmer is the on-demand local model that contends with fc-pool for the GPU

## collectives (sibling CLIs on same host)

| Collective    | CLI         | Repo                                         |
| ------------- | ----------- | -------------------------------------------- |
| haunting      | kiro-cli    | `BryanChasko/haunting-kiro-cli`              |
| shannon       | claude-code | `BryanChasko/shannon-claude-code-cli`        |
| gander        | goose-cli   | `BryanChasko/gander-goose-cli`               |
| splintercells | deepagents  | `BryanChasko/splintercells-deep-agents-cli`  |
| mujallad      | codex-cli   | `BryanChasko/mujallad-codex-cli`             |
| ibeji         | gemini-cli  | `BryanChasko/ibeji-gemini-cli`               |
| muse          | muse-code   | this repo (`chasko-labs/muse-code-handbook`) |

Each collective has its own `~/.<cli>/skills` and `~/.config/<cli>/` tree. Shadow warnings arise when the same skill is installed in multiple trees.

## SSN / PHI note

No PHI in this file. Paths are host-local; account numbers redacted.
