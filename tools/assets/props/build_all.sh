#!/bin/bash
# Rebuild every prop GLB from its generator script. Run from anywhere:
#   bash tools/assets/props/build_all.sh
# Each make_*.py writes one or more <name>.glb into assets/models/props/. A script
# that fails (Blender exits non-zero, e.g. a Python error) stops the whole build.
set -euo pipefail
HERE="$(cd "$(dirname "$0")" && pwd)"
ROOT="$(cd "$HERE/../../.." && pwd)"
OUT="$ROOT/assets/models/props"
BLENDER=/Applications/Blender.app/Contents/MacOS/Blender
mkdir -p "$OUT"
LOG="$(mktemp)"
for script in "$HERE"/make_*.py; do
  name="$(basename "$script" .py)"
  if ! "$BLENDER" -b --python-exit-code 1 -P "$script" -- "$OUT" >"$LOG" 2>&1; then
    cat "$LOG"
    echo "FAILED: $name" >&2
    exit 1
  fi
  echo "== $name"
  grep EXPORTED "$LOG" | sed 's|.*/assets/models/props/||' || echo "   (no EXPORTED line)"
done
rm -f "$LOG"
echo "built $(ls "$OUT"/*.glb | wc -l | tr -d ' ') GLBs in $OUT"
