#!/bin/bash
# Build cast GLBs, four at a time.
#   build_all.sh <out_dir> [cast_id ...]     no ids = the whole cast in specs.py
HERE="$(cd "$(dirname "$0")" && pwd)"
BLENDER=/Applications/Blender.app/Contents/MacOS/Blender
OUT="$1"; shift
mkdir -p "$OUT/logs"
if [ $# -eq 0 ]; then
  set -- $(python3 -c "import sys; sys.path.insert(0, '$HERE'); import specs; print(' '.join(specs.CAST))")
fi
build_one() {
  "$BLENDER" -b --python-exit-code 1 -P "$HERE/build_cast.py" -- "$1" "$OUT" > "$OUT/logs/$1.log" 2>&1
  if grep -q "^EXPORTED" "$OUT/logs/$1.log"; then grep "^EXPORTED" "$OUT/logs/$1.log"
  else echo "FAILED $1: $(grep -E 'Error|Exception' "$OUT/logs/$1.log" | tail -1)"; return 1; fi
}
export -f build_one; export BLENDER HERE OUT
printf '%s\n' "$@" | xargs -P 4 -I{} bash -c 'build_one {}'
