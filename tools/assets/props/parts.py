"""Compound parts shared by several props: thatch, pots, lamps, ladders, garlands."""
import math

from mathutils import Vector

import propkit as P
from propkit import M


def thatch_cone(c, r_eave, z_eave, z_apex, courses, seed=1, base="thatch", segs=48, thick=0.28, droop=0.10):
    """Conical thatch laid in overlapping courses, each a closed ragged shell.

    The lip of every course stands proud of the one above it, which is what makes
    the layering read from twenty metres; alternate courses are shaded apart.
    """
    n = courses
    rg = P.rng(seed)
    for i in range(n):
        f0, f1 = i / n, min(1.0, (i + 1.35) / n)
        r0, r1 = r_eave * (1 - f0 * 0.985), r_eave * (1 - f1 * 0.985)
        za, zb = z_eave + (z_apex - z_eave) * f0, z_eave + (z_apex - z_eave) * f1
        lip = 0.07 + 0.03 * rg.random()
        prof = [(r0 + lip, za - droop, 1.0), (r0 + 0.02, za + 0.03, 0.25), (r1 + 0.01, zb, 0.1),
                (max(0.0, r1 - thick), zb - 0.04, 0.0), (max(0.0, r0 - thick), za - droop - 0.04, 0.0)]
        shade = 0.80 + 0.34 * ((i * 7 + seed) % 4) / 3.0
        P.lathe_j(f"thatch_{i}", prof, c, M(base, shade), "soft", segs=segs, jit=0.11 * (1.2 - f0), seed=seed * 31 + i, zjit=0.11)
    # split-bamboo battens bind the courses down, as on every real thatched roof
    for k in range(10):
        a = 2 * math.pi * (k + 0.5) / 10
        ca, sa = math.cos(a), math.sin(a)
        p0 = (r_eave * 1.0 * ca, r_eave * 1.0 * sa, z_eave - 0.03)
        p1 = (r_eave * 0.05 * ca, r_eave * 0.05 * sa, z_apex - 0.02)
        P.rod("batten", Vector(p0) + Vector(c), Vector(p1) + Vector(c), 0.022, M("bamboo_old"), "soft", segs=5)
    return rg


def pot(c, kind="water", scale=1.0, seed=1, mat=None, g="soft", segs=16, rot=(0, 0, 0)):
    prof = {
        "water": [(0.0, 0.0), (0.10, 0.0), (0.17, 0.04), (0.215, 0.13), (0.235, 0.25), (0.215, 0.37), (0.15, 0.45),
                  (0.105, 0.50), (0.115, 0.545), (0.145, 0.57), (0.135, 0.58), (0.095, 0.555)],
        "jar": [(0.0, 0.0), (0.16, 0.0), (0.24, 0.07), (0.30, 0.25), (0.29, 0.45), (0.22, 0.60), (0.17, 0.68), (0.19, 0.74),
                (0.215, 0.76), (0.20, 0.775), (0.15, 0.745)],
        "bowl": [(0.0, 0.0), (0.08, 0.0), (0.16, 0.05), (0.22, 0.14), (0.235, 0.17), (0.215, 0.175), (0.15, 0.10)],
        "kalasha": [(0.0, 0.0), (0.09, 0.0), (0.17, 0.05), (0.22, 0.16), (0.20, 0.27), (0.12, 0.33), (0.10, 0.40),
                    (0.15, 0.44), (0.14, 0.45), (0.09, 0.415)],
    }[kind]
    mat = mat or M("terracotta" if kind != "kalasha" else "brass", 0.9 + 0.2 * ((seed * 13) % 5) / 4)
    return P.lathe(f"{kind}_pot", prof, c, mat, g, segs=segs, scale=scale, rot=rot, sharp=80)


def kalasha(c, scale=1.0):
    """Brass pot crowned with mango leaves and a coconut: the auspicious pot at every threshold."""
    pot(c, "kalasha", scale, mat=M("brass"))
    top = Vector(c) + Vector((0, 0, 0.45 * scale))
    P.sphere("coconut", top + Vector((0, 0, 0.09 * scale)), (0.085 * scale,) * 3, M("bark", 0.8), segs=8, rings=5)
    for i in range(6):
        a = i * math.pi / 3
        tip = top + Vector((math.cos(a) * 0.20, math.sin(a) * 0.20, 0.10)) * scale
        P.beam(f"mango_leaf{i}", top + Vector((0, 0, 0.0)), tip, 0.07 * scale, 0.006, M("leaf_green"), up=(0, 0, 1), w2=0.01)


