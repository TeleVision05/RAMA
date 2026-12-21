"""setu_segment: a causeway segment of piled boulders bound with whole tree trunks.

blender -b -P make_setu_segment.py -- <out_dir>
"""
import math
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import propkit as P  # noqa: E402
import parts  # noqa: E402
from propkit import M  # noqa: E402

P.reset()
rg = P.rng(30)
L, W = 6.0, 4.4
P.box("core", (0, 0, -0.2), (L, W - 0.6, 0.9), M("stone_dark", 0.9), "soft")
for i in range(70):  # outer boulders: bigger and lower at the flanks, smaller up top
    x = rg.uniform(-L / 2, L / 2)
    side = rg.choice((-1, 1))
    y = side * rg.uniform(W / 2 - 0.9, W / 2 + 0.2)
    r = rg.uniform(0.35, 0.7)
    parts.boulder((x, y, rg.uniform(0.0, 0.25)), r, 100 + i, M("stone", 0.7 + 0.5 * rg.random()), "soft", squash=0.7)
for i in range(46):  # the walkway: smaller stones packed flat
    x = rg.uniform(-L / 2, L / 2)
    y = rg.uniform(-W / 2 + 0.95, W / 2 - 0.95)
    parts.boulder((x, y, 0.38 + rg.uniform(-0.04, 0.05)), rg.uniform(0.28, 0.45), 300 + i, M("sandstone", 0.65 + 0.45 * rg.random()), "soft", squash=0.45)
# trunks laid across the line of the causeway to bind the piles, ends sticking out
for k in range(5):
    x = -L / 2 + 0.6 + k * (L - 1.2) / 4
    P.rod("trunk", (x, -W / 2 - 0.5, 0.55), (x + rg.uniform(-0.2, 0.2), W / 2 + 0.5, 0.5), 0.17 + 0.04 * rg.random(), M("bark", 0.8 + 0.4 * rg.random()), "soft", segs=8)
P.rod("trunk_long", (-L / 2 - 0.6, W / 2 - 0.5, 0.8), (L / 2 + 0.6, W / 2 - 0.4, 0.78), 0.22, M("bark", 0.9), "soft", segs=8)
P.rod("trunk_long", (-L / 2 - 0.6, -W / 2 + 0.5, 0.78), (L / 2 + 0.6, -W / 2 + 0.4, 0.8), 0.22, M("bark", 0.8), "soft", segs=8)
P.finish("setu_segment", os.path.join(P.argv_out(), "setu_segment.glb"))
