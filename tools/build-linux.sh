#!/usr/bin/env bash
# Headless Linux export to build/ and dist/ (Firebreak pattern).
# Keeps XDG_DATA_HOME so export templates are found; other XDG dirs isolated.
set -eu
cd "$(dirname "$0")/.."
GODOT="${GODOT:-godot}"
command -v "$GODOT" >/dev/null 2>&1 || GODOT="$HOME/.local/bin/godot"
ISO="$(mktemp -d)"
export XDG_CONFIG_HOME="$ISO/config" XDG_CACHE_HOME="$ISO/cache" XDG_STATE_HOME="$ISO/state" TMPDIR="$ISO/tmp"
mkdir -p "$XDG_CONFIG_HOME" "$XDG_CACHE_HOME" "$XDG_STATE_HOME" "$TMPDIR" build dist
"$GODOT" --headless --path . --import
if ls "$HOME/.local/share/godot/export_templates/"*/linux_release.x86_64 >/dev/null 2>&1; then
  "$GODOT" --headless --path . --export-release "Linux" dist/boba-king.x86_64
  echo "Exported: dist/boba-king.x86_64"
else
  echo "NOTE: Godot export templates not installed on this machine — skipping binary export."
  echo "Install templates in the Godot editor (Editor > Manage Export Templates) and re-run."
fi
rm -rf "$ISO"