def diya(c, lit=True, scale=1.0):
    pot(c, "bowl", 0.28 * scale, mat=M("terracotta", 0.85))
    if lit:
        P.sphere("flame", Vector(c) + Vector((0, 0, 0.065 * scale)), (0.012 * scale, 0.012 * scale, 0.032 * scale), P.flame_mat(), segs=6, rings=4)


def ladder(a, b, width=0.42, rungs=7, r=0.035, mat=None, g="soft"):
    a, b = Vector(a), Vector(b)
    side = Vector((1, 0, 0)) * width / 2
    mat = mat or M("bamboo_old")
    for sgn in (-1, 1):
        P.rod("ladder_rail", a + side * sgn, b + side * sgn, r, mat, g, segs=6)
    for i in range(rungs):
        t = (i + 0.5) / rungs
        p = a.lerp(b, t)
        P.rod("rung", p - side, p + side, r * 0.8, mat, g, segs=5)


def sagging(a, b, sag, n=10):
    a, b = Vector(a), Vector(b)
    return [a.lerp(b, i / n) - Vector((0, 0, math.sin(math.pi * i / n) * sag)) for i in range(n + 1)]


def rope(name, a, b, sag=0.05, r=0.014, mat=None, g="soft"):
    return P.tube(name, sagging(a, b, sag), r, mat or M("rope"), g, segs=5)


