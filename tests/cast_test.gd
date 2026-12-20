extends Node
## The cast on the shared skeleton (scripts/player/cast_*.gd, proc_rig model mode).
##   1. every id in cast.json builds, with the bones and both grips the driver needs;
##   2. the animation library has every clip the driver and the NPC/enemy tables ask for;
##   3. a model-mode ProcRig owns no procedural MeshInstance3D and its hand attaches sit
##      under the grips;
##   4. each driver state selects the clip it should;
##   5. a walk makes two footsteps per cycle;
##   6. a ProcRig without a model still builds the procedural body.
## Headless; the animation players are stepped by hand so it is deterministic.

const BONES := [
	"pelvis", "spine_01", "spine_02", "spine_03", "neck_01", "head", "clavicle_l", "clavicle_r",
	"upperarm_l", "upperarm_r", "lowerarm_l", "lowerarm_r", "hand_l", "hand_r",
	"thigh_l", "thigh_r", "calf_l", "calf_r", "foot_l", "foot_r",
]
const CLIPS := [
	"idle", "walk", "run", "sprint", "walk_formal", "walk_carry", "crouch_idle", "crouch_walk",
	"jump_start", "jump_idle", "jump_land", "roll", "swim", "swim_idle", "bow_idle", "bow_draw", "bow_aim",
	"bow_release", "sword_idle", "melee_slash", "melee_diagonal", "melee_chop", "hit", "hit_b", "knockback",
	"death", "block", "talk", "sit", "sit_talk", "harvest", "sow", "pour_water", "chop_wood", "kneel_work",
	"idle_arms_folded", "interact", "throw", "cast", "dance", "pose_grip_l", "pose_grip_r",
]

var _fails: Array[String] = []
var _steps: Array = []


func _ready() -> void:
	_run()


func _run() -> void:
	_check_models()
	_check_library()
	var rig := _rig("rama")
	_check_no_procedural_meshes(rig)
	_check_clips(rig)
	_check_footsteps(rig)
	_check_unmodelled()
	print("\nRESULT: " + ("PASS" if _fails.is_empty() else "FAIL"))
	for f in _fails:
		print("  ! " + f)
	get_tree().quit(0 if _fails.is_empty() else 1)


func _expect(ok: bool, what: String) -> void:
	if not ok:
		_fails.append(what)


func _rig(id: String) -> ProcRig:
	var r := ProcRig.new()
	r.configure({"model": id, "seed": 4})
	add_child(r)
	r.build()
	r.set_pose_manual(true)
	return r


# --- 1 ---------------------------------------------------------------------------------
func _check_models() -> void:
	var ids: Array = HumanoidModel.manifest().keys()
	_expect(ids.size() >= 46, "cast.json lists %d models, expected at least 46" % ids.size())
	for id: String in ids:
		var m := HumanoidModel.build(id)
		add_child(m)
		_expect(m.skeleton != null, "%s has no skeleton" % id)
		if m.skeleton != null:
			for b: String in BONES:
				_expect(m.skeleton.find_bone(b) >= 0, "%s lacks bone %s" % [id, b])
		_expect(m.grip("L") != null and m.grip("R") != null, "%s lacks a grip" % id)
		m.queue_free()


# --- 2 ---------------------------------------------------------------------------------
func _check_library() -> void:
	var lib := HumanoidModel.library()
	for c: String in CLIPS:
		_expect(lib.has_animation(c), "animation library lacks %s" % c)
	for c: String in CastDriver.NATURAL:
		_expect(lib.has_animation(c), "driver speed table names a missing clip %s" % c)
	for c: String in CastDriver.STRIKE:
		_expect(lib.has_animation(c), "driver strike table names a missing clip %s" % c)


# --- 3 ---------------------------------------------------------------------------------
func _check_no_procedural_meshes(rig: ProcRig) -> void:
	var model: HumanoidModel = rig.humanoid_model
	_expect(model != null, "model-mode rig has no HumanoidModel")
	if model == null:
		return
	for mi in rig.find_children("*", "MeshInstance3D", true, false):
		_expect(model.is_ancestor_of(mi), "model-mode rig owns a procedural mesh: %s" % rig.get_path_to(mi))
	for side in ["L", "R"]:
		var at: Node3D = rig.hand_attach[side]
		_expect(at != null and model.grip(side).is_ancestor_of(at), "hand_attach[%s] is not under the grip" % side)
		_expect(at.transform.is_equal_approx(Transform3D.IDENTITY), "hand_attach[%s] is not an identity child of the grip" % side)
		for j in ["shoulder", "elbow", "hand"]:
			_expect(rig.get(j)[side] is Node3D, "rig.%s[%s] is missing" % [j, side])
	for j in ["hips", "spine", "chest", "neck", "head"]:
		_expect(rig.get(j) is Node3D, "rig.%s is missing" % j)
	_expect(rig.eye.has("L") and rig.eye.has("R"), "rig.eye lacks L/R")
	var head_bone := model.bone_global("head").origin
	var head_joint := model.global_transform.inverse() * rig.head.global_position
	_expect(head_bone.distance_to(head_joint) < 0.12, "rig.head is %.2f m from the head bone" % head_bone.distance_to(head_joint))


# --- 4 ---------------------------------------------------------------------------------
func _anim(rig: ProcRig, st: Dictionary, frames: int = 4) -> String:
	for i in frames:
		rig.animate(1.0 / 60.0, st)
	return rig.humanoid_model.anim_player.current_animation


func _fresh(id: String = "rama") -> ProcRig:
	var r := _rig(id)
	_anim(r, {"speed": 0.0, "on_floor": true})
	return r


