"""bridge_timber (one 4 m deck bay), bridge_bent (a trestle) and bridge_abutment.

Arch.bridge tiles the bay along the span, tilts each to the camber and drops a bent
under every joint, so the deck of each bay is flat and walkable.

blender -b -P make_bridge_timber.py -- <out_dir>
"""
import math
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import propkit as P  # noqa: E402
import parts  # noqa: E402
from propkit import M  # noqa: E402
from mathutils import Vector  # noqa: E402

BAY, W = 4.0, 2.05


def bay():
    P.reset()
    rg = P.rng(12)
    for sy in (-1, 1):
        P.beam("stringer", (-BAY / 2 - 0.04, sy * (W / 2 - 0.2), -0.26), (BAY / 2 + 0.04, sy * (W / 2 - 0.2), -0.26), 0.26, 0.30, M("sal", 0.85), "soft", up=(0, 0, 1))
    n = 13
    for i in range(n):
        x = -BAY / 2 + (i + 0.5) * BAY / n
        P.box("plank", (x, rg.uniform(-0.01, 0.01), -0.045), (BAY / n * 0.92, W + rg.uniform(-0.05, 0.03), 0.085), M("teak", 0.8 + 0.3 * rg.random()), "soft", rot=(0, 0, rg.uniform(-0.012, 0.012)))
    for sy in (-1, 1):
        tops = []
        for x in (-BAY / 2, 0.0, BAY / 2):
            P.rod("rail_post", (x, sy * (W / 2 - 0.1), -0.05), (x, sy * (W / 2 - 0.1), 1.0), 0.06, M("sal", 0.9 + 0.2 * rg.random()), "soft", segs=6)
            tops.append(Vector((x, sy * (W / 2 - 0.1), 0.92)))
        for level in (0.0, -0.36):
            for a, b in zip(tops, tops[1:]):
                parts.rope("handrope", a + Vector((0, 0, level)), b + Vector((0, 0, level)), 0.05, 0.028, M("rope"))
    P.finish("bridge_timber", os.path.join(P.argv_out(), "bridge_timber.glb"))


def bent():
    """Two splayed legs, a cap and X-bracing, hanging 8 m below the deck."""
    P.reset()
    rg = P.rng(13)
    D = 8.0
    for sy in (-1, 1):
        P.rod("leg", (0, sy * (W / 2 - 0.25), -0.3), (0, sy * (W / 2 + 0.85), -D), 0.15, M("sal", 0.8 + 0.2 * rg.random()), "soft", segs=7, r2=0.13)
    P.beam("cap", (0, -W / 2 - 0.1, -0.42), (0, W / 2 + 0.1, -0.42), 0.26, 0.24, M("teak", 0.85), "soft")
    for z in (-1.8, -3.6):
        k = (-z) / D
        yy = (W / 2 - 0.25) + 0.9 * k
        P.rod("cross_brace", (0, -yy, z), (0, yy, z - 0.9), 0.07, M("sal"), "soft", segs=5)
        P.rod("cross_brace", (0, yy, z), (0, -yy, z - 0.9), 0.07, M("sal"), "soft", segs=5)
    P.finish("bridge_bent", os.path.join(P.argv_out(), "bridge_bent.glb"))


def abutment():
    P.reset()
    rg = P.rng(14)
    for k in range(9):
        z = -1.6 + 0.22 + 0.24 * k
        P.rod("crib_log", (-0.9 + 0.0, -1.5, z), (-0.9, 1.5, z), 0.12, M("sal", 0.7 + 0.3 * rg.random()), "soft", segs=7)
        P.rod("crib_log", (-0.2, -1.5, z + 0.1), (-0.2, 1.5, z + 0.1), 0.12, M("teak", 0.7 + 0.3 * rg.random()), "soft", segs=7)
        P.rod("crib_log", (0.5, -1.5, z), (0.5, 1.5, z), 0.12, M("sal", 0.7 + 0.3 * rg.random()), "soft", segs=7)
    P.box("fill", (-0.2, 0, -0.6), (1.6, 2.9, 1.9), M("earth"), "soft")
    P.box("sill", (0.0, 0.0, -0.09), (2.0, W + 0.5, 0.18), M("sal", 0.85), "soft")
    for sy in (-1, 1):
        P.box("stone_foot", (-0.2, sy * 1.5, -1.5), (1.4, 0.5, 0.5), M("stone"), "soft")
    P.finish("bridge_abutment", os.path.join(P.argv_out(), "bridge_abutment.glb"))


bay()
bent()
abutment()
