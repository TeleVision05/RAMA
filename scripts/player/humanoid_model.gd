class_name HumanoidModel
extends Node3D
## One member of the cast: a rigged human, vanara or rakshasa built by tools/assets/cast,
## playing clips from the shared animation library.
##
## Every cast GLB has the same skeleton (the MPFB game-engine rig) at the same node path,
## so one AnimationLibrary serves them all. Bones named sp_<chain>_NN are spring chains
## (sash ends, pleats, braids, tails) and are simulated, not animated.

const CAST_DIR := "res://assets/models/cast/"
const LIBRARY_PATH := "res://assets/models/cast/anim_library.glb"
const MANIFEST_PATH := "res://assets/models/cast/cast.json"
const FALLBACK := "villager_m"

const LOOPING := [
	"idle", "idle_arms_folded", "talk", "walk", "walk_formal", "walk_carry", "run", "sprint",
	"crouch_idle", "crouch_walk", "jump_idle", "swim", "swim_idle", "push", "sit", "sit_talk",
	"kneel_work", "harvest", "sow", "pour_water", "chop_wood", "dance", "sword_idle", "block",
	"cast", "bow_idle", "bow_aim",
]

## Spring settings per chain family: stiffness, drag, gravity, radius.
const SPRING := {
	"tail": [3.2, 0.45, 0.25, 0.05],
	"braid": [1.0, 0.55, 1.6, 0.03],
	"sash": [0.9, 0.55, 1.4, 0.02],
	"pleat": [1.4, 0.6, 1.2, 0.02],
}
const FINGERS := ["index", "middle", "ring", "pinky", "thumb"]

static var _library: AnimationLibrary = null
static var _manifest: Dictionary = {}
static var _grip_pose: Dictionary = {}

var cast_id: String = ""
var info: Dictionary = {}
var model_instance: Node3D
var skeleton: Skeleton3D
var anim_player: AnimationPlayer
var current_anim: String = ""
var modifier: CastModifier
var springs: SpringBoneSimulator3D

# Bone attachments. The hand ones carry a Grip child: its +Y runs along a held shaft
# toward the thumb side, its +Z points out along the fingers.
var attach_hand_l: BoneAttachment3D
var attach_hand_r: BoneAttachment3D
var attach_chest: BoneAttachment3D
var attach_head: BoneAttachment3D
var attach_hips: BoneAttachment3D
var _grips: Dictionary = {}


static func manifest() -> Dictionary:
	if _manifest.is_empty() and FileAccess.file_exists(MANIFEST_PATH):
		var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(MANIFEST_PATH))
		if parsed is Dictionary:
			_manifest = parsed
	return _manifest


static func exists(key: String) -> bool:
	return manifest().has(key) and ResourceLoader.exists(CAST_DIR + key + ".glb")


## Always returns a model with a skeleton, or null: a caller can trust a non-null result.
static func build(model_key: String) -> HumanoidModel:
	var key := model_key if exists(model_key) else FALLBACK
	if key != model_key:
		push_warning("HumanoidModel: no cast member '%s', using '%s'" % [model_key, key])
	var packed: PackedScene = load(CAST_DIR + key + ".glb")
	if packed == null:
		return null
	var root := HumanoidModel.new()
	root.name = "Cast_" + key
	root.cast_id = key
	root.info = manifest().get(key, {})
	root.model_instance = packed.instantiate() as Node3D
	root.add_child(root.model_instance)
	root.skeleton = root.model_instance.get_node_or_null("Rig/Skeleton3D") as Skeleton3D
	if root.skeleton == null:
		push_warning("HumanoidModel: %s has no Rig/Skeleton3D" % key)
		root.free()
		return null
	var stature: float = float(root.info.get("stature", 1.0))
	root.model_instance.scale = Vector3.ONE * stature
	root._setup_attachments()
	root._setup_animation_player()
	root._setup_modifiers()
	return root


func _setup_attachments() -> void:
	attach_hand_l = _attachment("HandSlot_L", "hand_l")
	attach_hand_r = _attachment("HandSlot_R", "hand_r")
	attach_chest = _attachment("ChestSlot", "spine_03")
	attach_head = _attachment("HeadSlot", "head")
	attach_hips = _attachment("HipsSlot", "pelvis")
	_grips["L"] = _make_grip(attach_hand_l, "l")
	_grips["R"] = _make_grip(attach_hand_r, "r")


