"""Body, skinning and export helpers shared by every cast member.

MPFB (MakeHuman for Blender) supplies the anatomy, skin UVs, eyes, teeth and a
game-engine skeleton with weights. Everything here builds on that body: tinting
the skin, cutting garment shells out of it, laying cords on it by ray casts,
adding spring-bone chains for cloth and hair, and exporting one GLB.
"""
import math
import os
import sys

import bmesh
import bpy
import numpy as np
from mathutils import Vector
from mathutils.bvhtree import BVHTree

sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), ".."))
import labkit as kit  # noqa: E402
from bl_ext.blender_org.mpfb.services.assetservice import AssetService  # noqa: E402
from bl_ext.blender_org.mpfb.services.humanservice import HumanService  # noqa: E402
from bl_ext.blender_org.mpfb.services.targetservice import TargetService  # noqa: E402

ARM_BONES = ("upperarm", "lowerarm", "hand", "index", "middle", "ring", "pinky", "thumb")
FACE_PARTS = (("Eyes", "eyes", "low-poly"), ("Eyelashes", "eyelashes", "eyelashes02"),
              ("Teeth", "teeth", "teeth_base"), ("Tongue", "tongue", "tongue01"))
SPINE = ("pelvis", "spine_01", "spine_02", "spine_03", "neck_01", "head")


def smooth(a, b, x):
    t = max(0.0, min(1.0, (x - a) / (b - a)))
    return t * t * (3 - 2 * t)


def asset(subdir, name, mhmat=False):
    items = AssetService.list_mhmat_assets(subdir) if mhmat else AssetService.list_mhclo_assets(subdir)
    for path in items:
        if path.parent.name == name:
            return str(path)
    raise RuntimeError(f"MPFB asset not found: {subdir}/{name}")


def build_body(spec):
    """Create the MPFB human described by spec["body"], skinned to the game-engine rig."""
    b = spec["body"]
    macro = TargetService.get_default_macro_info_dict()
    for key in ("gender", "age", "muscle", "weight", "proportions", "height", "cupsize", "firmness"):
        if key in b:
            macro[key] = b[key]
    macro["race"] = b.get("race", {"asian": 0.34, "caucasian": 0.46, "african": 0.20})
    body = HumanService.create_human(scale=0.1, macro_detail_dict=macro)
    body.name = "Body"
    HumanService.set_character_skin(asset("skins", b["skin"], mhmat=True), body,
                                    skin_type="GAMEENGINE", material_instances=False)
    parts = FACE_PARTS + (("Eyebrows", "eyebrows", b.get("eyebrows", "eyebrow006")),)
    for kind, sub, name in parts:
        HumanService.add_mhclo_asset(asset(sub, name), body, asset_type=kind, subdiv_levels=0,
                                     material_type="GAMEENGINE")
    TargetService.bake_targets(body)
    rig = HumanService.add_builtin_rig(body, "game_engine", import_weights=True)
    rig.name = "Rig"
    return body, rig


def tint_image(image, name, tint, gamma=1.0, size=1024, mask=None):
    """Copy of an image multiplied by a colour. mask(u, v) -> 0..1 array limits where."""
    w, h = image.size
    px = np.empty(w * h * 4, dtype=np.float32)
    image.pixels.foreach_get(px)
    px = px.reshape(h, w, 4)
    toned = np.power(px[:, :, :3], gamma) * np.array(tint, dtype=np.float32)
    if mask is not None:
        v, u = np.mgrid[0:h, 0:w]
        m = mask(u / w, v / h)[:, :, None].astype(np.float32)
        toned = px[:, :, :3] * (1 - m) + toned * m
    px[:, :, :3] = toned
    out = bpy.data.images.new(name, w, h, alpha=True)
    out.pixels.foreach_set(px.ravel())
    if max(w, h) > size:
        out.scale(size, size)
    out.pack()
    return out


def tint_skin(body, tint, gamma=1.0, size=1024):
    for mat in body.data.materials:
        if not mat or not mat.use_nodes:
            continue
        for node in mat.node_tree.nodes:
            if node.type == "TEX_IMAGE" and node.image:
                node.image = tint_image(node.image, "skin", tint, gamma, size)
        bsdf = mat.node_tree.nodes.get("Principled BSDF")
        if bsdf:
            bsdf.inputs["Roughness"].default_value = 0.58


def shrink_images(size):
    for image in bpy.data.images:
        if image.size[0] > size and image.type == "IMAGE" and image.has_data:
            image.scale(size, size)
            image.pack()


