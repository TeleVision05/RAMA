"""tree_shrine / tree_shrine_open: a chaitya-vriksha. A sacred tree on a square brick platform
ringed by a vedika, an altar before it and a small torana at the entrance.

tree_shrine_open leaves the centre empty for the game to plant a tree in.

blender -b -P make_tree_shrine.py -- <out_dir>
"""
import math
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import propkit as P  # noqa: E402
import parts  # noqa: E402
import parts_shrine as S  # noqa: E402
import parts_torana  # noqa: E402
from propkit import M  # noqa: E402

HW = 3.5  # platform half width
TREE = (0.0, 0.7)


def platform(rg):
    S.brick_block((0, 0, -0.45), (2 * HW + 0.9, 2 * HW + 0.9, 1.1), 6, rg, "brick_old")  # buried footing
    S.brick_block((0, 0, 0.12), (2 * HW + 0.6, 2 * HW + 0.6, 0.30), 2, rg, "brick_old")
    S.brick_block((0, 0, 0.42), (2 * HW, 2 * HW, 0.35), 3, rg, "brick")
    P.box("platform_coping", (0, 0, 0.62), (2 * HW + 0.16, 2 * HW + 0.16, 0.07), M("sandstone", 0.95), "soft")
    P.box("platform_top", (0, 0, 0.60), (2 * HW - 0.1, 2 * HW - 0.1, 0.05), M("earth", 1.05), "soft")
    # entrance steps
    for i in range(3):
        P.box("entry_step", (0, -HW - 0.3 - 0.32 * i, 0.55 - 0.18 * (i + 1) + 0.09), (2.5 + 0.4 * i, 0.34, 0.18), M("sandstone", 0.85 - 0.04 * i), "soft")


def railing(rg):
    z0 = 0.63
    gap = 1.15
    ring = [(-HW + 0.45, -HW + 0.45), (HW - 0.45, -HW + 0.45), (HW - 0.45, HW - 0.45), (-HW + 0.45, HW - 0.45)]
    sides = [(ring[0], ring[1]), (ring[1], ring[2]), (ring[2], ring[3]), (ring[3], ring[0])]
    for i, (a, b) in enumerate(sides):
        if i == 0:  # front: leave the doorway
            S.vedika_run((a[0], a[1], z0), (-gap, a[1], z0), rg)
            S.vedika_run((gap, a[1], z0), (b[0], b[1], z0), rg)
            for sx in (-1, 1):
                P.box("gate_pillar", (sx * gap, a[1], z0 + 0.8), (0.34, 0.34, 1.6), M("sandstone", 0.95), "soft")
                P.box("gate_pillar_cap", (sx * gap, a[1], z0 + 1.65), (0.42, 0.42, 0.1), M("sandstone", 1.05), "soft")
        else:
            S.vedika_run((a[0], a[1], z0), (b[0], b[1], z0), rg)


def sacred_tree():
    """Stylised pipal: a buttressed trunk that forks, a red thread round it, a loose crown."""
    x, y = TREE
    rg = P.rng(31)
    trunk = P.lathe("TreeSocket", [(0, 0.55), (0.78, 0.60), (0.58, 0.95), (0.44, 1.5), (0.40, 2.4), (0.42, 3.0), (0.0, 3.05)], (x, y, 0.0),
                    M("bark", 1.0), "solid", segs=12, sharp=80)
    trunk.name = "TreeSocket"
    P._PARTS[-1] = (trunk, "keep", True)
    for k in range(5):
        a = k * math.tau / 5 + 0.4
        top = (x + 1.6 * math.cos(a), y + 1.6 * math.sin(a), 4.6 + 0.4 * (k % 2))
        P.rod("limb", (x + 0.15 * math.cos(a), y + 0.15 * math.sin(a), 2.8), top, 0.16, M("bark", 0.9), "soft", segs=6, r2=0.07)
        for j in range(4):
            q = (top[0] + rg.uniform(-0.9, 0.9), top[1] + rg.uniform(-0.9, 0.9), top[2] + rg.uniform(-0.1, 0.7))
            P.sphere("crown", q, (1.0, 1.0, 0.55), M("leaf_green", 0.8 + 0.5 * rg.random()), segs=8, rings=5)
    P.sphere("crown_top", (x, y, 5.5), (1.3, 1.3, 0.7), M("leaf_green", 1.0), segs=8, rings=5)
    P.torus("sacred_thread", (x, y, 1.15), 0.52, 0.025, M("cloth_red"), "soft", segs=14, msegs=4)
    P.torus("sacred_thread", (x, y, 1.25), 0.505, 0.025, M("cloth_saffron"), "soft", segs=14, msegs=4)


def build(open_centre):
    P.reset()
    rg = P.rng(8)
    platform(rg)
    railing(rg)
    S.altar((0.0, -1.35, 0.62), rg)
    for sx in (-1, 1):  # lamp posts either side of the way in
        P.rod("lamp_pole", (sx * 1.7, -HW - 0.3, 0.0), (sx * 1.7, -HW - 0.3, 1.1), 0.04, M("sal"), "soft", segs=6)
        parts.diya((sx * 1.7, -HW - 0.3, 1.1), True, 1.3)
    parts_torana.torana(0.62, True, c=(0, -HW - 0.2, 0.0))
    if not open_centre:
        sacred_tree()
    P.finish("tree_shrine_open" if open_centre else "tree_shrine", os.path.join(P.argv_out(), "tree_shrine%s.glb" % ("_open" if open_centre else "")))


if __name__ == "__main__":
    build(False)
    build(True)
