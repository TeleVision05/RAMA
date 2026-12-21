#!/bin/zsh
# render.sh <model.glb> <out_prefix> [render_glb.py options...]
# Prints only the STATS line and any error.
HERE=${0:A:h}
/Applications/Blender.app/Contents/MacOS/Blender -b -P $HERE/render_glb.py -- "$@" 2>&1 \
  | grep -E "STATS|Error|Traceback|line [0-9]+, in" || true
