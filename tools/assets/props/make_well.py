"""well: a ring of fired brick with a coping, a timber frame, a pulley wheel, rope and pots.

blender -b -P make_well.py -- <out_dir>
"""
import math
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import propkit as P  # noqa: E402
import parts  # noqa: E402
from propkit import M  # noqa: E402
from mathutils import Vector  # noqa: E402

R_IN, R_OUT, H_RING = 0.62, 0.92, 0.80


def ring(rg):
    P.lathe("shaft", [(R_IN + 0.02, -0.6), (R_IN + 0.02, H_RING), (R_OUT - 0.05, H_RING), (R_OUT - 0.05, -0.6)], (0, 0, 0), M("brick_old", 0.7), "solid", segs=28, sharp=80)
    courses = 9
    ch = H_RING / courses
    for c in range(courses):
        n = 24
        off = (c % 2) * math.pi / n
        for i in range(n):
            a = off + 2 * math.pi * i / n
            r = (R_IN + R_OUT) / 2 + rg.uniform(-0.012, 0.012)
            P.box("brick", (r * math.cos(a), r * math.sin(a), ch * (c + 0.5)), (0.30, 0.215, ch * 0.93), M("brick", 0.82 + 0.3 * rg.random()), "solid", rot=(0, 0, a + math.pi / 2 + rg.uniform(-0.02, 0.02)))
    P.lathe("coping", [(R_IN - 0.05, H_RING), (R_IN - 0.05, H_RING + 0.1), (R_OUT + 0.14, H_RING + 0.1), (R_OUT + 0.14, H_RING - 0.02), (R_OUT - 0.02, H_RING - 0.02)], (0, 0, 0), M("sandstone", 0.95), "solid", segs=28, sharp=60)
    P.lathe("water", [(0, 0), (R_IN, 0), (R_IN, 0.01), (0, 0.01)], (0, 0, 0.0), M("water"), "soft", segs=20)
    # paving apron of irregular flags, so the base is not a bare hole in the grass
    for i in range(14):
        a = 2 * math.pi * i / 14 + rg.uniform(-0.1, 0.1)
        r = rg.uniform(1.2, 1.4)
        P.box("flag", (r * math.cos(a), r * math.sin(a), 0.03), (rg.uniform(0.6, 0.85), rg.uniform(0.55, 0.75), 0.09), M("stone", 0.9 + 0.2 * rg.random()), "soft", rot=(0, 0, rg.uniform(0, 3.14)))
    P.lathe("apron", [(R_OUT, 0), (1.45, 0), (1.45, 0.05), (R_OUT, 0.075), (R_OUT, 0)], (0, 0, 0), M("mud_dark"), "soft", segs=28)


def frame(rg):
    top_z = 2.25
    for sx in (-1, 1):
        x = sx * 1.12
        P.rod("post", (x, 0, 0.05), (x, 0, top_z), 0.085, M("teak", 0.9), "solid", segs=8, r2=0.07)
        P.box("post_stone", (x, 0, 0.05), (0.4, 0.4, 0.1), M("stone", 0.85), "soft")
        P.rod("brace", (x, -0.9, 0.05), (x, 0, 1.5), 0.045, M("sal"), "solid", segs=6)
        P.rod("brace", (x, 0.9, 0.05), (x, 0, 1.5), 0.045, M("sal"), "solid", segs=6)
        P.beam("fork", (x, 0, top_z - 0.12), (x, 0, top_z + 0.22), 0.20, 0.10, M("teak", 0.9), "solid", up=(0, 1, 0))
    P.rod("crossbar", (-1.3, 0, top_z + 0.04), (1.3, 0, top_z + 0.04), 0.07, M("sal"), "solid", segs=8)
    # pulley wheel, spoked, turning on the crossbar
    wz = top_z - 0.22
    P.torus("wheel_rim", (0, 0, wz), 0.26, 0.032, M("teak", 0.8), "soft", segs=20, msegs=5, rot=(0, math.pi / 2, 0))
    for k in range(6):
        a = k * math.pi / 3
        P.rod("spoke", (0, 0, wz), (0, 0.26 * math.cos(a), wz + 0.26 * math.sin(a)), 0.012, M("teak"), "soft", segs=4)
    P.rod("hub", (-0.1, 0, wz), (0.1, 0, wz), 0.05, M("sal"), "soft", segs=8)
    P.rod("axle_strap", (0, 0, wz), (0, 0, top_z + 0.02), 0.012, M("iron"), "soft", segs=4)
    # rope: over the wheel, one end to a pot lowered over the water, the other coiled on the coping
    over = [Vector((0.0, -0.26, wz - 0.02)), Vector((0.0, -0.2, wz + 0.17))]
    over += [Vector((0.0, 0.26 * math.sin(t), wz + 0.26 * math.cos(t))) for t in [math.radians(a) for a in range(-50, 131, 20)]]
    P.tube("rope_over", [Vector((0.0, -0.27, 1.05))] + over + [Vector((0.0, 0.27, wz - 0.02)), Vector((0.0, 0.27, 1.35))], 0.016, M("rope"), "soft", segs=5)
    parts.pot((0, -0.27, 0.78), "water", 0.7, seed=5, rot=(0, 0, 0))
    P.torus("rope_coil", (0.0, 0.75, H_RING + 0.14), 0.16, 0.016, M("rope"), "soft", segs=14, msegs=4)
    P.torus("rope_coil", (0.0, 0.75, H_RING + 0.17), 0.13, 0.016, M("rope"), "soft", segs=14, msegs=4)
    parts.pot((0.2, 0.78, H_RING + 0.1), "water", 0.55, seed=2)
    parts.pot((-0.6, 0.55, H_RING + 0.1), "jar", 0.4, seed=7)


def build():
    P.reset()
    rg = P.rng(2)
    ring(rg)
    frame(rg)
    P.finish("well", os.path.join(P.argv_out(), "well.glb"))


build()
