"""yajna_kunda: the square stepped brick fire altar, ladles, darbha mats and a firewood stack.

blender -b -P make_yajna_kunda.py -- <out_dir>
"""
import math
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import propkit as P  # noqa: E402
import parts  # noqa: E402
import parts_shrine as S  # noqa: E402
from propkit import M  # noqa: E402


def frame_ring(outer, inner, z0, z1, mat, rg):
    """A square brick frame laid as four slabs, so the fire pit really is a hole."""
    t = (outer - inner) / 2
    m = (outer + inner) / 4
    h = z1 - z0
    P.box("kunda_n", (0, m, z0 + h / 2), (outer, t, h), mat, "soft")
    P.box("kunda_s", (0, -m, z0 + h / 2), (outer, t, h), mat, "soft")
    P.box("kunda_e", (m, 0, z0 + h / 2), (t, inner, h), mat, "soft")
    P.box("kunda_w", (-m, 0, z0 + h / 2), (t, inner, h), mat, "soft")


def ladle(c, ang, rg):
    """Sruva: a long wooden handle and a brass bowl."""
    x, y, z = c
    dx, dy = math.cos(ang), math.sin(ang)
    P.rod("sruva_handle", (x, y, z + 0.03), (x + dx * 0.85, y + dy * 0.85, z + 0.07), 0.016, M("teak", 0.9), "soft", segs=5)
    P.lathe("sruva_bowl", [(0, 0), (0.05, 0.0), (0.07, 0.035), (0.065, 0.05), (0, 0.02)], (x - dx * 0.05, y - dy * 0.05, z + 0.02), M("brass"), "soft", segs=10)


def build():
    P.reset()
    rg = P.rng(21)
    P.box("ground_bed", (0, 0, 0.04), (4.6, 4.6, 0.08), M("earth", 1.05), "soft")
    S.brick_block((0, 0, 0.18), (3.2, 3.2, 0.2), 2, rg, "brick_old")
    frame_ring(2.6, 1.9, 0.28, 0.46, M("brick", 0.95), rg)
    frame_ring(1.9, 1.3, 0.28, 0.36, M("brick", 0.85), rg)
    P.box("pit_floor", (0, 0, 0.30), (1.3, 1.3, 0.04), M("dark", 2.0), "soft")
    P.box("ash", (0, 0, 0.33), (1.2, 1.2, 0.03), M("stone", 1.1), "soft")
    # the fire: laid samidha sticks, and flames drawn as stacked emissive cones
    for i in range(14):
        a = i * math.tau / 7 + rg.uniform(-0.2, 0.2)
        r = rg.uniform(0.12, 0.45)
        P.rod("samidha", (r * math.cos(a), r * math.sin(a), 0.34), (-0.05 * math.cos(a), -0.05 * math.sin(a), 0.62 + 0.08 * (i % 3)), 0.025, M("old_wood", 0.7 + 0.05 * i), "soft", segs=5)
    for k, (r, h, ang) in enumerate(((0.28, 0.95, 0.0), (0.2, 0.75, 2.1), (0.2, 0.7, 4.2), (0.14, 1.15, 1.0))):
        P.rod("flame", (0.1 * math.cos(ang), 0.1 * math.sin(ang), 0.45), (0.12 * math.cos(ang), 0.12 * math.sin(ang), 0.45 + h), r, P.flame_mat(), "soft", segs=8, r2=0.0)
    # darbha grass mats on the four sides and the priests' ladles
    for ang in (0, math.pi / 2, math.pi, 3 * math.pi / 2):
        x, y = 2.15 * math.cos(ang), 2.15 * math.sin(ang)
        P.box("darbha_mat", (x, y, 0.10), (1.3, 0.8, 0.04) if ang in (0, math.pi) else (0.8, 1.3, 0.04), M("grass", 1.0 + 0.05 * rg.random()), "soft")
    ladle((1.5, -0.4, 0.29), 0.3, rg)
    ladle((-1.5, 0.5, 0.29), math.pi + 0.2, rg)
    P.box("ghee_plate", (0, -1.55, 0.50), (0.5, 0.5, 0.025), M("brass"), "soft")
    parts.pot((0.0, -1.55, 0.515), "kalasha", 0.9, mat=M("brass"))
    parts.pot((0.8, -1.5, 0.30), "bowl", 1.0, mat=M("brass", 0.9))
    # firewood stack and a bundle of kusha
    for r in range(4):
        for c in range(5 - r):
            P.rod("log", (-2.7 + 0.0, 1.9 + c * 0.14 + r * 0.07 - 0.35, 0.18 + r * 0.12), (-1.5, 1.9 + c * 0.14 + r * 0.07 - 0.35, 0.18 + r * 0.12), 0.06, M("old_wood", 0.8 + 0.07 * c), "soft", segs=6)
    P.finish("yajna_kunda", os.path.join(P.argv_out(), "yajna_kunda.glb"))


build()
