"""Retarget the KayKit clip library onto the MPFB game-engine skeleton.

blender -b -P retarget_anims.py -- <target_character.glb> <out_library.glb> <src1.glb> [src2.glb ...]
        [--preview <dir>]

Method: for every mapped bone, take the source bone's world-space rotation away from its
rest pose and apply that same delta to the target bone, after aligning the target limb's
rest direction to the source limb's. Rest poses therefore need not match (KayKit rests in
a T-pose, MPFB in an A-pose) and bone-local axes never matter. Hips translation is scaled
by the ratio of hip heights. Fingers get a relaxed or gripping curl per clip.
"""
import math
import os
import sys

import bpy
from mathutils import Quaternion, Vector

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from anim_clips import CLIPS, FINGERS, GRIP, RELAXED  # noqa: E402

# target bone -> (source bone, how to align rest directions)
#   "child": joint-to-joint direction on both rigs;  "tail": source bone axis;  None: no alignment
BONE_MAP = {
    "pelvis": ("hips", None), "spine_01": ("spine", None), "spine_02": ("chest", None),
    "head": ("head", None),
    "upperarm_l": ("upperarm.l", "child"), "lowerarm_l": ("lowerarm.l", "child"),
    "hand_l": ("hand.l", "tail"),
    "upperarm_r": ("upperarm.r", "child"), "lowerarm_r": ("lowerarm.r", "child"),
    "hand_r": ("hand.r", "tail"),
    "thigh_l": ("upperleg.l", "child"), "calf_l": ("lowerleg.l", "child"),
    "foot_l": ("foot.l", "child"), "ball_l": ("toes.l", None),
    "thigh_r": ("upperleg.r", "child"), "calf_r": ("lowerleg.r", "child"),
    "foot_r": ("foot.r", "child"), "ball_r": ("toes.r", None),
}
ARM_DROP_DEG = 30.0
DST_CHILD = {"upperarm": "lowerarm", "lowerarm": "hand", "hand": "middle_01", "thigh": "calf",
             "calf": "foot", "foot": "ball"}
SRC_CHILD = {"upperarm": "lowerarm", "lowerarm": "wrist", "upperleg": "lowerleg", "lowerleg": "foot",
             "foot": "toes"}


def parse_args():
    argv = sys.argv[sys.argv.index("--") + 1:]
    preview = None
    if "--preview" in argv:
        i = argv.index("--preview")
        preview = argv[i + 1]
        argv = argv[:i] + argv[i + 2:]
    return argv[0], argv[1], argv[2:], preview


def import_armature(path):
    before = set(bpy.context.scene.objects)
    bpy.ops.import_scene.gltf(filepath=path)
    new = [o for o in bpy.context.scene.objects if o not in before]
    return next(o for o in new if o.type == "ARMATURE"), new


def world_rest(arm, name):
    return (arm.matrix_world @ arm.data.bones[name].matrix_local).to_quaternion().normalized()


def world_head(arm, name):
    return arm.matrix_world @ arm.data.bones[name].head_local


def limb_dir(arm, name, table, sep):
    """Joint-to-joint direction of a limb bone in world space, or its own axis for a leaf."""
    stem, side = name.rsplit(sep, 1)
    child = table.get(stem)
    if child and f"{child}{sep}{side}" in arm.data.bones:
        return (world_head(arm, f"{child}{sep}{side}") - world_head(arm, name)).normalized()
    bone = arm.data.bones[name]
    return (arm.matrix_world.to_3x3() @ (bone.tail_local - bone.head_local)).normalized()