def strip_helpers(body):
    """Remove MakeHuman's helper and joint geometry so only the visible body is exported."""
    for mod in list(body.modifiers):
        if mod.type == "MASK":
            body.modifiers.remove(mod)
    group = body.vertex_groups["body"].index
    bm = bmesh.new()
    bm.from_mesh(body.data)
    layer = bm.verts.layers.deform.verify()
    bmesh.ops.delete(bm, geom=[v for v in bm.verts if group not in v[layer]], context="VERTS")
    bm.to_mesh(body.data)
    bm.free()


def skin_to(obj, rig):
    obj.parent = rig
    mod = obj.modifiers.new("Armature", "ARMATURE")
    mod.object = rig


def activate(obj):
    bpy.ops.object.select_all(action="DESELECT")
    obj.select_set(True)
    bpy.context.view_layer.objects.active = obj


def copy_weights(obj, body, rig):
    """Skin a free-standing piece by interpolating the body's weights onto it."""
    for group in body.vertex_groups:
        if group.name not in obj.vertex_groups:
            obj.vertex_groups.new(name=group.name)
    mod = obj.modifiers.new("weights", "DATA_TRANSFER")
    mod.object = body
    mod.use_vert_data = True
    mod.data_types_verts = {"VGROUP_WEIGHTS"}
    mod.vert_mapping = "POLYINTERP_NEAREST"
    mod.layers_vgroup_select_src = "ALL"
    mod.layers_vgroup_select_dst = "NAME"
    activate(obj)
    bpy.ops.object.modifier_apply(modifier=mod.name)
    skin_to(obj, rig)


def one_bone(obj, rig, bone):
    group = obj.vertex_groups.new(name=bone)
    group.add(range(len(obj.data.vertices)), 1.0, "REPLACE")
    skin_to(obj, rig)


def add_chain(rig, name, parent, points):
    """Add a chain of spring bones (sp_<name>_01..) through points; returns their names."""
    activate(rig)
    bpy.ops.object.mode_set(mode="EDIT")
    names, last = [], rig.data.edit_bones[parent]
    for i in range(len(points) - 1):
        bone = rig.data.edit_bones.new(f"sp_{name}_{i + 1:02d}")
        bone.head, bone.tail = points[i], points[i + 1]
        bone.parent = last
        bone.use_connect = False
        names.append(bone.name)
        last = bone
    bpy.ops.object.mode_set(mode="OBJECT")
    return names


def bind_chain(obj, rig, bones, points, root=None):
    """Weight a mesh to a bone chain by distance along it. root is the bone above the chain;
    vertices before the first joint blend to it so the piece stays attached."""
    groups = {n: obj.vertex_groups.new(name=n) for n in bones}
    if root:
        groups[root] = obj.vertex_groups.new(name=root)
    pts = [Vector(p) for p in points]
    for v in obj.data.vertices:
        best, best_d = (0, 0.0), 1e9
        for i in range(len(pts) - 1):
            seg = pts[i + 1] - pts[i]
            t = max(0.0, min(1.0, (v.co - pts[i]).dot(seg) / max(seg.length_squared, 1e-9)))
            d = (v.co - (pts[i] + seg * t)).length
            if d < best_d:
                best, best_d = (i, t), d
        i, t = best
        if i == 0 and root and t < 0.35:
            w = t / 0.35
            groups[root].add([v.index], 1 - w, "REPLACE")
            groups[bones[0]].add([v.index], w, "REPLACE")
        elif t > 0.6 and i + 1 < len(bones):
            w = (t - 0.6) / 0.8
            groups[bones[i]].add([v.index], 1 - w, "REPLACE")
            groups[bones[i + 1]].add([v.index], w, "REPLACE")
        else:
            groups[bones[i]].add([v.index], 1.0, "REPLACE")
    skin_to(obj, rig)


