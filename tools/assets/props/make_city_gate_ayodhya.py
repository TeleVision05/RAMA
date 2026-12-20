"""city_gate_ayodhya: a brick-towered gate, a timber gatehouse bridging the passage, and over
each tower a timber gallery under a barrel-vaulted thatched roof, as the gateway reliefs
of Bharhut and Sanchi show city gates (no crenellated parapets: those are later).

Front faces -Y (Blender). The two towers and wings are separate `solid_*` groups so the
collision harvester makes one box per side and the passage stays open.
blender -b -P make_city_gate_ayodhya.py -- <out_dir>
"""
import math
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import propkit as P  # noqa: E402
import parts  # noqa: E402
import parts_shrine as S  # noqa: E402
import parts_vault  # noqa: E402
from propkit import M  # noqa: E402

P.reset()
rg = P.rng(9)
PASS_W, TW, TD, TH = 4.6, 5.2, 5.6, 6.4
CX = PASS_W / 2 + TW / 2


def gallery(sgn, tag):
    """A timber gallery round the tower top: corner and mid posts, two rails, a deck, and a
    barrel vault of thatch over it whose ridge runs across the passage."""
    cx = sgn * CX
    P.box("gallery_deck", (cx, 0, TH + 0.42), (TW + 0.2, TD + 0.2, 0.1), M("old_wood", 0.9), f"solid_{tag}")
    v = parts_vault.Vault(a_half=TD / 2 + 0.35, b_rise=1.6, z_c=TH + 1.05)
    for px in (-1, 0, 1):
        for sy in (-1, 1):
            x, y = cx + px * (TW / 2 - 0.15), sy * (TD / 2 - 0.05)
            P.rod("gallery_post", (x, y, TH + 0.45), (x, y, TH + 1.75), 0.09, M("teak", 0.9), "soft", segs=8)
    for sy in (-1, 1):
        for z in (TH + 0.95, TH + 1.4):
            P.box("gallery_rail", (cx, sy * (TD / 2 - 0.05), z), (TW - 0.1, 0.07, 0.07), M("teak"), "soft")
    for sx in (-1, 1):
        for z in (TH + 0.95, TH + 1.4):
            P.box("gallery_rail", (cx + sx * (TW / 2 - 0.15), 0, z), (0.07, TD - 0.1, 0.07), M("teak"), "soft")
    parts_vault.thatch(v, TW - 0.3, "thatch", 11 + (0 if sgn < 0 else 4), n_courses=5, step=0.38, over=0.4, liner_step=15, cx=cx)
    for sx in (-1, 1):
        parts_vault.gable(v, cx + sx * (TW - 0.3) / 2, sx, window=True, horns=True, fill_to=TH + 1.7, half_floor=TD / 2 - 0.1)
    P.rod("flagpole", (cx, 0, v.top), (cx, 0, v.top + 1.9), 0.04, M("teak"), "soft", segs=6)
    P.prism("flag", [(0, 0), (0, 0.8), (1.3, 0.4)], 0.02, M("cloth_saffron"), "soft", origin=(cx, 0, v.top + 1.0), ex=(1, 0, 0), ey=(0, 0, 1), ez=(0, 1, 0))


def tower(sgn, tag):
    S.brick_block((sgn * CX, 0, TH / 2), (TW, TD, TH), 24, rg, "brick", f"solid_{tag}")
    # stepped brick cornice and a plastered band, as on the Bharhut city-gate relief
    P.box("cornice", (sgn * CX, 0, TH + 0.08), (TW + 0.5, TD + 0.5, 0.18), M("lime", 0.95), f"solid_{tag}")
    P.box("cornice2", (sgn * CX, 0, TH + 0.28), (TW + 0.2, TD + 0.2, 0.22), M("brick_old", 1.0), f"solid_{tag}")
    gallery(sgn, tag)
    # a window slit, a plastered lintel and balcony rail on the face toward the street
    for wz in (3.4, 5.6):
        P.box("slit", (sgn * CX, -TD / 2 - 0.02, wz), (0.45, 0.06, 1.0), M("dark"), "soft")
    P.box("lime_band", (sgn * CX, 0, 2.0), (TW + 0.1, TD + 0.1, 0.25), M("lime", 0.95), f"solid_{tag}")


