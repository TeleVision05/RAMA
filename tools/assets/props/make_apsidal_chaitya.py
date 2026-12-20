"""apsidal_chaitya: a timber and brick apsidal prayer hall under a barrel-vaulted thatch roof.

After the rock-cut copies of timber halls at Lomas Rishi, Bhaja and Karle and the hall
drawn in the Bharhut reliefs: a nave ending in a half-round apse, a barrel vault of thatch
over curved ribs, a horseshoe window in the gable, leaning timber posts, all on a brick
plinth, inside a vedika railing with a torana at the stair.

Built along +X with the facade at -X and the apse at +X, then turned a quarter so the facade
faces -Y like every other prop. The brick plinth and the railing posts are the collision
meshes (`*_solid_wall*`): the hall is a closed building, the stair and torana stay open.

blender -b -P make_apsidal_chaitya.py -- <out_dir>
"""
import math
import os
import sys

import bpy
from mathutils import Matrix

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import propkit as P  # noqa: E402
import parts  # noqa: E402
import parts_shrine as S  # noqa: E402
import parts_torana  # noqa: E402
import parts_vault  # noqa: E402
from propkit import M  # noqa: E402

V = parts_vault.Vault(3.05, 2.4, 2.15)  # nave roof: half width, rise, height of the springing
W = 2.55  # half width of the wall line
X0, X1 = -4.2, 4.2  # nave, facade to the apse centre
PLINTH_H = 1.15


def apse_roof(v, cx, seed):
    """Half a cone-and-vault: the vault's own cross-section turned half way round the apse."""
    rg = P.rng(seed)
    angs = [math.radians(a) for a in range(72, -1, -9)]
    outer = [v.pt(a, 0.09) for a in angs]
    inner = [v.pt(a, -0.30) for a in reversed(angs)]
    loop = [(y, z) for y, z in outer + inner]
    steps = 16
    vs, fs = [], []
    n = len(loop)
    for k in range(steps + 1):
        th = -math.pi / 2 + math.pi * k / steps
        for i, (r, z) in enumerate(loop):
            jit = rg.uniform(-0.04, 0.04) if i < len(outer) else 0.0
            rr = max(0.0, r + jit)
            vs.append((cx + rr * math.cos(th), rr * math.sin(th), z))
    for k in range(steps):
        for i in range(n):
            i2 = (i + 1) % n
            fs.append((k * n + i, (k + 1) * n + i, (k + 1) * n + i2, k * n + i2))
    P._mk("apse_thatch", vs, fs, M("thatch", 0.92), "soft", smooth=True, sharp=55)
    for k in range(7):  # the courses: rope bands round the apse
        th0 = -math.pi / 2 + 0.2
        pts = [(cx + (v.a + 0.12) * math.sin(math.radians(60 - 9 * k)) * math.cos(th0 + (math.pi - 0.4) * j / 20),
                (v.a + 0.12) * math.sin(math.radians(60 - 9 * k)) * math.sin(th0 + (math.pi - 0.4) * j / 20),
                v.zc + (v.b + 0.12) * math.cos(math.radians(60 - 9 * k))) for j in range(21)]
        P.tube("apse_band", [P.V(*p) for p in pts], 0.02, M("rope"), "soft", segs=4)
    P.rod("apse_finial", (cx, 0, v.top - 0.05), (cx, 0, v.top + 0.75), 0.05, M("teak"), "soft", segs=6)
    P.lathe("apse_pot", [(0, 0), (0.17, 0.05), (0.2, 0.22), (0.1, 0.4), (0.12, 0.46), (0, 0.5)], (cx, 0, v.top + 0.70), M("brass"), "soft", segs=12)


