"""Retarget animation libraries onto the MPFB game-engine skeleton the cast uses.

blender -b --python-exit-code 1 -P retarget_anims.py -- <target_character.glb> <out_library.glb>
        <src1.glb> [src2.glb ...] [--preview <dir>]

Method: for every mapped bone, take the source bone's world-space rotation away from its
rest pose and apply that same delta to the target bone, after aligning the target limb's
rest direction to the source limb's. Rest poses therefore need not match (the sources rest
in a T-pose, MPFB in an A-pose) and bone-local axes never matter. Only rotations are keyed,
so one library serves bodies of any proportion; the hips' travel is keyed on the Root bone
as an offset scaled by the ratio of hip heights.
"""
import math
import os
import sys

import bpy
from mathutils import Quaternion, Vector

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import anim_rigs  # noqa: E402
from anim_clips import CLIPS, GRIP, FINGER_JOINTS  # noqa: E402

DOWN = Vector((0.0, 0.0, -1.0))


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


def limb_dir(arm, name, children):
    """Joint-to-joint direction of a limb bone in world space, or its own axis for a leaf."""
    child = children.get(name)
    if child and child in arm.data.bones:
        return (world_head(arm, child) - world_head(arm, name)).normalized()
    bone = arm.data.bones[name]
    return (arm.matrix_world.to_3x3() @ (bone.tail_local - bone.head_local)).normalized()


class Retargeter:
    def __init__(self, src, dst):
        self.src, self.dst = src, dst
        self.profile = anim_rigs.detect(src)
        self.dst_children = anim_rigs.target_children()
        self.dst_world = dst.matrix_world.to_quaternion().normalized()
        self.order = [b.name for b in dst.data.bones]           # parents come first
        self.rest = {n: dst.data.bones[n].matrix_local.to_quaternion().normalized() for n in self.order}
        self.parent = {n: (dst.data.bones[n].parent.name if dst.data.bones[n].parent else None)
                       for n in self.order}
        self.src_name, self.src_rest, self.ref, self.src_dir = {}, {}, {}, {}
        for d_name, (s_name, align) in self.profile["bones"].items():
            if d_name not in dst.data.bones or s_name not in src.data.bones:
                continue
            self.src_name[d_name] = s_name
            self.src_rest[d_name] = world_rest(src, s_name)
            turn = Quaternion()
            if align:
                s_dir = limb_dir(src, s_name, self.profile["children"])
                turn = limb_dir(dst, d_name, self.dst_children).rotation_difference(s_dir)
            self.ref[d_name] = turn @ world_rest(dst, d_name)
            if d_name.startswith("upperarm"):
                self.src_dir[d_name] = limb_dir(src, s_name, self.profile["children"])
        hips = self.profile["hips"]
        self.src_hip_rest = world_head(src, hips)
        self.hip_scale = world_head(dst, "pelvis").z / self.src_hip_rest.z
        self.prev = {}
        for pb in dst.pose.bones:
            pb.rotation_mode = "QUATERNION"

    def finger_basis(self, curl):
        """Constant local rotations that curl the fingers toward the palm, per hand."""
        out = {}
        for side in ("l", "r"):
            fwd = limb_dir(self.dst, f"hand_{side}", self.dst_children)
            across = world_head(self.dst, f"pinky_01_{side}") - world_head(self.dst, f"index_01_{side}")
            palm = across.cross(fwd).normalized()
            if palm.z > 0:
                palm = -palm
            axis = fwd.cross(palm).normalized()
            for finger in anim_rigs.FINGERS:
                for j, joint in enumerate(FINGER_JOINTS):
                    name = f"{finger}_{joint}_{side}"
                    if name not in self.dst.data.bones:
                        continue
                    angle = math.radians(curl[side][j]) * (0.45 if finger == "thumb" else 1.0)
                    rest_w = world_rest(self.dst, name)
                    out[name] = (rest_w.inverted() @ Quaternion(axis, angle) @ rest_w).normalized()
        return out

    def drop_arm(self, arm_dir, want_world):
        """A stubby source rig splays its hanging arms. Bring an arm that already points
        downward in toward the torso; leave raised or aiming arms alone."""
        limit = math.radians(self.profile["arm_drop_deg"])
        if limit <= 0.0:
            return want_world
        t = max(0.0, min(1.0, (arm_dir.dot(DOWN) - 0.30) / 0.50))
        room = max(0.0, arm_dir.angle(DOWN) - math.radians(9.0))
        angle = min(limit * t * t * (3 - 2 * t), room)
        axis = arm_dir.cross(DOWN)
        if axis.length < 1e-5 or angle <= 0.0:
            return want_world
        return Quaternion(axis.normalized(), angle) @ want_world

    def bone_basis(self, name, base, fingers):
        """Local rotation for one target bone this frame, or None to leave it at rest."""
        if name in fingers:
            return fingers[name]
        if name not in self.ref:
            return None
        pose = self.src.pose.bones[self.src_name[name]]
        cur = (self.src.matrix_world @ pose.matrix).to_quaternion().normalized()
        delta = cur @ self.src_rest[name].inverted()
        want = delta @ self.ref[name]
        if name in self.src_dir:
            want = self.drop_arm(delta @ self.src_dir[name], want)
        return (base.inverted() @ (self.dst_world.inverted() @ want)).normalized()

    def pose_frame(self, frame, fingers, travel):
        pose = {}
        for name in self.order:
            parent = self.parent[name]
            base = self.rest[name] if parent is None else pose[parent] @ self.rest[parent].inverted() @ self.rest[name]
            basis = self.bone_basis(name, base, fingers)
            if basis is None:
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
        hips = self.src.matrix_world @ self.src.pose.bones[self.profile["hips"]].matrix.translation
        delta = (hips - self.src_hip_rest) * self.hip_scale
        if not travel:
            delta.x = delta.y = 0.0
        root = self.dst.pose.bones["Root"]
        root.location = self.rest["Root"].inverted() @ (self.dst_world.inverted() @ delta)
        root.keyframe_insert("location", frame=frame)


