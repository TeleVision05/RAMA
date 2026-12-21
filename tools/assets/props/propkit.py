"""Primitive builders and the part registry for the period-prop scripts.

Everything is built on tools/assets/labkit.py (which it does not modify). Z is up,
units are metres, the model's front faces -Y, the origin sits at ground centre.

Parts are registered with a collision group. `finish` joins them per (group,
material) into meshes named `<material>_<group>`: `solid` meshes are what
Settlement turns into collision boxes, `soft` meshes (thatch, rails, ropes,
decor) are skipped by the "soft" entry of Settlement.NO_COLLIDE.
"""
import math
import os
import random
import sys

import bmesh
import bpy
from mathutils import Matrix, Vector

sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
import labkit as kit  # noqa: E402

# name: (sRGB hex, metallic, roughness). Weathered, low saturation: these are
# things that have stood in the sun and rain, not showroom colours.
PALETTE = {
    "teak": ("6b4a2f", 0, 0.8), "sal": ("58402a", 0, 0.85), "old_wood": ("7b6a58", 0, 0.9),
    "bamboo": ("b99d55", 0, 0.55), "bamboo_old": ("8d7c46", 0, 0.65),
    "thatch": ("9c8b5e", 0, 0.95), "thatch_dark": ("6d5f43", 0, 0.95),
    "leaf": ("7b7a3a", 0, 0.9), "leaf_dry": ("9a8446", 0, 0.9),
    "lime": ("d9d1bb", 0, 0.9), "ochre": ("b98c5b", 0, 0.95), "mud": ("8c6a4a", 0, 1.0),
    "mud_dark": ("6b4e37", 0, 1.0), "earth": ("7a5c40", 0, 1.0),
    "brick": ("9b4c36", 0, 0.9), "brick_old": ("84503c", 0, 0.95),
    "terracotta": ("b0623b", 0, 0.8), "pot_dark": ("6e4030", 0, 0.85),
    "rope": ("a99262", 0, 0.95), "brass": ("c8a03a", 1, 0.32), "gold": ("e0b24a", 1, 0.25),
    "iron": ("3d3b3a", 0.9, 0.55), "sandstone": ("b49c78", 0, 0.85), "stone": ("8a8678", 0, 0.9),
    "stone_dark": ("5f5c55", 0, 0.9), "marigold": ("e88a10", 0, 0.7), "jasmine": ("f1ece0", 0, 0.7),
    "leaf_green": ("4a6a2c", 0, 0.8), "cloth_red": ("9a2a1d", 0, 0.9), "cloth_saffron": ("d9791a", 0, 0.9),
    "cloth_white": ("e6e0d0", 0, 0.9), "dark": ("141110", 0, 1.0), "water": ("2a3a30", 0, 0.1),
    "hide": ("a07a52", 0, 0.9), "bark": ("5a4a3c", 0, 1.0), "grass": ("8a8a45", 0, 1.0),
    "sky": ("9ec0d0", 0, 0.5),
    "rock": ("574c3f", 0, 0.95), "pond": ("4d7d74", 0, 0.9),
}
_PARTS = []


def reset():
    kit.reset_scene()
    _PARTS.clear()


def M(name, shade=1.0, tint=None):
    """Material by palette name; `shade` multiplies it, giving cheap per-part variation."""
    hexv, metal, rough = PALETTE[name]
    col = [(int(hexv[i:i + 2], 16) / 255.0) ** 2.2 for i in (0, 2, 4)]
    if tint:
        col = [c * t for c, t in zip(col, tint)]
    key = name if shade == 1.0 and not tint else f"{name}_v{int(shade * 100)}{''.join(str(int(t * 10)) for t in tint or ())}"
    col = [min(1.0, c * shade) for c in col]
    emit = (1.0, 0.55, 0.15) if name == "flame" else None
    return kit.material(key, tuple(col), metallic=metal, roughness=rough, emission=emit)


def flame_mat():
    return kit.material("flame", (1.0, 0.62, 0.18), roughness=0.4, emission=(1.0, 0.55, 0.12))


def reg(obj, group="soft", keep=False):
    _PARTS.append((obj, group, keep))
    return obj


