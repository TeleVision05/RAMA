"""lanka_pavilion: a lavish golden-pillared pavilion on a dark stone terrace, tiered roofs with horseshoe windows.

blender -b -P make_lanka_pavilion.py -- <out_dir>
"""
import math
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import propkit as P  # noqa: E402
import parts  # noqa: E402
from propkit import M  # noqa: E402

P.reset()
rg = P.rng(40)
H = 4.4  # half-width of the square pavilion
for i, (w, z) in enumerate(((2 * H + 3.0, 0.3), (2 * H + 2.2, 0.75), (2 * H + 1.4, 1.2))):
    P.box("terrace", (0, 0, z - 0.15), (w, w, 0.5 if i == 0 else 0.45), M("stone_dark", 0.8 + 0.1 * i), "soft")
for sx in (-1, 1):  # stair on the -Y face flanked by lion-less newel blocks
    P.box("newel", (sx * 1.7, -H - 1.3, 0.9), (0.5, 0.7, 1.0), M("stone_dark", 0.9), "soft")
for i in range(4):
    P.box("stair", (0, -H - 1.1 - 0.4 * (3 - i), 0.15 + 0.3 * i), (3.0, 0.4, 0.3 + 0.0), M("stone_dark", 0.9), "soft")
z0 = 1.2
for i in range(5):
    for j in range(5):
        if 0 < i < 4 and 0 < j < 4:
            continue
        x, y = -H + i * H / 2, -H + j * H / 2
        P.lathe("pillar", [(0, 0), (0.3, 0), (0.3, 0.2), (0.22, 0.3), (0.2, 0.5), (0.17, 3.3), (0.2, 3.5), (0.3, 3.7), (0.34, 3.9), (0, 3.9)], (x, y, z0), M("gold", 0.8), "soft", segs=12, sharp=40)
        for k in range(8):
            a = k * math.tau / 8
            P.sphere("ring_bead", (x + 0.19 * math.cos(a), y + 0.19 * math.sin(a), z0 + 1.4), (0.03,) * 3, M("brass"), segs=4, rings=3)
for sy in (-1, 1):
    P.beam("arch_beam", (-H - 0.4, sy * H, z0 + 4.1), (H + 0.4, sy * H, z0 + 4.1), 0.28, 0.4, M("gold", 0.7), "soft")
    P.beam("arch_beam", (sy * H, -H - 0.4, z0 + 4.1), (sy * H, H + 0.4, z0 + 4.1), 0.28, 0.4, M("gold", 0.7), "soft")
# a jewelled low throne in the middle and hanging lamps
P.box("seat", (0, 0.5, z0 + 0.35), (2.6, 1.4, 0.7), M("cloth_red", 0.9), "soft")
P.box("seat_trim", (0, 0.5, z0 + 0.72), (2.7, 1.5, 0.05), M("gold"), "soft")
for x in (-2.4, 2.4):
    P.rod("lamp_chain", (x, 0, z0 + 3.9), (x, 0, z0 + 2.9), 0.01, M("iron"), "soft", segs=3)
    parts.diya((x, 0, z0 + 2.8), True, 1.3)
# three tiers of hipped roof, each smaller, with chaitya windows on the faces
tiers = [(H + 1.2, z0 + 4.3, z0 + 5.9), (H - 0.3, z0 + 6.3, z0 + 7.7), (H - 1.9, z0 + 8.1, z0 + 9.3)]
for t, (hw, ez, rz) in enumerate(tiers):
    ap = 0.32 if t < 2 else 0.0
    P.box("tier_eave", (0, 0, ez - 0.05), (2 * hw + 0.2, 2 * hw + 0.2, 0.18), M("gold", 0.9), "soft")
    c = [(-hw, -hw, ez), (hw, -hw, ez), (hw, hw, ez), (-hw, hw, ez)]
    top = [(-ap, -ap, rz), (ap, -ap, rz), (ap, ap, rz), (-ap, ap, rz)]
    for k in range(4):
        a, b = c[k], c[(k + 1) % 4]
        ta, tb = top[k], top[(k + 1) % 4]
        parts.leaf_patch(a, b, ta, tb, 10, 46, 20 + t * 4 + k, width=0.34, length=1.0, base="thatch_dark")
    if t < 2:
        for sy, ex, ez2 in ((-1, (1, 0, 0), None), (1, (-1, 0, 0), None)):
            outline = parts.horseshoe(1.1, 1.3)
            P.prism("window", outline, 0.06, M("dark"), "soft", origin=(0, sy * (hw - 0.12), ez + 0.1), ex=ex, ey=(0, 0, 1), ez=(0, 1, 0))
            P.prism("window_gold", [(x * 1.12, y * 1.12 - 0.08) for x, y in outline], 0.04, M("gold"), "soft", origin=(0, sy * (hw - 0.1), ez + 0.1), ex=ex, ey=(0, 0, 1), ez=(0, 1, 0))
P.rod("finial", (0, 0, z0 + 9.2), (0, 0, z0 + 11.2), 0.06, M("gold"), "soft", segs=8, r2=0.02)
for k in range(4):
    P.sphere("finial_ball", (0, 0, z0 + 9.7 + k * 0.45), (0.2 - 0.04 * k,) * 3, M("gold"), segs=10, rings=6)
P.finish("lanka_pavilion", os.path.join(P.argv_out(), "lanka_pavilion.glb"))
