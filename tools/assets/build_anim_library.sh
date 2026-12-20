#!/bin/bash
# Bake the shared animation library for the cast.
#   build_anim_library.sh [preview_dir]
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/../.." && pwd)"
SRC="$ROOT/tools/assets/.sources"
KAY="$ROOT/assets/models/characters/anims"
U1="$(find "$SRC" -name 'AnimationLibrary_Godot_Standard.glb' | head -1)"
U2="$(find "$SRC" -name 'UAL2_Standard.glb' | head -1)"
[ -n "$U1" ] && [ -n "$U2" ] || { echo "sources missing: run tools/assets/fetch_sources.sh"; exit 1; }
EXTRA=()
[ $# -ge 1 ] && EXTRA=(--preview "$1")
/Applications/Blender.app/Contents/MacOS/Blender -b --python-exit-code 1 -P "$ROOT/tools/assets/retarget_anims.py" -- \
  "$ROOT/assets/models/cast/rama.glb" "$ROOT/assets/models/cast/anim_library.glb" \
  "$U1" "$U2" "$KAY/CombatMelee.glb" "$KAY/CombatRanged.glb" "${EXTRA[@]}" 2>&1 \
  | grep -E "^CLIPS|^MISSING|PREVIEW_MISSING|^EXPORTED|Error|Traceback|line [0-9]+, in"