func _check_clips(_unused: ProcRig) -> void:
	var floor_st := {"speed": 0.0, "on_floor": true}
	var rig := _fresh()
	_is(rig, floor_st, "idle", "standing")
	_is(rig, {"speed": 1.2, "on_floor": true}, "walk", "walking")
	_is(rig, {"speed": 5.5, "on_floor": true}, "run", "running")
	_is(rig, {"speed": 8.0, "on_floor": true}, "sprint", "sprinting")
	_is(rig, {"speed": 1.5, "on_floor": true, "gait": "walk_formal"}, "walk_formal", "an elder walking")
	_is(rig, {"speed": 0.0, "on_floor": true, "crouch": 0.5}, "crouch_idle", "crouching")
	_is(rig, {"speed": 1.0, "on_floor": true, "crouch": 0.5}, "crouch_walk", "crouch-walking")
	_is(_fresh(), {"speed": 0.0, "on_floor": true, "stance": "sword"}, "sword_idle", "sword out")
	_is(_fresh(), {"speed": 0.0, "on_floor": true, "stance": "bow"}, "bow_idle", "bow out")
	_is(_fresh(), {"speed": 0.0, "on_floor": true, "action": "talk"}, "talk", "talking")
	_is(_fresh(), {"speed": 0.0, "on_floor": true, "action": "harvest"}, "harvest", "harvesting")
	_is(_fresh(), {"speed": 0.0, "on_floor": false, "air_time": 0.4}, "jump_idle", "airborne")
	_is(_fresh(), {"speed": 0.0, "on_floor": true, "dodge": 0.5, "dodge_time": 0.44}, "roll", "dodging")
	_is(_fresh(), {"speed": 0.0, "on_floor": true, "swim": true}, "swim_idle", "swimming")
	_check_combat()


func _is(rig: ProcRig, st: Dictionary, want: String, what: String) -> void:
	var got := _anim(rig, st)
	_expect(got == want, "%s should play %s, played %s" % [what, want, got])


func _check_combat() -> void:
	var st := {"speed": 0.0, "on_floor": true, "windup": 0.2}
	var rig := _fresh()
	var seen: Array = []
	for i in 3:
		rig.attack_swing = 0.0
		_anim(rig, st, 3)
		rig.attack_swing = 0.2
		seen.append(_anim(rig, st, 2))
		rig.attack_swing = 1.0
		_anim(rig, st, 2)
		rig.attack_swing = 0.0
		_anim(rig, st, 100)
	_expect(seen == ["melee_slash", "melee_diagonal", "melee_chop"], "successive swings played %s" % [seen])

	rig = _fresh()
	rig.aim_weight = 0.2
	_expect(_anim(rig, {"speed": 0.0, "on_floor": true, "draw_time": 0.8}) == "bow_draw", "aiming should start with bow_draw")
	_anim(rig, {"speed": 0.0, "on_floor": true, "draw_time": 0.8}, 120)
	_expect(rig.humanoid_model.anim_player.current_animation == "bow_aim", "a held aim should loop bow_aim")
	rig.release_bow()
	_expect(_anim(rig, {"speed": 0.0, "on_floor": true}, 2) == "bow_release", "an arrow leaving should play bow_release")

	rig = _fresh()
	rig.hurt_amount = 0.4
	_expect(_anim(rig, {"speed": 0.0, "on_floor": true}).begins_with("hit"), "a light hit should play hit or hit_b")
	rig = _fresh()
	rig.hurt_amount = 1.0
	_expect(_anim(rig, {"speed": 0.0, "on_floor": true}) == "knockback", "a heavy hit should play knockback")
	rig = _fresh()
	rig.dead_amount = 0.5
	_expect(_anim(rig, {"speed": 0.0, "on_floor": true}) == "death", "dying should play death")
	_anim(rig, {"speed": 0.0, "on_floor": true}, 300)
	var pelvis_y: float = rig.humanoid_model.bone_global("pelvis").origin.y
	_expect(pelvis_y < 0.5, "the body should lie on the ground after death (pelvis at %.2f m)" % pelvis_y)
	_expect(rig.humanoid_model.anim_player.current_animation in ["death", ""], "nothing should replace the death pose")


# --- 5 ---------------------------------------------------------------------------------
func _on_step(side: String, _pos: Vector3, _sp: float) -> void:
	_steps.append(side)


func _check_footsteps(_unused: ProcRig) -> void:
	var rig := _fresh()
	rig.footstep.connect(_on_step)
	var st := {"speed": 1.17, "on_floor": true}
	_anim(rig, st, 30)
	_steps.clear()
	var cycle: float = rig.humanoid_model.clip_length("walk") / 1.0
	var frames := int(round(cycle * 60.0 * 4.0))  # four cycles at the clip's own speed
	_anim(rig, st, frames)
	_expect(absi(_steps.size() - 8) <= 1, "four walk cycles made %d footsteps, expected 8" % _steps.size())
	var alt := true
	for i in range(1, _steps.size()):
		alt = alt and _steps[i] != _steps[i - 1]
	_expect(alt, "footsteps should alternate feet: %s" % [_steps])


# --- 6 ---------------------------------------------------------------------------------
func _check_unmodelled() -> void:
	var r := ProcRig.new()
	r.configure({"seed": 1})
	add_child(r)
	r.build()
	_expect(r.humanoid_model == null, "a rig without cfg.model must not load a model")
	var meshes := r.find_children("*", "MeshInstance3D", true, false).size()
	_expect(meshes > 10, "a rig without cfg.model should still build its procedural body (%d meshes)" % meshes)
	var y0: float = r.hips.position.y
	r.animate(0.1, {"speed": 3.0, "on_floor": true})
	_expect(is_finite(y0) and is_finite(r.hips.position.y), "the procedural rig must still animate")
