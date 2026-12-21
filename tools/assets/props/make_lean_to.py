"""lean_to: a forest shelter of poles and leaf thatch, open to the front.

blender -b -P make_lean_to.py -- <out_dir>
"""
import math
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import propkit as P  # noqa: E402
import parts  # noqa: E402
from propkit import M  # noqa: E402


def build():
    P.reset()
    rg = P.rng(6)
    HX = 1.55
    front_h, back_h = 2.05, 1.05
    yf, yb = -1.2, 1.2
    for x in (-HX, 0, HX):
        P.rod("front_pole", (x, yf, -0.12), (x, yf, front_h), 0.06, M("sal", 0.85 + 0.2 * rg.random()), "soft", segs=6, r2=0.05)
        P.rod("back_pole", (x, yb, -0.12), (x, yb, back_h), 0.055, M("sal", 0.85 + 0.2 * rg.random()), "soft", segs=6, r2=0.045)
        P.rod("rafter", (x, yf - 0.35, front_h + 0.02), (x, yb + 0.3, back_h - 0.03), 0.045, M("bamboo", 0.9), "soft", segs=5)
    for k in range(2):
        x = -HX * 0.5 + k * HX
        P.rod("rafter", (x, yf - 0.35, front_h + 0.02), (x, yb + 0.3, back_h - 0.03), 0.04, M("bamboo", 0.9), "soft", segs=5)
    P.rod("front_beam", (-HX - 0.35, yf, front_h), (HX + 0.35, yf, front_h), 0.05, M("bamboo_old"), "soft", segs=6)
    P.rod("back_beam", (-HX - 0.35, yb, back_h), (HX + 0.35, yb, back_h), 0.045, M("bamboo_old"), "soft", segs=6)
    for f in (0.3, 0.55, 0.8):
        P.rod("batten", (-HX - 0.4, yf + (yb - yf) * f, front_h + (back_h - front_h) * f + 0.04), (HX + 0.4, yf + (yb - yf) * f, front_h + (back_h - front_h) * f + 0.04), 0.022, M("bamboo_old"), "soft", segs=4)
    parts.leaf_patch((-HX - 0.4, yf - 0.4, front_h + 0.0), (HX + 0.4, yf - 0.4, front_h + 0.0), (-HX - 0.4, yb + 0.35, back_h + 0.05), (HX + 0.4, yb + 0.35, back_h + 0.05), 10, 30, 21)
    # the back is closed with leaning poles and a few leaf sheaves
    for i in range(14):
        x = -HX + 0.05 + (2 * HX - 0.1) * i / 13
        P.rod("wall_pole", (x, yb + 0.02, 0.0), (x + rg.uniform(-0.05, 0.05), yb + 0.02, back_h - 0.1), 0.035, M("bamboo_old", 0.85 + 0.25 * rg.random()), "soft", segs=4)
    P.rod("wall_tie", (-HX, yb + 0.05, 0.5), (HX, yb + 0.05, 0.5), 0.02, M("rope"), "soft", segs=4)
    # a bed of dry grass, a bundle of poles and a water pot
    P.box("bed", (0, 0.2, 0.06), (2.4, 1.3, 0.12), M("grass", 1.0), "soft", rot=(0, 0, 0.05))
    P.box("bed_top", (0.1, 0.25, 0.13), (2.0, 1.0, 0.06), M("leaf_dry", 0.9), "soft", rot=(0, 0, -0.06))
    parts.pot((1.45, -0.3, 0.0), "water", 0.8, seed=6)
    P.finish("lean_to", os.path.join(P.argv_out(), "lean_to.glb"))


build()
