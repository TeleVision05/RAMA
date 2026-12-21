"""Hair, beards and head-dress.

Ascetics wear matted hair coiled up (jata) and long beards; princes a tall crown
(kirita) or a jewelled band; townsmen the big knotted turban of the early reliefs;
women long hair drawn back into a braid or a low knot.
"""
import math

import bpy
from mathutils import Vector

import castkit as ck
from castkit import kit, smooth


def _crown_point(fig):
    depth = fig.head_back - fig.head_front
    return Vector((0.0, fig.head_front + depth * 0.58, fig.h - 0.020)), depth


def hair_cap(fig, mat, fringe=0.060, nape=0.150, lift=0.009):
    """Hair lying on the scalp. fringe sets the hairline, nape how far down the back it goes."""
    top, front = fig.h, fig.head_front
    depth = fig.head_back - front

    def on_scalp(co):
        if co.z < 0.885 * fig.h:
            return False
        f = (co.y - front) / depth
        return co.z > top - fringe - nape * smooth(0.30, 0.95, f) and f > 0.10
    fig.shell("HairCap", mat, on_scalp, lambda co: lift + 0.004 * math.sin(co.x * 210) * math.sin(co.y * 170))


def topknot(fig, mat, tie_mat, scale=1.0, high=True):
    """Jata coiled into a knot on the crown, bound with a strip of bark or cloth."""
    crown, _ = _crown_point(fig)
    profile = [(0.0, 0.0), (0.050, 0.0), (0.060, 0.022), (0.058, 0.050), (0.046, 0.072), (0.049, 0.088),
               (0.060, 0.112), (0.056, 0.140), (0.036, 0.162), (0.0, 0.170)]
    if not high:
        profile = [(0.0, 0.0), (0.052, 0.0), (0.064, 0.025), (0.060, 0.060), (0.040, 0.085), (0.0, 0.092)]
    bun = kit.lathe("JataKnot", [(r * scale, z * scale) for r, z in profile], segs=32, mat=mat, sharp_angle=None)
    for v in bun.data.vertices:
        radial = math.hypot(v.co.x, v.co.y)
        if radial > 1e-4:
            push = 0.0045 * math.cos(13 * math.atan2(v.co.y, v.co.x) + 55 * v.co.z) * min(1.0, radial / 0.03)
            v.co.x += push * v.co.x / radial
            v.co.y += push * v.co.y / radial
    ck.place(bun, crown)
    fig.bind(bun, "head")
    z_tie = (0.080 if high else 0.012) * scale
    band = [crown + Vector((0.051 * scale * math.cos(a), 0.051 * scale * math.sin(a), z_tie))
            for a in [2 * math.pi * i / 24 for i in range(25)]]
    tie = kit.sweep("JataTie", band, lambda t, d: (0.006, 0.011), segs=6, mat=tie_mat, n0=(0, 0, 1), cap=False)
    fig.bind(tie, "head")


def back_locks(fig, mat, count=9, length=0.38, thick=0.014):
    """Matted locks hanging down the back of the neck and shoulders."""
    top = fig.h
    for k in range(count):
        x = (k - (count - 1) / 2) * 0.021
        pts = []
        for drop in (0.15, 0.22, 0.30, length - 0.02 * (k % 3)):
            hit = fig.out((x * (1 + drop * 1.6), fig.yc + 1.0, top - drop), (0, -1, 0))
            if hit is not None:
                pts.append(hit + Vector((0, 0.016, 0)))
        if len(pts) >= 3:
            lock = kit.sweep(f"Lock{k}", kit.catmull_rom(pts, per_segment=4),
                             lambda t, d: (thick - 0.008 * t, thick + 0.002 - 0.009 * t), segs=6, mat=mat, n0=(1, 0, 0))
            fig.weights(lock)


def braid(fig, mat, length=0.52, tie_mat=None):
    """One thick plait down the back, on a spring chain so it swings."""
    top = fig.h
    start = Vector((0.0, fig.head_back - 0.012, top - 0.115))
    pts = [start]
    for drop in (0.20, 0.30, 0.40, length):
        hit = fig.out((0.0, fig.yc + 1.0, top - drop), (0, -1, 0))
        if hit is not None:
            pts.append(hit + Vector((0, 0.030, 0)))
    path = kit.catmull_rom(pts, per_segment=6)
    plait = kit.sweep("Braid", path, lambda t, d: (0.026 - 0.012 * t, 0.034 - 0.016 * t), segs=10, mat=mat, n0=(1, 0, 0))
    for v in plait.data.vertices:
        v.co.x += 0.006 * math.sin(v.co.z * 95)
        v.co.y += 0.004 * math.cos(v.co.z * 95)
    chain = ck.add_chain(fig.rig, "braid", "head", pts)
    ck.bind_chain(plait, fig.rig, chain, pts, root="head")
    if tie_mat:
        end = pts[-1]
        bpy.ops.mesh.primitive_uv_sphere_add(radius=0.020, segments=10, ring_count=6, location=end)
        bob = bpy.context.active_object
        bob.name = "BraidTie"
        bob.data.materials.append(tie_mat)
        bob.data.shade_smooth()
        fig.bind(bob, chain[-1])


