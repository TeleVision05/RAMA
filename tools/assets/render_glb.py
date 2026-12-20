"""Render any GLB the same way, so every generator's output is judged under one light.

blender -b -P render_glb.py -- <model.glb> <out_prefix> [--az 30,210] [--res 1000] [--clay]

Writes <out_prefix>_<az>.png (RGBA, shadow-catcher floor) and prints one STATS line.
--clay overrides every material with matte grey plus wireframe, to show topology.
"""
import argparse
import math
import sys

import bpy
from mathutils import Matrix, Vector


def parse():
    argv = sys.argv[sys.argv.index("--") + 1:]
    ap = argparse.ArgumentParser()
    ap.add_argument("glb")
    ap.add_argument("prefix")
    ap.add_argument("--az", default="30,210")
    ap.add_argument("--el", type=float, default=12.0)
    ap.add_argument("--res", type=int, default=1000)
    ap.add_argument("--samples", type=int, default=64)
    ap.add_argument("--clay", action="store_true")
    ap.add_argument("--focus", default="", help="zmin,zmax as fractions of height, e.g. 0.72,1.0")
    ap.add_argument("--tag", default="")
    return ap.parse_args(argv)


def mesh_objects():
    """Renderable meshes only: the glTF importer adds a hidden bone-shape helper."""
    return [o for o in bpy.context.scene.objects
            if o.type == "MESH" and not o.hide_render and o.visible_get()]


def ensure_materials():
    """Vertex-coloured meshes with no material get one that shows the colours."""
    for obj in mesh_objects():
        mesh = obj.data
        if mesh.materials and any(mesh.materials):
            continue
        mat = bpy.data.materials.new(obj.name + "_auto")
        mat.use_nodes = True
        bsdf = mat.node_tree.nodes["Principled BSDF"]
        bsdf.inputs["Roughness"].default_value = 0.7
        if mesh.color_attributes:
            node = mat.node_tree.nodes.new("ShaderNodeVertexColor")
            node.layer_name = mesh.color_attributes[0].name
            mat.node_tree.links.new(node.outputs["Color"], bsdf.inputs["Base Color"])
        else:
            bsdf.inputs["Base Color"].default_value = (0.6, 0.6, 0.62, 1)
        mesh.materials.clear()
        mesh.materials.append(mat)


def world_bounds():
    """Bounds from evaluated (skinned, modified) vertices, not the rest-pose bound box."""
    import numpy as np
    deps = bpy.context.evaluated_depsgraph_get()
    lo = np.full(3, 1e9)
    hi = np.full(3, -1e9)
    for obj in mesh_objects():
        if obj.name == "floor":
            continue
        ev = obj.evaluated_get(deps)
        mesh = ev.to_mesh()
        co = np.empty(len(mesh.vertices) * 3, dtype=np.float32)
        mesh.vertices.foreach_get("co", co)
        ev.to_mesh_clear()
        if not len(co):
            continue
        world = co.reshape(-1, 3) @ np.array(ev.matrix_world.to_3x3()).T + np.array(ev.matrix_world.translation)
        lo = np.minimum(lo, world.min(axis=0))
        hi = np.maximum(hi, world.max(axis=0))
    return Vector(lo.tolist()), Vector(hi.tolist())


def normalise(target=2.0):
    lo, hi = world_bounds()
    size = hi - lo
    scale = target / max(size)
    centre = (lo + hi) / 2
    xf = Matrix.Scale(scale, 4) @ Matrix.Translation(Vector((-centre.x, -centre.y, -lo.z)))
    for obj in bpy.context.scene.objects:
        if obj.parent is None:
            obj.matrix_world = xf @ obj.matrix_world
    bpy.context.view_layer.update()
    return world_bounds()


def stats():
    deps = bpy.context.evaluated_depsgraph_get()
    tris = verts = 0
    for obj in mesh_objects():
        mesh = obj.evaluated_get(deps).to_mesh()
        mesh.calc_loop_triangles()
        tris += len(mesh.loop_triangles)
        verts += len(mesh.vertices)
    textures = sum(1 for img in bpy.data.images if img.size[0] > 0 and img.type == "IMAGE")
    arm = sum(1 for o in bpy.context.scene.objects if o.type == "ARMATURE")
    bones = sum(len(o.data.bones) for o in bpy.context.scene.objects if o.type == "ARMATURE")
    return dict(objects=len(mesh_objects()), verts=verts, tris=tris, materials=len(bpy.data.materials),
                textures=textures, armatures=arm, bones=bones, actions=len(bpy.data.actions))


