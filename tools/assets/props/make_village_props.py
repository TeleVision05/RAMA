"""Village furniture: loom, drying rack, bullock cart and market stall.

blender -b -P make_village_props.py -- <out_dir>
"""
import math
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import propkit as P  # noqa: E402
import parts  # noqa: E402
from propkit import M  # noqa: E402
from mathutils import Vector  # noqa: E402

OUT = P.argv_out()


def save(name):
    P.finish(name, os.path.join(OUT, name + ".glb"))


def cart():
    P.reset()
    rg = P.rng(7)
    wr = 0.64
    for sy in (-1, 1):
        parts.wheel((0, sy * 0.82, wr), wr)
    P.rod("axle", (0, -0.95, wr), (0, 0.95, wr), 0.04, M("sal"), "soft", segs=6)
    for sy in (-1, 1):
        P.beam("bed_beam", (-1.25, sy * 0.62, wr + 0.12), (1.25, sy * 0.62, wr + 0.12), 0.12, 0.12, M("sal"), "soft", up=(0, 0, 1))
        P.beam("shaft", (-1.0, sy * 0.38, wr + 0.12), (2.7, sy * 0.30, wr + 0.35), 0.07, 0.08, M("sal", 0.9), "soft")
    n = 9
    for i in range(n):
        x = -1.2 + 2.4 * (i + 0.5) / n
        P.box("bed_plank", (x, 0, wr + 0.2), (2.4 / n * 0.92, 1.45, 0.05), M("teak", 0.8 + 0.3 * rg.random()), "soft")
    for sy in (-1, 1):  # side rails: slim posts and a rail, a bamboo-built cart box
        for x in (-1.15, -0.4, 0.4, 1.15):
            P.rod("rail_post", (x, sy * 0.72, wr + 0.2), (x, sy * 0.72, wr + 0.85), 0.03, M("bamboo", 0.9), "soft", segs=5)
        P.rod("side_rail", (-1.15, sy * 0.72, wr + 0.85), (1.15, sy * 0.72, wr + 0.85), 0.03, M("bamboo_old"), "soft", segs=5)
        P.rod("side_rail", (-1.15, sy * 0.72, wr + 0.5), (1.15, sy * 0.72, wr + 0.5), 0.03, M("bamboo_old"), "soft", segs=5)
    P.rod("tail_rail", (-1.15, -0.72, wr + 0.6), (-1.15, 0.72, wr + 0.6), 0.03, M("bamboo_old"), "soft", segs=5)
    # yoke at the end of the shafts, and a sack of grain in the bed
    P.rod("yoke", (2.65, -0.62, wr + 0.62), (2.65, 0.62, wr + 0.62), 0.06, M("teak", 0.9), "soft", segs=7)
    for sy in (-1, 1):
        P.rod("yoke_peg", (2.65, sy * 0.28, wr + 0.62), (2.65, sy * 0.28, wr + 0.2), 0.025, M("sal"), "soft", segs=5)
    P.sphere("sack", (-0.2, 0.15, wr + 0.5), (0.45, 0.3, 0.28), M("cloth_white", 0.8), segs=10, rings=6)
    P.sphere("sack", (0.55, -0.2, wr + 0.45), (0.4, 0.28, 0.24), M("hide", 0.9), segs=10, rings=6)
    P.rod("prop_pole", (2.1, 0, 0.0), (1.9, 0, wr + 0.3), 0.04, M("sal"), "soft", segs=5)
    save("bullock_cart")


def drying_rack():
    P.reset()
    rg = P.rng(3)
    L, h = 3.0, 1.6
    for sx in (-1, 1):
        for sy in (-1, 1):
            P.rod("rack_leg", (sx * L / 2, sy * 0.5, 0.0), (sx * L / 2 * 0.98, 0, h), 0.05, M("sal", 0.9), "soft", segs=6)
    P.rod("rack_bar", (-L / 2 - 0.2, 0, h), (L / 2 + 0.2, 0, h), 0.045, M("bamboo"), "soft", segs=6)
    P.rod("rack_low", (-L / 2, -0.3, 0.8), (L / 2, -0.3, 0.8), 0.035, M("bamboo_old"), "soft", segs=5)
    cols = ["cloth_saffron", "cloth_red", "cloth_white", "cloth_saffron"]
    for i in range(4):
        x0 = -L / 2 + 0.25 + i * 0.7
        w, d = 0.55, rg.uniform(0.55, 0.95)
        verts, faces = [], []
        for s in range(5):
            u = s / 4
            verts += [(x0 + w * u, 0.012 * math.sin(u * math.pi * 2), h - 0.03), (x0 + w * u, 0.02 + 0.03 * math.sin(u * math.pi), h - 0.03 - d)]
        for s in range(4):
            faces.append((s * 2, s * 2 + 2, s * 2 + 3, s * 2 + 1))
        P._mk("cloth", verts, faces, M(cols[i], 0.95), "soft")
    save("drying_rack")


