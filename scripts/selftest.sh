#!/usr/bin/env bash
# Smoke tests for rtk config, pipeline, custom filters, and agent hooks
# in a throwaway HOME / XDG_CONFIG_HOME directory.
set -euo pipefail

REPO_DIR="$(cd "$(dirname "$0")/.." && pwd)"
REAL_HOME="$HOME"
export MISE_CONFIG_DIR="${MISE_CONFIG_DIR:-${XDG_CONFIG_HOME:-$REAL_HOME/.config}/mise}"
export MISE_DATA_DIR="${MISE_DATA_DIR:-${XDG_DATA_HOME:-$REAL_HOME/.local/share}/mise}"
export MISE_STATE_DIR="${MISE_STATE_DIR:-${XDG_STATE_HOME:-$REAL_HOME/.local/state}/mise}"
TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT

export HOME="$TMP"
export XDG_CONFIG_HOME="$TMP/.config"
export XDG_DATA_HOME="$TMP/.local/share"
mkdir -p "$XDG_CONFIG_HOME/opencode" "$HOME/.claude" "$HOME/.gemini/config" "$XDG_DATA_HOME/rtk"
echo '{}' > "$XDG_CONFIG_HOME/opencode/opencode.json"

pass=0
fail=0
assert_eq() {
  local label="$1" expected="$2" actual="$3"
  if [ "$expected" = "$actual" ]; then
    printf "  ok    %s\n" "$label"
    pass=$((pass + 1))
  else
    printf "  FAIL  %s\n        expected: %s\n        actual:   %s\n" "$label" "$expected" "$actual"
    fail=$((fail + 1))
  fi
}

assert_contains() {
  local label="$1" needle="$2" haystack="$3"
  if printf '%s' "$haystack" | grep -qF "$needle"; then
    printf "  ok    %s\n" "$label"
    pass=$((pass + 1))
  else
    printf "  FAIL  %s\n        missing: %s\n        in:      %s\n" "$label" "$needle" "$haystack"
    fail=$((fail + 1))
  fi
}

# 1. Config installer: apply, check, backup on edit, idempotency
python3 "$REPO_DIR/scripts/install-config.py" "$XDG_CONFIG_HOME/rtk" "$REPO_DIR/config" >/dev/null
if python3 "$REPO_DIR/scripts/install-config.py" "$XDG_CONFIG_HOME/rtk" "$REPO_DIR/config" --check >/dev/null; then
  printf "  ok    install-config.py --check after apply\n"
  pass=$((pass + 1))
else
  printf "  FAIL  install-config.py --check after apply\n"
  fail=$((fail + 1))
fi

echo "# stale" > "$XDG_CONFIG_HOME/rtk/config.toml"
python3 "$REPO_DIR/scripts/install-config.py" "$XDG_CONFIG_HOME/rtk" "$REPO_DIR/config" >/dev/null
bak_count=$(find "$XDG_CONFIG_HOME/rtk" -name 'config.toml.bak.*' | wc -l)
assert_eq "install-config.py backs up modified file" "1" "$bak_count"

# 2. Trust custom filters and validate pipeline
trust_out=$(rtk trust --yes 2>&1)
assert_contains "rtk trust enables custom filters" "Filters will now be applied." "$trust_out"

val_out=$(rtk pipeline validate 2>&1)
assert_contains "rtk pipeline validate passes" "pipeline: ok (rtk:posthook)" "$val_out"

test_out=$(rtk pipeline test 2>&1)
assert_contains "rtk pipeline test resolves posthook" "resolved: rtk:posthook" "$test_out"

# 3. Init hooks in throwaway dirs (opencode + claude + antigravity)
rtk init -g --opencode --hook-only --auto-patch >/dev/null
rtk init -g --agent antigravity --hook-only --auto-patch >/dev/null

if grep -q '"PostToolUse"' "$HOME/.claude/settings.json" && grep -q 'rtk hook claude' "$HOME/.claude/settings.json"; then
  printf "  ok    claude PreToolUse + PostToolUse registered\n"
  pass=$((pass + 1))
else
  printf "  FAIL  claude PreToolUse + PostToolUse registered\n"
  fail=$((fail + 1))
fi

if [ -f "$XDG_CONFIG_HOME/opencode/plugins/rtk.ts" ]; then
  printf "  ok    opencode rtk.ts installed\n"
  pass=$((pass + 1))
else
  printf "  FAIL  opencode rtk.ts installed\n"
  fail=$((fail + 1))
fi

if [ -f "$HOME/.gemini/config/plugins/rtk/hooks.json" ]; then
  printf "  ok    antigravity rtk plugin installed\n"
  pass=$((pass + 1))
else
  printf "  FAIL  antigravity rtk plugin installed\n"
  fail=$((fail + 1))
fi

# 4. Hook rewrites (transparent_prefixes, custom filters, exclusions)
assert_eq "hook check rewrites gofmt" "rtk gofmt -l ." "$(rtk hook check 'gofmt -l .')"
assert_eq "hook check rewrites rsk status" "rtk rsk status" "$(rtk hook check 'rsk status')"
assert_eq "hook check rewrites codegraph init" "rtk codegraph init" "$(rtk hook check 'codegraph init')"
if rtk hook check 'codegraph serve --mcp' >/dev/null 2>&1; then
  printf "  FAIL  hook check skips codegraph serve\n"
  fail=$((fail + 1))
else
  printf "  ok    hook check skips codegraph serve\n"
  pass=$((pass + 1))
fi
assert_eq "hook check peels mise exec --" "mise exec -- rtk task lint" "$(rtk hook check 'mise exec -- task lint')"
if rtk hook check 'git rebase main' >/dev/null 2>&1; then
  printf "  FAIL  hook check excludes git rebase\n"
  fail=$((fail + 1))
else
  printf "  ok    hook check excludes git rebase\n"
  pass=$((pass + 1))
fi

oc_gofmt=$(rtk hook opencode 'gofmt -l .')
assert_contains "hook opencode rewrites gofmt" '"command":"rtk gofmt -l ."' "$oc_gofmt"

cl_gofmt=$(echo '{"tool_name":"Bash","tool_input":{"command":"gofmt -l ."}}' | rtk hook claude)
assert_contains "hook claude rewrites gofmt" '"command":"rtk gofmt -l ."' "$cl_gofmt"

# 5. Live custom filter execution + exit code preservation
set +e
rtk pgrep rtk_zz_999 >/dev/null 2>&1
pgrep_rc=$?
set -e
assert_eq "rtk pgrep preserves exit code 1" "1" "$pgrep_rc"

printf 'package main\nfunc main(){}\n' > "$TMP/bad.go"
gofmt_out=$(rtk gofmt -l "$TMP/bad.go" 2>&1)
assert_contains "rtk gofmt -l reports unformatted file" "bad.go" "$gofmt_out"

rsk_out=$(cd "$REPO_DIR" && RSK_CONFIG_HOME="$REAL_HOME/.config/rsk" rtk rsk list 2>&1)
assert_contains "rtk rsk list keeps installed skills" "repo-tooling-architect" "$rsk_out"
if printf '%s' "$rsk_out" | grep -q '────'; then
  printf "  FAIL  rtk rsk list strips divider lines\n"
  fail=$((fail + 1))
else
  printf "  ok    rtk rsk list strips divider lines\n"
  pass=$((pass + 1))
fi

echo
printf "%d passed, %d failed\n" "$pass" "$fail"
[ "$fail" -eq 0 ]
