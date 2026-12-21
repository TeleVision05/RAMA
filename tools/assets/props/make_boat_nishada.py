"""boat_nishada: Guha's river boat: a dugout hull with a raised prow, thwarts, a mat awning, pole and paddle.

blender -b -P make_boat_nishada.py -- <out_dir>
"""
import math
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import propkit as P  # noqa: E402
from propkit import M  # noqa: E402

P.reset()
L, W = 7.0, 1.7


def hull_section(x):
    """Half-width and keel height at x: full amidships, pinched and lifted at both ends."""
    t = x / (L / 2)
    w = W / 2 * (1 - abs(t) ** 2.4) ** 0.6
    lift = 0.55 * abs(t) ** 3.0
    return max(w, 0.05), lift


xs = [-L / 2 + i * L / 28 for i in range(29)]
ring_n = 9
faces = []
verts = []
for x in xs:
    w, lift = hull_section(x)
    sheer = 0.62 + 0.4 * abs(x / (L / 2)) ** 2.5
    pts = []
    for k in range(ring_n):
        a = math.pi * k / (ring_n - 1)  # 0..pi, port gunwale -> keel -> starboard gunwale
        pts.append((x, -w * math.cos(a), sheer - (sheer - lift) * math.sin(a)))
    verts += pts
for i in range(len(xs) - 1):
    for k in range(ring_n - 1):
        a, b = i * ring_n + k, i * ring_n + k + 1
        faces.append((a, a + ring_n, b + ring_n, b))
for end, flip in ((0, True), (len(xs) - 1, False)):
    ring = [end * ring_n + k for k in range(ring_n)]
    faces.append(tuple(reversed(ring)) if flip else tuple(ring))
import bpy  # noqa: E402

me = bpy.data.meshes.new("hull")
me.from_pydata(verts, [], faces)
me.update()
ob = bpy.data.objects.new("hull", me)
bpy.context.scene.collection.objects.link(ob)
ob.data.materials.append(M("sal", 0.9))
for p in me.polygons:
    p.use_smooth = True
sol = ob.modifiers.new("s", "SOLIDIFY")
sol.thickness = 0.06
sol.offset = -1
bpy.context.view_layer.objects.active = ob
bpy.ops.object.modifier_apply(modifier="s")
P.reg(ob, "soft")
# gunwale strakes, thwarts across, and ribs seen inside
for sx in (-1, 1):
    pts = []
    for x in xs:
        w, lift = hull_section(x)
        pts.append(P.V(x, sx * w, 0.62 + 0.4 * abs(x / (L / 2)) ** 2.5 + 0.02))
    P.tube("gunwale", pts, 0.035, M("old_wood", 0.9), "soft", segs=6)
for x in (-2.0, -0.7, 0.7, 2.0):
    w, _ = hull_section(x)
    P.box("thwart", (x, 0, 0.42), (0.16, 2 * w - 0.02, 0.05), M("teak", 0.9), "soft")
for x in (-2.6, -1.4, 0.0, 1.4, 2.6):
    w, lift = hull_section(x)
    P.box("floorboard", (x, 0, lift + 0.07), (0.9, max(0.2, 2 * w * 0.6), 0.03), M("old_wood", 0.8), "soft")
# a woven reed awning on bent bamboo hoops, amidships
for x in (-1.0, -0.2, 0.6, 1.4):
    arc = [P.V(x, 0.78 * math.cos(t), 0.62 + 0.8 * math.sin(t)) for t in [math.pi * i / 10 for i in range(11)]]
    P.tube("hoop", arc, 0.025, M("bamboo", 0.9), "soft", segs=5)
for sx in (-1, 1):
    P.rod("awning_rail", (-1.1, sx * 0.80, 0.9), (1.5, sx * 0.80, 0.9), 0.025, M("bamboo"), "soft", segs=5)
P.rod("ridge_pole", (-1.2, 0, 1.43), (1.6, 0, 1.43), 0.03, M("bamboo"), "soft", segs=5)
for k in range(8):
    x0 = -1.15 + k * 0.38
    P.box("mat_L", (x0, -0.43, 1.12), (0.36, 0.05, 0.9), M("thatch", 0.8 + 0.07 * (k % 3)), "soft", rot=(0.78, 0, 0))
    P.box("mat_R", (x0, 0.43, 1.12), (0.36, 0.05, 0.9), M("thatch", 0.8 + 0.07 * ((k + 1) % 3)), "soft", rot=(-0.78, 0, 0))
# punting pole, paddle and a coil of rope
P.rod("punt_pole", (-3.2, 0.5, 0.5), (3.0, 0.62, 1.6), 0.03, M("bamboo_old"), "soft", segs=5)
P.rod("paddle_shaft", (2.0, -0.35, 0.45), (3.0, -0.25, 1.05), 0.025, M("teak"), "soft", segs=5)
P.box("paddle_blade", (3.15, -0.22, 1.12), (0.5, 0.03, 0.22), M("teak"), "soft", rot=(0, 0.5, 0))
P.torus("rope_coil", (-2.7, 0.0, 0.62), 0.16, 0.035, M("rope"), "soft", segs=12, msegs=5)
P.rod("mooring_post", (3.3, 0, 1.0), (3.3, 0, 1.45), 0.05, M("old_wood"), "soft", segs=6)
P.finish("boat_nishada", os.path.join(P.argv_out(), "boat_nishada.glb"))
