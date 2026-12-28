#!/usr/bin/env python3
"""Install, check, or remove RTK config files under $XDG_CONFIG_HOME/rtk.

    install-config.py CONFIG_DIR SRC_DIR [--check | --dry-run | --remove]

Every modified existing file is backed up with a timestamp suffix before write.
"""

from enum import Enum
import argparse
import os
import shutil
import sys
import time
from pathlib import Path

BACKUP_STAMP_FORMAT = "%Y%m%d-%H%M%S"
MANAGED_FILES = ("config.toml", "pipeline.toml", "filters.toml")
FILE_MODE = 0o644
DIR_MODE = 0o755


class Mode(str, Enum):
    APPLY = "apply"
    CHECK = "check"
    DRY_RUN = "dry-run"
    REMOVE = "remove"


def default_rtk_config_dir() -> Path:
    xdg = os.environ.get("XDG_CONFIG_HOME")
    base = Path(xdg).expanduser() if xdg else Path.home() / ".config"
    return base / "rtk"


def backup_file(target: Path) -> Path:
    stamp = time.strftime(BACKUP_STAMP_FORMAT)
    backup = target.with_name(f"{target.name}.bak.{stamp}")
    shutil.copy2(target, backup)
    return backup


def apply_files(target_dir: Path, src_dir: Path, dry_run: bool) -> int:
    missing = [name for name in MANAGED_FILES if not (src_dir / name).is_file()]
    if missing:
        print(f"error: missing source config files in {src_dir}: {', '.join(missing)}", file=sys.stderr)
        return 2
    if not dry_run:
        target_dir.mkdir(parents=True, exist_ok=True, mode=DIR_MODE)
    changed = 0
    for name in MANAGED_FILES:
        src = src_dir / name
        dst = target_dir / name
        src_bytes = src.read_bytes()
        if dst.exists() and dst.read_bytes() == src_bytes:
            print(f"  ok  {dst}")
            continue
        changed += 1
        if dry_run:
            action = "update" if dst.exists() else "create"
            print(f"  [dry-run] would {action} {dst} from {src}")
            continue
        if dst.exists():
            bak = backup_file(dst)
            print(f"  bak {bak}")
        dst.write_bytes(src_bytes)
        os.chmod(dst, FILE_MODE)
        print(f"  ✓   {dst}")
    if changed:
        verb = "would update" if dry_run else "updated"
        print(f"  {changed} file(s) {verb}")
    return 0


def check_files(target_dir: Path, src_dir: Path) -> int:
    missing = 0
    for name in MANAGED_FILES:
        src = src_dir / name
        dst = target_dir / name
        if not dst.exists() or dst.read_bytes() != src.read_bytes():
            print(f"  MISS {dst} (differs from {src})")
            missing += 1
        else:
            print(f"  ok   {dst}")
    return 1 if missing else 0


def remove_files(target_dir: Path) -> int:
    for name in MANAGED_FILES:
        dst = target_dir / name
        if dst.exists():
            dst.unlink()
            print(f"  rm  {dst}")
    return 0


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("target_dir", nargs="?", help="target RTK config dir (default: ~/.config/rtk)")
    parser.add_argument("src_dir", nargs="?", default="config", help="source config dir (default: config)")
    group = parser.add_mutually_exclusive_group()
    group.add_argument("--check", action="store_true", help="exit 1 if any managed file is missing or stale")
    group.add_argument("--dry-run", action="store_true", help="print planned changes without writing")
    group.add_argument("--remove", action="store_true", help="remove managed files")
    args = parser.parse_args()

    target_dir = Path(args.target_dir).expanduser() if args.target_dir else default_rtk_config_dir()
    src_dir = Path(args.src_dir)

    if args.check:
        return check_files(target_dir, src_dir)
    if args.remove:
        return remove_files(target_dir)
    return apply_files(target_dir, src_dir, dry_run=args.dry_run)


if __name__ == "__main__":
    sys.exit(main())