def low_bun(fig, mat):
    """Hair gathered into a knot at the nape."""
    bpy.ops.mesh.primitive_uv_sphere_add(radius=0.058, segments=16, ring_count=10,
                                         location=(0.0, fig.head_back + 0.018, fig.h - 0.150))
    bun = bpy.context.active_object
    bun.name = "LowBun"
    bun.scale = (1.15, 0.85, 0.95)
    bpy.ops.object.transform_apply(scale=True)
    bun.data.materials.append(mat)
    bun.data.shade_smooth()
    fig.bind(bun, "head")


def _chin(fig):
    """Lowest point of the face at the centre line."""
    best = None
    for k in range(40):
        z = fig.eye.z - 0.05 - k * 0.004
        hit = fig.out((0.0, fig.head_front - 0.3, z), (0, 1, 0))
        if hit is None or hit.y > fig.head_front + 0.055:
            break
        best = hit
    return best or Vector((0.0, fig.head_front + 0.02, fig.eye.z - 0.115))


def beard(fig, mat, length=0.0, full=1.0):
    """A beard on the jaw; length > 0 adds locks falling onto the chest (rishis)."""
    chin = _chin(fig)
    depth = fig.head_back - fig.head_front
    mouth_z = chin.z + 0.40 * (fig.eye.z - chin.z)

    def on_jaw(co):
        if not (chin.z - 0.012 < co.z < mouth_z + 0.030 * full) or co.y > fig.head_front + depth * 0.60:
            return False
        lips = abs(co.x) < 0.030 and mouth_z - 0.016 < co.z < mouth_z + 0.014
        cheek = co.z > mouth_z + 0.004 and abs(co.x) < 0.042
        return not lips and not cheek
    fig.shell("Beard", mat, on_jaw, lambda co: 0.007 + 0.004 * abs(math.sin(co.x * 260) * math.sin(co.z * 240)),
              torso_only=True)
    for k in range(5 if length > 0 else 0):
        x = (k - 2) * 0.016
        top = chin + Vector((x, 0.004 + abs(x) * 0.5, 0.004))
        reach = length * (1.0 - 0.18 * abs(k - 2))
        pts = [top, top + Vector((x * 0.3, -0.016, -reach * 0.5)), top + Vector((x * 0.2, -0.006, -reach))]
        lock = kit.sweep(f"BeardLock{k}", kit.catmull_rom(pts, per_segment=4),
                         lambda t, d: (0.015 - 0.010 * t, 0.017 - 0.011 * t), segs=6, mat=mat, n0=(1, 0, 0))
        fig.bind(lock, "head")


def moustache(fig, mat, droop=0.022):
    chin = _chin(fig)
    z = chin.z + 0.40 * (fig.eye.z - chin.z) + 0.013
    for side in (1.0, -1.0):
        pts = []
        for u in (0.0, 0.35, 0.7, 1.0):
            hit = fig.out((side * (0.003 + 0.034 * u), fig.head_front - 0.3, z - droop * u * u), (0, 1, 0))
            if hit is not None:
                pts.append(hit + Vector((0, -0.003, 0)))
        if len(pts) >= 3:
            half = kit.sweep(f"Moustache{'L' if side > 0 else 'R'}", kit.catmull_rom(pts, per_segment=3),
                             lambda t, d: (0.0055 - 0.003 * t, 0.0075 - 0.004 * t), segs=6, mat=mat, n0=(0, 0, 1))
            fig.bind(half, "head")


def _head_fit(fig, obj, z):
    """Scale a lathed ring to the head's oval and seat it at height z."""
    depth = fig.head_back - fig.head_front
    obj.scale = (1.0, depth / (2 * fig.head_half), 1.0)
    ck.place(obj, (0.0, fig.head_front + depth * 0.50, z))
    fig.bind(obj, "head")


