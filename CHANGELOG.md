# Changelog

All notable changes to this repository. Format based on
[Keep a Changelog](https://keepachangelog.com/en/1.1.0/); versioning follows
[Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [Unreleased]

### Added

- Initial repository scaffold: `Taskfile.yml` pinning `RTK_VERSION` `v1.3.0`,
  `config/config.toml` (SQLite recall, telemetry off, `transparent_prefixes` for
  `mise exec --`, `mise x --`, `uv run`), `config/pipeline.toml` (`rtk:posthook`),
  `config/filters.toml` (`gofmt`, `rsk`, `codegraph-cli`, `pgrep`), idempotent
  `scripts/install-config.py`, `scripts/selftest.sh`, and `rsk` manifest.
