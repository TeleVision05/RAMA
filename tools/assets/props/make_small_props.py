"""Small scatter props: pots, jars, baskets, kalasha, oil lamp, quern, fence and vedika segments.

blender -b -P make_small_props.py -- <out_dir>
"""
import math
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import propkit as P  # noqa: E402
import parts  # noqa: E402
import parts_shrine as S  # noqa: E402
from propkit import M  # noqa: E402

OUT = P.argv_out()


def save(name):
    P.finish(name, os.path.join(OUT, name + ".glb"))


def pots():
    P.reset()
    parts.pot((0, 0, 0), "water", 1.0, seed=1, segs=14)
    save("pot_water")
    P.reset()
    parts.pot((0, 0, 0), "jar", 1.0, seed=3)
    P.lathe("jar_lid", [(0, 0), (0.17, 0), (0.15, 0.04), (0.06, 0.07), (0.05, 0.12), (0, 0.13)], (0, 0, 0.77), M("pot_dark"), "soft", segs=12)
    P.torus("jar_rope", (0, 0, 0.42), 0.285, 0.014, M("rope"), "soft", segs=16, msegs=4)
    save("storage_jar")
    P.reset()
    parts.kalasha((0, 0, 0), 1.0)
    save("kalasha")


def basket():
    P.reset()
    prof = [(0, 0)]
    n = 14
    for i in range(n + 1):
        t = i / n
        prof.append((0.19 + 0.09 * t + (0.012 if i % 2 else 0.0), 0.02 + 0.30 * t))
    prof += [(0.29, 0.32), (0.265, 0.325), (0.25, 0.30)]
    P.lathe("basket_body", prof, (0, 0, 0), M("bamboo", 0.9), "soft", segs=14, sharp=70)
    # The rim was dark old bamboo round an empty mouth, so from above the basket read as a dark
    # ring lying on the ground (a torus). A light rim and a heap of grain filling the mouth make
    # it a full basket from every side.
    P.torus("basket_rim", (0, 0, 0.32), 0.275, 0.018, M("bamboo"), "soft", segs=14, msegs=4)
    P.lathe("basket_grain", [(0, 0.26), (0.255, 0.27), (0.24, 0.31), (0.17, 0.36), (0.08, 0.39), (0, 0.40)], (0, 0, 0), M("jasmine", 0.8), "soft", segs=14, sharp=70)
    save("basket")


def lamp():
    """A standing lamp: a tapered timber post with a clay dish on a bracket."""
    P.reset()
    P.rod("lamp_post", (0, 0, -0.05), (0, 0, 0.95), 0.06, M("sal", 0.95), "soft", segs=6, r2=0.04)
    P.lathe("lamp_base", [(0, 0), (0.12, 0), (0.1, 0.06), (0.05, 0.08), (0, 0.08)], (0, 0, 0), M("stone"), "soft", segs=8)
    P.box("lamp_shelf", (0, 0, 0.95), (0.20, 0.20, 0.035), M("teak"), "soft")
    parts.diya((0, 0, 0.97), True, 1.5)
    save("oil_lamp")


def quern():
    P.reset()
    P.lathe("quern_lower", [(0, 0), (0.36, 0), (0.36, 0.09), (0.30, 0.13), (0, 0.13)], (0, 0, 0), M("stone", 0.85), "soft", segs=16)
    P.lathe("quern_upper", [(0, 0.13), (0.30, 0.13), (0.30, 0.22), (0.12, 0.25), (0.06, 0.25), (0.06, 0.13)], (0, 0, 0), M("stone", 1.0), "soft", segs=16)
    P.rod("quern_handle", (0.2, 0, 0.22), (0.2, 0, 0.42), 0.02, M("sal"), "soft", segs=5)
    P.lathe("flour", [(0.30, 0), (0.46, 0), (0.40, 0.03), (0.30, 0.04)], (0, 0, 0.0), M("cloth_white", 0.9), "soft", segs=16)
    save("quern")


def fences():
    P.reset()
    parts.wattle_fence((-1.2, 0, 0), (1.2, 0, 0), 1.05, gap=0.8, seed=2)
    save("wattle_fence")
    P.reset()
    rg = P.rng(5)
    S.vedika_run((-1.5, 0, 0), (1.5, 0, 0), rg, h=1.2, posts_gap=1.5)
    save("vedika_segment")


if __name__ == "__main__":
    pots()
    basket()
    lamp()
    quern()
    fences()