def kirita(fig, gold, jewel, height=0.17):
    """The tall tiered crown of kings and princes."""
    r = fig.head_half + 0.008
    profile = [(r, 0.0), (r + 0.009, 0.004), (r + 0.009, 0.026), (r - 0.002, 0.030), (r - 0.010, 0.058),
               (r - 0.002, 0.062), (r - 0.002, 0.072), (r - 0.022, 0.078), (r - 0.030, 0.108),
               (r - 0.022, 0.112), (r - 0.022, 0.120), (r - 0.044, 0.126), (r - 0.054, height - 0.012),
               (0.016, height), (0.020, height + 0.010), (0.012, height + 0.022), (0.0, height + 0.046)]
    crown = kit.lathe("Kirita", profile, segs=28, mat=gold, sharp_angle=40)
    _head_fit(fig, crown, fig.h - 0.062)
    for k in range(7):
        ang = math.pi * (0.5 + (k - 3) * 0.14) + math.pi
        bpy.ops.mesh.primitive_uv_sphere_add(radius=0.0085, segments=8, ring_count=6, location=(
            (r + 0.011) * math.cos(ang), fig.head_front + (fig.head_back - fig.head_front) * 0.5 +
            (r + 0.011) * 1.18 * math.sin(ang), fig.h - 0.044))
        gem = bpy.context.active_object
        gem.name = f"KiritaGem{k}"
        gem.data.materials.append(jewel)
        gem.data.shade_smooth()
        fig.bind(gem, "head")


def diadem(fig, gold, jewel=None):
    """A plain gold band round the brow with a crest at the front."""
    r = fig.head_half + 0.007
    band = kit.lathe("Patta", [(r, 0.0), (r + 0.006, 0.003), (r + 0.006, 0.022), (r, 0.025)], segs=28, mat=gold,
                     sharp_angle=40)
    _head_fit(fig, band, fig.h - 0.085)
    crest = kit.lathe("PattaCrest", [(0.0, 0.0), (0.016, 0.004), (0.011, 0.030), (0.0, 0.050)], segs=8,
                      mat=jewel or gold, sharp_angle=40)
    crest.scale = (1.0, 0.35, 1.0)
    ck.place(crest, (0.0, fig.head_front - 0.004, fig.h - 0.075))
    fig.bind(crest, "head")


def turban(fig, mat, knot_mat=None):
    """Ushnisha: the bulky wound turban with a big knot above the brow."""
    r = fig.head_half + 0.004
    profile = [(r, 0.0), (r + 0.028, 0.010), (r + 0.040, 0.040), (r + 0.030, 0.072), (r + 0.004, 0.090),
               (r - 0.034, 0.098), (0.0, 0.100)]
    wrap = kit.lathe("Ushnisha", profile, segs=36, mat=mat, sharp_angle=None)
    for v in wrap.data.vertices:
        # the wound cloth: diagonal ridges round the roll
        radial = math.hypot(v.co.x, v.co.y)
        ridge = 0.004 * math.sin(5 * math.atan2(v.co.y, v.co.x) + 130 * v.co.z)
        if radial > 1e-4:
            v.co.x += ridge * v.co.x / radial
            v.co.y += ridge * v.co.y / radial
    _head_fit(fig, wrap, fig.h - 0.098)
    bpy.ops.mesh.primitive_uv_sphere_add(radius=0.050, segments=14, ring_count=8,
                                         location=(0.012, fig.head_front - 0.024, fig.h - 0.030))
    knot = bpy.context.active_object
    knot.name = "UshnishaKnot"
    knot.scale = (1.0, 0.8, 1.1)
    bpy.ops.object.transform_apply(scale=True)
    knot.data.materials.append(knot_mat or mat)
    knot.data.shade_smooth()
    fig.bind(knot, "head")


def earrings(fig, gold, size=0.016):
    """Kundala: heavy ring earrings."""
    depth = fig.head_back - fig.head_front
    for side in (1.0, -1.0):
        bpy.ops.mesh.primitive_torus_add(major_radius=size, minor_radius=size * 0.32, major_segments=14,
                                         minor_segments=6, rotation=(math.pi / 2, 0.0, math.pi / 2), location=(
                                             side * (fig.head_half + 0.002), fig.head_front + depth * 0.55,
                                             fig.eye.z - 0.052 - size))
        ring = bpy.context.active_object
        ring.name = f"Kundala{'L' if side > 0 else 'R'}"
        ring.data.materials.append(gold)
        ring.data.shade_smooth()
        fig.bind(ring, "head")
