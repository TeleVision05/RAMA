"""hut_round / hut_round_b: wattle-and-daub round house under a layered conical thatch.

blender -b -P make_hut_round.py -- <out_dir>
"""
import math
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import propkit as P  # noqa: E402
import parts  # noqa: E402
from propkit import M  # noqa: E402

DOOR_A = -math.pi / 2  # front is -Y


def build(variant):
    P.reset()
    b = variant == "b"
    rg = P.rng(11 if not b else 29)
    r_wall, r_in = (2.05, 1.84) if not b else (1.85, 1.66)
    z_floor, z_top = 0.32, 2.30
    # Warm clay plaster. It was pale lime, which under the roof's eave shadow and the cool sky
    # ambient read as blue-grey metal, with a hard edge at every wall chunk.
    plaster = "ochre"
    plaster_v = 1.35 if not b else 1.0
    # --- plinth: a battered mud drum, wider than the wall so rain runs off it
    P.lathe("plinth", [(0, 0), (r_wall + 0.62, 0), (r_wall + 0.55, 0.20), (r_wall + 0.42, z_floor), (0, z_floor)],
            (0, 0, 0), M("mud", 0.9), "solid", segs=32, sharp=60)
    # --- walls, as two arcs and a lintel band so the door is a real opening
    half = math.asin(0.47 / r_wall)
    arcs = [(DOOR_A + half, DOOR_A + 2 * math.pi - half)]
    # The wall is cut into six arcs, each its own mesh named *_solid_wallN: Settlement turns
    # each into one collision box, so the doorway stays open and the hut can be walked into.
    for a0, a1 in arcs:
        n_arc = 6
        for k in range(n_arc):
            b0 = a0 + (a1 - a0) * k / n_arc
            b1 = a0 + (a1 - a0) * (k + 1) / n_arc
            P.wedge_sector("wall_low", r_wall + 0.02, r_in, z_floor, 0.90, b0, b1, M("mud_dark", 0.95), f"solid_wall{k}", segs=5)
            P.wedge_sector("wall_up", r_wall, r_in, 0.90, z_top, b0, b1, M(plaster, plaster_v), f"solid_wall{k}", segs=5)
    P.wedge_sector("lintel_wall", r_wall, r_in, 2.06, z_top, DOOR_A - half - 0.02, DOOR_A + half + 0.02, M(plaster, plaster_v), "solid", segs=6)
    # jambs: wattle-and-daub reveals so the opening is not a knife edge
    for sgn in (-1, 1):
        a = DOOR_A + sgn * half
        x, y = (r_wall + r_in) / 2 * math.cos(a), (r_wall + r_in) / 2 * math.sin(a)
        P.box("jamb_reveal", (x, y, (z_floor + 2.06) / 2), (0.05, 0.05, 2.06 - z_floor), M("sal"), "soft")
    # --- wall dressing: rope lashings and a frieze of lime dots
    for z in (1.15, 1.85):
        pts = P.arc_pts((0, 0, z), r_wall + 0.03, DOOR_A + half + 0.1, DOOR_A + 2 * math.pi - half - 0.1, 40, "xy")
        P.tube("lashing", pts, 0.022, M("rope"), "soft", segs=5)
    for i in range(34):
        a = DOOR_A + half + 0.3 + (2 * math.pi - 2 * half - 0.6) * i / 33
        if i % 2 == 0 or b:
            r = r_wall + 0.005
            P.sphere("dot", (r * math.cos(a), r * math.sin(a), 1.52 + 0.1 * (i % 2)), (0.05, 0.05, 0.05), M("lime" if not b else "cloth_white"), segs=6, rings=4)
    # --- door frame, sill, step
    dz0, dz1 = z_floor, 2.06
    for sgn in (-1, 1):
        P.beam("door_post", (sgn * 0.50, -r_wall - 0.02, dz0), (sgn * 0.50, -r_wall - 0.02, dz1), 0.12, 0.16, M("teak"), "soft")
    P.beam("door_lintel", (-0.62, -r_wall - 0.04, dz1 + 0.07), (0.62, -r_wall - 0.04, dz1 + 0.07), 0.14, 0.22, M("teak", 0.9), "soft", up=(0, 1, 0))
    P.box("sill", (0, -r_wall - 0.1, z_floor + 0.02), (1.1, 0.34, 0.07), M("sal"), "soft")
    P.box("step", (0, -r_wall - 0.45, 0.10), (1.5, 0.7, 0.20), M("mud", 1.1), "soft")
    P.lathe("floor", [(0, 0), (r_in + 0.02, 0), (r_in + 0.02, 0.02), (0, 0.02)], (0, 0, z_floor), M("earth"), "soft", segs=28)
    # --- roof: rafters poke out below the lip, then the courses
    eave, apex = (3.0, 4.35) if not b else (2.75, 4.05)
    n_raf = 26
    for i in range(n_raf):
        a = 2 * math.pi * i / n_raf
        ca, sa = math.cos(a), math.sin(a)
        P.rod("rafter", (1.2 * ca, 1.2 * sa, 3.1), (eave * 0.97 * ca, eave * 0.97 * sa, z_top - 0.30), 0.032, M("bamboo", 0.9 + 0.1 * rg.random()), "soft", segs=5)
    P.rod("ring_beam", (0, 0, z_top), (0, 0, z_top + 0.08), r_wall + 0.14, M("teak", 0.9), "soft", segs=28, smooth=False)
    parts.thatch_cone((0, 0, 0), eave, z_top - 0.12, apex, 8 if not b else 7, seed=5 if not b else 9, base="thatch" if not b else "thatch_dark")
    # --- finial: a pot on a bamboo king-post, tied with rope
    P.rod("king_post", (0, 0, apex - 0.4), (0, 0, apex + 0.42), 0.035, M("bamboo"), "soft", segs=6)
    parts.pot((0, 0, apex + 0.30), "water", 0.55, mat=M("terracotta", 0.85))
    for i in range(3):
        a = i * 2 * math.pi / 3
        P.rod("ridge_tie", (0, 0, apex + 0.28), (0.5 * math.cos(a), 0.5 * math.sin(a), apex - 0.55), 0.012, M("rope"), "soft", segs=4)
    # --- a kalasha and a lamp niche by the door
    parts.kalasha((0.95, -r_wall - 0.55, 0.20), 0.9)
    parts.pot((-1.0, -r_wall - 0.5, 0.0), "jar", 0.75, seed=2)
    P.finish("hut_round" if not b else "hut_round_b", os.path.join(P.argv_out(), "hut_round%s.glb" % ("_b" if b else "")))


if __name__ == "__main__":
    build("a")
    build("b")
