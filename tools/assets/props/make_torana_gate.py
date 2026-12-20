"""torana_gate: the Sanchi-style timber gateway of the village approach and the shrine path.

blender -b -P make_torana_gate.py -- <out_dir>
"""
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import propkit as P  # noqa: E402
import parts_torana  # noqa: E402

P.reset()
parts_torana.torana(1.0, True)
P.finish("torana_gate", os.path.join(P.argv_out(), "torana_gate.glb"))