class Figure:
    """The body plus the measurements garments need: ray casts, landmarks, limb axes."""

    def __init__(self, body, rig, spec):
        self.body, self.rig, self.spec = body, rig, spec
        bm = bmesh.new()
        bm.from_mesh(body.data)
        self.tree = BVHTree.FromBMesh(bm)
        cos = [v.co.copy() for v in bm.verts]
        bm.free()
        self.h = max(c.z for c in cos)
        self.bones = {b.name: (b.head_local.copy(), b.tail_local.copy()) for b in rig.data.bones}
        self.spine = [self.bones[n][0] for n in SPINE] + [self.bones["head"][1]]
        self.yc = self.axis(0.565 * self.h).y
        head = [c for c in cos if c.z > 0.90 * self.h]
        self.head_front, self.head_back = min(c.y for c in head), max(c.y for c in head)
        self.head_half = max(abs(c.x) for c in head)
        eyes = bpy.data.objects.get("Body.low-poly") or next(
            o for o in bpy.data.objects if o.type == "MESH" and "low-poly" in o.name)
        ez = [(eyes.matrix_world @ v.co) for v in eyes.data.vertices]
        self.eye = Vector((max(p.x for p in ez), min(p.y for p in ez), sum(p.z for p in ez) / len(ez)))
        self.arm_weight = self._arm_weights()
        # The body without its arms: cloth on the torso and legs must never catch a hand.
        mesh, aw = body.data, self.arm_weight
        self.core = BVHTree.FromPolygons([v.co for v in mesh.vertices], [
            tuple(p.vertices) for p in mesh.polygons if all(aw[i] < 0.35 for i in p.vertices)])
        # A pristine copy of the body: garments are cut from it and take their weights
        # from it, however much of the live body later steps hide.
        self.ref = bpy.data.objects.new("Ref", body.data.copy())
        bpy.context.scene.collection.objects.link(self.ref)
        for group in body.vertex_groups:
            self.ref.vertex_groups.new(name=group.name)

    def dispose(self):
        mesh = self.ref.data
        bpy.data.objects.remove(self.ref, do_unlink=True)
        bpy.data.meshes.remove(mesh)

    def _arm_weights(self):
        arm = {g.index for g in self.body.vertex_groups if g.name.split("_")[0] in ARM_BONES}
        return [sum(g.weight for g in v.groups if g.group in arm) for v in self.body.data.vertices]

    def axis(self, z):
        """Point on the spine line at height z: the inside of the torso or neck."""
        pts = self.spine
        for a, b in zip(pts, pts[1:]):
            if a.z <= z <= b.z and b.z > a.z:
                return a.lerp(b, (z - a.z) / (b.z - a.z))
        return Vector((0.0, (pts[0] if z < pts[0].z else pts[-1]).y, z))

    def out(self, origin, direction, full=False):
        tree = self.tree if full else self.core
        return tree.ray_cast(Vector(origin), Vector(direction).normalized())[0]

    def ring(self, zfun, lift, steps=48):
        """Loop round the torso from inside. zfun(angle) gives the height at each bearing
        (angle 0 is the figure's left, -pi/2 the front)."""
        pts = []
        for i in range(steps + 1):
            ang = 2 * math.pi * i / steps
            d = Vector((math.cos(ang), math.sin(ang), 0.0))
            z = zfun(ang) if callable(zfun) else zfun
            hit = self.out(self.axis(z), d)
            if hit is not None:
                pts.append(hit + d * lift)
        return pts

    def limb_ring(self, bone, t, lift, steps=20):
        """Loop round a limb at fraction t along a bone."""
        head, tail = self.bones[bone]
        axis = (tail - head).normalized()
        centre = head.lerp(tail, t)
        side = axis.cross(Vector((0, 1, 0)))
        if side.length < 0.1:
            side = axis.cross(Vector((1, 0, 0)))
        side.normalize()
        up = axis.cross(side)
        pts = []
        for i in range(steps + 1):
            ang = 2 * math.pi * i / steps
            d = side * math.cos(ang) + up * math.sin(ang)
            hit = self.out(centre, d, full=True)
            if hit is not None and (hit - centre).length < 0.12:
                pts.append(hit + d * lift)
        return pts

    def envelope(self, z, steps=40):
        """Outer outline of both legs (or the hips) at height z, as radii round the axis."""
        c = self.axis(max(z, self.spine[0].z))
        c = Vector((0.0, c.y, z))
        radii = []
        for i in range(steps):
            ang = 2 * math.pi * i / steps
            d = Vector((math.cos(ang), math.sin(ang), 0.0))
            hit = self.out(c + d * 1.0, -d)
            radii.append((hit - c).length if hit is not None else None)
        known = [r for r in radii if r is not None]
        fill = max(known) if known else 0.15
        radii = [fill if r is None else r for r in radii]
        return c, [max(radii[i - 1], radii[i], radii[(i + 1) % steps]) for i in range(steps)]

    def bone_weight(self, prefixes):
        """Per-vertex sum of the weights on bones whose name starts with one of prefixes."""
        hit = {g.index for g in self.body.vertex_groups if g.name.startswith(tuple(prefixes))}
        return [sum(g.weight for g in v.groups if g.group in hit) for v in self.body.data.vertices]

    def shell(self, name, mat, keep, offset, torso_only=False, skip=None):
        """Copy of the body faces where keep(co) holds, pushed out by offset(co).
        skip is an optional per-vertex weight list; vertices above 0.5 are left out."""
        bm = bmesh.new()
        bm.from_mesh(self.ref.data)
        bm.verts.ensure_lookup_table()
        bm.normal_update()
        kept = {v for v in bm.verts if keep(v.co) and not (torso_only and self.arm_weight[v.index] > 0.35)
                and not (skip and skip[v.index] > 0.5)}
        bmesh.ops.delete(bm, geom=[f for f in bm.faces if not all(v in kept for v in f.verts)],
                         context="FACES")
        for v in bm.verts:
            v.co += v.normal * offset(v.co)
        mesh = bpy.data.meshes.new(name)
        bm.to_mesh(mesh)
        bm.free()
        mesh.materials.clear()
        mesh.materials.append(mat)
        for poly in mesh.polygons:
            poly.material_index = 0
        mesh.shade_smooth()
        obj = bpy.data.objects.new(name, mesh)
        bpy.context.scene.collection.objects.link(obj)
        for group in self.body.vertex_groups:
            obj.vertex_groups.new(name=group.name)
        skin_to(obj, self.rig)
        return obj

    def hide_skin(self, keep):
        """Delete body faces that a garment fully covers, so skin never pokes through it."""
        bm = bmesh.new()
        bm.from_mesh(self.body.data)
        doomed = [f for f in bm.faces if all(keep(v.co) for v in f.verts)]
        bmesh.ops.delete(bm, geom=doomed, context="FACES")
        bm.to_mesh(self.body.data)
        bm.free()

    def weights(self, obj):
        copy_weights(obj, self.ref, self.rig)

    def bind(self, obj, bone):
        one_bone(obj, self.rig, bone)


