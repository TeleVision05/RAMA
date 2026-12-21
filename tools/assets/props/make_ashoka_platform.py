"""ashoka_platform: a railed stone seat where Sita sits in the Ashoka grove, a tree stub behind.

blender -b -P make_ashoka_platform.py -- <out_dir>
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
rg = P.rng(15)
HW = 1.9
P.box("footing", (0, 0, -0.3), (2 * HW + 0.5, 2 * HW + 0.5, 0.7), M("stone_dark", 0.9), "soft")
P.box("platform", (0, 0, 0.18), (2 * HW + 0.2, 2 * HW + 0.2, 0.34), M("sandstone", 0.95), "soft")
P.box("platform_top", (0, 0, 0.36), (2 * HW + 0.3, 2 * HW + 0.3, 0.05), M("sandstone", 1.05), "soft")
z0 = 0.38
for a, b in (((-HW + 0.2, -HW + 0.2), (-0.7, -HW + 0.2)), ((0.7, -HW + 0.2), (HW - 0.2, -HW + 0.2)), ((-HW + 0.2, -HW + 0.2), (-HW + 0.2, HW - 0.2)),
             ((HW - 0.2, -HW + 0.2), (HW - 0.2, HW - 0.2)), ((-HW + 0.2, HW - 0.2), (HW - 0.2, HW - 0.2))):
    S.vedika_run((a[0], a[1], z0), (b[0], b[1], z0), rg, h=1.0, posts_gap=1.4)
for sx in (-1, 1):
    P.box("gate_post", (sx * 0.7, -HW + 0.2, z0 + 0.65), (0.3, 0.3, 1.3), M("sandstone", 1.0), "soft")
# the seat: a plain stone slab on two cheeks, as the early reliefs show for seated figures
P.box("seat_cheek", (-0.7, 0.55, z0 + 0.18), (0.25, 0.8, 0.36), M("stone", 0.95), "soft")
P.box("seat_cheek", (0.7, 0.55, z0 + 0.18), (0.25, 0.8, 0.36), M("stone", 0.95), "soft")
P.box("seat_slab", (0, 0.55, z0 + 0.4), (1.8, 0.9, 0.1), M("sandstone", 1.1), "soft")
P.box("seat_mat", (0, 0.55, z0 + 0.47), (1.1, 0.7, 0.04), M("grass", 1.0), "soft")
trunk = P.lathe("TreeSocket", [(0, 0.0), (0.55, 0.0), (0.42, 0.5), (0.34, 1.6), (0.36, 2.6), (0.0, 2.65)], (0.0, 1.0, z0), M("bark", 0.95), "solid", segs=10, sharp=80)
P._PARTS[-1] = (trunk, "keep", True)
for i in range(14):  # fallen ashoka blossoms, orange-red clusters
    a = rg.uniform(0, math.tau)
    r = rg.uniform(0.2, 1.4)
    P.sphere("blossom", (r * math.cos(a), 0.4 + r * math.sin(a) * 0.5, z0 + 0.06), (0.05,) * 3, M("cloth_saffron" if i % 2 else "marigold", 0.9), segs=5, rings=3)
parts.pot((1.2, 1.2, z0), "water", 0.7, seed=2)
P.finish("ashoka_platform", os.path.join(P.argv_out(), "ashoka_platform.glb"))
