---
title: Skill-based improvements (audit 2026-12-27)
priority: p2
section: tech-debt
topics:
    - audit-2026-12-27
---
Audit 2026-12-27 — Skill-based improvements.

- `scripts/install-config.py:65` — `return 0 if dry_run or changed >= 0 else 1`: `changed >= 0` is always true, dead condition (logic-cleaner: dead abstraction; likely meant to signal drift) — return a real drift exit code or EXIT_OK.
- `scripts/install-config.py:50` — `src.read_bytes()` runs before any existence check; a missing source file crashes with a raw traceback — fail fast with a message (guard clause).

Source: repo-audit-2026-12-27/cluster reports

## Resolution (2026-12-28): fixed
- `scripts/install-config.py`: dead `changed >= 0` condition replaced with a summary print and EXIT_OK; added a fail-fast guard for missing source files (exit 2) before `read_bytes()`.
