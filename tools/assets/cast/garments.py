"""Garments of the period, each cut from or laid on the body so it moves with the skeleton.

The wardrobe follows what the early reliefs and the text show: an unstitched lower
cloth (antariya) wound and tucked in different ways, a waist sash (kayabandha), an
upper cloth (uttariya) thrown over a shoulder, a breast band for women, bark cloth
and deer hide for ascetics. Nothing is tailored or sewn to shape.
"""
import math

import bpy
from mathutils import Vector

import castkit as ck
from castkit import kit, smooth


def antariya(fig, mat, hem=0.215, fullness=1.0):
    """Lower cloth with each leg bound separately (kachcha): the working and warrior drape."""
    h = fig.h
    z_waist, z_hem = 0.565 * h, hem * h

    def offset(co):
        loose = 0.014 + 0.020 * (1 - smooth(0.47 * h, z_waist, co.z)) + 0.010 * (1 - smooth(z_hem, z_hem + 0.085 * h, co.z))
        around = math.atan2(co.y - fig.yc, abs(co.x) - 0.09)
        drape = 0.0075 * math.sin(9 * around + 14 * co.z) * (1 - smooth(0.50 * h, z_waist, co.z))
        return fullness * (loose + drape) + 0.0035 * math.sin(46 * co.z + 30 * co.x)
    fig.shell("Antariya", mat, lambda co: z_hem < co.z < z_waist, offset, torso_only=True)
    fig.hide_skin(lambda co: z_hem + 0.03 < co.z < z_waist - 0.03 and abs(co.x) < 0.30)


def wrap_skirt(fig, mat, hem=0.075, flare=0.05, name="AntariyaWrap"):
    """Lower cloth worn as one wrap to the ankle: women, elders, courtiers at rest."""
    h = fig.h
    z_waist, z_hem = 0.575 * h, hem * h
    rows, steps, verts, faces = 22, 40, [], []
    for r in range(rows + 1):
        u = r / rows
        z = z_waist - u * (z_waist - z_hem)
        centre, radii = fig.envelope(z, steps)
        for i in range(steps):
            ang = 2 * math.pi * i / steps
            fold = 0.007 * math.sin(11 * ang + 3 * u) * u
            rad = radii[i] + 0.012 + flare * u ** 1.6 + fold
            verts.append((centre.x + rad * math.cos(ang), centre.y + rad * math.sin(ang), z))
    for r in range(rows):
        for i in range(steps):
            a, b = r * steps + i, r * steps + (i + 1) % steps
            faces.append((a, b, b + steps, a + steps))
    skirt = kit.from_pydata(name, verts, faces, mat=mat, smooth=True, sharp_angle=None)
    fig.weights(skirt)
    fig.hide_skin(lambda co: z_hem + 0.10 < co.z < z_waist - 0.03 and abs(co.x) < 0.30)


def sash(fig, mat, side=1.0, tails=(0.30, 0.24), width=0.040):
    """Kayabandha: waist sash knotted at one hip with two hanging ends."""
    z = 0.565 * fig.h - 0.035
    ring = fig.ring(z, 0.026)
    band = kit.sweep("Kayabandha", ring, lambda t, d: (0.011, width), segs=12, mat=mat, n0=(1, 0, 0), cap=False)
    fig.weights(band)
    knot_at = max(ring, key=lambda p: side * p.x - abs(p.y - fig.yc) * 0.5)
    bpy.ops.mesh.primitive_uv_sphere_add(radius=0.034, segments=14, ring_count=8,
                                         location=knot_at + Vector((0.012 * side, -0.01, 0)))
    knot = bpy.context.active_object
    knot.name = "SashKnot"
    knot.scale = (0.8, 1.0, 1.25)
    bpy.ops.object.transform_apply(scale=True)
    knot.data.materials.append(mat)
    knot.data.shade_smooth()
    fig.weights(knot)
    for k, length in enumerate(tails):
        dx, dy = ((0.012, -0.022), (0.026, 0.012))[k % 2]
        top = knot_at + Vector((dx * side, dy, -0.02))
        pts = [top, top + Vector((0.012 * side, -0.006, -length * 0.5)), top + Vector((0.004 * side, 0.004, -length))]
        tail = kit.sweep(f"SashTail{k}", kit.catmull_rom(pts, per_segment=5),
                         lambda t, d: (0.006, 0.030 + 0.012 * t), segs=8, mat=mat, n0=(1, 0, 0))
        chain = ck.add_chain(fig.rig, f"sash{k}", "pelvis", pts)
        ck.bind_chain(tail, fig.rig, chain, pts, root="pelvis")


