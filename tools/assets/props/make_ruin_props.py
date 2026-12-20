"""The Broken Hall's remains, in the materials the hall was built of: brick and timber.

ruin_platform_a/b   a weathered brick platform, its edges collapsed
ruin_wall_a/b       a brick wall fragment with a ragged top (cover; collides)
fallen_post         a charred timber post lying where it fell
broken_vedika       a railing run, two posts standing, the rails down
brick_rubble        a loose scatter of broken bricks (one material, for MultiMesh scatter)

blender -b -P make_ruin_props.py -- <out_dir>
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


def platform(variant):
    P.reset()
    rg = P.rng(70 + variant)
    L, W = 6.0, 4.0
    courses = 4
    ch = 0.2
    nx, ny = 5, 3
    for k in range(courses):
        for i in range(nx):
            for j in range(ny):
                u = (i + 0.5) / nx - 0.5
                v = (j + 0.5) / ny - 0.5
                edge = max(abs(u) * 2, abs(v) * 2)
                if rg.random() < (edge - 0.25) * (0.35 + 0.22 * k):
                    continue  # the edges and upper courses have been robbed out
                sx, sy = L / nx, W / ny
                dz = rg.uniform(-0.03, 0.03)
                P.box("slab", (u * L, v * W, ch * (k + 0.5) + dz), (sx * rg.uniform(0.86, 0.97), sy * rg.uniform(0.86, 0.97), ch * 0.95),
                      M("brick_old", 0.7 + 0.3 * rg.random()), "soft", rot=(0, 0, rg.uniform(-0.05, 0.05)))
    P.box("core", (0, 0, 0.18), (L * 0.72, W * 0.7, 0.36), M("earth", 0.8), "soft")
    for i in range(10):  # grass and weeds pushing up through the joints
        x, y = rg.uniform(-L / 2, L / 2) * 0.8, rg.uniform(-W / 2, W / 2) * 0.8
        P.rod("weed", (x, y, 0.5), (x + rg.uniform(-0.1, 0.1), y + rg.uniform(-0.1, 0.1), 0.85 + 0.3 * rg.random()), 0.01, M("grass", 0.9 + 0.2 * rg.random()), "soft", segs=3, r2=0.003)
    save("ruin_platform_%s" % "ab"[variant])


def wall(variant):
    P.reset()
    rg = P.rng(80 + variant)
    L = 5.6 + 1.4 * variant
    T = 0.7
    courses = 16
    ch = 0.12
    heights = [rg.uniform(0.3, 1.0) for _ in range(5)]  # a ragged profile along the wall
    for k in range(courses):
        z = ch * (k + 0.5)
        x = -L / 2
        seg = 0
        while x < L / 2 - 0.2:
            run = rg.uniform(0.5, 0.95)
            x1 = min(x + run, L / 2)
            profile = heights[min(int((x + L / 2) / L * 5), 4)]
            if ch * k > (0.7 + profile * 1.15) * 1.0 or rg.random() < 0.05 * k / courses:
                x = x1
                continue
            off = rg.uniform(-0.015, 0.015)
            P.box("course", ((x + x1) / 2, off, z), (x1 - x - 0.02, T + rg.uniform(-0.04, 0.02), ch * 0.94), M("brick_old", 0.7 + 0.3 * ((k * 3 + seg) % 4) / 3), "solid_wallbrick")
            x = x1
            seg += 1
    for i in range(6):  # fallen bricks at the foot
        P.box("fallen_brick", (rg.uniform(-L / 2, L / 2), rg.choice((-1, 1)) * rg.uniform(0.5, 0.9), 0.05), (0.3, 0.15, 0.1), M("brick_old", 0.8), "soft", rot=(0, 0, rg.uniform(0, 3.14)))
    save("ruin_wall_%s" % "ab"[variant])


def fallen_post():
    P.reset()
    rg = P.rng(90)
    P.rod("log", (-1.9, 0, 0.17), (1.9, 0.1, 0.19), 0.17, M("bark", 0.55), "soft", segs=8, r2=0.14)
    P.box("tenon", (2.0, 0.1, 0.19), (0.25, 0.14, 0.14), M("bark", 0.5), "soft", rot=(0, 0, 0.05))
    for i in range(5):  # the splintered end
        a = i * 1.2
        P.rod("splinter", (-1.85, 0.02 * i, 0.17), (-2.15 - 0.1 * rg.random(), 0.1 * math.sin(a), 0.2 + 0.15 * math.cos(a)), 0.03, M("old_wood", 0.7), "soft", segs=4, r2=0.005)
    P.box("char", (0.2, 0.0, 0.3), (1.8, 0.2, 0.04), M("dark", 2.5), "soft", rot=(0, 0, 0.05))
    save("fallen_post")


def broken_vedika():
    P.reset()
    rg = P.rng(91)
    for i, h in enumerate((1.15, 0.45, 0.85)):
        x = i * 1.5
        P.box("vedika_post", (x, 0, h / 2 - 0.05), (0.24, 0.24, h + 0.1), M("sandstone", 0.75), "soft", rot=(0, 0, rg.uniform(-0.05, 0.05)))
    P.beam("rail_up", (0.12, 0, 0.62), (1.38, 0.0, 0.7), 0.12, 0.24, M("sandstone", 0.75), "soft", up=(0, 0, 1))
    P.beam("rail_down", (0.5, 0.9, 0.12), (2.1, 0.7, 0.12), 0.12, 0.24, M("sandstone", 0.7), "soft", up=(0, 0, 1))
    P.beam("coping_down", (1.8, -0.8, 0.07), (3.4, -0.6, 0.1), 0.32, 0.13, M("sandstone", 0.8), "soft", up=(0, 0, 1))
    for i in range(3):
        P.box("chip", (1.0 + 0.5 * i, 0.4 - 0.4 * i, 0.04), (0.18, 0.12, 0.08), M("sandstone", 0.7), "soft", rot=(0, 0, 0.8 * i))
    save("broken_vedika")


def brick_rubble():
    P.reset()
    rg = P.rng(92)
    for i in range(7):
        a = rg.uniform(0, math.tau)
        r = rg.uniform(0.0, 0.5)
        P.box("brick", (r * math.cos(a), r * math.sin(a), 0.05 + 0.06 * rg.random()), (rg.uniform(0.18, 0.34), rg.uniform(0.12, 0.2), rg.uniform(0.08, 0.14)),
              M("brick_old", 0.75), "soft", rot=(rg.uniform(-0.3, 0.3), rg.uniform(-0.3, 0.3), rg.uniform(0, 3.14)))
    save("brick_rubble")


platform(0)
platform(1)
wall(0)
wall(1)
fallen_post()
broken_vedika()
brick_rubble()
