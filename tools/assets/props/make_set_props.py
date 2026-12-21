"""Props for the second pass on the story sets.

setu_run_a/b      3.6 m of Nala's causeway: piled boulders and bound trunks, a packed-stone way
setu_footing      the rubble mound under a run, 5 m deep, scaled to the water's depth
setu_spill        the unfinished end: a heap of dropped boulders and a trunk, breaking the surface
boulder_stack     boulders piled ready to carry (the vanara camp)
trunk_pile        felled trunks stacked ready to carry
float_log         two logs lashed together, afloat
brick_plinth      a low brick plinth with a step: the seat of Sita under her tree
lotus_tank        a brick-edged tank of water with lotus leaves and flowers
flower_bed        a low bed of marigold and jasmine
guard_stool       a plain timber stool with a spear leaning on it, for a guard post
brick_forecourt   a paved brick court that joins a hall to its gate

Blender axes: runs and the forecourt lie along +X; everything else faces +Y out of the page,
the placement code turns each to suit.

blender -b -P make_set_props.py -- <out_dir>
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


def setu_run(tag, seed):
    P.reset()
    rg = P.rng(seed)
    L, W = 3.6, 5.0
    P.box("core", (0, 0, -0.25), (L, W - 1.4, 0.9), M("stone_dark", 0.9), "soft")
    for i in range(34):  # the heavy outer boulders, bigger and lower at the flanks
        side = rg.choice((-1, 1))
        parts.boulder((rg.uniform(-L / 2, L / 2), side * rg.uniform(W / 2 - 0.5, W / 2 + 0.15), rg.uniform(0.0, 0.25)),
                      rg.uniform(0.35, 0.68), seed * 10 + i, M("rock", 0.75 + 0.5 * rg.random()), "soft", squash=0.7)
    for i in range(30):  # the way: smaller stones packed flat, top near 0.42
        parts.boulder((rg.uniform(-L / 2, L / 2), rg.uniform(-W / 2 + 0.9, W / 2 - 0.9), 0.27 + rg.uniform(-0.03, 0.04)),
                      rg.uniform(0.27, 0.40), seed * 10 + 400 + i, M("rock", 0.85 + 0.4 * rg.random()), "soft", squash=0.42)
    for k in range(2):  # binding trunks across the line, ends sticking out
        x = -L / 2 + 0.7 + k * (L - 1.4)
        P.rod("trunk", (x, -W / 2 - 0.45, 0.32), (x + rg.uniform(-0.2, 0.2), W / 2 + 0.45, 0.30), 0.17 + 0.04 * rg.random(),
              M("bark", 0.8 + 0.4 * rg.random()), "soft", segs=8)
    for sy in (-1, 1):  # a long trunk along each edge
        P.rod("trunk_long", (-L / 2 - 0.5, sy * (W / 2 - 0.35), 0.62), (L / 2 + 0.5, sy * (W / 2 - 0.3), 0.6), 0.21, M("bark", 0.9), "soft", segs=8)
    save("setu_run_" + tag)


def setu_footing():
    P.reset()
    rg = P.rng(61)
    L = 3.6
    P.box("core", (0, 0, -2.7), (L - 0.2, 3.4, 4.6), M("stone_dark", 0.85), "soft")
    for k, z in enumerate((-0.8, -1.7, -2.6, -3.5, -4.4)):
        w = 3.6 + 0.5 * k
        for i in range(12):
            parts.boulder((rg.uniform(-L / 2, L / 2), rg.choice((-1, 1)) * rg.uniform(w / 2 - 0.9, w / 2), z + rg.uniform(-0.2, 0.2)),
                          rg.uniform(0.7, 1.05), 700 + k * 20 + i, M("rock", 0.65 + 0.4 * rg.random()), "soft", squash=0.8)
    save("setu_footing")


def setu_spill():
    P.reset()
    rg = P.rng(62)
    P.box("core", (0, 0, -2.4), (2.4, 2.4, 4.4), M("stone_dark", 0.85), "soft")
    for k, (z, r_ring, n) in enumerate(((-3.8, 1.6, 8), (-2.6, 1.4, 8), (-1.4, 1.1, 7), (-0.3, 0.7, 5))):
        for i in range(n):
            a = math.tau * (i + rg.random() * 0.5) / n
            parts.boulder((r_ring * math.cos(a), r_ring * math.sin(a), z), rg.uniform(0.55, 0.9), 800 + k * 20 + i, M("rock", 0.7 + 0.5 * rg.random()), "soft", squash=0.8)
    for i in range(4):  # the top of the heap, breaking the surface
        parts.boulder((rg.uniform(-0.7, 0.7), rg.uniform(-0.7, 0.7), 0.05 + 0.1 * i), rg.uniform(0.45, 0.7), 850 + i, M("rock", 0.9 + 0.3 * rg.random()), "soft", squash=0.75)
    P.rod("dropped_trunk", (-1.9, -0.8, 0.35), (1.7, 1.0, 0.1), 0.22, M("bark", 0.9), "soft", segs=8)
    save("setu_spill")


def boulder_stack():
    P.reset()
    rg = P.rng(63)
    z = 0.4
    for row, (n, spread, dz) in enumerate(((5, 1.9, 0.45), (3, 1.0, 1.1), (1, 0.0, 1.65))):
        for i in range(n):
            x = (i - (n - 1) / 2) * spread / max(1, n - 1) * 2 if n > 1 else 0.0
            parts.boulder((x * 0.5 + rg.uniform(-0.1, 0.1), rg.uniform(-0.25, 0.25), dz), rg.uniform(0.6, 0.78), 900 + row * 10 + i, M("rock", 0.8 + 0.4 * rg.random()), "soft", squash=0.85)
    for i in range(3):  # a few waiting on the ground beside the heap
        parts.boulder((1.9 + 0.7 * i, -0.5 + 0.8 * (i % 2), 0.3), rg.uniform(0.3, 0.45), 940 + i, M("rock", 0.8 + 0.3 * rg.random()), "soft", squash=0.8)
    save("boulder_stack")


def trunk_pile():
    P.reset()
    rg = P.rng(64)
    for row, n in enumerate((4, 3, 2)):
        for i in range(n):
            y = (i - (n - 1) / 2) * 0.55
            z = 0.25 + row * 0.46
            dx = rg.uniform(-0.3, 0.3)
            P.rod("log", (-1.8 + dx, y, z), (1.8 + dx, y + rg.uniform(-0.05, 0.05), z + rg.uniform(-0.04, 0.04)), 0.24 + 0.04 * rg.random(), M("bark", 0.75 + 0.5 * rg.random()), "soft", segs=8)
            P.rod("log_end", (1.8 + dx, y, z), (1.83 + dx, y, z), 0.2, M("old_wood", 1.0 + 0.2 * rg.random()), "soft", segs=8)
    P.box("chock", (-1.2, 0, 0.05), (0.2, 2.0, 0.1), M("bark"), "soft")
    P.box("chock", (1.2, 0, 0.05), (0.2, 2.0, 0.1), M("bark"), "soft")
    save("trunk_pile")


def float_log():
    P.reset()
    rg = P.rng(65)
    for i, y in enumerate((-0.3, 0.3)):
        x0 = rg.uniform(-0.3, 0.3)
        P.rod("log", (-1.8 + x0, y, 0.0), (1.8 + x0, y + rg.uniform(-0.1, 0.1), 0.0), 0.25, M("bark", 0.8 + 0.3 * i), "soft", segs=8)
    P.rod("lash", (-0.6, -0.6, 0.0), (-0.6, 0.6, 0.0), 0.05, M("rope"), "soft", segs=5)
    P.rod("lash", (0.7, -0.6, 0.0), (0.7, 0.6, 0.0), 0.05, M("rope"), "soft", segs=5)
    save("float_log")


def brick_plinth():
    P.reset()
    rg = P.rng(66)
    S.brick_block((0, 0, -0.625), (4.6, 4.6, 2.25), 14, rg, "brick_old", "soft")  # 0.5 above ground, 1.75 below it: laid on the high side of a slope
    P.box("floor", (0, 0, 0.51), (4.7, 4.7, 0.04), M("ochre", 0.9), "soft")  # a clay-plastered floor
    for k in range(2):  # a two-step stair on the front
        P.box("step", (0, -(2.75 + 0.2 - 0.4 * k), 0.12 + 0.18 * (1 - k)), (1.8, 0.5, 0.3 + 0.3 * (1 - k)), M("brick", 0.9), "soft")
    save("brick_plinth")


def lotus_tank():
    P.reset()
    rg = P.rng(67)
    HX, HY = 2.6, 1.8
    for sx in (-1, 1):
        S.brick_block((sx * (HX + 0.2), 0, -0.725), (0.4, 2 * HY + 0.8, 2.35), 10, rg, "brick_old", "soft")
    for sy in (-1, 1):
        S.brick_block((0, sy * (HY + 0.2), -0.725), (2 * HX, 0.4, 2.35), 10, rg, "brick_old", "soft")
    P.box("water", (0, 0, -0.9), (2 * HX, 2 * HY, 2.36), M("pond", 1.0), "soft")  # water to z=0.28, a body of it
    for i in range(16):  # lotus pads: flat discs
        x, y = rg.uniform(-HX + 0.5, HX - 0.5), rg.uniform(-HY + 0.4, HY - 0.4)
        r = rg.uniform(0.28, 0.46)
        P.lathe("pad", [(0, 0.0), (r, 0.0), (r * 0.96, 0.02), (0, 0.03)], (x, y, 0.31), M("leaf_green", 0.9 + 0.3 * rg.random()), "soft", segs=10)
    for i in range(5):  # a few blossoms standing out of the pads
        x, y = rg.uniform(-HX + 0.7, HX - 0.7), rg.uniform(-HY + 0.5, HY - 0.5)
        P.rod("stalk", (x, y, 0.3), (x, y, 0.62), 0.015, M("leaf_green"), "soft", segs=4)
        for k in range(6):
            a = math.tau * k / 6
            P.sphere("petal", (x + 0.07 * math.cos(a), y + 0.07 * math.sin(a), 0.66), (0.05, 0.05, 0.09), M("cloth_red" if i % 2 else "jasmine", 1.1), segs=5, rings=3)
    save("lotus_tank")


def flower_bed():
    P.reset()
    rg = P.rng(68)
    P.box("soil", (0, 0, 0.04), (2.2, 1.0, 0.08), M("earth", 0.8), "soft")
    for i in range(46):
        x, y = rg.uniform(-1.0, 1.0), rg.uniform(-0.42, 0.42)
        h = rg.uniform(0.18, 0.42)
        P.rod("stem", (x, y, 0.06), (x, y, h), 0.012, M("leaf_green", 0.9), "soft", segs=3)
        P.sphere("bloom", (x, y, h + 0.02), (0.07, 0.07, 0.05), M(("marigold", "marigold", "jasmine", "cloth_red")[i % 4], 1.0 + 0.2 * rg.random()), segs=5, rings=3)
    save("flower_bed")


def guard_stool():
    P.reset()
    P.box("seat", (0, 0, 0.45), (0.55, 0.45, 0.07), M("teak", 0.95), "soft")
    for sx in (-1, 1):
        for sy in (-1, 1):
            P.rod("leg", (sx * 0.22, sy * 0.17, 0.0), (sx * 0.25, sy * 0.19, 0.44), 0.035, M("sal", 0.9), "soft", segs=5)
    P.rod("spear", (0.45, 0.1, 0.0), (0.3, 0.1, 1.9), 0.018, M("teak", 0.9), "soft", segs=5)
    P.rod("spear_head", (0.3, 0.1, 1.9), (0.295, 0.1, 2.12), 0.03, M("iron"), "soft", segs=4, r2=0.002)
    save("guard_stool")


def brick_forecourt():
    P.reset()
    rg = P.rng(69)
    L, W = 12.0, 7.0  # L runs along Blender Y, which placement turns to run front to back
    P.box("bed", (0, 0, -0.7), (W, L, 1.4), M("earth", 0.9), "soft")  # a deep bed: the court is laid on the high side of a slope
    for i in range(int(L)):
        for j in range(int(W)):
            P.box("slab", (-W / 2 + 0.5 + j, -L / 2 + 0.5 + i, 0.035), (0.95, 0.95, 0.07), M("brick_old", 0.8 + 0.35 * rg.random()), "soft")
    for sx in (-1, 1):  # a kerb of brick on edge down both sides
        P.box("kerb", (sx * (W / 2 + 0.1), 0, 0.08), (0.25, L, 0.16), M("brick", 0.8), "soft")
    save("brick_forecourt")


setu_run("a", 31)
setu_run("b", 32)
setu_footing()
setu_spill()
boulder_stack()
trunk_pile()
float_log()
brick_plinth()
lotus_tank()
flower_bed()
guard_stool()
brick_forecourt()
