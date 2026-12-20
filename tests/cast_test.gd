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
	_check_resume_aim()
	_check_far_grip()
	_check_hold_visible()
	_check_corpse()
	_check_air()
	_check_rates()
	_check_death_releases()
	_check_restart_one_shot()
	await _check_enemy_rules()
	await _check_camera()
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


# --- review fixes ------------------------------------------------------------------------
## A hit or a jump while aiming ends the draw; the aim pose must be back once the clip is over.
func _check_resume_aim() -> void:
	var rig := _fresh()
	var st := {"speed": 0.0, "on_floor": true, "draw_time": 0.8}
	rig.aim_weight = 1.0
	_anim(rig, st, 120)
	rig.hurt_amount = 0.4
	var during := _anim(rig, st, 2)
	_expect(during.begins_with("hit"), "a hit while aiming should play the hit clip (played %s)" % during)
	var after := _anim(rig, st, 60)
	_expect(after in ["bow_aim", "bow_draw"], "after the hit clip the aim pose should return (playing %s)" % after)


func _check_far_grip() -> void:
	var rig := _fresh()
	var bow := Node3D.new()
	rig.hand_attach["L"].add_child(bow)
	rig.humanoid_model.set_detail(false)
	_anim(rig, {"speed": 0.0, "on_floor": true}, 40)
	var mod: CastModifier = rig.humanoid_model.modifier
	_expect(mod.active and mod.closed["L"], "a distant model must keep its hand closed round what it holds")
	_expect(not mod.look_enabled, "a distant model drops the head turn")
	rig.humanoid_model.set_detail(true)


func _check_hold_visible() -> void:
	var rig := _fresh()
	var sword := Node3D.new()
	sword.visible = false
	rig.hand_attach["R"].add_child(sword)
	_anim(rig, {"speed": 0.0, "on_floor": true}, 40)
	_expect(not rig.humanoid_model.modifier.closed["R"], "a hidden sword must not close the right fist")
	sword.visible = true
	_anim(rig, {"speed": 0.0, "on_floor": true}, 40)
	_expect(rig.humanoid_model.modifier.closed["R"], "a drawn sword should close the right fist")


func _check_corpse() -> void:
	var rig := _fresh()
	rig.aim_weight = 1.0
	rig.look_weight = 1.0
	rig.look_target = Vector3(5, 1, 5)
	rig.aim_dir = Vector3(0, 0.5, -1).normalized()
	_anim(rig, {"speed": 0.0, "on_floor": true}, 10)
	rig.dead_amount = 0.5
	_anim(rig, {"speed": 0.0, "on_floor": true}, 10)
	var mod: CastModifier = rig.humanoid_model.modifier
	_expect(mod.aim_weight == 0.0 and mod.look_weight == 0.0, "a corpse must release the aim and look layers")
	var far := _fresh()
	far.dead_amount = 0.3
	_anim(far, {"speed": 0.0, "on_floor": true}, 5)
	far.settle_pose()
	var y: float = far.humanoid_model.bone_global("pelvis").origin.y
	_expect(y < 0.5, "a settled corpse should lie in the last frame of its fall (pelvis %.2f m)" % y)


func _check_air() -> void:
	var bump := _fresh()
	var got := _anim(bump, {"speed": 3.0, "on_floor": false, "air_time": 0.02}, 2)
	_expect(got != "jump_start", "losing the floor for a frame must not play the jump wind-up")
	var jump := _fresh()
	got = _anim(jump, {"speed": 0.0, "on_floor": false, "air_time": 0.0, "rising": true}, 2)
	_expect(got == "jump_start", "a real jump should play jump_start (played %s)" % got)
	var fall := _fresh()
	got = _anim(fall, {"speed": 0.0, "on_floor": false, "air_time": 0.5}, 2)
	_expect(got == "jump_idle", "a fall should go to jump_idle after the grace time (played %s)" % got)


