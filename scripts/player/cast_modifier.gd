class_name CastModifier
extends SkeletonModifier3D
## Layers laid over a cast member's animation each frame: a hand closing round what it
## holds, the upper body leaning to follow an aim, the head turning toward a point.
##
## The clip library has no "holding a bow while walking" variants, so the grip is a
## pose blended onto whatever clip is playing rather than a clip of its own.

const GRIP_SPEED := 9.0
const LOOK_SPEED := 6.0
const MAX_YAW := 1.15
const MAX_PITCH := 0.55

var closed := {"L": false, "R": false}
var aim_pitch: float = 0.0
var aim_weight: float = 0.0
var look_target := Vector3.ZERO
var look_weight: float = 0.0
## False for a distant model: the grip and the aim lean stay (a few slerps), the head turn drops.
var look_enabled: bool = true

var _skel: Skeleton3D
var _fingers := {"L": [], "R": []}
var _blend := {"L": 0.0, "R": 0.0}
var _spine: Array[int] = []
var _neck: int = -1
var _head: int = -1
var _yaw: float = 0.0
var _pitch: float = 0.0


func setup(skel: Skeleton3D, grip_pose: Dictionary) -> void:
	_skel = skel
	for side: String in ["L", "R"]:
		var pose: Dictionary = grip_pose.get(side, {})
		for bone: String in pose:
			var idx := skel.find_bone(bone)
			if idx >= 0:
				_fingers[side].append([idx, pose[bone]])
	for bone: String in ["spine_02", "spine_03"]:
		var idx := skel.find_bone(bone)
		if idx >= 0:
			_spine.append(idx)
	_neck = skel.find_bone("neck_01")
	_head = skel.find_bone("head")


func _process_modification_with_delta(delta: float) -> void:
	if _skel == null:
		return
	_apply_grip(delta)
	if absf(aim_pitch * aim_weight) > 0.002:
		_apply_aim()
	if look_enabled:
		_apply_look(delta)
	else:
		_yaw = 0.0
		_pitch = 0.0


func _apply_grip(delta: float) -> void:
	for side: String in ["L", "R"]:
		var goal: float = 1.0 if closed[side] else 0.0
		_blend[side] = move_toward(_blend[side], goal, delta * GRIP_SPEED)
		var w: float = _blend[side]
		if w <= 0.001:
			continue
		for entry: Array in _fingers[side]:
			var idx: int = entry[0]
			var held: Quaternion = entry[1]
			_skel.set_bone_pose_rotation(idx, _skel.get_bone_pose_rotation(idx).slerp(held, w))


## The model faces +Z in skeleton space, so leaning back to aim up is a negative turn
## about +X. Shared between two spine bones so the bend reads as a lean, not a hinge.
func _apply_aim() -> void:
	if _spine.is_empty():
		return
	var each: float = -aim_pitch * aim_weight / float(_spine.size())
	for idx in _spine:
		_turn(idx, Basis(Vector3.RIGHT, each))


func _apply_look(delta: float) -> void:
	if _head < 0:
		return
	var yaw := 0.0
	var pitch := 0.0
	if look_weight > 0.01:
		var local: Vector3 = _skel.global_transform.affine_inverse() * look_target
		var dir: Vector3 = local - _skel.get_bone_global_pose(_head).origin
		if dir.length() > 0.05:
			dir = dir.normalized()
			yaw = clampf(atan2(dir.x, dir.z), -MAX_YAW, MAX_YAW) * look_weight
			pitch = clampf(asin(clampf(dir.y, -1.0, 1.0)), -MAX_PITCH, MAX_PITCH) * look_weight
	_yaw = lerpf(_yaw, yaw, clampf(delta * LOOK_SPEED, 0.0, 1.0))
	_pitch = lerpf(_pitch, pitch, clampf(delta * LOOK_SPEED, 0.0, 1.0))
	if absf(_yaw) < 0.004 and absf(_pitch) < 0.004:
		return
	var neck_share := 0.35 if _neck >= 0 else 0.0
	if _neck >= 0:
		_turn(_neck, Basis(Vector3.UP, _yaw * neck_share) * Basis(Vector3.RIGHT, -_pitch * neck_share))
	_turn(_head, Basis(Vector3.UP, _yaw * (1.0 - neck_share)) * Basis(Vector3.RIGHT, -_pitch * (1.0 - neck_share)))


## Rotate one bone about its own origin, in skeleton space.
func _turn(idx: int, rot: Basis) -> void:
	var pose := _skel.get_bone_global_pose(idx)
	pose.basis = rot * pose.basis
	_skel.set_bone_global_pose(idx, pose)