def plinth():
    """Brick plinth under nave and apse, laid in courses so it reads as brick from afar."""
    rg = P.rng(3)
    c0 = 0.0
    courses = 7
    ch = PLINTH_H / courses
    for k in range(courses):
        sh = 0.84 + 0.18 * ((k * 5) % 3) / 2
        j = rg.uniform(0.0, 0.012)
        w = 2 * (W + 0.7) + j
        P.box("plinth_course", ((X0 - 1.0 + X1) / 2, 0, c0 + ch * (k + 0.5)), (X1 - X0 + 1.0, w, ch * 0.96), M("brick_old", sh), "solid_wallplinth_n")
        P.lathe("plinth_apse", [(0, 0), (W + 0.7 + j, 0), (W + 0.7 + j, ch * 0.96), (0, ch * 0.96)], (X1, 0, c0 + ch * k), M("brick_old", sh), "solid_wallplinth_n", segs=24, sharp=70)
    P.box("floor", ((X0 - 1.0 + X1) / 2, 0, PLINTH_H + 0.01), (X1 - X0 + 1.0, 2 * W + 1.3, 0.02), M("earth", 1.0), "soft")
    P.lathe("floor_apse", [(0, 0), (W + 0.65, 0), (W + 0.65, 0.02), (0, 0.02)], (X1, 0, PLINTH_H), M("earth", 1.0), "soft", segs=24)
    P.box("coping", ((X0 - 1.0 + X1) / 2, 0, PLINTH_H + 0.04), (X1 - X0 + 1.1, 2 * W + 1.45, 0.06), M("sandstone", 0.9), "soft")


def posts_and_walls(rg):
    """Leaning timber posts at 1.6 m, lattice between, a deep dark door and the stair."""
    z0, z1 = PLINTH_H, PLINTH_H + 2.2
    xs = [X0 + i * (X1 - X0) / 5 for i in range(6)]
    for sgn in (-1, 1):
        for x in xs:
            P.beam("post", (x, sgn * W, z0), (x, sgn * (W - 0.1), z1), 0.24, 0.24, M("teak", 0.85 + 0.2 * rg.random()), "soft", up=(0, 1, 0), w2=0.19, h2=0.19)
        for i in range(len(xs) - 1):
            a, b = xs[i] + 0.15, xs[i + 1] - 0.15
            for lvl, mat in ((0.0, "bamboo"), (1.0, "bamboo")):
                pass
            P.box("wall_mat", ((a + b) / 2, sgn * (W - 0.03), z0 + 0.85), (b - a, 0.07, 1.5), M("bamboo", 0.8 + 0.12 * (i % 2)), "soft")
            P.rod("wall_rail", (a - 0.1, sgn * (W - 0.03), z0 + 1.7), (b + 0.1, sgn * (W - 0.03), z0 + 1.7), 0.04, M("sal"), "soft", segs=5)
        P.beam("wall_plate", (X0, sgn * (W - 0.05), z1), (X1, sgn * (W - 0.05), z1), 0.22, 0.2, M("sal", 0.9), "soft", up=(0, 0, 1))
    # apse: posts on the half circle, the plate following them
    for k in range(1, 6):
        a = -math.pi / 2 + math.pi * k / 6
        x, y = X1 + W * math.cos(a), W * math.sin(a)
        P.beam("apse_post", (x, y, z0), (x - 0.1 * math.cos(a), y - 0.1 * math.sin(a), z1), 0.24, 0.24, M("teak", 0.85 + 0.2 * rg.random()), "soft", up=(0, 0, 1), w2=0.19, h2=0.19)
        a2 = -math.pi / 2 + math.pi * (k + 1) / 6
        x2, y2 = X1 + W * math.cos(a2), W * math.sin(a2)
        P.box("apse_mat", ((x + x2) / 2, (y + y2) / 2, z0 + 0.85), (math.hypot(x2 - x, y2 - y) - 0.2, 0.07, 1.5), M("bamboo", 0.8), "soft", rot=(0, 0, math.atan2(y2 - y, x2 - x)))
    pts = [(X1 + (W - 0.05) * math.cos(-math.pi / 2 + math.pi * j / 16), (W - 0.05) * math.sin(-math.pi / 2 + math.pi * j / 16), z1) for j in range(17)]
    P.tube("apse_plate", [P.V(*p) for p in pts], 0.1, M("sal", 0.9), "soft", segs=6)