def loom():
    """A pit-less frame loom: two posts, cloth beam and warp beam, warp threads, a half-woven cloth."""
    P.reset()
    for sx in (-1, 1):
        for sy in (-1, 1):
            P.rod("loom_post", (sx * 0.8, sy * 0.45, 0.0), (sx * 0.8, sy * 0.45, 1.55), 0.045, M("sal", 0.9), "soft", segs=6)
        P.beam("loom_side", (sx * 0.8, -0.45, 1.5), (sx * 0.8, 0.45, 1.5), 0.07, 0.07, M("teak"), "soft")
        P.beam("loom_side", (sx * 0.8, -0.45, 0.5), (sx * 0.8, 0.45, 0.5), 0.07, 0.07, M("teak"), "soft")
    P.rod("warp_beam", (-0.95, 0.45, 1.5), (0.95, 0.45, 1.5), 0.05, M("teak"), "soft", segs=7)
    P.rod("cloth_beam", (-0.95, -0.45, 1.5), (0.95, -0.45, 1.5), 0.05, M("teak"), "soft", segs=7)
    P.rod("lower_beam", (-0.95, 0.45, 0.5), (0.95, 0.45, 0.5), 0.045, M("sal"), "soft", segs=7)
    for i in range(24):
        x = -0.72 + 1.44 * i / 23
        P.rod("warp", (x, 0.45, 0.5), (x, 0.45, 1.5), 0.004, M("cloth_white", 0.9), "soft", segs=3)
    P.box("cloth", (0, 0.45, 1.15), (1.5, 0.012, 0.6), M("cloth_red", 0.9), "soft")
    P.box("cloth_edge", (0, 0.45, 0.72), (1.5, 0.012, 0.08), M("cloth_saffron"), "soft")
    P.beam("shuttle", (-0.3, 0.0, 0.62), (0.3, 0.0, 0.62), 0.05, 0.03, M("old_wood"), "soft")
    P.box("weaver_stool", (0.0, -0.9, 0.17), (0.5, 0.3, 0.34), M("teak", 0.8), "soft")
    save("loom")


def market_stall():
    P.reset()
    rg = P.rng(11)
    for sx in (-1, 1):
        for sy in (-1, 1):
            h = 2.3 if sy < 0 else 2.0
            P.rod("stall_post", (sx * 1.3, sy * 0.9, 0.0), (sx * 1.3, sy * 0.9, h), 0.05, M("sal", 0.9), "soft", segs=6)
    P.rod("ridge", (-1.5, -0.9, 2.3), (1.5, -0.9, 2.3), 0.04, M("bamboo"), "soft", segs=5)
    P.rod("ridge", (-1.5, 0.9, 2.0), (1.5, 0.9, 2.0), 0.04, M("bamboo"), "soft", segs=5)
    # a striped cloth awning sagging between the poles, one band per colour
    for k in range(10):
        x0 = -1.5 + 0.3 * k
        verts = [(x0, -0.98, 2.28), (x0 + 0.3, -0.98, 2.28), (x0 + 0.3, 0.0, 2.2), (x0, 0.0, 2.2), (x0 + 0.3, 0.98, 1.99), (x0, 0.98, 1.99)]
        P._mk("awning", verts, [(0, 1, 2, 3), (3, 2, 4, 5)], M("cloth_saffron" if k % 2 else "cloth_white", 0.95), "soft")
    P.box("counter", (0, -0.55, 0.78), (2.4, 0.7, 0.05), M("teak", 0.9), "soft")
    for sx in (-1, 1):
        P.beam("counter_leg", (sx * 1.1, -0.55, 0.0), (sx * 1.1, -0.55, 0.78), 0.08, 0.08, M("sal"), "soft")
    for i, (x, col) in enumerate(((-0.8, "marigold"), (-0.2, "brick"), (0.4, "leaf_green"), (0.95, "jasmine"))):
        parts.pot((x, -0.55, 0.805), "bowl", 1.1, seed=i)
        for j in range(9):
            P.sphere("produce", (x + rg.uniform(-0.09, 0.09), -0.55 + rg.uniform(-0.09, 0.09), 0.9 + 0.03 * (j % 3)), (0.06,) * 3, M(col, 0.85 + 0.3 * rg.random()), segs=6, rings=4)
    # balance: a beam on a post with two brass pans hung on cords
    P.rod("balance_post", (-1.1, -0.2, 0.8), (-1.1, -0.2, 1.55), 0.025, M("sal"), "soft", segs=5)
    P.rod("balance_beam", (-1.4, -0.2, 1.55), (-0.8, -0.2, 1.55), 0.015, M("brass"), "soft", segs=5)
    for x in (-1.4, -0.8):
        P.lathe("pan", [(0, 0), (0.1, 0), (0.12, 0.03), (0.0, 0.01)], (x, -0.2, 1.15), M("brass"), "soft", segs=10)
        for a in (0, 2.1, 4.2):
            P.rod("cord", (x, -0.2, 1.55), (x + 0.09 * math.cos(a), -0.2 + 0.09 * math.sin(a), 1.16), 0.004, M("rope"), "soft", segs=3)
    P.box("bench", (0.6, 0.45, 0.25), (1.6, 0.4, 0.05), M("old_wood"), "soft")
    parts.pot((-0.9, 0.5, 0.0), "jar", 0.8, seed=5)
    parts.pot((1.2, 0.55, 0.0), "water", 1.0, seed=6)
    save("market_stall")


if __name__ == "__main__":
    cart()
    drying_rack()
    loom()
    market_stall()
