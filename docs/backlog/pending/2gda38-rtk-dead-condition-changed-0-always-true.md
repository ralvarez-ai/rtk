---
title: 'rtk: dead condition changed >= 0 always true'
priority: p0
section: tech-debt
topics:
    - audit-2026-12-27
---
`install-config.py:65` `changed >= 0` is always true (changed is non-negative). Dead branch.

Fix: use the intended comparison (e.g. `changed > 0` or `if changed`).