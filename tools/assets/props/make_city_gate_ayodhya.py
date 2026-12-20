"""city_gate_ayodhya: a brick-towered gate with a timber gatehouse bridging the passage.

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
PASS_W, TW, TD, TH = 4.6, 5.2, 5.6, 8.0
CX = PASS_W / 2 + TW / 2


def tower(sgn, tag):
    S.brick_block((sgn * CX, 0, TH / 2), (TW, TD, TH), 24, rg, "brick", f"solid_{tag}")
    # stepped brick cornice and a plastered band, as on the Bharhut city-gate relief
    P.box("cornice", (sgn * CX, 0, TH + 0.08), (TW + 0.5, TD + 0.5, 0.18), M("lime", 0.95), f"solid_{tag}")
    P.box("cornice2", (sgn * CX, 0, TH + 0.28), (TW + 0.2, TD + 0.2, 0.22), M("brick_old", 1.0), f"solid_{tag}")
    for k in range(8):  # crenel teeth along the front and back
        for sy in (-1, 1):
            P.box("merlon", (sgn * CX - TW / 2 + 0.4 + k * (TW - 0.8) / 7, sy * (TD / 2 + 0.03), TH + 0.74), (0.34, 0.28, 0.6), M("brick", 0.9), f"solid_{tag}")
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
    for k in range(10):
        P.box("wing_merlon", (sgn * (CX + TW / 2 + 0.4 + k * (wl - 0.8) / 9), -1.1, 4.7), (0.4, 0.3, 0.6), M("brick", 0.9), f"solid_wing_{tag}")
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
# banners on both towers and a row of lamps on the front cornice
for sgn in (-1, 1):
    P.rod("flagpole", (sgn * CX, -TD / 2 + 0.6, TH + 0.4), (sgn * CX, -TD / 2 + 0.6, TH + 3.2), 0.04, M("teak"), "soft", segs=6)
    P.prism("flag", [(0, 0), (0, 0.9), (1.4, 0.45)], 0.02, M("cloth_saffron"), "soft", origin=(sgn * CX, -TD / 2 + 0.6, TH + 2.2), ex=(sgn, 0, 0), ey=(0, 0, 1), ez=(0, 1, 0))
P.finish("city_gate_ayodhya", os.path.join(P.argv_out(), "city_gate_ayodhya.glb"))
