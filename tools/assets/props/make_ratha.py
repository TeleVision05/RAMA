"""ratha: a chariot without horses, resting on its pole; round box, tall standard, two big wheels.

blender -b -P make_ratha.py -- <out_dir>
"""
import math
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import propkit as P  # noqa: E402
import parts  # noqa: E402
from propkit import M  # noqa: E402

P.reset()
rg = P.rng(5)
WR = 0.82
for sy in (-1, 1):
    parts.wheel((0, sy * 0.95, WR), WR, spokes=14, hub=0.12, wide=0.12, mat="teak")
P.rod("axle", (0, -1.1, WR), (0, 1.1, WR), 0.06, M("iron"), "soft", segs=8)
# the box: a D-shaped floor and rail, open at the back for the charioteer to step up
P.box("floor", (0, 0, WR + 0.18), (1.9, 1.7, 0.08), M("sal", 0.9), "soft")
P.box("floor_gold", (0, 0, WR + 0.23), (1.96, 1.76, 0.02), M("gold", 0.8), "soft")
for sy in (-1, 1):
    P.box("side_panel", (0.05, sy * 0.85, WR + 0.62), (1.8, 0.06, 0.8), M("cloth_red", 0.9), "soft")
    P.box("side_rail", (0.05, sy * 0.85, WR + 1.04), (1.9, 0.09, 0.07), M("gold"), "soft")
P.box("front_panel", (0.92, 0, WR + 0.62), (0.06, 1.7, 0.8), M("cloth_red", 0.9), "soft")
P.box("front_rail", (0.92, 0, WR + 1.04), (0.09, 1.8, 0.07), M("gold"), "soft")
for sx, sy in ((0.92, -0.85), (0.92, 0.85), (-0.85, -0.85), (-0.85, 0.85)):
    P.rod("post", (sx, sy, WR + 0.2), (sx, sy, WR + 1.1), 0.05, M("gold"), "soft", segs=6)
    P.sphere("post_knob", (sx, sy, WR + 1.14), (0.06,) * 3, M("gold"), segs=6, rings=4)
# the pole runs forward from under the box and rises to the yoke where the horses would be
P.tube("pole", [P.V(-0.6, 0, WR + 0.05), P.V(0.8, 0, WR + 0.1), P.V(2.4, 0, WR + 0.35), P.V(3.6, 0, WR + 0.85)], 0.07, M("sal", 0.9), "soft", segs=8)
P.rod("yoke", (3.6, -0.75, WR + 0.9), (3.6, 0.75, WR + 0.9), 0.05, M("teak"), "soft", segs=7)
for sy in (-1, 1):
    P.sphere("yoke_knob", (3.6, sy * 0.78, WR + 0.9), (0.07,) * 3, M("gold"), segs=6, rings=4)
    P.rod("yoke_saddle", (3.6, sy * 0.45, WR + 0.9), (3.6, sy * 0.45, WR + 1.08), 0.04, M("brass"), "soft", segs=6)
# standard: a tall staff at the back carrying a triangular banner
P.rod("standard", (-0.8, 0.0, WR + 0.2), (-0.8, 0.0, WR + 3.1), 0.035, M("teak"), "soft", segs=7)
P.prism("banner", [(0, 0), (0.0, 0.8), (-1.0, 0.4)], 0.02, M("cloth_saffron", 1.0), "soft", origin=(-0.8, 0, WR + 2.2), ex=(1, 0, 0), ey=(0, 0, 1), ez=(0, 1, 0))
P.sphere("standard_finial", (-0.8, 0, WR + 3.14), (0.07,) * 3, M("gold"), segs=6, rings=4)
# parasol-less canopy frame is left off; a quiver of arrows hangs on the right side rail
P.rod("quiver", (0.0, -0.9, WR + 0.5), (0.2, -0.9, WR + 1.2), 0.07, M("hide", 0.9), "soft", segs=7)
for k in range(5):
    P.rod("arrow", (0.2 + 0.02 * k, -0.9, WR + 1.18), (0.25 + 0.02 * k, -0.9 + 0.03 * k, WR + 1.55), 0.01, M("bamboo"), "soft", segs=4)
P.finish("ratha", os.path.join(P.argv_out(), "ratha.glb"))
