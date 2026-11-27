#!/usr/bin/env bash
# Packaging entry used by the snap: export the game and stage the files.
set -eu
cd "$(dirname "$0")/.."
godot --headless --path . --import
godot --headless --path . --export-release "Linux" build/boba-king.x86_64
mkdir -p "$SNAPCRAFT_PART_INSTALL/opt/boba-king" 2>/dev/null || true
echo "Packaging export done (see build/)."
