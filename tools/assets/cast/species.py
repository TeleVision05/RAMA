"""What makes a vanara or a rakshasa: reshaped heads, tails, tusks, Ravana's ten heads.

Valmiki's vanaras are forest people with monkey faces and tails who speak, wear
ornaments and fight with trees and rocks; his rakshasas range from the handsome
(Ravana, Vibhishana) to the monstrous. The shapes here stay close to the human
body so every character shares one skeleton and one animation library.
"""
import math

import bmesh
import bpy
from mathutils import Matrix, Vector

import castkit as ck
from castkit import kit, smooth


def head_meshes():
    return [o for o in bpy.data.objects if o.type == "MESH" and o.name.startswith("Body")]


def morph(objs, fn):
    for obj in objs:
        for v in obj.data.vertices:
            v.co += fn(v.co)
        obj.data.update()


def vanara_head(fig, muzzle=0.042, brow=0.010, ears=1.45):
    """Push the mouth and jaw into a muzzle, thicken the brow, enlarge the ears."""
    eye, front = fig.eye, fig.head_front
    mouth = Vector((0.0, front, eye.z - 0.072))
    ear_x = fig.head_half - 0.012

    def fn(co):
        if co.z < eye.z - 0.16:
            return Vector()
        out = Vector()
        d2 = (co.x / 0.056) ** 2 + ((co.z - mouth.z) / 0.052) ** 2
        w = max(0.0, 1.0 - d2) ** 1.4 * (1 - smooth(front + 0.035, front + 0.105, co.y))
        out += Vector((co.x * 0.22 * w, -muzzle * w, -0.006 * w))
        b2 = (co.x / 0.070) ** 2 + ((co.z - eye.z - 0.024) / 0.016) ** 2
        out.y -= brow * max(0.0, 1.0 - b2) * (1 - smooth(front + 0.02, front + 0.07, co.y))
        if abs(co.x) > ear_x and abs(co.z - eye.z + 0.012) < 0.05:
            side = 1.0 if co.x > 0 else -1.0
            out.x += side * (abs(co.x) - ear_x) * (ears - 1.0)
            out.z += (co.z - eye.z + 0.012) * (ears - 1.0) * 0.6
        return out
    morph(head_meshes(), fn)


def rakshasa_head(fig, brow=0.008, jaw=0.012):
    """A heavier brow and jaw."""
    eye, front = fig.eye, fig.head_front

    def fn(co):
        if co.z < eye.z - 0.15:
            return Vector()
        b2 = (co.x / 0.072) ** 2 + ((co.z - eye.z - 0.024) / 0.016) ** 2
        j2 = (co.x / 0.075) ** 2 + ((co.z - eye.z + 0.095) / 0.040) ** 2
        fade = 1 - smooth(front + 0.02, front + 0.08, co.y)
        w = max(0.0, 1.0 - j2) * fade
        return Vector((co.x * 0.10 * w, -brow * max(0.0, 1.0 - b2) * fade - jaw * w, -0.004 * w))
    morph(head_meshes(), fn)


def tusks(fig, mat, size=0.026):
    """Two short tusks at the corners of the mouth."""
    z = fig.eye.z - 0.078
    for side in (1.0, -1.0):
        hit = fig.out((side * 0.026, fig.head_front - 0.3, z), (0, 1, 0))
        if hit is None:
            continue
        tusk = kit.lathe(f"Tusk{'L' if side > 0 else 'R'}", [(0.0, 0.0), (0.0055, 0.0), (0.0035, size * 0.6), (0.0, size)],
                         segs=8, mat=mat, sharp_angle=None)
        tusk.rotation_euler = (math.radians(-18), math.radians(14 * side), 0.0)
        ck.place(tusk, hit + Vector((0.0, 0.004, -0.004)))
        fig.bind(tusk, "head")


def tail(fig, mat, length=1.05, thick=0.030, curl=0.35):
    """A long tail on a spring chain, rising behind the back and curling at the tip."""
    h = fig.h
    root = fig.out((0.0, fig.yc + 1.0, 0.535 * h), (0, -1, 0)) or Vector((0.0, fig.yc + 0.11, 0.535 * h))
    pts, n = [root + Vector((0, -0.02, 0))], 7
    for i in range(1, n + 1):
        u = i / n
        back = 0.10 + 0.30 * math.sin(u * math.pi * 0.85)
        rise = -0.16 * math.sin(u * math.pi * 1.1) + curl * u * u
        pts.append(root + Vector((0.0, back * length, rise * length)))
    path = kit.catmull_rom(pts, per_segment=5)
    mat = bpy.data.materials.get("fur") or mat
    mesh = kit.sweep("Tail", path, lambda t, d: (thick * (1 - 0.55 * t), thick * (1 - 0.55 * t)), segs=10, mat=mat)
    chain = ck.add_chain(fig.rig, "tail", "pelvis", pts)
    ck.bind_chain(mesh, fig.rig, chain, pts, root="pelvis")
    tip = pts[-1]
    bpy.ops.mesh.primitive_uv_sphere_add(radius=thick * 0.85, segments=10, ring_count=6, location=tip)
    tuft = bpy.context.active_object
    tuft.name = "TailTuft"
    tuft.scale = (1.0, 1.0, 1.5)
    bpy.ops.object.transform_apply(scale=True)
    tuft.data.materials.append(mat)
    tuft.data.shade_smooth()
    fig.bind(tuft, chain[-1])


