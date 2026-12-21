"""The four things the Forest Day quest sends the player to gather, as small models.

gather_fruit     a low fruiting shrub, branches bent with orange fruit
gather_roots     a scraped patch of earth with leafy tops and tubers half out of the ground
gather_firewood  a bundle of dry branches bound with rope, with a few more laid beside it
gather_water     a water pot standing on a flat stone at the river's edge, a dipper in it

Each is about a metre across so it reads as one "patch" from the path. No collision.

blender -b -P make_gather_props.py -- <out_dir>
"""
import math
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import propkit as P  # noqa: E402
import parts  # noqa: E402
from propkit import M  # noqa: E402

OUT = P.argv_out()


def save(name):
    P.finish(name, os.path.join(OUT, name + ".glb"))


def fruit():
    P.reset()
    rg = P.rng(41)
    for i in range(5):  # stems rising from one root crown, each bent outward
        a = i * 2 * math.pi / 5 + rg.uniform(-0.2, 0.2)
        tip = (0.55 * math.cos(a), 0.55 * math.sin(a), 0.78 + 0.1 * rg.random())
        mid = (0.25 * math.cos(a), 0.25 * math.sin(a), 0.55)
        P.tube("stem", [P.V(0, 0, 0.0), P.V(*mid), P.V(*tip)], 0.035, M("bark", 0.9), "soft", segs=5, taper=lambda t: 1.0 - 0.6 * t)
        for k in range(5):  # leaf clusters along the stem
            t = 0.35 + 0.15 * k
            c = (tip[0] * t + 0.0, tip[1] * t, 0.15 + (tip[2] - 0.15) * t)
            P.sphere("leaf_mass", (c[0], c[1], c[2] + 0.04), (0.17, 0.17, 0.11), M("leaf_green", 0.8 + 0.3 * rg.random()), segs=7, rings=4)
        for k in range(3):  # fruit hung under the leaves
            t = 0.55 + 0.17 * k
            c = (tip[0] * t, tip[1] * t, 0.12 + (tip[2] - 0.12) * t - 0.13)
            P.sphere("fruit", c, (0.065, 0.065, 0.07), M("cloth_saffron" if (i + k) % 2 else "marigold", 0.95), segs=8, rings=5)
    P.lathe("soil", [(0, 0), (0.62, 0), (0.55, 0.05), (0, 0.07)], (0, 0, 0), M("earth", 0.85), "soft", segs=12, sharp=60)
    save("gather_fruit")


def roots():
    P.reset()
    rg = P.rng(42)
    P.lathe("dug_patch", [(0, 0), (0.62, 0.0), (0.56, 0.07), (0.3, 0.1), (0, 0.11)], (0, 0, 0), M("earth", 0.8), "soft", segs=14, sharp=60)
    for i in range(7):  # tops: broad leaf blades from the crown
        a = i * 2 * math.pi / 7 + rg.uniform(-0.2, 0.2)
        r0 = rg.uniform(0.05, 0.3)
        base = (r0 * math.cos(a), r0 * math.sin(a), 0.1)
        tip = (base[0] + 0.28 * math.cos(a), base[1] + 0.28 * math.sin(a), 0.5 + 0.1 * rg.random())
        P.beam("leaf_blade", base, tip, 0.14, 0.012, M("leaf_green", 0.7 + 0.4 * rg.random()), up=(0, 0, 1), w2=0.04, h2=0.008)
    for i in range(5):  # tubers pulled half out of the earth
        a = i * 2 * math.pi / 5 + 0.4
        c = (0.26 * math.cos(a), 0.26 * math.sin(a), 0.1)
        P.sphere("tuber", c, (0.07, 0.05, 0.05), M("ochre", 0.7), segs=8, rings=5, rot=(0, 0, a))
    P.rod("digging_stick", (-0.45, 0.25, 0.04), (0.2, -0.35, 0.34), 0.022, M("old_wood"), "soft", segs=5)
    P.box("basket_cloth", (0.55, 0.3, 0.025), (0.28, 0.2, 0.05), M("cloth_white", 0.8), "soft", rot=(0, 0, 0.6))
    save("gather_roots")


def firewood():
    P.reset()
    rg = P.rng(43)
    n = 9
    for i in range(n):  # the bundle: branches lying together, ends uneven
        a = i * 2 * math.pi / n
        r = 0.09 if i < n - 1 else 0.0
        y, z = r * math.sin(a), 0.14 + r * math.cos(a) * 0.9
        L = rg.uniform(0.55, 0.75)
        P.rod("branch", (-L, y, z), (L, y + rg.uniform(-0.02, 0.02), z + rg.uniform(-0.01, 0.02)), 0.032 + 0.012 * rg.random(), M("old_wood", 0.75 + 0.35 * rg.random()), "soft", segs=6)
    for x in (-0.28, 0.28):
        P.torus("tie", (x, 0.0, 0.14), 0.12, 0.012, M("rope"), "soft", segs=12, msegs=4, rot=(0, math.pi / 2, 0))
    for i in range(4):  # strays
        y = -0.4 - 0.07 * i
        P.rod("stray", (-0.5 + 0.1 * i, y, 0.03 + 0.02 * i), (0.4 + 0.1 * i, y + 0.12, 0.04), 0.022, M("bark", 0.9), "soft", segs=5)
    save("gather_firewood")


def water():
    P.reset()
    P.box("flat_stone", (0, 0, 0.05), (0.95, 0.8, 0.10), M("stone", 0.95), "soft", rot=(0, 0, 0.3))
    P.box("wet_stone", (0.55, -0.25, 0.03), (0.4, 0.3, 0.06), M("stone_dark", 0.9), "soft", rot=(0, 0, 0.9))
    parts.pot((0, 0, 0.10), "water", 1.25, seed=4)
    P.lathe("rim_water", [(0, 0), (0.14, 0), (0.14, 0.01), (0, 0.01)], (0, 0, 0.10 + 0.6), M("water"), "soft", segs=12)
    P.rod("dipper_handle", (0.18, 0.05, 0.10 + 0.78), (0.42, 0.1, 0.10 + 0.5), 0.015, M("bamboo"), "soft", segs=5)
    P.lathe("dipper_bowl", [(0, 0), (0.05, 0.0), (0.07, 0.04), (0.0, 0.03)], (0.44, 0.11, 0.10 + 0.46), M("brass"), "soft", segs=8)
    for i in range(3):  # reeds at the stone's edge
        P.rod("reed", (-0.5 + 0.08 * i, 0.3, 0.0), (-0.52 + 0.1 * i, 0.32, 0.8 + 0.1 * i), 0.012, M("grass", 1.0 + 0.1 * i), "soft", segs=3, r2=0.004)
    save("gather_water")


fruit()
roots()
firewood()
water()