def textured_material(name, image, roughness=0.9):
    mat = bpy.data.materials.new(name)
    mat.use_nodes = True
    mat.use_backface_culling = False
    bsdf = mat.node_tree.nodes["Principled BSDF"]
    bsdf.inputs["Roughness"].default_value = roughness
    tex = mat.node_tree.nodes.new("ShaderNodeTexImage")
    tex.image = image
    mat.node_tree.links.new(tex.outputs["Color"], bsdf.inputs["Base Color"])
    return mat


def fur_image(name, colour, size=512, seed=7):
    """A streaky fur texture: fine strands along one axis, clumps across it."""
    rng = np.random.default_rng(seed)

    def noise(cells_u, cells_v):
        """Smooth value noise: random lattice, linearly interpolated both ways."""
        grid = rng.random((cells_v + 1, cells_u + 1))
        u = np.linspace(0, cells_u, size)
        rows = np.array([np.interp(u, np.arange(cells_u + 1), row) for row in grid])
        v = np.linspace(0, cells_v, size)
        return np.array([np.interp(v, np.arange(cells_v + 1), col) for col in rows.T]).T
    strands = noise(160, 14)
    shade = 0.62 + 0.26 * strands + 0.14 * rng.random((size, size)) + 0.20 * noise(9, 9)
    px = np.ones((size, size, 4), dtype=np.float32)
    px[:, :, :3] = np.clip(shade[:, :, None] * np.array(colour, dtype=np.float32), 0.0, 1.0)
    image = bpy.data.images.new(name, size, size, alpha=True)
    image.pixels.foreach_set(px.ravel())
    image.pack()
    return image


def place(obj, location):
    obj.location = location
    activate(obj)
    bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)


def finish(rig, out_path, texture_size=1024):
    """Join everything into Body and Costume meshes and write the GLB."""
    meshes = [o for o in bpy.context.scene.objects if o.type == "MESH"]
    body_parts = [o for o in meshes if o.name.startswith("Body")]
    costume = [o for o in meshes if o not in body_parts]
    import atlas
    atlas.body_atlas(body_parts)
    atlas.costume_palette(costume)
    for group, name in ((body_parts, "Body"), (costume, "Costume")):
        if not group:
            continue
        first = next((o for o in group if o.name == name), group[0])
        merged = kit.join([first] + [o for o in group if o is not first], name)
        merged.parent = rig
    shrink_images(texture_size)
    tris = sum(len(p.vertices) - 2 for o in bpy.context.scene.objects if o.type == "MESH"
               for p in o.data.polygons)
    bpy.ops.export_scene.gltf(filepath=out_path, export_format="GLB", export_yup=True, export_skins=True,
                              export_animations=False, export_def_bones=False,
                              export_image_format="WEBP", export_image_quality=88)
    size = os.path.getsize(out_path) / 1e6
    print(f"EXPORTED {out_path} tris={tris} bones={len(rig.data.bones)} size={size:.1f}MB")