def pleat_fall(fig, mat, length=0.30, width=0.13):
    """The gathered front pleats of the lower cloth, hanging between the legs."""
    h = fig.h
    z_top, rows, cols, verts, faces = 0.565 * h - 0.03, 12, 10, [], []
    z_end = length * h
    for r in range(rows + 1):
        u = r / rows
        z = z_top - u * (z_top - z_end)
        fronts = [fig.out((x, fig.yc - 1.0, z), (0, 1, 0)) for x in (-0.085, -0.04, 0.0, 0.04, 0.085)]
        ys = [p.y for p in fronts if p is not None]
        y_front = (min(ys) if ys else fig.yc - 0.11) - 0.022 - 0.012 * u
        for c in range(cols + 1):
            x = (c / cols - 0.5) * (width + 0.09 * u)
            pleat = 0.013 * (c % 2) * (0.35 + 0.65 * u)
            verts.append((x, y_front - pleat, z + (0.012 * (c % 2) if r == rows else 0.0)))
    for r in range(rows):
        for c in range(cols):
            a = r * (cols + 1) + c
            faces.append((a, a + 1, a + cols + 2, a + cols + 1))
    pleats = kit.from_pydata("PleatFall", verts, faces, mat=mat, smooth=True, sharp_angle=50)
    mid = verts[cols // 2]
    pts = [Vector((0.0, mid[1], z_top - u * (z_top - z_end))) for u in (0.0, 0.4, 0.7, 1.0)]
    chain = ck.add_chain(fig.rig, "pleat", "pelvis", pts)
    ck.bind_chain(pleats, fig.rig, chain, pts, root="pelvis")


def diagonal_loop(fig, lift, x0=0.085, zt=0.80, x1=-0.17, zb=0.585):
    """Closed path over the left shoulder and down to the right hip, lying on the skin."""
    h = fig.h
    zt, zb = zt * h, zb * h
    slope = (zt - zb) / (x0 - x1)
    base, chain = zt - slope * x0, []
    for i in range(73):
        ang = 2 * math.pi * i / 72
        d = Vector((math.cos(ang), math.sin(ang), 0.0))
        zz, hit = base, None
        for _ in range(12):
            hit = fig.out((0.0, fig.yc, zz), d)
            if hit is None:
                break
            # damped: an undamped step hunts between two heights where the hips flare
            zz = 0.5 * zz + 0.5 * min(base + slope * hit.x, h)
        if hit is not None:
            chain.append(hit + d * lift)
    # Where the tilted plane rises above the shoulder the rays miss, leaving a gap that
    # one point on top of the shoulder closes, so the path rides over it.
    gap = max(range(len(chain) - 1), key=lambda i: (chain[i + 1] - chain[i]).length)
    chain = chain[gap + 1:] + chain[:gap + 1]
    # The plane search can hunt up and down over a hollow (the small of the back), which
    # shows as a zigzag in a thin cord: even the path out along its length.
    for _ in range(4):
        chain = [chain[0]] + [(chain[i - 1] + chain[i] * 2 + chain[i + 1]) / 4
                              for i in range(1, len(chain) - 1)] + [chain[-1]]
    over = fig.out(((chain[0].x + chain[-1].x) / 2 + 0.012, (chain[0].y + chain[-1].y) / 2, h + 0.2), (0, 0, -1))
    loop = chain[::3] + [chain[-1]]
    if over is not None:
        loop.append(over + Vector((0, 0, lift)))
    return kit.catmull_rom(loop + [loop[0]], per_segment=4)


def sacred_thread(fig, mat):
    """Yajnopavita: the cord of the twice-born, left shoulder to right hip."""
    cord = kit.sweep("Yajnopavita", diagonal_loop(fig, 0.005), lambda t, d: (0.0032, 0.0032), segs=6,
                     mat=mat, cap=False)
    fig.weights(cord)


def drape_strip(fig, name, path, half_width, lift, mat, across=3):
    """A band of cloth laid along a path, every vertex pressed onto the body beneath it."""
    verts, faces, n = [], [], len(path)
    for i, p in enumerate(path):
        near = fig.core.find_nearest(p)
        normal = near[1] if near[1] is not None else Vector((0, -1, 0))
        if normal.dot(p - fig.axis(p.z)) < 0:
            normal = -normal
        tangent = (path[min(i + 1, n - 1)] - path[max(i - 1, 0)]).normalized()
        side = normal.cross(tangent).normalized()
        for j in range(-across, across + 1):
            q = p + side * (j / across * half_width)
            hit = fig.out(q + normal * 0.12, -normal)
            # Never climb the neck: above the shoulder line the cloth stays where it lies.
            if hit is not None and (hit - q).length < 0.16 and hit.z < 0.838 * fig.h:
                q = hit
            elif hit is not None and hit.z >= 0.838 * fig.h:
                q = Vector((q.x, q.y, min(q.z, 0.838 * fig.h)))
            ripple = 0.003 * math.sin(i * 0.9 + j * 1.7)
            verts.append(q + normal * (lift + ripple))
    cols = 2 * across + 1
    _relax(fig, verts, n, cols, lift)
    for i in range(n - 1):
        for j in range(cols - 1):
            a = i * cols + j
            faces.append((a, a + 1, a + cols + 1, a + cols))
    strip = kit.from_pydata(name, verts, faces, mat=mat, smooth=True, sharp_angle=None)
    fig.weights(strip)
    return strip


def _relax(fig, verts, rows, cols, lift):
    """Smooth a draped grid so it hangs as cloth, then push any sunk vertex back out."""
    for _ in range(3):
        prev = [v.copy() for v in verts]
        for i in range(1, rows - 1):
            for j in range(cols):
                near = [prev[(i - 1) * cols + j], prev[(i + 1) * cols + j]]
                if j > 0:
                    near.append(prev[i * cols + j - 1])
                if j < cols - 1:
                    near.append(prev[i * cols + j + 1])
                verts[i * cols + j] = prev[i * cols + j].lerp(sum(near, Vector()) / len(near), 0.6)
    for k, v in enumerate(verts):
        loc, normal, _, dist = fig.core.find_nearest(v)
        if loc is not None and dist < lift:
            out = (v - loc).normalized() if dist > 1e-5 else normal
            if out.dot(normal) < 0:
                out = normal
            verts[k] = loc + out * lift


def uttariya(fig, mat, width=0.060, lift=0.013, name="Uttariya"):
    """Upper cloth (or a deer hide) over the left shoulder, crossing to the right hip."""
    drape_strip(fig, name, diagonal_loop(fig, 0.004, x0=0.125, zt=0.795), width, lift, mat)


def shawl(fig, mat, width=0.085):
    """Upper cloth laid round the neck with both ends falling down the chest: elders, sages."""
    h = fig.h
    for side in (1.0, -1.0):
        x = 0.085 * side
        top = fig.out((x, fig.yc, h + 0.2), (0, 0, -1))
        if top is None:
            continue
        front = [fig.out((x * (1 + 0.35 * u), fig.yc - 1.0, top.z - 0.02 - u * 0.36 * h), (0, 1, 0)) for u in
                 (0.0, 0.2, 0.4, 0.6, 0.8, 1.0)]
        back = [fig.out((x * (1 - 0.7 * u), fig.yc + 1.0, top.z - 0.015 - u * 0.05 * h), (0, -1, 0)) for u in (1.0, 0.5)]
        pts = [p for p in back if p is not None] + [top] + [p for p in front if p is not None]
        drape_strip(fig, f"Shawl{'L' if side > 0 else 'R'}", kit.catmull_rom(pts, per_segment=4), width, 0.012, mat)


def breast_band(fig, mat, low=0.665, high=0.782):
    """Stanapatta: the wound breast cloth women wear with the antariya."""
    h = fig.h
    fig.shell("Stanapatta", mat, lambda co: low * h < co.z < high * h,
              lambda co: 0.009 + 0.0025 * math.sin(60 * co.z), torso_only=True)


def cuirass(fig, mat, low=0.575, high=0.80):
    """Kavacha: a fitted body armour of leather or bronze scales."""
    h = fig.h
    fig.shell("Kavacha", mat, lambda co: low * h < co.z < high * h,
              lambda co: 0.016 + 0.004 * abs(math.sin(55 * co.z)), torso_only=True)
    fig.hide_skin(lambda co: (low + 0.02) * h < co.z < (high - 0.03) * h and abs(co.x) < 0.13)


def cross_belts(fig, mat):
    """Two crossed baldrics, as the reliefs show on archers and guards."""
    for k, (x0, x1) in enumerate(((0.085, -0.17), (-0.085, 0.17))):
        band = kit.sweep(f"Baldric{k}", diagonal_loop(fig, 0.008, x0=x0, x1=x1), lambda t, d: (0.004, 0.017),
                         segs=6, mat=mat, n0=(0, 1, 0), cap=False)
        fig.weights(band)
