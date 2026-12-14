# rtk

Shared RTK (`rtk`) setup for this machine: pinned binary, `~/.config/rtk/`
configuration, `rtk:posthook` pipeline, and custom TOML filters, consumed by the
sibling `antigravity`, `claude`, and `opencode` repositories.

## What it applies

| Piece | Source | Destination |
|---|---|---|
| RTK binary | `task install:bin` | `~/.local/bin/rtk` (`v1.3.0`, checksum-verified) |
| Config | `config/config.toml` | `~/.config/rtk/config.toml` |
| Pipeline | `config/pipeline.toml` | `~/.config/rtk/pipeline.toml` (`extends = ["rtk:posthook"]`) |
| Custom filters | `config/filters.toml` | `~/.config/rtk/filters.toml` (trusted via `rtk trust --yes`) |
| Agent hooks | `task install:agents` | OpenCode `plugins/rtk.ts`, Claude `PreToolUse`/`PostToolUse`, Antigravity `plugins/rtk/` |

```bash
task              # list the tasks
task check        # what is applied and what is missing (read-only)
task verify       # same check, exits 1 on gaps
task install      # install binary, configs, trust, pipeline check, and agent hooks
task install:core # install binary, configs, trust, and validate (no agent hooks)
task lint         # TOML parse, py_compile, bash -n
task test         # rtk verify + isolated selftest.sh
task docs         # frontmatter and link checks over docs/
```

## Notes

- **Pipeline (`rtk:posthook`):** runs `PreToolUse` command rewrites (`rtk:default`)
  plus `PostToolUse` compression (`term`, `lockfile`, `matches`, `web`) with full
  originals stored in SQLite for `rtk recall <hash>`. `strip-line-numbers` and
  `json-reads` stay disabled so `Edit` and `CodeGraph` retain exact line numbers
  and JSON keys.
- **Transparent prefixes:** `config.toml` strips `mise exec --`, `mise x --`, and
  `uv run` before matching RTK filters so wrapped `task`, `go`, and `pytest` calls
  still rewrite cleanly.
- **Custom filters (`config/filters.toml`):** adds compact filters for `gofmt`,
  `rsk`, `codegraph` CLI subcommands (excluding `serve`), and `pgrep`.
- **Agent coverage:** OpenCode and Claude Code support command rewriting and
  `PostToolUse` output compression (`Claude Code` registers both `PreToolUse` and
  `PostToolUse`). Antigravity is block-only in `rtk` and does not rewrite
  `run_command` arguments or replace `PostToolUse` output.
- **No `rtk-proxy`:** the local HTTP proxy daemon is omitted because it disables
  Claude Code Remote Control and does not compress OpenAI-dialect or OAuth
  providers (`opencode-go`, `google-ai-plan`).