## Planted-foot speed against ground speed at the player's walk, run and sprint speeds.
func _check_rates() -> void:
	for v in [2.15, 5.1, 8.0]:
		var rig := _fresh()
		var st := {"speed": v, "on_floor": true}
		_anim(rig, st, 30)
		var model: HumanoidModel = rig.humanoid_model
		var fwd: Vector3 = model.global_basis * Vector3(0, 0, 1)
		var prev := {}
		var frames: Array = []
		var floor_y := 99.0
		for i in 240:
			rig.animate(1.0 / 60.0, st)
			var feet := {}
			for f in ["foot_l", "foot_r"]:
				feet[f] = model.bone_global(f).origin
				floor_y = minf(floor_y, feet[f].y)
			if not prev.is_empty():
				frames.append([prev, feet])
			prev = feet
		# Planted = within 4 cm of the lowest point either foot reaches; its backward speed.
		var speeds: Array = []
		for pair in frames:
			for f in ["foot_l", "foot_r"]:
				if pair[0][f].y < floor_y + 0.04 and pair[1][f].y < floor_y + 0.04:
					speeds.append(-((pair[1][f] - pair[0][f]).dot(fwd)) * 60.0)
		speeds.sort()
		var med: float = speeds[int(speeds.size() * 0.5)]
		var rate: float = model.anim_player.speed_scale
		print("[rate] %.2f m/s: clip %s at x%.2f, planted foot %.2f m/s" % [v, model.anim_player.current_animation, rate, med])
		_expect(absf(med - v) < v * 0.3, "at %.2f m/s the planted foot moves %.2f m/s (slides)" % [v, med])


## The camera must never end up inside geometry: back to a wall, shoulder to a wall, corner.
func _check_camera() -> void:
	var cases := {
		"back to a wall": [Vector3(0, 1.5, 0.45)],
		"right shoulder to a wall": [Vector3(0.5, 1.5, 0.0)],
		"corner": [Vector3(0, 1.5, 0.45), Vector3(0.5, 1.5, 0.0)],
		"low ceiling": [Vector3(0, 2.4, 0)],
	}
	for name: String in cases:
		var root := Node3D.new()
		add_child(root)
		for centre: Vector3 in cases[name]:
			var body := StaticBody3D.new()
			body.collision_layer = 8
			var cs := CollisionShape3D.new()
			var box := BoxShape3D.new()
			box.size = Vector3(0.2, 4.0, 4.0) if absf(centre.x) > 0.1 else (Vector3(4.0, 0.2, 4.0) if centre.y > 2.0 else Vector3(4.0, 4.0, 0.2))
			cs.shape = box
			body.add_child(cs)
			body.position = centre
			root.add_child(body)
		var target := Node3D.new()
		root.add_child(target)
		var cam := PlayerCamera.new()
		root.add_child(cam)
		cam.setup(target, null)
		cam.pitch = 0.0
		await get_tree().physics_frame
		await get_tree().physics_frame
		for i in 90:
			cam._process(1.0 / 60.0)
		var space := cam.get_world_3d().direct_space_state
		var q := PhysicsShapeQueryParameters3D.new()
		var ball := SphereShape3D.new()
		ball.radius = 0.12
		q.shape = ball
		q.transform = Transform3D(Basis.IDENTITY, cam.cam.global_position)
		q.collision_mask = 1 | 8
		var hits := space.intersect_shape(q, 4)
		print("[camera] %-26s camera at %s, %d overlaps" % [name, cam.cam.global_position.snapped(Vector3(0.01, 0.01, 0.01)), hits.size()])
		_expect(hits.is_empty(), "camera (%s) is inside geometry" % name)
		root.queue_free()