def set_action(obj, action):
    obj.animation_data_create()
    obj.animation_data.action = action
    if getattr(obj.animation_data, "action_slot", None) is None and getattr(action, "slots", None):
        obj.animation_data.action_slot = action.slots[0]


def clear_pose(arm):
    for pb in arm.pose.bones:
        pb.rotation_quaternion = Quaternion()
        pb.location = Vector()


def bake_clip(rt, src_action, out_name, spec):
    scene = bpy.context.scene
    set_action(rt.src, src_action)
    action = bpy.data.actions.new(out_name)
    action.use_fake_user = True
    set_action(rt.dst, action)
    rt.prev = {}
    # A named grip overrides the source's fingers; a source without fingers gets relaxed hands.
    grip = spec.get("grip") or (None if rt.profile["fingers"] else "none")
    fingers = rt.finger_basis(GRIP[grip]) if grip else {}
    first, last = (int(v) for v in src_action.frame_range)
    first += spec.get("trim_start", 0)
    last -= spec.get("trim_end", 0)
    clear_pose(rt.dst)
    for frame in range(first, last + 1):
        scene.frame_set(frame)
        rt.pose_frame(frame - first + 1, fingers, spec.get("travel", False))
    action.frame_range = (1, last - first + 1)
    return action


def bake_grip_poses(rt):
    """Two-frame clips holding only a closed left or right hand, for the game to layer on."""
    made = []
    for side in ("l", "r"):
        action = bpy.data.actions.new(f"pose_grip_{side}")
        action.use_fake_user = True
        set_action(rt.dst, action)
        clear_pose(rt.dst)
        fingers = rt.finger_basis(GRIP["both"])
        for name, basis in fingers.items():
            if not name.endswith(f"_{side}"):
                continue
            pb = rt.dst.pose.bones[name]
            pb.rotation_quaternion = basis
            for frame in (1, 2):
                pb.keyframe_insert("rotation_quaternion", frame=frame)
        action.frame_range = (1, 2)
        made.append(action)
    return made


def stash(dst, actions):
    dst.animation_data.action = None
    for action in actions:
        track = dst.animation_data.nla_tracks.new()
        track.name = action.name
        strip = track.strips.new(action.name, 1, action)
        strip.name = action.name


def preview(dst, actions, folder, names):
    """Render three frames of chosen clips with the character mesh, to check the retarget."""
    os.makedirs(folder, exist_ok=True)
    scene = bpy.context.scene
    scene.render.engine = "BLENDER_WORKBENCH"
    scene.display.shading.light = "STUDIO"
    scene.display.shading.color_type = "TEXTURE"
    scene.display.shading.show_shadows = True
    scene.render.resolution_x = scene.render.resolution_y = 480
    world = bpy.data.worlds.new("w")
    world.color = (0.55, 0.56, 0.60)
    scene.world = world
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
            print("PREVIEW_MISSING", name)
            continue
        set_action(dst, action)
        length = int(action.frame_range[1])
        for k, frac in enumerate((0.0, 0.33, 0.66)):
            scene.frame_set(1 + int(frac * (length - 1)))
            scene.render.filepath = os.path.join(folder, f"{name}_{k}.png")
            bpy.ops.render.render(write_still=True)


def bake_source(path, dst):
    src, src_objs = import_armature(path)
    by_name = {a.name.split("|")[-1]: a for a in bpy.data.actions}
    rt = Retargeter(src, dst)
    made = []
    for out_name, spec in CLIPS.items():
        if spec["file"] != os.path.basename(path):
            continue
        src_action = by_name.get(spec["src"])
        if src_action is None:
            print("MISSING", spec["src"], "in", os.path.basename(path))
            continue
        made.append(bake_clip(rt, src_action, out_name, spec))
    if rt.profile["fingers"] and "pose_grip_l" not in bpy.data.actions:
        made += bake_grip_poses(rt)
    for o in src_objs:
        bpy.data.objects.remove(o, do_unlink=True)
    return made


def main():
    target, out, sources, preview_dir = parse_args()
    bpy.ops.wm.read_factory_settings(use_empty=True)
    dst, dst_objs = import_armature(target)
    dst.name = "Rig"
    made = []
    for path in sources:
        made += bake_source(path, dst)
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
    clear_pose(dst)
    bpy.ops.export_scene.gltf(filepath=out, export_format="GLB", export_animation_mode="NLA_TRACKS",
                              export_yup=True, export_skins=True, export_def_bones=False,
                              export_optimize_animation_size=False)
    print("EXPORTED", out)


main()