def _tri_ngons(obj):
    """Ear-clip n-gons ourselves: the exporter's tessellation left holes in thin concave caps."""
    bm = bmesh.new()
    bm.from_mesh(obj.data)
    big = [f for f in bm.faces if len(f.verts) > 4]
    if big:
        bmesh.ops.triangulate(bm, faces=big, quad_method="BEAUTY", ngon_method="EAR_CLIP")
        bm.to_mesh(obj.data)
    bm.free()


def _mk(name, verts, faces, mat, group, smooth=False, sharp=None, keep=False):
    obj = kit.from_pydata(name, verts, faces, mat=mat, smooth=smooth, sharp_angle=sharp)
    _tri_ngons(obj)
    return reg(obj, group, keep)


def rng(seed):
    return random.Random(seed)


def V(*a):
    return Vector(a if len(a) == 3 else a[0])


# ------------------------------------------------------------------ solids
def box(name, c, size, mat, g="soft", rot=(0, 0, 0), bevel=0.0):
    o = kit.box(name, size, location=c, mat=mat, bevel=bevel, bevel_segments=1)
    o.rotation_euler = rot
    return reg(o, g)


def _frame(a, b, up=(0, 0, 1)):
    ax = (b - a).normalized()
    u = Vector(up)
    if abs(ax.dot(u)) > 0.97:
        u = Vector((1, 0, 0)) if abs(ax.x) < 0.9 else Vector((0, 1, 0))
    s = ax.cross(u).normalized()
    t = s.cross(ax).normalized()
    return ax, s, t


def beam(name, a, b, w, h, mat, g="soft", up=(0, 0, 1), w2=None, h2=None):
    """Rectangular timber from a to b; w is the width across `up`'s cross axis, h the depth."""
    a, b = Vector(a), Vector(b)
    _, s, t = _frame(a, b, up)
    w2 = w if w2 is None else w2
    h2 = h if h2 is None else h2
    vs = []
    for p, ww, hh in ((a, w, h), (b, w2, h2)):
        for sx, sy in ((-1, -1), (1, -1), (1, 1), (-1, 1)):
            vs.append(p + s * sx * ww / 2 + t * sy * hh / 2)
    faces = [(0, 3, 2, 1), (4, 5, 6, 7), (0, 1, 5, 4), (1, 2, 6, 5), (2, 3, 7, 6), (3, 0, 4, 7)]
    return _mk(name, vs, faces, mat, g)


def rod(name, a, b, r, mat, g="soft", segs=8, r2=None, cap=True, smooth=True):
    """Round pole / cone frustum from a to b."""
    a, b = Vector(a), Vector(b)
    _, s, t = _frame(a, b)
    r2 = r if r2 is None else r2
    vs, faces = [], []
    for p, rr in ((a, r), (b, r2)):
        for j in range(segs):
            ang = 2 * math.pi * j / segs
            vs.append(p + (s * math.cos(ang) + t * math.sin(ang)) * rr)
    for j in range(segs):
        k = (j + 1) % segs
        faces.append((j, k, segs + k, segs + j))
    if cap:
        faces.append(tuple(range(segs - 1, -1, -1)))
        if r2 > 1e-6:
            faces.append(tuple(range(segs, 2 * segs)))
    return _mk(name, vs, faces, mat, g, smooth=smooth, sharp=45 if smooth else None)


def tube(name, pts, r, mat, g="soft", segs=6, cap=True, n0=(1, 0, 0), taper=None):
    fn = (lambda t, d: (r, r)) if taper is None else (lambda t, d: (r * taper(t), r * taper(t)))
    return reg(kit.sweep(name, pts, fn, segs=segs, mat=mat, n0=n0, cap=cap), g)


def sweep_rect(name, pts, wfn, mat, g="soft", n0=(0, 1, 0)):
    """Rectangular-section sweep. wfn(t) -> (half extent along n0, half extent across)."""
    pts = [Vector(p) for p in pts]
    vs, faces = [], []
    n = len(pts)
    for i, p in enumerate(pts):
        tan = (pts[min(i + 1, n - 1)] - pts[max(i - 1, 0)]).normalized()
        nrm = Vector(n0) - tan * Vector(n0).dot(tan)
        nrm.normalize()
        bn = tan.cross(nrm).normalized()
        hn, hb = wfn(i / max(n - 1, 1))
        for sx, sy in ((-1, -1), (1, -1), (1, 1), (-1, 1)):
            vs.append(p + nrm * sx * hn + bn * sy * hb)
    for i in range(n - 1):
        for e in range(4):
            e2 = (e + 1) % 4
            faces.append((i * 4 + e, i * 4 + e2, (i + 1) * 4 + e2, (i + 1) * 4 + e))
    faces.append((3, 2, 1, 0))
    faces.append(((n - 1) * 4, (n - 1) * 4 + 1, (n - 1) * 4 + 2, (n - 1) * 4 + 3))
    return _mk(name, vs, faces, mat, g)


