"""granary: a woven grain bin on timber stilts with rat-guard stones, a thatch cap and a ladder.

blender -b -P make_granary.py -- <out_dir>
"""
import math
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import propkit as P  # noqa: E402
import parts  # noqa: E402
from propkit import M  # noqa: E402

FLOOR_Z = 1.0


def stilts(rg):
    for i in range(7):
        ang = 2 * math.pi * i / 6 if i < 6 else 0
        r = 1.05 if i < 6 else 0.0
        x, y = r * math.cos(ang), r * math.sin(ang)
        P.lathe("stone_pad", [(0, 0), (0.26, 0), (0.24, 0.10), (0, 0.11)], (x, y, 0), M("stone", 0.9), "soft", segs=10)
        P.rod("stilt", (x, y, 0.08), (x, y, FLOOR_Z - 0.12), 0.105, M("sal", 0.85 + 0.2 * rg.random()), "soft", segs=8, r2=0.09)
        # rat guard: a broad flat stone on the post head that vermin cannot climb round
        P.lathe("rat_guard", [(0, 0), (0.30, 0), (0.30, 0.05), (0.12, 0.09), (0, 0.09)], (x, y, FLOOR_Z - 0.34), M("stone_dark"), "soft", segs=12)
    for a in range(6):
        ang = 2 * math.pi * a / 6
        P.beam("tie", (1.05 * math.cos(ang), 1.05 * math.sin(ang), 0.55), (1.05 * math.cos(ang + math.pi / 3), 1.05 * math.sin(ang + math.pi / 3), 0.55), 0.08, 0.08, M("sal"), "soft")
    for k in range(-3, 4):
        P.beam("joist", (-1.4, k * 0.4, FLOOR_Z - 0.18), (1.4, k * 0.4, FLOOR_Z - 0.18), 0.12, 0.14, M("teak", 0.9), "soft", up=(0, 0, 1))
    P.rod("deck", (0, 0, FLOOR_Z - 0.10), (0, 0, FLOOR_Z), 1.46, M("old_wood"), "soft", segs=24, smooth=False)


def bin_body(rg):
    prof = [(0.0, FLOOR_Z)]
    z = FLOOR_Z
    r0 = 1.18
    prof.append((r0, z))
    n = 34
    for i in range(n):  # wattle: the surface zig-zags a little with every course of withies
        z = FLOOR_Z + 1.55 * (i + 1) / n
        prof.append((r0 + (0.035 if i % 2 else 0.0) - 0.03 * (z - FLOOR_Z) / 1.55, z))
    prof.append((0.0, z))
    P.lathe("bin", prof, (0, 0, 0), M("mud", 1.15), "solid", segs=28, sharp=70)
    for i in range(18):
        a = 2 * math.pi * i / 18
        P.rod("stave", (1.2 * math.cos(a), 1.2 * math.sin(a), FLOOR_Z + 0.05), (1.17 * math.cos(a), 1.17 * math.sin(a), FLOOR_Z + 1.55), 0.028, M("bamboo_old", 0.85 + 0.2 * rg.random()), "soft", segs=4)
    for z in (FLOOR_Z + 0.4, FLOOR_Z + 0.85, FLOOR_Z + 1.3):
        P.torus("hoop", (0, 0, z), 1.19 - 0.03 * (z - FLOOR_Z) / 1.55, 0.026, M("rope"), "soft", segs=28, msegs=4)
    # hatch: the grain is drawn out through a small timber-framed door
    top = FLOOR_Z + 1.62
    y = -1.20
    P.box("hatch_board", (0, y - 0.03, FLOOR_Z + 0.75), (0.56, 0.05, 0.62), M("teak", 0.9), "soft")
    for sx in (-1, 1):
        P.beam("hatch_post", (sx * 0.33, y - 0.04, FLOOR_Z + 0.4), (sx * 0.33, y - 0.04, FLOOR_Z + 1.12), 0.07, 0.07, M("sal"), "soft")
    P.beam("hatch_lintel", (-0.38, y - 0.04, FLOOR_Z + 1.14), (0.38, y - 0.04, FLOOR_Z + 1.14), 0.09, 0.09, M("sal"), "soft")
    P.box("hatch_sill", (0, y - 0.05, FLOOR_Z + 0.4), (0.8, 0.12, 0.05), M("sal"), "soft")
    return top


def build():
    P.reset()
    rg = P.rng(4)
    stilts(rg)
    top = bin_body(rg)
    # an inner ring beam holds the cap's rafters up and off the bin
    P.rod("cap_ring", (0, 0, top - 0.05), (0, 0, top + 0.07), 1.36, M("teak", 0.85), "soft", segs=24, smooth=False)
    parts.thatch_cone((0, 0, 0), 1.85, top - 0.10, top + 1.45, 6, seed=13, thick=0.26)
    P.rod("finial_post", (0, 0, top + 1.2), (0, 0, top + 1.85), 0.035, M("bamboo"), "soft", segs=6)
    parts.pot((0, 0, top + 1.55), "water", 0.5, mat=M("terracotta", 0.8))
    # ladder: a notched pole in period, shown as two rails and rungs
    parts.ladder((-0.1, -2.0, 0.0), (-0.1, -1.28, FLOOR_Z + 0.95), width=0.46, rungs=8)
    P.box("hatch_step", (0, -1.55, FLOOR_Z - 0.02), (0.9, 0.5, 0.06), M("old_wood"), "soft")
    parts.pot((1.5, -1.1, 0.0), "jar", 0.9, seed=3)
    P.finish("granary", os.path.join(P.argv_out(), "granary.glb"))


build()