class Retargeter:
    def __init__(self, src, dst):
        self.src, self.dst = src, dst
        self.dst_world = dst.matrix_world.to_quaternion().normalized()
        self.order = [b.name for b in dst.data.bones]           # parents come first
        self.rest = {n: dst.data.bones[n].matrix_local.to_quaternion().normalized() for n in self.order}
        self.parent = {n: (dst.data.bones[n].parent.name if dst.data.bones[n].parent else None)
                       for n in self.order}
        self.src_rest, self.ref, self.src_dir = {}, {}, {}
        for d_name, (s_name, mode) in BONE_MAP.items():
            if d_name not in dst.data.bones or s_name not in src.data.bones:
                continue
            self.src_rest[d_name] = world_rest(src, s_name)
            align = Quaternion()
            if mode:
                d_dir = limb_dir(dst, d_name, DST_CHILD, "_")
                s_dir = limb_dir(src, s_name, SRC_CHILD if mode == "child" else {}, ".")
                align = d_dir.rotation_difference(s_dir)
            self.ref[d_name] = align @ world_rest(dst, d_name)
            if d_name.startswith("upperarm"):
                self.src_dir[d_name] = limb_dir(src, s_name, SRC_CHILD, ".")
        src_hip = world_head(src, "hips").z
        self.hip_scale = world_head(dst, "pelvis").z / src_hip if src_hip > 1e-4 else 1.0
        self.src_hip_rest = world_head(src, "hips")
        self.prev = {}
        for pb in dst.pose.bones:
            pb.rotation_mode = "QUATERNION"

    def finger_basis(self, curl):
        """Constant local rotations that curl the fingers toward the palm."""
        out = {}
        for side in ("l", "r"):
            fwd = limb_dir(self.dst, f"hand_{side}", DST_CHILD, "_")
            across = (world_head(self.dst, f"pinky_01_{side}") - world_head(self.dst, f"index_01_{side}"))
            palm = across.cross(fwd).normalized()
            if palm.z > 0:
                palm = -palm
            axis = fwd.cross(palm).normalized()
            for finger, joints in FINGERS.items():
                for j, joint in enumerate(joints):
                    name = f"{finger}_{joint}_{side}"
                    if name not in self.dst.data.bones:
                        continue
                    angle = math.radians(curl[side][min(j, len(curl[side]) - 1)]) * (0.45 if finger == "thumb" else 1.0)
                    rest_w = world_rest(self.dst, name)
                    out[name] = (rest_w.inverted() @ Quaternion(axis, angle) @ rest_w).normalized()
        return out

    @staticmethod
    def drop_arm(arm_dir, want_world):
        """The source rig is stubby, so its hanging arms splay out. Bring an arm that is
        already pointing downward in toward the torso; leave raised or aiming arms alone."""
        down = Vector((0.0, 0.0, -1.0))
        t = max(0.0, min(1.0, (arm_dir.dot(down) - 0.30) / 0.50))
        weight = t * t * (3 - 2 * t)
        room = max(0.0, arm_dir.angle(down) - math.radians(9.0))
        angle = min(math.radians(ARM_DROP_DEG) * weight, room)
        axis = arm_dir.cross(down)
        if axis.length < 1e-5 or angle <= 0.0:
            return want_world
        return Quaternion(axis.normalized(), angle) @ want_world

    def pose_frame(self, frame, fingers):
        pose = {}
        for name in self.order:
            parent = self.parent[name]
            base = self.rest[name] if parent is None else pose[parent] @ self.rest[parent].inverted() @ self.rest[name]
            basis = Quaternion()
            if name in self.ref:
                s_name = BONE_MAP[name][0]
                cur = (self.src.matrix_world @ self.src.pose.bones[s_name].matrix).to_quaternion().normalized()
                delta = cur @ self.src_rest[name].inverted()
                want_world = delta @ self.ref[name]
                if name.startswith("upperarm"):
                    want_world = self.drop_arm(delta @ self.src_dir[name], want_world)
                basis = (base.inverted() @ (self.dst_world.inverted() @ want_world)).normalized()
            elif name in fingers:
                basis = fingers[name]
            else:
                pose[name] = base
                continue
            last = self.prev.get(name)
            if last is not None and last.dot(basis) < 0:
                basis.negate()
            self.prev[name] = basis.copy()
            pose[name] = base @ basis
            pb = self.dst.pose.bones[name]
            pb.rotation_quaternion = basis
            pb.keyframe_insert("rotation_quaternion", frame=frame)
        hips = self.src.matrix_world @ self.src.pose.bones["hips"].matrix.translation
        delta = (hips - self.src_hip_rest) * self.hip_scale
        local = self.rest["pelvis"].inverted() @ (self.dst_world.inverted() @ delta)
        pb = self.dst.pose.bones["pelvis"]
        pb.location = local
        pb.keyframe_insert("location", frame=frame)


def set_action(obj, action):
    obj.animation_data_create()
    obj.animation_data.action = action
    if getattr(obj.animation_data, "action_slot", None) is None and getattr(action, "slots", None):
        obj.animation_data.action_slot = action.slots[0]