def garland(pts, r=0.045, seed=3, g="soft"):
    """Marigold garland: a saffron-orange strand with paler jasmine beads along it."""
    P.tube("garland", pts, r, M("marigold"), g, segs=6)
    rg = P.rng(seed)
    for i, p in enumerate(pts[:: max(1, len(pts) // 9)]):
        P.sphere("bead", p + Vector((0, 0, -0.01)), (r * 1.35,) * 3, M("jasmine" if rg.random() < 0.4 else "marigold", 1.0 + rg.uniform(-0.1, 0.1)), segs=6, rings=4)


def post_cap(c, h, r, mat, g="soft"):
    """Round timber post, slightly swelling toward the foot, with a chamfered square cap."""
    P.rod("post", (c[0], c[1], c[2]), (c[0], c[1], c[2] + h), r * 1.08, mat, g, segs=8, r2=r)
    P.box("post_cap", (c[0], c[1], c[2] + h + 0.02), (r * 2.6, r * 2.6, 0.05), mat, g)


def jitter_box(name, c, size, mat, rg, g="soft", amount=0.01):
    s = [x * (1 + rg.uniform(-0.04, 0.04)) for x in size]
    cc = [x + rg.uniform(-amount, amount) for x in c]
    return P.box(name, cc, s, mat, g, rot=(0, 0, rg.uniform(-0.03, 0.03)))


def leaf_patch(p00, p10, p01, p11, rows, per_row, seed, width=0.26, length=0.8, base="leaf"):
    """Palm-leaf thatch on a roof plane: rows of drooping blades, laid from the eave up.

    p00/p10 are the two eave corners, p01/p11 the matching ridge corners.
    """
    rg = P.rng(seed)
    p00, p10, p01, p11 = (Vector(p) for p in (p00, p10, p01, p11))
    buckets = {0: ([], []), 1: ([], []), 2: ([], [])}
    nrm = (p10 - p00).cross(p01 - p00).normalized()
    if nrm.z < 0:
        nrm = -nrm
    for r in range(rows):
        t = (r + 0.3) / rows
        for i in range(per_row):
            u = (i + rg.uniform(0.0, 1.0)) / per_row
            top = p01.lerp(p11, u)
            bot = p00.lerp(p10, u)
            q = bot.lerp(top, t) + nrm * (0.012 * r + 0.02)
            d = (bot - top).normalized()
            s = d.cross(nrm).normalized()
            d = (d + s * rg.uniform(-0.12, 0.12)).normalized()
            w = width * rg.uniform(0.8, 1.2)
            ln = length * rg.uniform(0.85, 1.15)
            droop = Vector((0, 0, -0.07 * rg.random()))
            a, b = q - s * w / 2, q + s * w / 2
            m = q + d * ln * 0.45
            am, bm = m - s * w * 0.55, m + s * w * 0.55
            tip = q + d * ln + droop
            k = rg.choice((0, 0, 0, 2, 1))
            vs, fs = buckets[k]
            o = len(vs)
            vs.extend([tuple(x) for x in (a, b, bm, am, tip)])
            fs.extend([(o, o + 1, o + 2, o + 3), (o + 3, o + 2, o + 4)])
    # dark backing sheet so no daylight shows between the blades
    back = [tuple(q + nrm * 0.004) for q in (p00, p10, p11, p01)]
    P._mk("leaf_backing", back, [(0, 1, 2, 3)], M("thatch_dark", 0.95), "soft")
    names = [base, "leaf_dry", base]
    shades = [1.0, 1.0, 0.7]
    for k, (vs, fs) in buckets.items():
        if vs:
            P._mk(f"leaf_blades{k}", vs, fs, M(names[k], shades[k]), "soft")


def wattle_fence(a, b, h=1.0, gap=0.8, seed=1, rails=4):
    """Stake-and-withy fence run: posts every `gap`, withies woven in and out between them."""
    a, b = Vector(a), Vector(b)
    rg = P.rng(seed)
    n = max(2, int(round((b - a).length / gap)))
    d = (b - a).normalized()
    side = d.cross(Vector((0, 0, 1))).normalized()
    pts = [a.lerp(b, i / n) for i in range(n + 1)]
    for i, p in enumerate(pts):
        hh = h * rg.uniform(0.92, 1.08)
        P.rod("stake", p - Vector((0, 0, 0.12)), p + Vector((0, 0, hh)), 0.035, M("sal", 0.9 + 0.2 * rg.random()), "soft", segs=5, r2=0.025)
    for r in range(rails):
        z = 0.22 + (h - 0.35) * r / max(1, rails - 1)
        wp = []
        for i in range(n * 3 + 1):
            t = i / (n * 3)
            ph = (i / 3.0) * math.pi + r * math.pi
            wp.append(a.lerp(b, t) + side * 0.045 * math.cos(ph) + Vector((0, 0, z)))
        P.tube("withy", wp, 0.016, M("bamboo_old", 0.9 + 0.2 * rg.random()), "soft", segs=4)


def wheel(c, r, spokes=10, hub=0.09, wide=0.07, mat="teak"):
    """Spoked cart wheel standing in the XZ plane, axle along Y."""
    x, y, z = c
    rot = (math.pi / 2, 0, 0)
    P.torus("wheel_rim", (x, y, z), r - 0.04, 0.045, M(mat, 0.9), "soft", segs=24, msegs=6, rot=rot)
    P.torus("wheel_tyre", (x, y, z), r - 0.01, 0.018, M("iron"), "soft", segs=24, msegs=4, rot=rot)
    P.rod("hub", (x, y - wide, z), (x, y + wide, z), hub, M("sal"), "soft", segs=10)
    for k in range(spokes):
        a = k * math.tau / spokes
        P.rod("spoke", (x + hub * 0.8 * math.cos(a), y, z + hub * 0.8 * math.sin(a)), (x + (r - 0.05) * math.cos(a), y, z + (r - 0.05) * math.sin(a)), max(0.02, r * 0.03), M(mat, 0.85), "soft", segs=4)


def horseshoe(w, h, n=14):
    """Outline (u, v) of a chaitya (horseshoe) arch: round head, slightly pinched springing, flat sill."""
    pts = [(-w / 2 * 0.88, 0.0)]
    for i in range(n + 1):
        t = math.pi * 0.08 + (math.pi * 0.84) * i / n
        r = w / 2
        pts.append((-math.cos(t) * r * 1.0, h - r + math.sin(t) * (r * 1.15)))
    pts.append((w / 2 * 0.88, 0.0))
    return pts


def boulder(c, r, seed, mat, g="soft", squash=0.75):
    """A rounded, lumpy boulder: a jittered UV sphere, sat low."""
    rg = P.rng(seed)
    segs, rings = 9, 6
    vs, fs = [], []
    for i in range(1, rings):
        phi = math.pi * i / rings
        for j in range(segs):
            th = 2 * math.pi * j / segs
            k = r * (1 + rg.uniform(-0.18, 0.18))
            vs.append((k * math.sin(phi) * math.cos(th), k * math.sin(phi) * math.sin(th), k * squash * math.cos(phi)))
    top, bot = len(vs), len(vs) + 1
    vs += [(0, 0, r * squash * 1.02), (0, 0, -r * squash)]
    for i in range(rings - 2):
        for j in range(segs):
            k2 = (j + 1) % segs
            fs.append((i * segs + j, i * segs + k2, (i + 1) * segs + k2, (i + 1) * segs + j))
    for j in range(segs):
        k2 = (j + 1) % segs
        fs.append((j, k2, top))
        fs.append(((rings - 2) * segs + k2, (rings - 2) * segs + j, bot))
    o = P._mk("boulder", vs, fs, mat, g, smooth=False)
    o.location = c
    o.rotation_euler = (rg.uniform(-0.3, 0.3), rg.uniform(-0.3, 0.3), rg.uniform(0, 6.28))
    return o