func _attachment(att_name: String, bone_name: String) -> BoneAttachment3D:
	var idx := skeleton.find_bone(bone_name)
	if idx < 0:
		return null
	var att := BoneAttachment3D.new()
	att.name = att_name
	skeleton.add_child(att)
	att.bone_name = bone_name
	att.bone_idx = idx
	return att


## The frame a held object sits in, worked out from the hand's own bones so it is right
## for every body: across the palm from little finger to forefinger is the shaft axis.
func _make_grip(att: BoneAttachment3D, side: String) -> Node3D:
	var grip := Node3D.new()
	grip.name = "Grip"
	if att == null:
		add_child(grip)
		return grip
	att.add_child(grip)
	var hand := skeleton.get_bone_global_rest(skeleton.find_bone("hand_" + side))
	var inv := hand.affine_inverse()
	var index := inv * skeleton.get_bone_global_rest(skeleton.find_bone("index_01_" + side)).origin
	var pinky := inv * skeleton.get_bone_global_rest(skeleton.find_bone("pinky_01_" + side)).origin
	var middle := inv * skeleton.get_bone_global_rest(skeleton.find_bone("middle_01_" + side)).origin
	var thumb := inv * skeleton.get_bone_global_rest(skeleton.find_bone("thumb_02_" + side)).origin
	var shaft := (index - pinky).normalized()
	var fingers := middle.normalized()
	fingers = (fingers - shaft * fingers.dot(shaft)).normalized()
	var palm := shaft.cross(fingers).normalized()
	if palm.dot(thumb - middle * 0.5) < 0.0:
		palm = -palm
	grip.transform = Transform3D(
		Basis(shaft.cross(fingers).normalized(), shaft, fingers).orthonormalized(),
		(index + pinky) * 0.5 * 0.78 + palm * 0.030
	)
	return grip


func _setup_animation_player() -> void:
	anim_player = AnimationPlayer.new()
	anim_player.name = "AnimPlayer"
	model_instance.add_child(anim_player)
	var lib := library()
	if lib == null:
		return
	anim_player.add_animation_library("", lib)
	anim_player.playback_default_blend_time = 0.20
	play("idle")


func _setup_modifiers() -> void:
	modifier = CastModifier.new()
	modifier.name = "CastModifier"
	skeleton.add_child(modifier)
	modifier.setup(skeleton, grip_pose())
	_setup_springs()


func _setup_springs() -> void:
	var chains: Dictionary = {}
	for b in skeleton.get_bone_count():
		var bone := skeleton.get_bone_name(b)
		if not bone.begins_with("sp_"):
			continue
		var chain := bone.substr(0, bone.rfind("_"))
		if not chains.has(chain):
			chains[chain] = []
		chains[chain].append(bone)
	if chains.is_empty():
		return
	springs = SpringBoneSimulator3D.new()
	springs.name = "Springs"
	skeleton.add_child(springs)
	springs.set_setting_count(chains.size())
	var i := 0
	for chain: String in chains:
		var bones: Array = chains[chain]
		bones.sort()
		var cfg: Array = SPRING["sash"]
		for family: String in SPRING:
			if chain.begins_with("sp_" + family):
				cfg = SPRING[family]
		springs.set_root_bone_name(i, bones[0])
		springs.set_end_bone_name(i, bones[bones.size() - 1])
		springs.set_extend_end_bone(i, true)
		springs.set_end_bone_length(i, 0.08)
		springs.set_stiffness(i, cfg[0])
		springs.set_drag(i, cfg[1])
		springs.set_gravity(i, cfg[2])
		springs.set_radius(i, cfg[3])
		i += 1


