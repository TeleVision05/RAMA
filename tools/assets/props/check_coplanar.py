"""Find coplanar overlapping faces in prop GLBs: the cause of black patches and z-fighting.

blender -b --python-exit-code 1 -P check_coplanar.py -- <glb> [<glb> ...]

Two triangles that lie in the same plane (either way round) and overlap in area are
rendered as one fight: Cycles shadows each with the other and shows black, and the game's
rasteriser flickers between them. Parts that merely touch along an edge are fine.
Prints one line per file, `COPLANAR <file> <pairs> pairs in <meshes>`, and exits 1 if any
file has pairs, so build scripts and tests can gate on it.
"""
import os
import sys

import bpy
from mathutils import Vector

EPS_N = 1e-3  # normal agreement
EPS_D = 3e-4  # plane distance, metres: finer than the 4 mm the build nudges parts apart by
MIN_AREA = 2e-4  # m^2 of overlap that counts


def tris_of(obj):
    me = obj.data
    me.calc_loop_triangles()
    out = []
    mw = obj.matrix_world
    for lt in me.loop_triangles:
        p = [mw @ me.vertices[i].co for i in lt.vertices]
        n = (p[1] - p[0]).cross(p[2] - p[0])
        if n.length < 1e-9:
            continue
        out.append((p, n.normalized()))
    return out


def basis(n):
    u = Vector((1, 0, 0)) if abs(n.x) < 0.9 else Vector((0, 1, 0))
    a = n.cross(u).normalized()
    return a, n.cross(a).normalized()


def clip(poly, a, b):
    """Sutherland-Hodgman: keep the part of poly on the left of edge a->b."""
    out = []
    for i, p in enumerate(poly):
        q = poly[(i + 1) % len(poly)]
        sp = (b[0] - a[0]) * (p[1] - a[1]) - (b[1] - a[1]) * (p[0] - a[0])
        sq = (b[0] - a[0]) * (q[1] - a[1]) - (b[1] - a[1]) * (q[0] - a[0])
        if sp >= 0:
            out.append(p)
        if (sp >= 0) != (sq >= 0):
            t = sp / (sp - sq)
            out.append((p[0] + (q[0] - p[0]) * t, p[1] + (q[1] - p[1]) * t))
    return out


def area(poly):
    return abs(sum(poly[i][0] * poly[(i + 1) % len(poly)][1] - poly[(i + 1) % len(poly)][0] * poly[i][1] for i in range(len(poly)))) / 2


def signed(poly):
    return sum(poly[i][0] * poly[(i + 1) % len(poly)][1] - poly[(i + 1) % len(poly)][0] * poly[i][1] for i in range(len(poly))) / 2


def overlap(t1, t2, a, b):
    p1 = [(v.dot(a), v.dot(b)) for v in t1]
    p2 = [(v.dot(a), v.dot(b)) for v in t2]
    if signed(p1) < 0:
        p1.reverse()
    if signed(p2) < 0:
        p2.reverse()
    poly = p1
    for i in range(3):
        poly = clip(poly, p2[i], p2[(i + 1) % 3])
        if not poly:
            return 0.0
    return area(poly)


def check(path):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.gltf(filepath=path)
    allt = []
    for o in bpy.context.scene.objects:
        if o.type == "MESH":
            for p, n in tris_of(o):
                allt.append((o.name, p, n))
    buckets = {}
    for i, (_, p, n) in enumerate(allt):
        s = 1.0 if (abs(n.z) >= abs(n.x) and abs(n.z) >= abs(n.y) and n.z > 0) or (abs(n.x) > abs(n.z) and abs(n.x) >= abs(n.y) and n.x > 0) or (abs(n.y) > abs(n.x) and abs(n.y) > abs(n.z) and n.y > 0) else -1.0
        nn = n * s
        d = nn.dot(p[0])
        key = (round(nn.x * 20), round(nn.y * 20), round(nn.z * 20), round(d / 0.02))
        buckets.setdefault(key, []).append((i, nn, d))
    pairs, where = 0, set()
    for key, items in buckets.items():
        if len(items) < 2:
            continue
        for ai in range(len(items)):
            for bi in range(ai + 1, len(items)):
                i, ni, di = items[ai]
                j, nj, dj = items[bi]
                if (ni - nj).length > EPS_N * 5 or abs(di - dj) > EPS_D:
                    continue
                a, b = basis(ni)
                if overlap(allt[i][1], allt[j][1], a, b) > MIN_AREA:
                    pairs += 1
                    if VERBOSE and pairs <= 12:
                        c = sum(allt[i][1], Vector()) / 3
                        print("  at (%.2f %.2f %.2f) n=(%.1f %.1f %.1f) %s / %s" % (c.x, c.y, c.z, ni.x, ni.y, ni.z, allt[i][0], allt[j][0]))
                    where.add(allt[i][0])
                    where.add(allt[j][0])
    print("COPLANAR %s %d pairs in %s" % (os.path.basename(path), pairs, ",".join(sorted(where))[:200]))
    return pairs


VERBOSE = "--verbose" in sys.argv
bad = 0
for f in [a for a in sys.argv[sys.argv.index("--") + 1:] if not a.startswith("--")]:
    bad += 1 if check(f) else 0
sys.exit(1 if bad else 0)
