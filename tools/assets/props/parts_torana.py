"""The Sanchi-style timber torana: two posts, three cambered architraves with volute ends."""
import math

from mathutils import Vector

import propkit as P
import parts
from propkit import M


def volute(cx, cz, y, r0, turns, direction, mat, depth=0.14):
    """A scroll in the XZ plane: `direction` +1 curls up and in to the right."""
    pts = []
    n = int(turns * 14) + 1
    for i in range(n):
        t = i / (n - 1)
        a = math.pi * 1.5 + direction * t * turns * 2 * math.pi
        r = r0 * (1 - 0.82 * t)
        pts.append(Vector((cx + r * math.cos(a), y, cz + r * math.sin(a))))
    P.sweep_rect("volute", pts, lambda t: (depth, 0.075 * (1 - 0.6 * t)), mat, "soft", n0=(0, 1, 0))


def architrave(hl, z0, y, sag, thick, depth, mat, scroll=0.30):
    xs = [(-hl + 2 * hl * i / 16) for i in range(17)]
    # camber: the centre dips, the ends lift, the way Sanchi's stone beams imitate bent timber
    pts = [Vector((x, y, z0 + sag * (2 * (x / hl) ** 2 - 1) * 0.5 + sag * 0.5)) for x in xs]
    P.sweep_rect("architrave", pts, lambda t: (depth, thick / 2), mat, "soft", n0=(0, 1, 0))
    for sgn in (-1, 1):
        end = pts[-1] if sgn > 0 else pts[0]
        volute(end.x + sgn * 0.0, end.z + scroll, y, scroll, 1.6, -sgn, mat, depth)


def torana(S=1.0, garland=True, hl=2.35, post_h=3.4, c=(0, 0, 0)):
    cx, cy, cz = c
    teak, sal = M("teak", 0.95), M("sal", 0.9)
    pc = (hl - 0.65) * S
    for sx in (-1, 1):
        x = cx + sx * pc
        P.box("torana_base", (x, cy, cz + 0.25 * S), (0.72 * S, 0.72 * S, 0.5 * S), M("sandstone", 0.9), "soft")
        P.beam("torana_post", (x, cy, cz + 0.5 * S), (x, cy, cz + post_h * S), 0.34 * S, 0.34 * S, teak, "soft", w2=0.30 * S, h2=0.30 * S)
        for z in (1.4, 2.2):
            P.box("post_band", (x, cy, cz + z * S), (0.40 * S, 0.40 * S, 0.06 * S), M("brass", 0.8), "soft")
        # bracket capital: stepped blocks and two crouching beasts, boxed out
        P.box("cap_block", (x, cy, cz + (post_h + 0.07) * S), (0.52 * S, 0.50 * S, 0.14 * S), sal, "soft")
        P.box("cap_wide", (x, cy, cz + (post_h + 0.21) * S), (0.78 * S, 0.50 * S, 0.14 * S), teak, "soft")
        for sy in (-1, 1):
            P.sphere("cap_beast", (x, cy + sy * 0.34 * S, cz + (post_h + 0.30) * S), (0.20 * S, 0.14 * S, 0.14 * S), M("sandstone", 0.85), segs=8, rings=5)
            P.sphere("cap_beast_head", (x, cy + sy * 0.34 * S, cz + (post_h + 0.45) * S), (0.09 * S,) * 3, M("sandstone", 0.85), segs=6, rings=4)
    levels = [(hl, post_h + 0.55, 0.16), (hl + 0.32, post_h + 1.22, 0.14), (hl + 0.64, post_h + 1.89, 0.12)]
    for k, (h, z, sag) in enumerate(levels):
        architrave(h * S, cz + z * S, cy, sag * S, 0.27 * S, 0.14 * S, M("teak", 0.85 + 0.06 * k), 0.3 * S)
    for k in range(2):
        z_lo = cz + (levels[k][1] + 0.14) * S
        z_hi = cz + (levels[k + 1][1] - 0.14) * S
        hh = levels[k][0]
        for i in range(-3, 4):
            x = cx + i * (hh - 0.4) / 3.0 * S
            P.beam("upright", (x, cy, z_lo + 0.07 * S), (x, cy, z_hi), 0.13 * S, 0.12 * S, sal, "soft")
        for sx in (-1, 1):  # figure blocks over the posts, where Sanchi sets its yakshis
            P.box("figure_block", (cx + sx * pc, cy, (z_lo + z_hi) / 2), (0.30 * S, 0.22 * S, (z_hi - z_lo) * 0.9), M("sandstone", 0.9), "soft")
    top = cz + (levels[2][1] + 0.35) * S
    P.torus("chakra", (cx, cy, top + 0.15 * S), 0.38 * S, 0.035 * S, M("brass"), "soft", segs=20, msegs=5, rot=(math.pi / 2, 0, 0))
    for i in range(8):
        a = i * math.pi / 4
        P.rod("chakra_spoke", (cx, cy, top + 0.15 * S), (cx + 0.38 * S * math.cos(a), cy, top + 0.15 * S + 0.38 * S * math.sin(a)), 0.014 * S, M("brass"), "soft", segs=4)
    P.rod("chakra_stem", (cx, cy, cz + levels[2][1] * S), (cx, cy, top - 0.2 * S), 0.04 * S, M("teak"), "soft", segs=6)
    if garland:
        z = cz + (post_h + 0.30) * S
        pts = parts.sagging((cx - pc, cy - 0.17 * S, z), (cx + pc, cy - 0.17 * S, z), 0.45 * S, 14)
        parts.garland(pts, 0.05 * S, seed=2)
