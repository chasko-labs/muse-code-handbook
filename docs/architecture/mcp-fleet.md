# MCP fleet (muse config, 2026-09-02)

Wired in `~/.config/muse/settings.json` — stdio bridge launchers under `~/code/heraldstack/heraldstack-mcp/launchers/`:

| Server             | Bridge                                         | Notes                                                                                                                                                                                                                                                   |
| ------------------ | ---------------------------------------------- | ------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| `aws-mcp-readonly` | `mcp-proxy-for-aws` via `heraldstack-mcp`      | `call_aws` (read/describe/list/get only, 15k+ APIs), `run_script` (sandboxed Python), `search_documentation`, `get_regional_availability`. Profiles `bryanchasko-kiro` + `aerospaceug-admin` + `jitsi-video-hosting`, `us-east-1`. Read-only by design. |
| `valkey`           | `launchers/bridges/valkey-bridge.sh` → `:8110` | streamable HTTP, fc-pool `gpu_lock` + muse-code findings                                                                                                                                                                                                |
| `s3vectors`        | `launchers/bridges/s3vectors-bridge.sh`        | semantic vector store (cred wiring PR #86)                                                                                                                                                                                                              |
| `github`           | `launchers/core/github.sh`                     | gh-authenticated, `chasko-labs/*` + `BryanChasko/*`                                                                                                                                                                                                     |
| `context7`         | `launchers/bridges/context7-bridge.sh`         | live library docs                                                                                                                                                                                                                                       |
| `rocm-filesystem`  | `~/.config/muse/mcp-filesystem-muse.sh`        | filesystem access                                                                                                                                                                                                                                       |
| `docker-mcp`       | `launchers/utils/docker-mcp.sh`                | docker control                                                                                                                                                                                                                                          |

Transport discipline: bare-name stdio entries only. No `type:http`. Restart `muse` after changing `mcpServers`.

Mutations (enable Braket, create notebook, submit task) are **not ambient** — run by Bryan or via a deliberately-wired read-write server, never via `aws-mcp-readonly`.