def _on_face(fig, co, margin=0.0):
    """The bare face, and the ears with it."""
    depth = fig.head_back - fig.head_front
    if abs(co.x) > fig.head_half - 0.014 and abs(co.z - fig.eye.z + 0.012) < 0.055:
        return True
    return (fig.eye.z - 0.135 + margin < co.z < fig.eye.z + 0.045 - margin
            and co.y < fig.head_front + depth * 0.40 - margin and abs(co.x) < fig.head_half - 0.012 - margin)


def fur(fig, colour, lift=0.007):
    """A coat of fur over the whole body except the face, hands and feet."""
    mat = ck.textured_material("fur", ck.fur_image("fur", colour))
    hands = fig.bone_weight(("hand", "index", "middle", "ring", "pinky", "thumb", "ball"))
    h = fig.h

    face = Vector((0.0, fig.head_front, fig.eye.z - 0.04))

    def offset(co):
        tuft = 0.004 * abs(math.sin(co.x * 190) * math.sin(co.z * 170 + co.y * 150))
        # thin to nothing at the edge of the face so the coat meets the skin without a rim
        edge = smooth(0.075, 0.150, (co - face).length) if co.z > 0.86 * h else 1.0
        return 0.0015 + (lift + tuft) * edge * (1.35 if co.z > 0.90 * h else 1.0)
    fig.shell("Fur", mat, lambda co: co.z > 0.045 * h and not _on_face(fig, co, 0.006), offset, skip=hands)


def face_skin(fig, tint, gamma=1.0):
    """Give the face its own skin tone (a vanara's bare face against its fur)."""
    body = fig.body
    base = body.data.materials[0]
    face = base.copy()
    face.name = "face_skin"
    for node in face.node_tree.nodes:
        if node.type == "TEX_IMAGE" and node.image:
            node.image = ck.tint_image(fig.skin_source, "face_skin", tint, gamma)
    body.data.materials.append(face)
    slot = len(body.data.materials) - 1
    for poly in body.data.polygons:
        if _on_face(fig, poly.center):
            poly.material_index = slot


def eye_colour(fig, tint):
    """Tint the irises (rakshasas are red-eyed in the text)."""
    for obj in head_meshes():
        if "low-poly" not in obj.name:
            continue
        for mat in obj.data.materials:
            for node in mat.node_tree.nodes if mat and mat.use_nodes else []:
                if node.type == "TEX_IMAGE" and node.image:
                    node.image = ck.tint_image(node.image, "eyes_tinted", tint, 1.0, 512)


def _head_copy(src, cut, pivot, xf, name):
    """Copy of the part of a mesh above the neck line, moved by xf about the neck."""
    mesh = src.data.copy()
    bm = bmesh.new()
    bm.from_mesh(mesh)
    low = [f for f in bm.faces if any(v.co.z < cut for v in f.verts)]
    bmesh.ops.delete(bm, geom=low, context="FACES")
    if not bm.faces:
        bm.free()
        bpy.data.meshes.remove(mesh)
        return None
    for v in bm.verts:
        v.co = pivot + xf @ (v.co - pivot)
    bm.to_mesh(mesh)
    bm.free()
    obj = bpy.data.objects.new(name, mesh)
    bpy.context.scene.collection.objects.link(obj)
    return obj


def extra_heads(fig, left=5, right=4, scale=0.80, spacing=0.128, detail=0.28):
    """Ravana's other nine heads, ranged to either side of the first. Call this last."""
    cut = fig.eye.z - 0.150                      # just under the chin
    pivot = Vector((0.0, (fig.head_front + fig.head_back) / 2, cut))
    sources = [o for o in bpy.data.objects if o.type == "MESH" and o.name != "Ref" and "tongue" not in o.name.lower()]
    for side, count in ((1.0, left), (-1.0, right)):
        for k in range(1, count + 1):
            yaw = Matrix.Rotation(math.radians(9 * k * side), 3, "Z")
            s = scale * (1 - 0.035 * k)
            shift = Vector((side * spacing * k * (1 - 0.03 * k), 0.012 * k, -0.006 * k * k))
            parts = []
            for src in sources:
                copy = _head_copy(src, cut, pivot, yaw * s, f"Head{'L' if side > 0 else 'R'}{k}_{src.name}")
                if copy is None:
                    continue
                for v in copy.data.vertices:
                    v.co += shift
                copy.vertex_groups.clear()
                parts.append(copy)
            head = kit.join(parts, f"Head{'L' if side > 0 else 'R'}{k}")
            thin = head.modifiers.new("thin", "DECIMATE")
            thin.ratio = detail
            ck.activate(head)
            bpy.ops.object.modifier_apply(modifier=thin.name)
            fig.bind(head, "head")