for sgn, tag in ((-1, "L"), (1, "R")):
    tower(sgn, tag)
    # rampart wing: a long low brick wall with crenels, continuing the line either side
    wl = 7.0
    S.brick_block((sgn * (CX + TW / 2 + wl / 2), 0, 2.1), (wl, 2.4, 4.2), 10, rg, "brick_old", f"solid_wing_{tag}")
    P.box("wing_cap", (sgn * (CX + TW / 2 + wl / 2), 0, 4.3), (wl + 0.1, 2.7, 0.2), M("lime", 0.95), f"solid_wing_{tag}")
    for k in range(7):  # a timber rail on posts along the wall top, not a battlement
        x = sgn * (CX + TW / 2 + 0.5 + k * (wl - 1.0) / 6)
        P.rod("wing_post", (x, -1.1, 4.3), (x, -1.1, 5.2), 0.07, M("teak", 0.9), "soft", segs=6)
    P.box("wing_rail", (sgn * (CX + TW / 2 + wl / 2), -1.1, 5.0), (wl - 0.3, 0.07, 0.07), M("teak"), "soft")
# gatehouse floor spans the passage at 5.0 m on heavy beams; a barrel vault roof above it
for k in range(6):
    P.beam("span_beam", (-PASS_W / 2 - 0.3, -TD / 2 + 0.5 + k * 0.9, 4.75), (PASS_W / 2 + 0.3, -TD / 2 + 0.5 + k * 0.9, 4.75), 0.3, 0.45, M("sal", 0.9), "soft")
P.box("span_deck", (0, 0, 5.05), (PASS_W + 0.6, TD, 0.18), M("old_wood", 0.9), "soft")
# the passage: timber door leaves swung back against the tower flanks, bar and iron bosses
for sgn in (-1, 1):
    x = sgn * (PASS_W / 2 - 0.1)
    P.box("door_leaf", (x, -TD / 2 + 0.55, 2.1), (0.16, 1.5, 4.0), M("teak", 0.85), "soft")
    for bz in (0.8, 2.0, 3.2):
        for by in (-0.2, 0.3, 0.8):
            P.sphere("boss", (x - sgn * 0.09, -TD / 2 + 0.55 - 0.25 + by, bz + 0.2), (0.06,) * 3, M("iron"), segs=6, rings=4)
for sgn in (-1, 1):
    P.box("jamb", (sgn * (PASS_W / 2 + 0.05), 0, 2.2), (0.25, TD * 0.55, 4.4), M("sal", 0.9), "soft")
P.box("passage_lintel", (0, -TD * 0.3, 4.5), (PASS_W + 0.4, 0.4, 0.4), M("teak", 0.9), "soft")
# pillars and a timber gallery above, then the vaulted roof
V = parts_vault.Vault(a_half=PASS_W / 2 + 1.3, b_rise=1.6, z_c=5.25)
for sgn in (-1, 1):
    for k in range(3):
        y = -TD / 2 + 0.6 + k * (TD - 1.2) / 2
        P.rod("gallery_post", (sgn * (PASS_W / 2 + 0.5), y, 5.1), (sgn * (PASS_W / 2 + 0.5), y, 6.9), 0.11, M("teak", 0.9), "soft", segs=8)
    P.box("gallery_rail", (sgn * (PASS_W / 2 + 0.5), 0, 5.95), (0.1, TD - 1.0, 0.1), M("teak"), "soft")
    P.box("gallery_rail", (sgn * (PASS_W / 2 + 0.5), 0, 6.45), (0.1, TD - 1.0, 0.1), M("teak"), "soft")
parts_vault.thatch(V, TD - 0.4, "thatch", 7, n_courses=5, step=0.38, over=0.45, liner_step=15)
for sx in (-1, 1):
    parts_vault.gable(V, sx * (TD - 0.4) / 2, sx, window=True, horns=True, fill_to=6.6, half_floor=PASS_W / 2 + 1.1)
P.finish("city_gate_ayodhya", os.path.join(P.argv_out(), "city_gate_ayodhya.glb"))