def prism(name, poly, depth, mat, g="soft", origin=(0, 0, 0), ex=(1, 0, 0), ey=(0, 0, 1), ez=(0, 1, 0), z0=0.0):
    """Extrude a 2D outline: point (u, v) maps to origin + ex*u + ey*v, extruded along ez."""
    o, ex, ey, ez = Vector(origin), Vector(ex), Vector(ey), Vector(ez)
    n = len(poly)
    vs = [o + ex * u + ey * v + ez * z0 for u, v in poly] + [o + ex * u + ey * v + ez * (z0 + depth) for u, v in poly]
    faces = [tuple(range(n - 1, -1, -1)), tuple(range(n, 2 * n))]
    for i in range(n):
        j = (i + 1) % n
        faces.append((i, j, n + j, n + i))
    return _mk(name, vs, faces, mat, g)


def sphere(name, c, radii, mat, g="soft", segs=12, rings=8, rot=(0, 0, 0), smooth=True):
    vs, faces = [], []
    for i in range(1, rings):
        phi = math.pi * i / rings
        for j in range(segs):
            th = 2 * math.pi * j / segs
            vs.append((radii[0] * math.sin(phi) * math.cos(th), radii[1] * math.sin(phi) * math.sin(th), radii[2] * math.cos(phi)))
    top, bot = len(vs), len(vs) + 1
    vs += [(0, 0, radii[2]), (0, 0, -radii[2])]
    for i in range(rings - 2):
        for j in range(segs):
            k = (j + 1) % segs
            faces.append((i * segs + j, i * segs + k, (i + 1) * segs + k, (i + 1) * segs + j))
    for j in range(segs):
        k = (j + 1) % segs
        faces.append((j, k, top))
        faces.append(((rings - 2) * segs + k, (rings - 2) * segs + j, bot))
    o = _mk(name, vs, faces, mat, g, smooth=smooth, sharp=50)
    o.rotation_euler = rot
    o.location = c
    return o


def lathe(name, profile, c, mat, g="soft", segs=20, sharp=40, scale=1.0, rot=(0, 0, 0)):
    o = kit.lathe(name, [(r * scale, z * scale) for r, z in profile], segs=segs, mat=mat, sharp_angle=sharp)
    o.location = c
    o.rotation_euler = rot
    return reg(o, g)


def lathe_j(name, profile, c, mat, g="soft", segs=28, jit=0.0, seed=1, zjit=0.0, closed=True):
    """(r, z[, w]) profile revolved with ragged per-vertex jitter scaled by w: thatch courses."""
    rg = random.Random(seed)
    vs, faces = [], []
    npf = len(profile)
    for pt in profile:
        r, z = pt[0], pt[1]
        w = pt[2] if len(pt) > 2 else 1.0
        for j in range(segs):
            th = 2 * math.pi * j / segs
            rr = max(0.0, r + (rg.uniform(-jit, jit) * w if r > 0.05 else 0.0))
            zz = z - abs(rg.uniform(-zjit, zjit)) * w
            vs.append((rr * math.cos(th), rr * math.sin(th), zz))
    span = npf if closed else npf - 1
    for i in range(span):
        i2 = (i + 1) % npf
        for j in range(segs):
            k = (j + 1) % segs
            faces.append((i * segs + j, i * segs + k, i2 * segs + k, i2 * segs + j))
    o = _mk(name, vs, faces, mat, g, smooth=True, sharp=55)
    o.location = c
    return o


