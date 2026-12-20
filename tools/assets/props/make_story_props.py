"""Small set-dressing props for the story places.

open_pavilion    an open timber hall under leaf thatch: Janaka's yajna-shala, with room for the bow cart
garland_post     a timber post hung with marigold garlands, for the vanara hill
rock_shelter     a rock overhang with a ledge platform, for Rishyamukha (natural rock, no building)
paduka_altar     a low brick altar with steps, where the sandals can stand
swept_yard       a disc of swept earth with raking rings, the floor of a hermitage yard
kusha_seat       a woven seat of kusha grass on a deer skin
ashoka_tree      a saraca: short bole, dark dome of leaf, orange-red flower heads

blender -b -P make_story_props.py -- <out_dir>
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


def open_pavilion():
    P.reset()
    rg = P.rng(51)
    HX, HY = 5.6, 3.3
    eave, ridge = 2.7, 4.5
    P.box("floor", (0, 0, 0.12), (2 * HX + 1.0, 2 * HY + 1.0, 0.24), M("mud", 1.05), "soft")
    P.box("floor_edge", (0, 0, 0.04), (2 * HX + 1.5, 2 * HY + 1.5, 0.09), M("mud_dark"), "soft")
    xs = [-HX + i * 2 * HX / 4 for i in range(5)]
    for x in xs:
        for sy in (-1, 1):
            parts.post_cap((x, sy * HY, 0.2), eave - 0.1, 0.11, M("sal", 0.85 + 0.2 * rg.random()), "soft")
    for sy in (-1, 1):
        P.beam("eave_beam", (-HX - 0.4, sy * HY, eave + 0.05), (HX + 0.4, sy * HY, eave + 0.05), 0.2, 0.22, M("teak", 0.9), "soft", up=(0, 0, 1))
        P.beam("brace_rail", (-HX, sy * HY, eave - 0.7), (HX, sy * HY, eave - 0.7), 0.1, 0.1, M("sal"), "soft", up=(0, 0, 1))
    P.rod("ridge_pole", (-HX - 0.9, 0, ridge), (HX + 0.9, 0, ridge), 0.12, M("teak", 0.9), "soft", segs=7)
    for x in xs:
        P.rod("king_post", (x, 0, eave), (x, 0, ridge), 0.07, M("sal"), "soft", segs=6)
        for sy in (-1, 1):
            P.rod("rafter", (x, 0, ridge), (x, sy * (HY + 0.9), eave - 0.2), 0.05, M("bamboo", 0.9), "soft", segs=5)
        P.rod("tie_beam", (x, -HY, eave - 0.05), (x, HY, eave - 0.05), 0.07, M("sal", 0.95), "soft", segs=6)
    for sgn in (-1, 1):
        parts.leaf_patch((-HX - 0.8, sgn * (HY + 0.95), eave - 0.2), (HX + 0.8, sgn * (HY + 0.95), eave - 0.2),
                         (-HX - 0.8, 0, ridge + 0.02), (HX + 0.8, 0, ridge + 0.02), 14, 60, 11 + sgn, length=0.95)
    P.rod("ridge_cap", (-HX - 1.0, 0, ridge + 0.1), (HX + 1.0, 0, ridge + 0.1), 0.15, M("leaf_dry", 0.9), "soft", segs=7)
    for i in range(4):  # garlands swagged between the posts along the front
        pts = parts.sagging((xs[i], -HY - 0.05, eave - 0.3), (xs[i + 1], -HY - 0.05, eave - 0.3), 0.35, 10)
        parts.garland(pts, 0.04, seed=i + 1)
    for sx in (-1, 1):  # two brass lamps on stands at the head of the hall
        P.rod("lamp_stand", (sx * (HX - 0.8), -HY + 1.0, 0.24), (sx * (HX - 0.8), -HY + 1.0, 1.3), 0.03, M("brass"), "soft", segs=6)
        parts.diya((sx * (HX - 0.8), -HY + 1.0, 1.3), True, 1.2)
    P.box("dais", (HX - 2.2, 0, 0.5), (3.4, 2.6, 0.5), M("brick_old", 0.9), "soft")
    P.box("dais_mat", (HX - 2.2, 0, 0.76), (3.0, 2.2, 0.03), M("cloth_red", 0.8), "soft")
    save("open_pavilion")


def garland_post():
    P.reset()
    rg = P.rng(52)
    P.rod("post", (0, 0, -0.3), (0, 0, 2.7), 0.12, M("sal", 0.9), "soft", segs=8, r2=0.1)
    P.box("cap", (0, 0, 2.76), (0.34, 0.34, 0.07), M("teak"), "soft")
    P.beam("crossbar", (-0.9, 0, 2.3), (0.9, 0, 2.3), 0.09, 0.1, M("teak", 0.9), "soft", up=(0, 0, 1))
    for z, r in ((0.05, 0.3), (0.2, 0.22)):
        P.lathe("stones", [(0, 0), (r, 0), (r * 0.85, 0.12), (0, 0.13)], (0, 0, z - 0.1), M("stone", 0.9), "soft", segs=10)
    pts = parts.sagging((-0.9, 0.0, 2.25), (0.0, 0.0, 2.7), 0.2, 10)
    parts.garland(pts, 0.05, seed=3)
    pts = parts.sagging((0.0, 0.0, 2.7), (0.9, 0.0, 2.25), 0.2, 10)
    parts.garland(pts, 0.05, seed=4)
    pts = parts.sagging((-0.9, 0.0, 2.2), (0.9, 0.0, 2.2), 0.5, 14)
    parts.garland(pts, 0.05, seed=5)
    for i in range(4):  # red cloth streamers
        P.beam("streamer", (-0.7 + 0.45 * i, 0.04, 2.3), (-0.7 + 0.45 * i + rg.uniform(-0.05, 0.05), 0.06, 1.6 - 0.1 * i), 0.07, 0.01, M("cloth_red", 0.9), up=(0, 1, 0), w2=0.04, h2=0.008)
    save("garland_post")


def rock_shelter():
    P.reset()
    rg = P.rng(53)
    # back wall: tall boulders in an arc, with a dark mouth between two of them
    for i in range(9):
        a = math.radians(-70 + 17.5 * i)
        x, y = 4.2 * math.sin(a), 2.6 + 3.2 * math.cos(a)
        if i == 4:
            continue
        r = rg.uniform(1.5, 2.2)
        parts.boulder((x, y, 0.9 + rg.uniform(0, 0.8)), r, 200 + i, M("stone", 0.7 + 0.3 * rg.random()), "solid_wallrock", squash=1.15)
    # the lintel slab over the mouth and the overhang
    parts.boulder((0, 4.6, 3.4), 2.6, 260, M("stone", 0.9), "solid_wallrock", squash=0.45)
    P.box("mouth_dark", (0, 5.2, 1.4), (2.2, 1.2, 2.6), M("dark"), "soft")
    # ledge: a flat slab raised on stones in front of the mouth, reached by stepping stones
    P.box("ledge", (0, 1.7, 0.25), (6.4, 3.0, 1.1), M("sandstone", 0.8), "solid_wallledge")
    for i, x in enumerate((-2.6, -0.9, 0.9, 2.6)):
        parts.boulder((x, 1.0 + 0.2 * (i % 2), 0.25), 0.7, 300 + i, M("stone", 0.9), "soft", squash=0.8)
    for i, x in enumerate((-1.0, 0.2, 1.4)):
        parts.boulder((x, -0.9 + 0.3 * i, 0.15), 0.55, 320 + i, M("stone", 0.85), "soft", squash=0.5)
    # a few cut poles and a hide on the ledge: the vanaras' own, not a built hall
    for sx in (-1, 1):
        P.rod("ledge_pole", (sx * 2.9, 0.6, 0.8), (sx * 2.9, 0.6, 3.2), 0.1, M("sal", 0.85), "soft", segs=6)
    P.rod("hide_line", (-2.9, 0.6, 2.9), (2.9, 0.6, 2.9), 0.03, M("rope"), "soft", segs=4)
    P.beam("hide", (-1.3, 0.6, 2.9), (-0.2, 0.6, 2.9), 0.9, 0.02, M("hide", 0.9), up=(0, 1, 0), w2=0.8, h2=0.02)
    P.box("hide_mat", (1.5, 2.0, 0.83), (1.6, 1.0, 0.04), M("hide", 0.9), "soft", rot=(0, 0, 0.3))
    save("rock_shelter")


def paduka_altar():
    P.reset()
    rg = P.rng(54)
    S.brick_block((0, 0, 0.2), (1.9, 1.9, 0.4), 4, rg, "brick_old", "soft")
    P.box("top", (0, 0, 0.43), (2.05, 2.05, 0.06), M("sandstone", 1.0), "soft")
    for k in range(2):
        P.box("step", (0, -1.2 - 0.3 * k, 0.1 + 0.1 * (1 - k) - 0.0), (1.2 - 0.2 * k, 0.4, 0.2 - 0.1 * k + 0.1), M("brick", 0.9), "soft")
    P.box("cloth", (0, 0, 0.47), (1.3, 1.3, 0.02), M("cloth_saffron", 0.9), "soft")
    for sx in (-1, 1):
        parts.diya((sx * 0.8, -0.5, 0.46), True, 1.0)
    parts.pot((0.75, 0.6, 0.46), "kalasha", 0.8, mat=M("brass"))
    for i in range(8):
        a = rg.uniform(0, math.tau)
        P.sphere("flower", (0.8 * math.cos(a) * 0.9, -0.1 + 0.8 * math.sin(a) * 0.9, 0.49), (0.04,) * 3, M("marigold" if i % 3 else "jasmine"), segs=6, rings=4)
    save("paduka_altar")


def swept_yard():
    P.reset()
    P.lathe("yard", [(0, 0), (4.0, 0), (4.0, 0.018), (0, 0.022)], (0, 0, 0.0), M("earth", 1.12), "soft", segs=28)
    for r in (1.2, 2.0, 2.8, 3.5):  # the broom's arcs
        P.torus("sweep", (0, 0, 0.026), r, 0.014, M("mud", 1.18), "soft", segs=36, msegs=3)
    save("swept_yard")


def kusha_seat():
    P.reset()
    P.box("skin", (0, 0, 0.02), (0.9, 0.7, 0.025), M("hide", 0.9), "soft", rot=(0, 0, 0.2))
    P.box("mat", (0, 0, 0.04), (0.75, 0.55, 0.035), M("grass", 1.05), "soft", rot=(0, 0, 0.2))
    for i in range(9):
        x = -0.3 + 0.075 * i
        P.rod("blade", (x, -0.25, 0.05), (x + 0.02, 0.25, 0.062), 0.012, M("grass", 1.1 + 0.05 * (i % 3)), "soft", segs=3)
    for i in range(7):  # loose tips standing at the back
        P.rod("tip", (-0.3 + 0.1 * i, 0.3, 0.05), (-0.3 + 0.1 * i + 0.03, 0.34, 0.32 + 0.03 * (i % 3)), 0.008, M("grass", 1.15), "soft", segs=3, r2=0.002)
    save("kusha_seat")


def ashoka_tree():
    """Saraca: a short bole under a dense dark dome of foliage, studded with orange-red flower heads."""
    P.reset()
    rg = P.rng(55)
    P.lathe("bole", [(0, -0.2), (0.34, -0.2), (0.28, 0.6), (0.24, 1.6), (0.28, 2.3), (0.0, 2.4)], (0, 0, 0), M("bark", 0.95), "soft", segs=10, sharp=70)
    for i in range(14):
        a = i * 2.4
        r = 0.4 + 1.3 * ((i * 7) % 5) / 4
        z = 2.7 + 1.5 * (1 - r / 2.0) + 0.3 * rg.random()
        P.sphere("crown", (r * math.cos(a), r * math.sin(a), z), (1.0, 1.0, 0.7), M("leaf_green", 0.55 + 0.25 * rg.random()), segs=9, rings=6)
    for i in range(26):
        a = rg.uniform(0, math.tau)
        r = rg.uniform(0.3, 2.0)
        z = 2.9 + 1.4 * (1 - r / 2.2) + rg.uniform(-0.2, 0.3)
        P.sphere("blossom", (r * math.cos(a) * 0.9, r * math.sin(a) * 0.9, z), (0.17, 0.17, 0.13), M("cloth_saffron" if i % 3 else "marigold", 0.95), segs=6, rings=4)
    save("ashoka_tree")


open_pavilion()
ashoka_tree()
garland_post()
rock_shelter()
paduka_altar()
swept_yard()
kusha_seat()
