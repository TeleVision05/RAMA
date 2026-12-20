"""Small mesh-building toolkit for headless Blender (5.x) asset scripts.

Everything here builds real geometry with UVs and plain Principled materials,
so what is rendered is exactly what the exported GLB carries into Godot.
"""
import math

import bmesh
import bpy
from mathutils import Vector


def reset_scene():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    scene = bpy.context.scene
    scene.unit_settings.system = "METRIC"
    return scene


def material(name, color, metallic=0.0, roughness=0.6, emission=None):
    mat = bpy.data.materials.get(name)
    if mat:
        return mat
    mat = bpy.data.materials.new(name)
    mat.use_nodes = True
    bsdf = mat.node_tree.nodes["Principled BSDF"]
    bsdf.inputs["Base Color"].default_value = (*color, 1.0)
    bsdf.inputs["Metallic"].default_value = metallic
    bsdf.inputs["Roughness"].default_value = roughness
    if emission:
        bsdf.inputs["Emission Color"].default_value = (*emission, 1.0)
        bsdf.inputs["Emission Strength"].default_value = 1.0
    return mat


def catmull_rom(points, per_segment=12):
    """Dense polyline through control points (lists/tuples/Vectors of 3 floats)."""
    pts = [Vector(p) for p in points]
    ext = [pts[0] * 2 - pts[1]] + pts + [pts[-1] * 2 - pts[-2]]
    out = []
    for i in range(1, len(ext) - 2):
        p0, p1, p2, p3 = ext[i - 1], ext[i], ext[i + 1], ext[i + 2]
        for s in range(per_segment):
            t = s / per_segment
            t2, t3 = t * t, t * t * t
            out.append(0.5 * ((2 * p1) + (-p0 + p2) * t + (2 * p0 - 5 * p1 + 4 * p2 - p3) * t2
                              + (-p0 + 3 * p1 - 3 * p2 + p3) * t3))
    out.append(pts[-1].copy())
    return out


def path_lengths(pts):
    acc, total = [0.0], 0.0
    for a, b in zip(pts, pts[1:]):
        total += (b - a).length
        acc.append(total)
    return acc


def _frames(pts, n0):
    frames = []
    normal = Vector(n0).normalized()
    for i, p in enumerate(pts):
        nxt = pts[min(i + 1, len(pts) - 1)]
        prv = pts[max(i - 1, 0)]
        tangent = (nxt - prv).normalized()
        normal = (normal - tangent * normal.dot(tangent))
        if normal.length < 1e-6:
            normal = tangent.orthogonal()
        normal.normalize()
        frames.append((tangent, normal.copy(), tangent.cross(normal).normalized()))
    return frames


def _finish(name, bm, mat, smooth=True, sharp_angle=None):
    bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=1e-6)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    mesh = bpy.data.meshes.new(name)
    bm.to_mesh(mesh)
    bm.free()
    if smooth:
        mesh.shade_smooth()
        if sharp_angle is not None:
            mesh.set_sharp_from_angle(angle=math.radians(sharp_angle))
    obj = bpy.data.objects.new(name, mesh)
    bpy.context.scene.collection.objects.link(obj)
    if mat:
        mesh.materials.append(mat)
    return obj


def sweep(name, pts, radius_fn, segs=16, mat=None, n0=(1, 0, 0), cap=True, sharp_angle=None):
    """Sweep an ellipse along a polyline. radius_fn(t in 0..1, arc_len) -> (r_normal, r_binormal)."""
    pts = [Vector(p) for p in pts]
    lengths = path_lengths(pts)
    total = lengths[-1] or 1.0
    bm = bmesh.new()
    uv = bm.loops.layers.uv.new("UVMap")
    rings = []
    for (tangent, normal, binormal), p, dist in zip(_frames(pts, n0), pts, lengths):
        rn, rb = radius_fn(dist / total, dist)
        ring = []
        for j in range(segs):
            ang = 2 * math.pi * j / segs
            ring.append(bm.verts.new(p + normal * rn * math.cos(ang) + binormal * rb * math.sin(ang)))
        rings.append(ring)
    for i in range(len(rings) - 1):
        for j in range(segs):
            k = (j + 1) % segs
            face = bm.faces.new((rings[i][j], rings[i][k], rings[i + 1][k], rings[i + 1][j]))
            coords = ((j / segs, lengths[i]), ((j + 1) / segs, lengths[i]),
                      ((j + 1) / segs, lengths[i + 1]), (j / segs, lengths[i + 1]))
            for loop, (u, v) in zip(face.loops, coords):
                loop[uv].uv = (u, v * 4.0)
    if cap:
        bm.faces.new(rings[0][::-1])
        bm.faces.new(rings[-1])
    return _finish(name, bm, mat, sharp_angle=sharp_angle)


