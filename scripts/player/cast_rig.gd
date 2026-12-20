class_name CastRig
extends RefCounted
## ProcRig in model mode: a thin driver over a HumanoidModel (one member of the cast).
##
## It builds the joint nodes the rest of the game dereferences (`hips`, `chest`, `head`,
## `hand[side]`, `hand_attach[side]`, `eye`, ...) but NO procedural mesh at all, and
## keeps the main ones glued to the matching bones every frame so code that reads their
## global positions (arrow origins, look-at, name plates, hit points) keeps working.
## The clip logic is in CastDriver.

const HEIGHT_AT_STATURE_1 := 1.89  # metres, Rama's body without the topknot
const FOLLOW_EVERY := 6  # the limb joints nobody animates from are refreshed this often
const NEAR_DIST := 12.0  # springs and finger poses are dropped past this

const MAIN_BONES := {"hips": "pelvis", "spine": "spine_01", "chest": "spine_03", "neck": "neck_01", "head": "head"}
const LIMB_BONES := {
	"shoulder": "upperarm_%s", "elbow": "lowerarm_%s", "hand": "hand_%s", "thigh": "thigh_%s", "knee": "calf_%s", "ankle": "foot_%s"
}

var rig: Node3D  # the ProcRig
var model: HumanoidModel
var driver: CastDriver
var manual: bool = false

var _to_rig := Transform3D.IDENTITY  # a bone's skeleton-space pose -> rig space
var _joints: Array = []  # [Node3D, bone index, every_frame]
var _tick: int = 0
var _near: bool = true


## Metres tall at the cast's own scale, for sizing a capsule to the visible body.
static func body_height(cast_id: String) -> float:
	var info: Dictionary = HumanoidModel.manifest().get(cast_id, {})
	return HEIGHT_AT_STATURE_1 * float(info.get("stature", 1.0))


## Build the model and every joint under `r`. False when no model could be built.
func build(r: Node3D, cast_id: String, cast_scale: float) -> bool:
	model = HumanoidModel.build(cast_id)
	if model == null:
		return false
	rig = r
	model.rotation.y = PI
	model.scale = Vector3.ONE * cast_scale
	rig.add_child(model)
	_to_rig = model.transform * _skeleton_in_model()
	_make_joints()
	_make_attachments()
	_make_eyes()
	driver = CastDriver.new()
	driver.setup(rig, model)
	sync_joints(true)
	return true


## Skeleton placement inside the model node, from local transforms only so it does not
## need the tree.
func _skeleton_in_model() -> Transform3D:
	var t := Transform3D.IDENTITY
	var n: Node = model.skeleton
	while n != null and n != model:
		t = (n as Node3D).transform * t
		n = n.get_parent()
	return t


func _joint(joint_name: String) -> Node3D:
	var j := Node3D.new()
	j.name = joint_name
	rig.add_child(j)
	return j


func _make_joints() -> void:
	for key: String in MAIN_BONES:
		var j := _joint(key.capitalize())
		rig.set(key, j)
		_joints.append([j, model.skeleton.find_bone(MAIN_BONES[key]), key == "hips" or key == "chest" or key == "head"])
	for key: String in LIMB_BONES:
		var dict: Dictionary = rig.get(key)
		for side: String in ["L", "R"]:
			var j := _joint(key.capitalize() + side)
			dict[side] = j
			var every: bool = key == "hand"
			_joints.append([j, model.skeleton.find_bone(LIMB_BONES[key] % side.to_lower()), every])


## Anything a character holds is parented here, in the closed hand.
func _make_attachments() -> void:
	for side: String in ["L", "R"]:
		var at := Node3D.new()
		at.name = "Attach" + side
		model.grip(side).add_child(at)
		(rig.get("hand_attach") as Dictionary)[side] = at


## Two empty nodes where the eyes are, so `eye_centre()` and gaze maths still work.
func _make_eyes() -> void:
	var head: Node3D = rig.get("head")
	var s: float = float(model.info.get("stature", 1.0)) * model.scale.x
	for side: String in ["L", "R"]:
		var e := Node3D.new()
		e.name = "Eye" + side
		head.add_child(e)
		var sx := 1.0 if side == "L" else -1.0
		e.position = Vector3(-sx * 0.032 * s, 0.075 * s, -0.085 * s)
		(rig.get("eye") as Dictionary)[side] = e


func sync_joints(all: bool = false) -> void:
	var skel := model.skeleton
	for entry: Array in _joints:
		if not all and not entry[2] and _tick % FOLLOW_EVERY != 0:
			continue
		var idx: int = entry[1]
		if idx < 0:
			continue
		var t: Transform3D = _to_rig * skel.get_bone_global_pose(idx)
		t.basis = t.basis.orthonormalized()
		(entry[0] as Node3D).transform = t


func animate(delta: float, st: Dictionary) -> void:
	_tick += 1
	driver.animate(delta, st)
	if manual:
		model.anim_player.advance(delta)
		driver.advance_upper(delta)
	sync_joints()
	if _tick % 8 == 1:
		_update_detail()


## Hand the animation clock to animate(): used when the pose is updated less often than
## every frame (distant villagers and enemies), with the elapsed time passed in.
func set_manual(on: bool) -> void:
	if on == manual or model == null:
		return
	manual = on
	var mode := AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL if on else AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_IDLE
	model.anim_player.callback_mode_process = mode
	driver.set_upper_mode(mode)


func _update_detail() -> void:
	var near := true
	if rig.is_inside_tree():
		var cam := rig.get_viewport().get_camera_3d()
		if cam != null:
			near = rig.global_position.distance_squared_to(cam.global_position) < NEAR_DIST * NEAR_DIST
	if near != _near:
		_near = near
		model.set_detail(near)


## A corpse nobody is watching: put it in the last frame of its fall at once. True when done.
func settle_dead() -> bool:
	rig.set("dead_amount", 1.0)
	driver.animate(0.0, {"speed": 0.0, "on_floor": true})
	if model.anim_player.current_animation == "death":
		model.anim_player.seek(model.clip_length("death"), true)
	sync_joints(true)
	return true


func eye_centre() -> Vector3:
	var e: Dictionary = rig.get("eye")
	return ((e["L"] as Node3D).global_position + (e["R"] as Node3D).global_position) * 0.5
