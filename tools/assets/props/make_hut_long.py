"""hut_long / hut_long_b: the barrel-vaulted house of the Bharhut and Sanchi reliefs.

Bamboo-mat walls on a timber frame, a raised mud plinth, a veranda under the roof
overhang, and a vault of thatch over curved ribs ending in a horseshoe gable.

blender -b -P make_hut_long.py -- <out_dir>
"""
import math
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import propkit as P  # noqa: E402
import parts  # noqa: E402
import parts_vault  # noqa: E402
from propkit import M  # noqa: E402

V = parts_vault.Vault(2.8, 1.9, 1.7)


def walls(L, plaster, door_x):
    rg = P.rng(5)
    y_f, y_b = -1.75, 1.75
    z0, z1 = 0.5, 2.2
    for yy in (y_f, y_b):
        # timber rails and bamboo-mat bays; the front wall leaves a door gap
        P.beam("wall_plate", (-L / 2, yy, z1 - 0.06), (L / 2, yy, z1 - 0.06), 0.14, 0.14, M("sal"), "soft", up=(0, 0, 1))
        P.beam("sill_rail", (-L / 2, yy, z0 + 0.06), (L / 2, yy, z0 + 0.06), 0.14, 0.12, M("sal"), "soft", up=(0, 0, 1))
        n = int(L / 0.28)
        for i in range(n):
            x = -L / 2 + (i + 0.5) * L / n
            if yy == y_f and abs(x - door_x) < 0.62:
                continue
            col = M("bamboo", 0.82 + 0.25 * ((i * 3) % 4) / 3) if (i % 2) else M("bamboo", 0.95)
            # one collision box per wall run (see make_hut_round): the door gap splits the front
            run = "solid_wallB" if yy > 0 else ("solid_wallFa" if x < door_x else "solid_wallFb")
            P.box("mat_strip", (x, yy + (0.012 if i % 2 else -0.012) * (1 if yy > 0 else -1), (z0 + z1) / 2), (L / n * 0.92, 0.07, z1 - z0 - 0.25), col, run)
        P.beam("mid_rail", (-L / 2, yy, 1.35), (L / 2, yy, 1.35), 0.16, 0.06, M("teak", 0.9), "soft", up=(0, 0, 1))
    for sx in (-1, 1):
        n = int((y_b - y_f) / 0.28)
        for i in range(n):
            y = y_f + (i + 0.5) * (y_b - y_f) / n
            P.box("mat_strip", (sx * L / 2, y, (z0 + z1) / 2), (0.07, (y_b - y_f) / n * 0.92, z1 - z0 - 0.25), M("bamboo", 0.85 + 0.15 * (i % 2)), "solid_wallE" if sx > 0 else "solid_wallW")
    # lintel over the door, posts at corners and beside the door
    P.beam("door_lintel", (door_x - 0.7, y_f, 2.07), (door_x + 0.7, y_f, 2.07), 0.16, 0.2, M("teak"), "soft", up=(0, 1, 0))
    P.box("lintel_mat", (door_x, y_f, 2.12), (1.3, 0.07, 0.15), M("bamboo", 0.85), "soft")
    for x in (-L / 2, L / 2, door_x - 0.6, door_x + 0.6, -L / 4, L / 4):
        for yy in (y_f, y_b):
            if yy == y_b and abs(x - door_x) < 0.7:
                continue
            h = z1 - z0 + 0.1
            P.rod("wall_post", (x, yy, z0), (x, yy, z0 + h), 0.075, M("sal", 0.9 + 0.2 * rg.random()), "soft", segs=7)


def veranda_and_plinth(L, door_x, plaster):
    P.box("plinth_low", (0, -0.25, 0.14), (L + 1.1, 4.6 + 0.9, 0.28), M("mud_dark"), "solid")
    P.box("plinth", (0, -0.25, 0.39), (L + 0.8, 4.6 + 0.4, 0.22), M("ochre", 0.9), "solid")
    P.box("floor", (0, 0, 0.5), (L, 3.5, 0.02), M("earth"), "soft")
    P.box("step", (door_x, -3.05, 0.14), (1.9, 0.5, 0.28), M("mud"), "soft")
    P.box("step2", (door_x, -2.72, 0.36), (1.6, 0.4, 0.15), M("mud", 1.1), "soft")
    xs = [-L / 2 + 0.35 + i * (L - 0.7) / 3 for i in range(4)]
    for x in xs:
        parts.post_cap((x, -2.5, 0.5), 1.75, 0.095, M("teak", 0.95))
    P.beam("veranda_beam", (-L / 2 + 0.2, -2.5, 2.33), (L / 2 - 0.2, -2.5, 2.33), 0.14, 0.18, M("sal"), "soft", up=(0, 0, 1))
    P.beam("veranda_rail", (-L / 2 + 0.2, -2.5, 1.0), (L / 2 - 0.2, -2.5, 1.0), 0.07, 0.07, M("teak"), "soft", up=(0, 0, 1))
    parts.kalasha((door_x + 1.1, -2.7, 0.5), 0.8)
    parts.pot((door_x - 1.2, -2.75, 0.5), "jar", 0.7, seed=4)
    P.box("mat_roll", (L / 2 - 0.6, -2.7, 0.62), (1.0, 0.5, 0.1), M("cloth_white", 0.9), "soft")


def build(variant):
    P.reset()
    b = variant == "b"
    L = 6.4 if not b else 5.2
    door_x = 0.0 if not b else 1.0
    base = "thatch" if not b else "thatch_dark"
    veranda_and_plinth(L, door_x, "lime")
    walls(L, "lime", door_x)
    parts_vault.thatch(V, L, base, 3 if not b else 8)
    for s in (-1, 1):
        parts_vault.gable(V, s * L / 2, s)
    P.finish("hut_long" + ("_b" if b else ""), os.path.join(P.argv_out(), "hut_long%s.glb" % ("_b" if b else "")))


if __name__ == "__main__":
    build("a")
    build("b")