def lathe(name, profile, segs=32, mat=None, sharp_angle=40):
    """Revolve (radius, z) profile points around Z."""
    bm = bmesh.new()
    uv = bm.loops.layers.uv.new("UVMap")
    rings = []
    for r, z in profile:
        rings.append([bm.verts.new((r * math.cos(2 * math.pi * j / segs),
                                    r * math.sin(2 * math.pi * j / segs), z)) for j in range(segs)])
    count = len(profile) - 1
    for i in range(count):
        for j in range(segs):
            k = (j + 1) % segs
            quad = (rings[i][j], rings[i][k], rings[i + 1][k], rings[i + 1][j])
            if profile[i][0] < 1e-7 and profile[i + 1][0] < 1e-7:
                continue
            face = bm.faces.new(quad)
            coords = ((j / segs, i / count), ((j + 1) / segs, i / count),
                      ((j + 1) / segs, (i + 1) / count), (j / segs, (i + 1) / count))
            for loop, c in zip(face.loops, coords):
                loop[uv].uv = c
    bmesh.ops.dissolve_degenerate(bm, edges=bm.edges, dist=1e-7)
    return _finish(name, bm, mat, sharp_angle=sharp_angle)


def from_pydata(name, verts, faces, mat=None, smooth=False, sharp_angle=None):
    bm = bmesh.new()
    bverts = [bm.verts.new(v) for v in verts]
    for f in faces:
        bm.faces.new([bverts[i] for i in f])
    return _finish(name, bm, mat, smooth=smooth, sharp_angle=sharp_angle)


def box(name, size, location=(0, 0, 0), mat=None, bevel=0.0, bevel_segments=2):
    bm = bmesh.new()
    bmesh.ops.create_cube(bm, size=1.0)
    for v in bm.verts:
        v.co = Vector((v.co.x * size[0], v.co.y * size[1], v.co.z * size[2]))
    if bevel > 0:
        bmesh.ops.bevel(bm, geom=list(bm.edges), offset=bevel, segments=bevel_segments,
                        affect="EDGES", profile=0.5)
    obj = _finish(name, bm, mat, smooth=bevel > 0, sharp_angle=35 if bevel > 0 else None)
    obj.location = location
    return obj


def parent_all(objs, name):
    root = bpy.data.objects.new(name, None)
    bpy.context.scene.collection.objects.link(root)
    for o in objs:
        o.parent = root
    return root


def join(objs, name):
    bpy.ops.object.select_all(action="DESELECT")
    for o in objs:
        o.select_set(True)
    bpy.context.view_layer.objects.active = objs[0]
    bpy.ops.object.join()
    objs[0].name = name
    objs[0].data.name = name
    return objs[0]


def triangle_count():
    deps = bpy.context.evaluated_depsgraph_get()
    total = 0
    for obj in bpy.context.scene.objects:
        if obj.type == "MESH":
            mesh = obj.evaluated_get(deps).to_mesh()
            mesh.calc_loop_triangles()
            total += len(mesh.loop_triangles)
    return total


def export_glb(path):
    bpy.ops.object.select_all(action="DESELECT")
    bpy.ops.export_scene.gltf(filepath=path, export_format="GLB", export_apply=True,
                              export_yup=True, use_selection=False)
    print(f"EXPORTED {path} tris={triangle_count()}")
