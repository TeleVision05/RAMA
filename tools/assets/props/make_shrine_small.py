"""shrine_small: a wayside shrine, a sindoor-smeared stone on a brick altar with a lamp niche.

blender -b -P make_shrine_small.py -- <out_dir>
"""
import math
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import propkit as P  # noqa: E402
import parts  # noqa: E402
import parts_shrine as S  # noqa: E402
from propkit import M  # noqa: E402

HW = 1.35


def build(variant):
    P.reset()
    rg = P.rng(3 if variant == "a" else 17)
    # a buried footing of 0.8 m so the platform meets sloping ground without daylight under it
    S.brick_block((0, 0, -0.45), (2 * HW + 0.4, 2 * HW + 0.4, 0.8), 4, rg, "brick_old")
    S.brick_block((0, 0, 0.14), (2 * HW + 0.2, 2 * HW + 0.2, 0.28), 2, rg, "brick")
    P.box("coping", (0, 0, 0.31), (2 * HW + 0.32, 2 * HW + 0.32, 0.06), M("sandstone", 0.95), "soft")
    z0 = 0.34
    # rails on three sides, open to the front (-Y)
    for a, b in (((-HW + 0.15, HW - 0.15), (HW - 0.15, HW - 0.15)), ((-HW + 0.15, -HW + 0.15), (-HW + 0.15, HW - 0.15)), ((HW - 0.15, -HW + 0.15), (HW - 0.15, HW - 0.15))):
        S.vedika_run((a[0], a[1], z0), (b[0], b[1], z0), rg, h=0.8, posts_gap=1.3, medallions=False)
    # the niche: a brick block, an arched recess, a lamp, behind the stone
    P.box("niche_block", (0, 0.75, z0 + 0.5), (1.1, 0.5, 1.0), M("brick", 0.95), "soft")
    P.prism("niche_recess", [(-0.22, 0.0), (0.22, 0.0), (0.22, 0.45), (0.12, 0.62), (0, 0.68), (-0.12, 0.62), (-0.22, 0.45)], 0.06, M("dark", 1.6), "soft",
            origin=(0, 0.49, z0 + 0.2), ex=(1, 0, 0), ey=(0, 0, 1), ez=(0, 1, 0))
    parts.diya((0, 0.52, z0 + 0.22), True, 1.0)
    P.box("niche_cap", (0, 0.75, z0 + 1.04), (1.26, 0.62, 0.09), M("sandstone", 0.95), "soft")
    # altar and stone
    P.box("altar", (0, -0.1, z0 + 0.17), (0.95, 0.75, 0.34), M("sandstone", 0.95), "soft")
    P.sphere("holy_stone", (0, -0.1, z0 + 0.34 + 0.26), (0.24, 0.2, 0.3) if variant == "a" else (0.2, 0.2, 0.36), M("stone_dark", 0.9), segs=10, rings=7)
    P.torus("sindoor", (0, -0.1, z0 + 0.34 + 0.35), 0.2, 0.05, M("cloth_red"), "soft", segs=12, msegs=5)
    for i in range(8):
        a = i * math.tau / 8
        P.sphere("flower", (0.5 * math.cos(a) * 0.5 + 0.05, -0.55 + 0.1 * math.sin(a), z0 + 0.04), (0.045,) * 3, M("marigold", 0.9 + 0.15 * (i % 3)), segs=6, rings=4)
    parts.pot((0.8, -0.8, z0), "bowl", 0.9, seed=2)
    parts.diya((-0.85, -0.8, z0), True, 1.2)
    P.finish("shrine_small" if variant == "a" else "shrine_small_b", os.path.join(P.argv_out(), "shrine_small%s.glb" % ("" if variant == "a" else "_b")))


build("a")
build("b")
