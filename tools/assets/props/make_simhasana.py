"""simhasana (the lion throne with its parasol) and paduka (sandals on a cushioned stool).

blender -b -P make_simhasana.py -- <out_dir>
"""
import math
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import propkit as P  # noqa: E402
import parts  # noqa: E402
from propkit import M  # noqa: E402

OUT = P.argv_out()


def lion(c, face, rg, s=1.0):
    """A stylised crouching lion: body, haunch, mane, head, mouth and tail."""
    x, y, z = c
    gold = M("gold", 0.9)
    P.sphere("lion_body", (x, y + 0.0, z + 0.34 * s), (0.30 * s, 0.50 * s, 0.26 * s), gold, segs=10, rings=6)
    P.sphere("lion_haunch", (x, y + 0.26 * s * face * -1, z + 0.34 * s), (0.26 * s, 0.26 * s, 0.28 * s), gold, segs=8, rings=5)
    P.sphere("lion_chest", (x, y + 0.3 * s * face, z + 0.46 * s), (0.25 * s, 0.22 * s, 0.30 * s), gold, segs=8, rings=5)
    P.sphere("lion_mane", (x, y + 0.40 * s * face, z + 0.68 * s), (0.28 * s, 0.22 * s, 0.30 * s), M("brass", 0.7), segs=10, rings=6)
    P.sphere("lion_head", (x, y + 0.50 * s * face, z + 0.66 * s), (0.17 * s, 0.17 * s, 0.17 * s), gold, segs=8, rings=5)
    P.box("lion_jaw", (x, y + 0.64 * s * face, z + 0.60 * s), (0.14 * s, 0.14 * s, 0.07 * s), gold, "soft")
    for sx in (-1, 1):
        P.rod("lion_paw", (x + sx * 0.14 * s, y + 0.50 * s * face, z + 0.28 * s), (x + sx * 0.14 * s, y + 0.62 * s * face, z + 0.0), 0.06 * s, gold, "soft", segs=6)
        P.sphere("lion_eye", (x + sx * 0.08 * s, y + 0.64 * s * face, z + 0.72 * s), (0.02 * s,) * 3, M("dark"), segs=4, rings=3)
    P.tube("lion_tail", [P.V(x, y - 0.45 * s * face, z + 0.4 * s), P.V(x, y - 0.60 * s * face, z + 0.6 * s), P.V(x, y - 0.5 * s * face, z + 0.8 * s)], 0.035 * s, gold, "soft", segs=5)


