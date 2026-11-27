#!/usr/bin/env bash
# Run every tests/test_*.gd headless with isolated XDG/TMPDIR so the real
# Godot editor settings are never touched (Firebreak pattern).
set -u
cd "$(dirname "$0")/.."
GODOT="${GODOT:-}"
if [ -z "$GODOT" ]; then
  if command -v godot >/dev/null 2>&1; then GODOT=godot;
  elif [ -x "$HOME/workspace/tools/godot/Godot_v4.3-stable_linux.x86_64" ]; then GODOT="$HOME/workspace/tools/godot/Godot_v4.3-stable_linux.x86_64";
  elif [ -x "$HOME/.local/bin/godot" ]; then GODOT="$HOME/.local/bin/godot";
  else echo "No godot binary found (set GODOT=...)"; exit 2; fi
fi
echo "Using: $GODOT ($($GODOT --version 2>/dev/null))"
ISO="$(mktemp -d)"
export XDG_CONFIG_HOME="$ISO/config" XDG_CACHE_HOME="$ISO/cache" XDG_STATE_HOME="$ISO/state" XDG_DATA_HOME="$ISO/data" TMPDIR="$ISO/tmp"
mkdir -p "$XDG_CONFIG_HOME" "$XDG_CACHE_HOME" "$XDG_STATE_HOME" "$XDG_DATA_HOME" "$TMPDIR"
fail=0
for t in tests/test_*.gd; do
  echo "=== $t ==="
  "$GODOT" --headless --path . --script "$t" 2>&1 | grep -Ev "^Godot Engine" || true
  # rerun quietly for the exit code
  "$GODOT" --headless --path . --script "$t" >/dev/null 2>&1 || fail=1
done
rm -rf "$ISO"
if [ "$fail" = 0 ]; then echo "ALL TESTS PASSED"; else echo "SOME TESTS FAILED"; fi
exit $fail