def torus(name, c, major, minor, mat, g="soft", segs=24, msegs=6, rot=(0, 0, 0)):
    pts = [(major * math.cos(2 * math.pi * i / segs), major * math.sin(2 * math.pi * i / segs), 0) for i in range(segs + 1)]
    o = kit.sweep(name, pts, lambda t, d: (minor, minor), segs=msegs, mat=mat, cap=False)
    o.location = c
    o.rotation_euler = rot
    return reg(o, g)


def arc_pts(c, r, a0, a1, n, plane="xz", ry=None):
    """Points on an arc, angles in radians, in the xz (front) or xy (plan) plane."""
    out = []
    for i in range(n + 1):
        a = a0 + (a1 - a0) * i / n
        x, y = c[0] + r * math.cos(a), c[1] + (ry or r) * math.sin(a)
        out.append((x, c[2], y) if plane == "xz" else (x, y, c[2]))
    return out


def wedge_sector(name, r_out, r_in, z0, z1, a0, a1, mat, g="solid", segs=12, c=(0, 0, 0)):
    """Thick arc of wall (closed): the building block of round huts with real door gaps."""
    vs, faces = [], []
    n = segs + 1
    for rr in (r_out, r_in):
        for z in (z0, z1):
            for i in range(n):
                a = a0 + (a1 - a0) * i / segs
                vs.append((c[0] + rr * math.cos(a), c[1] + rr * math.sin(a), c[2] + z))
    idx = lambda ring, zi, i: (ring * 2 + zi) * n + i  # noqa: E731
    for i in range(segs):
        faces.append((idx(0, 0, i), idx(0, 0, i + 1), idx(0, 1, i + 1), idx(0, 1, i)))
        faces.append((idx(1, 0, i + 1), idx(1, 0, i), idx(1, 1, i), idx(1, 1, i + 1)))
        faces.append((idx(0, 1, i), idx(0, 1, i + 1), idx(1, 1, i + 1), idx(1, 1, i)))
        faces.append((idx(0, 0, i + 1), idx(0, 0, i), idx(1, 0, i), idx(1, 0, i + 1)))
    faces.append((idx(0, 0, 0), idx(0, 1, 0), idx(1, 1, 0), idx(1, 0, 0)))
    faces.append((idx(0, 1, segs), idx(0, 0, segs), idx(1, 0, segs), idx(1, 1, segs)))
    # Smooth across the arc's facets (10 degrees apart) but crisp at the caps and corners; flat
    # shading made each facet its own bright or dark panel, which read as polished metal.
    return _mk(name, vs, faces, mat, g, smooth=True, sharp=40)


# ------------------------------------------------------------------ output
def _clean(name):
    return name.replace("~", "_").replace(".", "")


def auto_uv(obj):
    """Triplanar-style UVs, one unit per metre, so every mesh carries TEXCOORD_0.

    The game's mesh baker reads UVs on every surface; the models are plain colour today,
    but a texture can be dropped onto them later without regenerating anything.
    """
    bm = bmesh.new()
    bm.from_mesh(obj.data)
    layer = bm.loops.layers.uv.get("UVMap") or bm.loops.layers.uv.new("UVMap")
    for f in bm.faces:
        n = f.normal
        ax = max(range(3), key=lambda i: abs(n[i]))
        for lp in f.loops:
            c = lp.vert.co
            lp[layer].uv = ((c.y, c.z), (c.x, c.z), (c.x, c.y))[ax]
    bm.to_mesh(obj.data)
    bm.free()


def _drop_duplicates():
    """Remove parts built twice in the same place (a corner post shared by two railing runs).

    Two identical solids occupy the same faces exactly; the renderer shadows each with the
    other and shows black, and the game flickers between them.
    """
    seen, kept = set(), []
    for o, g, keep in _PARTS:
        if keep or o.type != "MESH":
            kept.append((o, g, keep))
            continue
        bpy.context.view_layer.update()
        mw = o.matrix_world
        ws = [mw @ v.co for v in o.data.vertices]
        n = max(len(ws), 1)
        key = (o.data.materials[0].name if o.data.materials else "", g, len(ws),
               tuple(round(sum(w[a] for w in ws) / n, 3) for a in range(3)),
               tuple(round(min(w[a] for w in ws), 3) for a in range(3)),
               tuple(round(max(w[a] for w in ws), 3) for a in range(3)))
        if key in seen:
            bpy.data.objects.remove(o, do_unlink=True)
            continue
        seen.add(key)
        kept.append((o, g, keep))
    _PARTS[:] = kept