def bake_clip(rt, src_action, out_name, spec):
    scene = bpy.context.scene
    set_action(rt.src, src_action)
    action = bpy.data.actions.new(out_name)
    action.use_fake_user = True
    set_action(rt.dst, action)
    rt.prev = {}
    fingers = rt.finger_basis(GRIP[spec.get("grip", "none")])
    first, last = (int(v) for v in src_action.frame_range)
    for pb in rt.dst.pose.bones:
        pb.rotation_quaternion = Quaternion()
        pb.location = Vector()
    for frame in range(first, last + 1):
        scene.frame_set(frame)
        rt.pose_frame(frame - first + 1, fingers)
    action.frame_range = (1, last - first + 1)
    return action


def stash(dst, actions):
    dst.animation_data.action = None
    for action in actions:
        track = dst.animation_data.nla_tracks.new()
        track.name = action.name
        strip = track.strips.new(action.name, 1, action)
        strip.name = action.name


def preview(dst, actions, folder, names):
    """Render a few frames of chosen clips with the character mesh, to check the retarget."""
    os.makedirs(folder, exist_ok=True)
    scene = bpy.context.scene
    scene.render.engine = "CYCLES"
    prefs = bpy.context.preferences.addons["cycles"].preferences
    prefs.compute_device_type = "METAL"
    prefs.get_devices()
    for dev in prefs.devices:
        dev.use = True
    scene.cycles.device = "GPU"
    scene.cycles.samples = 24
    scene.cycles.use_denoising = True
    scene.render.resolution_x = scene.render.resolution_y = 640
    world = bpy.data.worlds.new("w")
    world.use_nodes = True
    world.node_tree.nodes["Background"].inputs["Color"].default_value = (0.75, 0.78, 0.85, 1)
    scene.world = world
    sun = bpy.data.objects.new("sun", bpy.data.lights.new("sun", "SUN"))
    sun.data.energy = 3.0
    sun.rotation_euler = (math.radians(50), 0, math.radians(-35))
    scene.collection.objects.link(sun)
    cam = bpy.data.objects.new("cam", bpy.data.cameras.new("cam"))
    cam.data.lens = 50
    scene.collection.objects.link(cam)
    scene.camera = cam
    cam.location = (2.6, -4.2, 1.25)
    cam.rotation_euler = (Vector((0, 0, 0.95)) - cam.location).to_track_quat("-Z", "Y").to_euler()
    by_name = {a.name: a for a in actions}
    for name in names:
        action = by_name.get(name)
        if action is None:
            continue
        set_action(dst, action)
        length = int(action.frame_range[1])
        for k, frac in enumerate((0.0, 0.33, 0.66)):
            scene.frame_set(1 + int(frac * (length - 1)))
            scene.render.filepath = os.path.join(folder, f"{name}_{k}.png")
            bpy.ops.render.render(write_still=True)


def main():
    target, out, sources, preview_dir = parse_args()
    bpy.ops.wm.read_factory_settings(use_empty=True)
    dst, dst_objs = import_armature(target)
    dst.name = "Rig"
    made = []
    for path in sources:
        src, src_objs = import_armature(path)
        by_name = {a.name.split("|")[-1]: a for a in bpy.data.actions}
        rt = Retargeter(src, dst)
        for out_name, spec in CLIPS.items():
            if spec.get("file") != os.path.basename(path):
                continue
            src_action = by_name.get(spec["src"])
            if src_action is None:
                print("MISSING", spec["src"], "in", path)
                continue
            made.append(bake_clip(rt, src_action, out_name, spec))
        for o in src_objs:
            bpy.data.objects.remove(o, do_unlink=True)
    keep = {a.name for a in made}
    for action in list(bpy.data.actions):
        if action.name not in keep:
            bpy.data.actions.remove(action)
    print("CLIPS", len(made), ", ".join(sorted(keep)))
    if preview_dir:
        preview(dst, made, preview_dir, os.environ.get("PREVIEW_CLIPS", "walk,run,idle").split(","))
    stash(dst, made)
    for o in dst_objs:
        if o.type == "MESH":
            bpy.data.objects.remove(o, do_unlink=True)
    for pb in dst.pose.bones:
        pb.rotation_quaternion = Quaternion()
        pb.location = Vector()
    bpy.ops.export_scene.gltf(filepath=out, export_format="GLB", export_animation_mode="NLA_TRACKS",
                              export_yup=True, export_skins=True, export_def_bones=False,
                              export_optimize_animation_size=False)
    print("EXPORTED", out)


main()