def clay_override():
    clay = bpy.data.materials.new("clay")
    clay.use_nodes = True
    nodes, links = clay.node_tree.nodes, clay.node_tree.links
    bsdf = nodes["Principled BSDF"]
    bsdf.inputs["Roughness"].default_value = 0.75
    wire = nodes.new("ShaderNodeWireframe")
    wire.use_pixel_size = True
    wire.inputs["Size"].default_value = 0.6
    mix = nodes.new("ShaderNodeMixRGB")
    mix.inputs["Color1"].default_value = (0.62, 0.62, 0.64, 1)
    mix.inputs["Color2"].default_value = (0.05, 0.05, 0.06, 1)
    links.new(wire.outputs["Fac"], mix.inputs["Fac"])
    links.new(mix.outputs["Color"], bsdf.inputs["Base Color"])
    for obj in mesh_objects():
        obj.data.materials.clear()
        obj.data.materials.append(clay)


def area_light(name, location, power, size, target):
    data = bpy.data.lights.new(name, "AREA")
    data.energy = power
    data.size = size
    obj = bpy.data.objects.new(name, data)
    obj.location = location
    obj.rotation_euler = (Vector(target) - Vector(location)).to_track_quat("-Z", "Y").to_euler()
    bpy.context.scene.collection.objects.link(obj)


def studio(lo, hi):
    scene = bpy.context.scene
    centre = (lo + hi) / 2
    world = bpy.data.worlds.new("studio")
    world.use_nodes = True
    world.node_tree.nodes["Background"].inputs["Color"].default_value = (0.9, 0.92, 1.0, 1)
    world.node_tree.nodes["Background"].inputs["Strength"].default_value = 0.30
    scene.world = world
    area_light("key", (-3.2, -4.2, 4.6), 420, 3.5, centre)
    area_light("fill", (4.5, -2.5, 2.2), 110, 5.0, centre)
    area_light("rim", (1.5, 5.0, 3.8), 300, 3.0, centre)
    bpy.ops.mesh.primitive_plane_add(size=60, location=(0, 0, lo.z))
    floor = bpy.context.active_object
    floor.name = "floor"
    floor.is_shadow_catcher = True
    scene.render.engine = "CYCLES"
    prefs = bpy.context.preferences.addons["cycles"].preferences
    prefs.compute_device_type = "METAL"
    prefs.get_devices()
    for dev in prefs.devices:
        dev.use = True
    scene.cycles.device = "GPU"
    scene.cycles.use_denoising = True
    scene.render.film_transparent = True
    scene.view_settings.view_transform = "Standard"
    scene.render.image_settings.file_format = "PNG"
    scene.render.image_settings.color_mode = "RGBA"


def main():
    args = parse()
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.gltf(filepath=args.glb)
    info = stats()
    ensure_materials()
    lo, hi = normalise()
    if args.clay:
        clay_override()
    studio(lo, hi)
    scene = bpy.context.scene
    scene.cycles.samples = args.samples
    scene.render.resolution_x = scene.render.resolution_y = args.res
    cam_data = bpy.data.cameras.new("cam")
    cam_data.lens = 70
    cam = bpy.data.objects.new("cam", cam_data)
    scene.collection.objects.link(cam)
    scene.camera = cam
    if args.focus:
        f0, f1 = (float(v) for v in args.focus.split(","))
        height = hi.z - lo.z
        span = (f1 - f0) * height
        lo = Vector((-span * 0.5, -span * 0.5, lo.z + f0 * height))
        hi = Vector((span * 0.5, span * 0.5, lo.z + span))
    centre = (lo + hi) / 2
    size = hi - lo
    radius = max(size.z / 2, math.hypot(size.x, size.y) / 2) * 1.10
    fov = 2 * math.atan(cam_data.sensor_width / (2 * cam_data.lens))
    dist = radius / math.tan(fov / 2)
    el = math.radians(args.el)
    for az_deg in [float(a) for a in args.az.split(",")]:
        az = math.radians(az_deg)
        cam.location = centre + Vector((dist * math.cos(el) * math.sin(az),
                                        -dist * math.cos(el) * math.cos(az), dist * math.sin(el)))
        cam.rotation_euler = (centre - cam.location).to_track_quat("-Z", "Y").to_euler()
        suffix = args.tag or ("clay" if args.clay else f"{int(az_deg):03d}")
        scene.render.filepath = f"{args.prefix}_{suffix}.png"
        bpy.ops.render.render(write_still=True)
    print("STATS " + " ".join(f"{k}={v}" for k, v in info.items()))


main()
