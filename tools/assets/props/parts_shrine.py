"""Brick platforms, the Bharhut/Sanchi railing (vedika), altars and offerings."""
import math

from mathutils import Vector

import propkit as P
import parts
from propkit import M


def brick_block(c, size, courses, rg, mat="brick", g="soft"):
    """A masonry block laid in visible courses, each a hair proud or recessed of the last."""
    h = size[2] / courses
    for k in range(courses):
        j = rg.uniform(-0.012, 0.012)
        P.box("brick_course", (c[0], c[1], c[2] - size[2] / 2 + h * (k + 0.5)), (size[0] + j * 2, size[1] + j * 2, h * 0.94),
              M(mat, 0.85 + 0.25 * ((k * 5) % 3) / 2), g)


def vedika_run(a, b, rg, h=1.25, posts_gap=1.5, medallions=True):
    """Post-and-three-rail railing from a to b: square posts, lens-section rails, lotus discs."""
    a, b = Vector(a), Vector(b)
    n = max(1, int(round((b - a).length / posts_gap)))
    d = (b - a).normalized()
    ang = math.atan2(d.y, d.x)
    stone = M("sandstone", 0.95)
    pts = [a.lerp(b, i / n) for i in range(n + 1)]
    for p in pts:
        P.box("vedika_post", (p.x, p.y, p.z + h / 2), (0.24, 0.24, h), stone, "soft", rot=(0, 0, ang))
        if medallions:
            for z in (0.28, 0.62, 0.96):
                for s in (-1, 1):
                    q = p + Vector((-d.y, d.x, 0)) * s * 0.125
                    P.lathe("lotus_disc", [(0, 0), (0.15, 0), (0.15, 0.025), (0.06, 0.05), (0, 0.055)], (q.x, q.y, p.z + z),
                            M("sandstone", 1.05), "soft", segs=10, rot=(0, 0, 0))
    for i in range(n):
        for z in (0.30, 0.62, 0.94):
            q0, q1 = pts[i].copy(), pts[i + 1].copy()
            q0.z += z
            q1.z += z
            P.beam("vedika_rail", q0 + d * 0.1, q1 - d * 0.1, 0.12, 0.24, stone, "soft", up=(0, 0, 1), w2=0.12, h2=0.24)
    top0, top1 = a + Vector((0, 0, h + 0.05)), b + Vector((0, 0, h + 0.05))
    P.beam("vedika_coping", top0 - d * 0.12, top1 + d * 0.12, 0.32, 0.13, M("sandstone", 0.9), "soft", up=(0, 0, 1))


def altar(c, rg, size=(1.4, 0.9, 0.38), flame=True):
    x, y, z = c
    P.box("altar_step", (x, y - size[1] / 2 - 0.2, z + 0.09), (size[0] * 0.8, 0.4, 0.18), M("sandstone", 0.85), "soft")
    P.box("altar_slab", (x, y, z + size[2] / 2), size, M("sandstone", 0.95), "soft")
    P.box("altar_top", (x, y, z + size[2] + 0.025), (size[0] * 1.06, size[1] * 1.06, 0.05), M("sandstone", 1.08), "soft")
    zt = z + size[2] + 0.05
    for k, sx in enumerate((-0.45, 0.0, 0.45)):
        parts.diya((x + sx * size[0] / 1.4, y - 0.18, zt), flame, 1.0)
    for i in range(14):
        a = rg.uniform(0, math.tau)
        r = rg.uniform(0.0, 0.2)
        P.sphere("flower", (x - 0.35 + r * math.cos(a), y + 0.12 + r * math.sin(a), zt + 0.05 + 0.04 * (i % 3)), (0.045,) * 3,
                 M("marigold" if i % 4 else "jasmine", 0.9 + 0.2 * rg.random()), segs=6, rings=4)
    P.sphere("coconut", (x + 0.45, y + 0.15, zt + 0.08), (0.085,) * 3, M("bark", 0.7), segs=8, rings=5)
    parts.pot((x + 0.1, y + 0.2, zt), "kalasha", 0.7, mat=M("brass"))
    for i in range(3):
        P.rod("incense", (x + 0.2 + 0.04 * i, y + 0.28, zt), (x + 0.19 + 0.04 * i, y + 0.28, zt + 0.22), 0.004, M("bamboo_old"), "soft", segs=3)
    pts = parts.sagging((x - size[0] / 2, y - size[1] / 2 - 0.02, zt - 0.12), (x + size[0] / 2, y - size[1] / 2 - 0.02, zt - 0.12), 0.12, 10)
    parts.garland(pts, 0.04, seed=4)
