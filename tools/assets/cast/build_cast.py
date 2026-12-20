"""Build one cast member as a rigged GLB.

blender -b --python-exit-code 1 -P build_cast.py -- <cast_id> <out_dir>

Reads the character from specs.CAST, makes the MPFB body on the shared game-engine
skeleton, applies each wear step in order and writes <out_dir>/<cast_id>.glb.
"""
import os
import sys

import bpy

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import castkit as ck  # noqa: E402
import coat  # noqa: E402
import garments  # noqa: E402
import headgear  # noqa: E402
import ornaments  # noqa: E402
import species  # noqa: E402
import specs  # noqa: E402

MODULES = (garments, headgear, ornaments, species, coat)
RESHAPES = ("vanara_head", "rakshasa_head", "fur")     # change the body mesh: run before anything is laid on it


def palette(name):
    colour, metallic, roughness = specs.PALETTE[name]
    mat = ck.kit.material(name, colour, metallic=metallic, roughness=roughness)
    mat.use_backface_culling = False
    return mat


def resolve(kwargs):
    return {k: (palette(v) if isinstance(v, str) and v in specs.PALETTE else v) for k, v in kwargs.items()}


def step_function(name):
    for module in MODULES:
        if hasattr(module, name):
            return getattr(module, name)
    raise KeyError(f"unknown wear step: {name}")


def bind_face_parts(body, rig):
    """MPFB parents eyes, brows, lashes, teeth and tongue to the body; skin them to the head."""
    for obj in list(bpy.data.objects):
        if obj.type == "MESH" and obj is not body and obj.parent is body:
            world = obj.matrix_world.copy()
            obj.parent = None
            obj.matrix_world = world
            ck.activate(obj)
            bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
            obj.name = "Body." + obj.name.split(".")[-1]
            ck.one_bone(obj, rig, "head")


def build(cast_id, out_dir):
    spec = specs.CAST[cast_id]
    ck.kit.reset_scene()
    bpy.ops.preferences.addon_enable(module="bl_ext.blender_org.mpfb")
    body, rig = ck.build_body(spec)
    ck.strip_helpers(body)
    bind_face_parts(body, rig)
    source = next(n.image for m in body.data.materials if m and m.use_nodes for n in m.node_tree.nodes
                  if n.type == "TEX_IMAGE" and n.image)
    tint, gamma = specs.SKIN[spec["skin"]]
    ck.tint_skin(body, tint, gamma)
    fig = ck.Figure(body, rig, spec)
    fig.skin_source = source
    steps = list(spec["wear"])
    for name, kwargs in [s for s in steps if s[0] in RESHAPES]:
        step_function(name)(fig, **resolve(kwargs))
        fig.dispose()
        fig = ck.Figure(body, rig, spec)
        fig.skin_source = source
    for name, kwargs in [s for s in steps if s[0] not in RESHAPES]:
        step_function(name)(fig, **resolve(kwargs))
    fig.dispose()
    os.makedirs(out_dir, exist_ok=True)
    ck.finish(rig, os.path.join(out_dir, f"{cast_id}.glb"))


if __name__ == "__main__":
    args = sys.argv[sys.argv.index("--") + 1:]
    build(args[0], args[1])
