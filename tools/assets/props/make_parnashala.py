"""parnashala: a forest hermitage hut of posts, bamboo lattice and leaf thatch.

blender -b -P make_parnashala.py -- <out_dir>
"""
import math
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import propkit as P  # noqa: E402
import parts  # noqa: E402
from propkit import M  # noqa: E402
from mathutils import Vector  # noqa: E402

HX, HY = 2.5, 1.9


def frame(rg):
    ridge_z, eave_z = 3.3, 1.85
    for x in (-HX, HX):
        P.rod("ridge_post", (x, 0, -0.1), (x, 0, ridge_z - 0.05), 0.075, M("sal", 0.9), "soft", segs=7)
    for x in (-HX, 0, HX):
        for y, h in ((-HY, 2.15), (HY, 1.95)):
            P.rod("post", (x, y, -0.1), (x, y, h), 0.065, M("sal", 0.85 + 0.2 * rg.random()), "soft", segs=7)
    P.rod("ridge_pole", (-HX - 0.7, 0, ridge_z), (HX + 0.7, 0, ridge_z), 0.06, M("bamboo_old"), "soft", segs=6)
    for sgn in (-1, 1):
        P.rod("eave_pole", (-HX - 0.4, sgn * HY, 2.0 if sgn < 0 else 1.85), (HX + 0.4, sgn * HY, 2.0 if sgn < 0 else 1.85), 0.05, M("bamboo_old"), "soft", segs=6)
    xs = [-HX - 0.5 + i * (2 * HX + 1.0) / 11 for i in range(12)]
    for x in xs:
        for sgn in (-1, 1):
            P.rod("rafter", (x, 0, ridge_z - 0.02), (x, sgn * (HY + 0.6), eave_z - 0.05), 0.032, M("bamboo", 0.9), "soft", segs=5)
    for sgn in (-1, 1):
        for f in (0.3, 0.55, 0.8):
            y = sgn * (HY + 0.6) * (1 - f) * 1.0
            z = eave_z + (ridge_z - eave_z) * f
            P.rod("batten", (-HX - 0.5, y, z - 0.04), (HX + 0.5, y, z - 0.04), 0.022, M("bamboo_old"), "soft", segs=4)


def lattice(a, b, z0, z1, d=0.26, r=0.017):
    """Diamond bamboo lattice between two ground points, with a sal frame."""
    a, b = Vector(a), Vector(b)
    L = (b - a).length
    ax = (b - a) / L
    H = z1 - z0
    for i in range(-int(H / d), int(L / d) + 1):
        s0 = i * d
        for sgn in (1, -1):
            if sgn > 0:
                tl, th = max(0.0, -s0 / H), min(1.0, (L - s0) / H)
            else:
                tl, th = max(0.0, (s0 - L) / H), min(1.0, s0 / H)
            if th - tl < 0.03:
                continue
            p0 = a + ax * (s0 + sgn * H * tl) + Vector((0, 0, z0 + H * tl))
            p1 = a + ax * (s0 + sgn * H * th) + Vector((0, 0, z0 + H * th))
            P.rod("lattice", p0, p1, r, M("bamboo", 0.85 + 0.1 * (i % 2)), "soft", segs=4)
    for z in (z0, z1):
        P.rod("lattice_rail", Vector((a.x, a.y, z)), Vector((b.x, b.y, z)), 0.035, M("sal"), "soft", segs=5)


def yard(rg):
    parts.wattle_fence((-HX - 0.8, -HY - 1.9, 0), (-HX - 0.8, HY + 0.4, 0), 1.05, seed=3)
    parts.wattle_fence((-HX - 0.8, -HY - 1.9, 0), (-0.9, -HY - 1.9, 0), 1.05, seed=5)
    parts.wattle_fence((0.9, -HY - 1.9, 0), (HX + 1.0, -HY - 1.9, 0), 1.05, seed=7)
    for x in (-0.9, 0.9):
        P.rod("yard_gatepost", (x, -HY - 1.9, -0.1), (x, -HY - 1.9, 1.45), 0.06, M("sal"), "soft", segs=6)
    P.rod("yard_bar", (-0.9, -HY - 1.9, 1.35), (0.9, -HY - 1.9, 1.35), 0.04, M("bamboo_old"), "soft", segs=5)


def contents(rg):
    P.box("floor", (0, 0, 0.09), (2 * HX + 0.6, 2 * HY + 0.5, 0.2), M("mud", 1.05), "soft")
    P.box("floor_edge", (0, 0, 0.04), (2 * HX + 1.0, 2 * HY + 0.9, 0.09), M("mud_dark"), "soft")
    P.box("kusha_mat", (-1.2, 0.5, 0.215), (1.5, 0.8, 0.04), M("grass", 1.0), "soft", rot=(0, 0, 0.1))
    P.box("deer_skin", (-1.2, 0.5, 0.245), (0.8, 0.5, 0.025), M("hide"), "soft", rot=(0, 0, 0.1))
    parts.pot((1.4, 1.2, 0.2), "water", 0.9, seed=2)
    parts.pot((1.9, 1.0, 0.2), "bowl", 0.9, seed=3)
    for r in range(3):
        for c in range(4 - r):
            y = -1.1 + c * 0.13 + r * 0.065
            P.rod("log", (-2.3, y, 0.30 + r * 0.115), (-1.45, y, 0.30 + r * 0.115), 0.058, M("old_wood", 0.85 + 0.1 * c), "soft", segs=6)
    for k in range(12):  # darbha grass bundle
        a = k * 0.5
        P.rod("darbha", (1.9 + 0.04 * math.cos(a), -1.2 + 0.04 * math.sin(a), 0.2), (2.0 + 0.1 * math.cos(a), -1.15 + 0.1 * math.sin(a), 1.1), 0.01, M("grass", 1.1), "soft", segs=3, r2=0.004)
    P.torus("hearth", (0.5, -0.2, 0.22), 0.28, 0.07, M("stone"), "soft", segs=10, msegs=5)
    P.box("ash", (0.5, -0.2, 0.225), (0.45, 0.45, 0.02), M("dark", 2.5), "soft")
    P.rod("curtain_rod", (-1.0, -HY - 0.05, 1.95), (1.0, -HY - 0.05, 1.95), 0.025, M("bamboo_old"), "soft", segs=5)
    P.rod("curtain_mat", (-1.0, -HY - 0.08, 1.88), (1.0, -HY - 0.08, 1.88), 0.07, M("bamboo", 0.8), "soft", segs=8)


def build():
    P.reset()
    rg = P.rng(9)
    frame(rg)
    ridge_z, eave_z = 3.3, 1.85
    for sgn in (-1, 1):
        parts.leaf_patch((-HX - 0.5, sgn * (HY + 0.62), eave_z), (HX + 0.5, sgn * (HY + 0.62), eave_z),
                         (-HX - 0.5, 0, ridge_z + 0.02), (HX + 0.5, 0, ridge_z + 0.02), 12, 70, 5 + sgn)
    P.rod("ridge_cap", (-HX - 0.65, 0, ridge_z + 0.08), (HX + 0.65, 0, ridge_z + 0.08), 0.14, M("leaf_dry", 0.9), "soft", segs=7)
    lattice((-HX, HY, 0.2), (HX, HY, 0.2), 0.2, 1.9)
    lattice((-HX, HY, 0.2), (-HX, -HY, 0.2), 0.2, 1.9)
    contents(rg)
    yard(rg)
    P.finish("parnashala", os.path.join(P.argv_out(), "parnashala.glb"))


build()