## The shared clip library, prepared once: loop flags set, and only rotations kept
## (plus the Root offset) so one library fits bodies of every proportion.
static func library() -> AnimationLibrary:
	if _library != null:
		return _library
	var packed: PackedScene = load(LIBRARY_PATH)
	if packed == null:
		push_warning("HumanoidModel: animation library missing at %s" % LIBRARY_PATH)
		return null
	var scene := packed.instantiate()
	var players := scene.find_children("*", "AnimationPlayer", true, false)
	if players.is_empty():
		scene.free()
		return null
	var src := players[0] as AnimationPlayer
	var lib := AnimationLibrary.new()
	for clip in src.get_animation_list():
		var anim := src.get_animation(clip).duplicate() as Animation
		anim.loop_mode = Animation.LOOP_LINEAR if LOOPING.has(String(clip)) else Animation.LOOP_NONE
		for t in range(anim.get_track_count() - 1, -1, -1):
			var bone := String(anim.track_get_path(t)).get_slice(":", 1)
			var kind := anim.track_get_type(t)
			var keep := kind == Animation.TYPE_ROTATION_3D or (kind == Animation.TYPE_POSITION_3D and bone == "Root")
			if not keep:
				anim.remove_track(t)
		lib.add_animation(clip, anim)
	scene.free()
	_library = lib
	return _library


## Finger rotations of a closed hand, per side: {"L": {bone_name: Quaternion}, "R": {...}}.
static func grip_pose() -> Dictionary:
	if not _grip_pose.is_empty():
		return _grip_pose
	var lib := library()
	for side: String in ["l", "r"]:
		var pose: Dictionary = {}
		var clip := "pose_grip_" + side
		if lib != null and lib.has_animation(clip):
			var anim := lib.get_animation(clip)
			for t in anim.get_track_count():
				var bone := String(anim.track_get_path(t)).get_slice(":", 1)
				if bone.ends_with("_" + side) and FINGERS.has(bone.get_slice("_", 0)) and anim.track_get_key_count(t) > 0:
					pose[bone] = anim.track_get_key_value(t, 0)
		_grip_pose[side.to_upper()] = pose
	return _grip_pose


func has_clip(anim_name: String) -> bool:
	return anim_player != null and anim_player.has_animation(anim_name)


## Playback rate goes through the player's speed_scale only. Passing it as play()'s custom
## speed as well multiplied the two, and the first frame's rate stuck to the clip for good.
func play(anim_name: String, custom_blend: float = 0.20, speed: float = 1.0) -> void:
	if anim_player == null:
		return
	if current_anim == anim_name and anim_player.is_playing():
		anim_player.speed_scale = speed
		return
	if anim_player.has_animation(anim_name):
		current_anim = anim_name
		anim_player.speed_scale = speed
		anim_player.play(anim_name, custom_blend)


## Restart a one-shot clip from its first frame even if it is the current one. No stop()
## first: that throws away the pose to blend from and the player's track caches.
func play_once(anim_name: String, custom_blend: float = 0.10, speed: float = 1.0) -> void:
	if not has_clip(anim_name):
		return
	var same: bool = anim_player.current_animation == anim_name
	current_anim = anim_name
	anim_player.speed_scale = speed
	anim_player.play(anim_name, custom_blend)
	if same:
		anim_player.seek(0.0, true)


func clip_length(anim_name: String) -> float:
	return anim_player.get_animation(anim_name).length if has_clip(anim_name) else 0.0


func is_playing_once() -> bool:
	if anim_player == null or not anim_player.is_playing() or current_anim == "":
		return false
	return not LOOPING.has(current_anim)


## The node a held object should be parented to ("L" or "R").
func grip(side: String) -> Node3D:
	return _grips.get(side)


## Close or relax a hand round whatever it holds.
func set_grip(side: String, closed: bool) -> void:
	if modifier != null:
		modifier.closed[side] = closed


## Lean the upper body up (+) or down (-) to follow an aim, in radians.
func set_aim_pitch(pitch: float, weight: float) -> void:
	if modifier != null:
		modifier.aim_pitch = pitch
		modifier.aim_weight = weight


## Turn the head toward a world position (weight 0 releases it).
func set_look(target: Vector3, weight: float) -> void:
	if modifier != null:
		modifier.look_target = target
		modifier.look_weight = weight


func bone_global(bone: String) -> Transform3D:
	var idx := skeleton.find_bone(bone)
	if idx < 0:
		return global_transform
	return skeleton.global_transform * skeleton.get_bone_global_pose(idx)


## Spring chains and the head turn cost a little per character; drop them when far away.
## The hands keep closing round what they hold at any distance.
func set_detail(near: bool) -> void:
	if springs != null:
		springs.active = near
	if modifier != null:
		modifier.look_enabled = near
