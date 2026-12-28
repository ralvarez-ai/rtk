---
title: 'rtk: dead condition changed >= 0 always true'
priority: p0
section: tech-debt
topics:
    - audit-2026-12-27
---
`install-config.py:65` `changed >= 0` is always true (changed is non-negative). Dead branch.

Fix: use the intended comparison (e.g. `changed > 0` or `if changed`).
## Resolution (2026-12-28)
Fixed by a0214e8 (sweep Phase B, item t2xard): the always-true
`changed >= 0` condition at `scripts/install-config.py:65` is gone (real
drift exit code instead); the missing-src guard from the same item covers
the `src.read_bytes()` crash. Item missed the audit triage via its
non-standard filename; closing as resolved by the same fix.