# --- review fixes, round three ---------------------------------------------------------------
## Dying while aiming or acting: the bow pose and the upper-body layer go at once, and a
## revived body does not raise the bow again for the half second the weight would take.
func _check_death_releases() -> void:
	var rig := _fresh()
	var st := {"speed": 3.0, "on_floor": true, "draw_time": 0.8}
	rig.aim_weight = 1.0
	_anim(rig, st, 60)
	var drv: CastDriver = rig._cast.driver
	_expect(drv._aim_on, "setup: the bow should be up before the death")
	rig.dead_amount = 1.0
	_anim(rig, st, 2)
	_expect(not drv._aim_on, "a dead body is not aiming")
	_expect(rig.aim_weight == 0.0, "a dead body's aim weight is cleared (%.2f)" % rig.aim_weight)
	_expect(drv.upper == null or not drv.upper.is_playing(), "the upper-body layer must not play over the death clip")
	rig.dead_amount = 0.0
	var got := _anim(rig, {"speed": 0.0, "on_floor": true, "draw_time": 0.8}, 6)
	_expect(not got.begins_with("bow"), "a revived body must not hold the bow pose (playing %s)" % got)


## Asking for the clip that is already playing starts it again from the top, through
## play() alone: the player is never stopped, so there is no moment with no clip.
func _check_restart_one_shot() -> void:
	var rig := _fresh()
	var m: HumanoidModel = rig.humanoid_model
	m.play_once("melee_slash", 0.1, 1.0)
	m.anim_player.advance(0.4)
	var pos_before := m.anim_player.current_animation_position
	var seen: Array = []
	var watch := func(clip: String): seen.append(clip)
	m.anim_player.current_animation_changed.connect(watch)
	m.play_once("melee_slash", 0.1, 1.0)
	m.anim_player.current_animation_changed.disconnect(watch)
	_expect(pos_before > 0.3, "setup: the clip should be under way (%.2f)" % pos_before)
	_expect(m.anim_player.current_animation == "melee_slash", "the clip is still the current one")
	_expect(m.anim_player.current_animation_position < 0.05, "it restarts at 0 (%.2f)" % m.anim_player.current_animation_position)
	_expect(not seen.has(""), "the player never held no clip (it reported %s)" % [seen])


## The enemy rules from the cast review, tested on a real Enemy (not edited here).
func _check_enemy_rules() -> void:
	var e := Enemy.new()
	add_child(e)
	e.set_process(false)  # the test drives it by hand; it has no map to walk on
	e.set_physics_process(false)
	e.setup(EnemyTypes.Kind.WARRIOR, null, Vector3.ZERO, 7)
	e.build_visual()
	_expect(e.rig != null, "setup: the warrior has a rig")
	if e.rig == null:
		return
	e.rig.ground_fn = func(_x: float, _z: float) -> float: return 0.0
	e.health = 100000.0
	e.max_health = 100000.0
	e.state = Enemy.St.ATTACK
	e.rig.attack_swing = 0.3
	var st := {"speed": 0.0, "on_floor": true, "windup": 0.2}
	var clip := _anim(e.rig, st, 4)
	_expect(clip.begins_with("melee"), "setup: the swing clip is playing (%s)" % clip)
	var poise := float(e.def.poise)
	e.take_damage(poise * 1.2, null, Vector3.ZERO, false)
	_expect(e.state == Enemy.St.ATTACK, "a hit between poise and 1.6 poise during a swing does not stagger")
	_expect(e.rig.hurt_amount == 0.0, "and the body does not flinch (hurt_amount %.2f)" % e.rig.hurt_amount)
	_expect(_anim(e.rig, st, 3).begins_with("melee"), "so the swing clip keeps playing")
	e.take_damage(poise * 1.7, null, Vector3.ZERO, false)
	_expect(e.state == Enemy.St.HURT and e.rig.hurt_amount > 0.0, "a heavier hit still staggers")
	e.queue_free()
	var a := Enemy.new()
	add_child(a)
	a.set_process(false)
	a.set_physics_process(false)
	a.setup(EnemyTypes.Kind.ARCHER, null, Vector3.ZERO, 9)
	a.state = Enemy.St.ATTACK
	a._aim_w = 0.8
	a._enter(Enemy.St.HURT)
	_expect(a._aim_w == 0.0, "an archer interrupted in its wind-up lowers the bow (%.2f)" % a._aim_w)
	a.queue_free()
