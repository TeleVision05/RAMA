"""sabha_pillared_hall: Dasharatha's open assembly hall, timber pillars under a hipped leaf roof.

blender -b -P make_sabha_pillared_hall.py -- <out_dir>
"""
import math
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import propkit as P  # noqa: E402
import parts  # noqa: E402
import parts_shrine as S  # noqa: E402
from propkit import M  # noqa: E402

P.reset()
rg = P.rng(12)
NX, NY, SPAN = 5, 4, 3.0
HX, HY = (NX - 1) * SPAN / 2, (NY - 1) * SPAN / 2
PH = 4.2
# raised brick plinth with a flight of steps on the front (-Y)
S.brick_block((0, 0, 0.3), (2 * HX + 2.4, 2 * HY + 2.4, 0.6), 4, rg, "brick_old", "soft")
P.box("plinth_cap", (0, 0, 0.64), (2 * HX + 2.5, 2 * HY + 2.5, 0.08), M("lime", 0.95), "soft")
for i in range(3):
    P.box("step", (0, -HY - 1.45 - 0.32 * (2 - i), 0.2 + 0.2 * i), (3.0, 0.34, 0.4 + 0.2 * i), M("brick", 0.9), "soft")
z0 = 0.68
for i in range(NX):
    for j in range(NY):
        x, y = -HX + i * SPAN, -HY + j * SPAN
        outer = i in (0, NX - 1) or j in (0, NY - 1)
        r = 0.17 if outer else 0.15
        P.rod("pillar", (x, y, z0), (x, y, z0 + PH), r, M("teak", 0.85 + 0.1 * ((i + j) % 2)), "soft", segs=10)
        P.lathe("pillar_base", [(0, 0), (0.28, 0), (0.28, 0.1), (0.19, 0.2), (0.19, 0.4), (0, 0.4)], (x, y, z0), M("stone", 1.0), "soft", segs=10, sharp=40)
        P.box("capital", (x, y, z0 + PH + 0.1), (0.5, 0.5, 0.2), M("sal", 0.9), "soft")
# beams both ways, then rafters rising to a hipped ridge
for j in range(NY):
    y = -HY + j * SPAN
    P.beam("beam_x", (-HX - 0.5, y, z0 + PH + 0.3), (HX + 0.5, y, z0 + PH + 0.3), 0.22, 0.3, M("sal", 0.9), "soft")
for i in range(NX):
    x = -HX + i * SPAN
    P.beam("beam_y", (x, -HY - 0.5, z0 + PH + 0.55), (x, HY + 0.5, z0 + PH + 0.55), 0.2, 0.26, M("sal", 0.95), "soft")
RZ, EZ = z0 + PH + 2.4, z0 + PH + 0.5
OX, OY = HX + 1.6, HY + 1.6
ridge = HX - 1.4
# four roof planes as thatch slabs sweeping from eave to ridge
leaf = lambda a, b, c, d, seed: parts.leaf_patch(a, b, c, d, 12, 70, seed, width=0.3, length=0.9, base="thatch")
leaf((-OX, -OY, EZ), (OX, -OY, EZ), (-ridge, 0, RZ), (ridge, 0, RZ), 1)
leaf((OX, OY, EZ), (-OX, OY, EZ), (ridge, 0, RZ), (-ridge, 0, RZ), 2)
leaf((OX, -OY, EZ), (OX, OY, EZ), (ridge, 0, RZ), (ridge, 0, RZ), 3)
leaf((-OX, OY, EZ), (-OX, -OY, EZ), (-ridge, 0, RZ), (-ridge, 0, RZ), 4)
P.tube("ridge", [P.V(-ridge - 0.5, 0, RZ + 0.05), P.V(0, 0, RZ + 0.1), P.V(ridge + 0.5, 0, RZ + 0.05)], 0.2, M("thatch_dark"), "soft", segs=8)
for sx in (-1, 1):
    P.rod("finial", (sx * ridge, 0, RZ), (sx * ridge, 0, RZ + 0.8), 0.04, M("brass"), "soft", segs=6, r2=0.015)
for r in range(8):  # purlins visible from under
    t = r / 7
    P.beam("rafter", (-OX + 0.0, -OY + (OY) * t * 0.9, EZ + (RZ - EZ) * t * 0.9), (OX, -OY + OY * t * 0.9, EZ + (RZ - EZ) * t * 0.9), 0.1, 0.12, M("bamboo_old"), "soft")
# low dais at the back, a drape between the rear pillars, hanging lamps and garlands
P.box("dais", (0, HY - 0.4, z0 + 0.16), (4.4, 2.0, 0.32), M("sandstone", 1.0), "soft")
P.box("drape", (0, HY + 0.05, z0 + 2.6), (SPAN * 2 - 0.4, 0.04, 2.6), M("cloth_red", 0.95), "soft")
for i in range(NX - 1):
    parts.garland([P.V(-HX + i * SPAN + 0.1, -HY, z0 + 3.4), P.V(-HX + i * SPAN + SPAN / 2, -HY, z0 + 3.0), P.V(-HX + (i + 1) * SPAN - 0.1, -HY, z0 + 3.4)], r=0.05, seed=i)
for x in (-3.0, 0.0, 3.0):
    P.rod("lamp_chain", (x, 0, z0 + PH + 0.3), (x, 0, z0 + PH - 0.8), 0.01, M("iron"), "soft", segs=3)
    parts.diya((x, 0, z0 + PH - 1.0), True, 1.2)
# benches of plank on brick stubs, both sides of the aisle
for sx in (-1, 1):
    P.box("bench", (sx * 2.6, -0.4, z0 + 0.45), (0.5, 4.0, 0.08), M("old_wood", 0.9), "soft")
    for sy in (-1.6, 1.6):
        P.box("bench_leg", (sx * 2.6, -0.4 + sy, z0 + 0.22), (0.4, 0.14, 0.44), M("brick", 0.9), "soft")
P.finish("sabha_pillared_hall", os.path.join(P.argv_out(), "sabha_pillared_hall.glb"))