def _unfight():
    """Move every part's faces a hair in or out, a different amount per part.

    Parts are built by hand and often share a plane: two slabs of one height, a tread flush
    with a landing. Coplanar overlapping faces fight (see check_coplanar.py). Pushing each
    part's local faces by up to 4 mm, in a golden-ratio sequence so neighbours differ, puts
    the planes apart without changing the look. Parts marked keep are left alone.
    """
    amp = 0.004
    for i, (o, g, keep) in enumerate(_PARTS):
        if keep or o.type != "MESH" or not o.data.vertices:
            continue
        ds = [((i * k) % 1.0 - 0.5) * 2.0 * amp for k in (0.6180339887, 0.7548776662, 0.5698402910)]
        co = [list(v.co) for v in o.data.vertices]
        lo = [min(c[a] for c in co) for a in range(3)]
        hi = [max(c[a] for c in co) for a in range(3)]
        mid = [(lo[a] + hi[a]) / 2 for a in range(3)]
        for v, c in zip(o.data.vertices, co):
            v.co = Vector(tuple(c[a] + (ds[a] if c[a] > mid[a] + 1e-6 else -ds[a] if c[a] < mid[a] - 1e-6 else 0.0) for a in range(3)))
        o.data.update()


def finish(name, out_path):
    """Join per (group, material), parent under a root named `name`, export GLB."""
    bpy.context.view_layer.update()  # object matrices must be current before join bakes them
    _drop_duplicates()
    _unfight()
    groups, keepers = {}, []
    for o, g, keep in _PARTS:
        if keep:
            keepers.append(o)
            continue
        mname = o.data.materials[0].name if o.data.materials else "none"
        groups.setdefault((g, mname), []).append(o)
    final = list(keepers)
    for (g, mname), objs in sorted(groups.items()):
        final.append(kit.join(objs, f"{_clean(mname)}_{g}"))
    kit.parent_all(final, name)
    for o in final:
        if o.type == "MESH":
            auto_uv(o)
    report_bounds(final)
    kit.export_glb(out_path)


def report_bounds(objs):
    bpy.context.view_layer.update()
    lo, hi = Vector((1e9,) * 3), Vector((-1e9,) * 3)
    for o in objs:
        if o.type != "MESH":
            continue
        for v in o.bound_box:
            w = o.matrix_world @ Vector(v)
            lo = Vector(map(min, lo, w))
            hi = Vector(map(max, hi, w))
    print(f"BOUNDS x[{lo.x:.2f},{hi.x:.2f}] y[{lo.y:.2f},{hi.y:.2f}] z[{lo.z:.2f},{hi.z:.2f}] size=({hi.x-lo.x:.2f},{hi.y-lo.y:.2f},{hi.z-lo.z:.2f})")


def argv_out():
    return sys.argv[sys.argv.index("--") + 1] if "--" in sys.argv else "/tmp"


def rotz(p, ang):
    c, s = math.cos(ang), math.sin(ang)
    return (p[0] * c - p[1] * s, p[0] * s + p[1] * c, p[2])


Matrix  # noqa: B018  (re-exported for scripts)
bmesh  # noqa: B018


def sweep_x(name, loop, xs, mat, g="soft", seed=1, jit=0.0, zjit=0.0):
    """Closed (y, z[, w]) profile swept along X with ragged jitter: barrel-vault thatch courses."""
    rg = random.Random(seed)
    vs, faces = [], []
    n = len(loop)
    for x in xs:
        for pt in loop:
            w = pt[2] if len(pt) > 2 else 0.0
            vs.append((x, pt[0] + rg.uniform(-jit, jit) * w, pt[1] - abs(rg.uniform(-zjit, zjit)) * w))
    for i in range(len(xs) - 1):
        for e in range(n):
            e2 = (e + 1) % n
            faces.append((i * n + e, (i + 1) * n + e, (i + 1) * n + e2, i * n + e2))
    faces.append(tuple(range(n)))
    faces.append(tuple(range((len(xs) - 1) * n + n - 1, (len(xs) - 1) * n - 1, -1)))
    return _mk(name, vs, faces, mat, g, smooth=True, sharp=55)