def facade(rg):
    """Four leaning posts, a lattice screen, the arched door and a horseshoe window above."""
    xf = X0
    z0, z1 = PLINTH_H, PLINTH_H + 2.2
    for i, y in enumerate((-W, -0.85, 0.85, W)):
        P.beam("facade_post", (xf - 0.1, y, z0), (xf - 0.1, y * 0.97, z1 + 0.1), 0.3, 0.3, M("teak", 0.8 + 0.12 * i), "soft", up=(1, 0, 0), w2=0.24, h2=0.24)
    P.box("facade_screen_l", (xf - 0.06, -1.7, z0 + 1.2), (0.07, 1.4, 2.0), M("bamboo", 0.78), "soft")
    P.box("facade_screen_r", (xf - 0.06, 1.7, z0 + 1.2), (0.07, 1.4, 2.0), M("bamboo", 0.78), "soft")
    for y in (-2.1, -1.7, -1.3, 1.3, 1.7, 2.1):
        P.rod("lattice_bar", (xf - 0.12, y, z0 + 0.2), (xf - 0.12, y, z1 - 0.1), 0.03, M("bamboo_old"), "soft", segs=4)
    P.box("door_void", (xf + 0.02, 0, z0 + 1.1), (0.12, 1.5, 2.1), M("dark"), "soft")
    P.beam("door_lintel", (xf - 0.16, -1.0, z1 - 0.02), (xf - 0.16, 1.0, z1 - 0.02), 0.2, 0.3, M("sal"), "soft", up=(1, 0, 0))
    P.beam("facade_beam", (xf - 0.2, -W - 0.15, z1 + 0.18), (xf - 0.2, W + 0.15, z1 + 0.18), 0.3, 0.26, M("teak", 0.9), "soft", up=(1, 0, 0))
    parts_vault.gable(V, xf - 0.12, -1, window=True, horns=True, fill_to=z1 + 0.3, half_floor=W + 0.15)
    for sy in (-1, 1):  # lotus-disc figure blocks above the end posts, after the Bharhut facades
        P.box("figure_block", (xf - 0.25, sy * (W - 0.1), z1 + 0.65), (0.3, 0.34, 0.55), M("sandstone", 0.9), "soft")
    pts = parts.sagging((xf - 0.34, -W + 0.2, z1 - 0.05), (xf - 0.34, W - 0.2, z1 - 0.05), 0.5, 14)
    parts.garland(pts, 0.05, seed=5)


def stair_and_rail(rg):
    """Brick stair up the front, and the vedika enclosure round the hall: posts and rails with a gap at the stair."""
    for k in range(4):
        P.box("stair_step", (X0 - 1.4 + 0.3 * k + 0.4, 0, 0.29 * k + 0.145), (1.6 - 0.3 * k + 0.2, 2.6, 0.29), M("brick", 0.9 + 0.05 * k), "soft")
    # vedika enclosure: a loose rectangle round the plinth foot, open at the stair
    zr = 0.0
    ym, xa, xb = W + 1.7, X0 - 2.6, X1 + W + 1.9
    runs = [((xa, -ym), (xb, -ym)), ((xa, ym), (xb, ym)), ((xb, -ym), (xb, ym)), ((xa, -ym), (xa, -1.7)), ((xa, 1.7), (xa, ym))]
    for a, b in runs:
        S.vedika_run((a[0], a[1], zr), (b[0], b[1], zr), rg, h=1.1, posts_gap=1.6)
    for sy in (-1, 1):
        P.box("gate_post", (xa, sy * 1.7, 0.7), (0.3, 0.3, 1.4), M("sandstone", 1.0), "soft")
    # a lamp pillar either side of the stair foot
    for sy in (-1, 1):
        P.rod("lamp_post", (X0 - 1.8, sy * 1.6, 0.0), (X0 - 1.8, sy * 1.6, 1.2), 0.07, M("teak"), "soft", segs=6)
        parts.diya((X0 - 1.8, sy * 1.6, 1.2), True, 1.0)


def build():
    P.reset()
    rg = P.rng(61)
    plinth()
    posts_and_walls(rg)
    facade(rg)
    parts_vault.thatch(V, X1 - X0, "thatch", 4, n_courses=7, over=0.95)
    apse_roof(V, X1, 11)
    stair_and_rail(rg)
    parts_torana.torana(0.85, True, c=(X0 - 2.65, 0.0, 0.0))
    # turn the whole hall so its facade faces -Y (Blender -X -> -Y is a quarter turn about Z)
    bpy.context.view_layer.update()
    rot = Matrix.Rotation(math.pi / 2, 4, "Z")
    for o, _g, _k in P._PARTS:
        o.matrix_world = rot @ o.matrix_world
    P.finish("apsidal_chaitya", os.path.join(P.argv_out(), "apsidal_chaitya.glb"))


build()
