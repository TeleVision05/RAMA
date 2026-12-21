#!/bin/bash
# Fetch the CC0 animation sources the retargeter reads. They are not committed: only
# the baked library (assets/models/cast/anim_library.glb) ships with the game.
#   Quaternius, Universal Animation Library 1 and 2 (CC0), mirrored on OpenGameArt.
set -euo pipefail
DEST="$(cd "$(dirname "$0")" && pwd)/.sources"
mkdir -p "$DEST/dl"
for name in universal_animation_librarystandard universal_animation_library_2standard; do
  [ -f "$DEST/dl/$name.zip" ] || curl -fsSL -A "Mozilla/5.0" -o "$DEST/dl/$name.zip" \
    "https://opengameart.org/sites/default/files/$name.zip"
  unzip -oq "$DEST/dl/$name.zip" -d "$DEST/$name"
done
find "$DEST" -name "*.glb" | grep -v Mannequin
