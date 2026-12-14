# AGENTS.md — rtk

Owns the shared RTK (`rtk`) installation, configuration, pipeline, and custom
filters for this machine. The product is `task install:core`: it must stay
idempotent, back up existing files before overwriting, and validate every rule
before trusting or applying.

## Rules

- **Idempotent.** Running `task install` twice changes nothing the second time.
  Every step carries a `status:` check; `scripts/install-config.py` backs up any
  modified file in `~/.config/rtk/` before replacing it.
- **Single version pin.** `RTK_VERSION` in `Taskfile.yml` is the fleet pin;
  `antigravity`, `claude`, and `opencode` delegate `install:rtk` here.
- **Verify before trusting.** Every custom filter in `config/filters.toml` must
  keep inline `[[tests.<name>]]` examples and pass `scripts/selftest.sh` before
  running `rtk trust --yes`.
- **Preserve editor fidelity.** Keep `strip-line-numbers`, `json-reads`, and
  `hook.after_tool.mcp` disabled so `Edit`, `codegraph_explore`, and `ctx_*`
  tools never lose exact file line numbers or JSON keys.
- **No secrets.** No API keys, tokens, or `upstream` secrets in `config/`.
- **Nothing is committed or pushed** unless the owner asks.

## Checks

```bash
task lint     # TOML parse, py_compile, bash -n
task test     # rtk verify + isolated throwaway-HOME selftest.sh
task check    # read-only state report
task docs     # docs_lint.py over docs/
```

Every change to what `task install` writes needs a `CHANGELOG.md` entry.
