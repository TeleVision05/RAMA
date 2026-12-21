"""shiva_dhanush_cart: the eight-wheeled cart that hauls Shiva's iron chest and the great bow.

blender -b -P make_shiva_dhanush_cart.py -- <out_dir>
"""
import math
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import propkit as P  # noqa: E402
import parts  # noqa: E402
from propkit import M  # noqa: E402

P.reset()
rg = P.rng(8)
WR = 0.55
XS = (-2.4, -0.8, 0.8, 2.4)
for x in XS:
    for sy in (-1, 1):
        parts.wheel((x, sy * 1.12, WR), WR, spokes=12, hub=0.1, wide=0.1, mat="sal")
    P.rod("axle", (x, -1.2, WR), (x, 1.2, WR), 0.05, M("iron"), "soft", segs=8)
for sy in (-1, 1):
    P.beam("chassis", (-3.2, sy * 0.85, WR + 0.25), (3.2, sy * 0.85, WR + 0.25), 0.2, 0.26, M("sal", 0.9), "soft")
for x in (-3.0, -1.6, 0.0, 1.6, 3.0):
    P.beam("cross", (x, -0.95, WR + 0.25), (x, 0.95, WR + 0.25), 0.16, 0.22, M("sal", 0.85), "soft")
P.box("deck", (0, 0, WR + 0.42), (6.6, 2.1, 0.1), M("old_wood", 0.9), "soft")
P.tube("draw_pole", [P.V(3.2, 0, WR + 0.3), P.V(4.8, 0, WR + 0.45), P.V(6.0, 0, WR + 0.35)], 0.09, M("sal", 0.9), "soft", segs=8)
P.rod("draw_yoke", (6.0, -1.0, WR + 0.4), (6.0, 1.0, WR + 0.4), 0.06, M("teak"), "soft", segs=7)
for sy in (-1, 1):
    P.rod("side_board", (-3.3, sy * 1.05, WR + 0.8), (3.3, sy * 1.05, WR + 0.8), 0.05, M("old_wood"), "soft", segs=5)
    for x in (-3.3, -1.1, 1.1, 3.3):
        P.rod("stake", (x, sy * 1.05, WR + 0.45), (x, sy * 1.05, WR + 0.95), 0.045, M("old_wood"), "soft", segs=5)
# the great iron-bound chest: planked wood, iron bands, a hasp and ring handles
CZ = WR + 0.47
P.box("chest", (-0.5, 0, CZ + 0.45), (3.4, 1.5, 0.9), M("dark", 1.2), "soft")
P.box("chest_lid", (-0.5, 0, CZ + 1.0), (3.5, 1.6, 0.2), M("iron", 1.0), "soft")
for x in (-1.9, -1.0, -0.1, 0.8, 1.2):
    P.box("band", (x - 0.5 + 0.0, 0, CZ + 0.55), (0.12, 1.64, 1.2), M("iron", 0.6), "soft")
P.box("hasp", (1.25, 0.0, CZ + 0.6), (0.1, 0.3, 0.5), M("brass"), "soft")
for sy in (-1, 1):
    P.torus("ring", (-0.5, sy * 0.8, CZ + 0.5), 0.12, 0.02, M("iron"), "soft", segs=10, msegs=4, rot=(math.pi / 2, 0, 0))
# the bow, strung and laid along the lid: two limbs with a thick grip, tips curling back
BZ = CZ + 1.3
bow = []
for i in range(25):
    t = -1 + i / 12
    bow.append(P.V(-0.5 + t * 2.9, 0.18 * math.cos(t * math.pi / 2) * 0.0 + 0.0, BZ + 0.45 * (1 - t * t) * 0.0 + 0.25 * t * t))
P.tube("dhanush", bow, 0.07, M("sal", 0.8), "soft", segs=8, taper=lambda u: 0.65 + 0.35 * math.sin(math.pi * u))
P.rod("bowstring", (-0.5 - 2.9, 0, BZ + 0.25), (-0.5 + 2.9, 0, BZ + 0.25), 0.006, M("rope"), "soft", segs=3)
P.rod("grip", (-0.9, 0, BZ), (-0.1, 0, BZ), 0.09, M("hide"), "soft", segs=8)
for sx in (-1, 1):
    P.sphere("nock", (-0.5 + sx * 2.9, 0, BZ + 0.25), (0.06,) * 3, M("brass"), segs=6, rings=4)
for x in (-1.6, 0.6):
    P.rod("tie", (x, -0.85, BZ - 0.05), (x, 0.85, BZ - 0.05), 0.02, M("rope"), "soft", segs=4)
P.finish("shiva_dhanush_cart", os.path.join(P.argv_out(), "shiva_dhanush_cart.glb"))