def throne():
    P.reset()
    rg = P.rng(2)
    P.box("dais_low", (0, 0, 0.10), (3.0, 2.0, 0.2), M("sandstone", 0.9), "soft")
    P.box("dais", (0, 0, 0.32), (2.6, 1.6, 0.25), M("sandstone", 1.0), "soft")
    P.box("dais_trim", (0, 0, 0.46), (2.7, 1.7, 0.04), M("gold"), "soft")
    for sx in (-1, 1):
        lion((sx * 0.85, -0.55, 0.48), 1, rg, 1.0)
        lion((sx * 0.85, 0.50, 0.48), -1, rg, 1.0)
    P.box("seat_base", (0, 0, 0.95), (1.7, 1.1, 0.5), M("teak", 0.85), "soft")
    P.box("seat_trim", (0, 0, 1.21), (1.78, 1.18, 0.05), M("gold"), "soft")
    P.box("cushion", (0, 0.02, 1.29), (1.5, 0.95, 0.13), M("cloth_red", 1.0), "soft")
    P.box("bolster", (0, 0.40, 1.5), (1.3, 0.2, 0.3), M("cloth_saffron", 0.95), "soft")
    for sx in (-1, 1):
        P.box("armrest", (sx * 0.78, 0.0, 1.46), (0.16, 0.95, 0.12), M("teak"), "soft")
        P.box("arm_post", (sx * 0.78, -0.4, 1.35), (0.12, 0.12, 0.26), M("gold"), "soft")
    # the arched back, a makara torana: two posts, a horseshoe frame, scroll tails
    for sx in (-1, 1):
        P.rod("back_post", (sx * 0.85, 0.5, 1.2), (sx * 0.85, 0.5, 2.9), 0.07, M("teak", 0.9), "soft", segs=8)
    arch = [(0.85 * math.cos(t), 2.85 + 0.55 * math.sin(t)) for t in [math.pi * i / 18 for i in range(19)]]
    P.tube("back_arch", [P.V(x, 0.5, z) for x, z in arch], 0.06, M("gold"), "soft", segs=8)
    P.box("back_panel", (0, 0.52, 1.95), (1.65, 0.05, 1.3), M("cloth_red", 0.8), "soft")
    for sx in (-1, 1):
        P.sphere("makara_head", (sx * 0.92, 0.5, 2.0), (0.12, 0.12, 0.14), M("gold"), segs=8, rings=5)
    # parasol on a tall pole behind: cone, rim, fringe and a brass finial
    P.rod("parasol_pole", (0, 0.75, 0.2), (0, 0.75, 3.85), 0.04, M("teak"), "soft", segs=7)
    P.lathe("chhatra", [(0, 4.55), (0.25, 4.35), (0.85, 3.98), (1.2, 3.9), (1.2, 3.84), (0.8, 3.9), (0, 4.0)], (0, 0.75, 0.0), M("cloth_white", 0.95), "soft", segs=20, sharp=60)
    P.torus("chhatra_rim", (0, 0.75, 3.87), 1.2, 0.03, M("gold"), "soft", segs=24, msegs=5)
    for i in range(28):
        a = i * math.tau / 28
        P.rod("fringe", (1.2 * math.cos(a), 0.75 + 1.2 * math.sin(a), 3.87), (1.2 * math.cos(a), 0.75 + 1.2 * math.sin(a), 3.7), 0.012, M("gold"), "soft", segs=3)
    P.rod("finial", (0, 0.75, 4.55), (0, 0.75, 4.82), 0.03, M("gold"), "soft", segs=6, r2=0.012)
    P.sphere("finial_ball", (0, 0.75, 4.6), (0.07,) * 3, M("gold"), segs=8, rings=5)
    # a footstool before the lions
    P.box("footstool", (0, -0.85, 0.28), (0.8, 0.4, 0.16), M("cloth_red", 0.9), "soft")
    P.finish("simhasana", os.path.join(OUT, "simhasana.glb"))


def paduka():
    P.reset()
    P.box("stool", (0, 0, 0.2), (0.85, 0.85, 0.4), M("teak", 0.85), "soft")
    P.box("stool_trim", (0, 0, 0.41), (0.9, 0.9, 0.03), M("gold"), "soft")
    P.box("cushion", (0, 0, 0.47), (0.78, 0.78, 0.11), M("cloth_saffron", 0.95), "soft")
    for sx in (-1, 1):
        P.box("cushion_tassel", (sx * 0.41, -0.41, 0.46), (0.05, 0.05, 0.06), M("gold"), "soft")
    for sx in (-0.17, 0.17):
        # sole: an elongated rounded slab; the toe knob (kharava) between the first two toes
        P.sphere("paduka_sole", (sx, 0.0, 0.54), (0.085, 0.21, 0.018), M("sal", 0.9), segs=10, rings=5)
        P.rod("paduka_knob", (sx, 0.13, 0.54), (sx, 0.13, 0.62), 0.017, M("brass"), "soft", segs=6, r2=0.012)
        P.sphere("paduka_knob_top", (sx, 0.13, 0.625), (0.026,) * 3, M("brass"), segs=6, rings=4)
        P.sphere("paduka_heel", (sx, -0.16, 0.56), (0.05, 0.05, 0.02), M("gold"), segs=6, rings=4)
    for i in range(9):
        a = i * math.tau / 9
        P.sphere("petal", (0.26 * math.cos(a) * 1.0 + 0.0, 0.26 * math.sin(a) * 0.9, 0.55), (0.03,) * 3, M("marigold", 0.9 + 0.1 * (i % 3)), segs=5, rings=3)
    parts.diya((0.55, -0.05, 0.0), True, 1.0)
    P.finish("paduka", os.path.join(OUT, "paduka.glb"))


throne()
paduka()
