class_name CastDriver
extends RefCounted
## Chooses which clip a cast member plays, from the same inputs ProcRig.animate() always
## had (speed, on_floor, air_time, dodge, crouch plus the rig's aim, swing, hurt and
## dead fields) and a few optional `st` keys:
##   action    clip to loop while standing (an NPC talking, sitting, harvesting ...)
##   gait      walking clip to use instead of "walk" ("walk_formal", "walk_carry")
##   stance    "bow" or "sword": the idle clip of someone with that weapon out
##   swim      true while swimming
##   windup    seconds from the start of a swing to the moment its damage window opens
##   draw_time seconds the bow takes to draw
##   dodge_time seconds a dodge lasts
## A bow or sword action while moving plays on a second AnimationPlayer holding only the
## spine, arms and head tracks, so the legs keep walking and never slide.

## Foot travel per full cycle divided by cycle time on the stature-1 body, m/s. Measured
## 2026-12-20 on the rama model by sampling each loop and taking the median backward
## speed of the planted foot (tests/cast_test.gd re-measures it).
const NATURAL := {"walk": 1.17, "walk_formal": 1.16, "walk_carry": 0.73, "crouch_walk": 0.80, "run": 5.78, "sprint": 5.30}
## Phases (0..1 of the loop) at which a foot lands, measured the same way.
const PLANTS := {
	"walk": [0.465, 0.955],
	"walk_formal": [0.465, 0.955],
	"walk_carry": [0.465, 0.96],
	"crouch_walk": [0.485, 0.97],
	"run": [0.045, 0.535],
	"sprint": [0.0, 0.515],
}
## Seconds into each melee clip at which the weapon hand is fastest, and where the
## follow-through ends (measured 2026-12-20 from the hand bone's speed).
const STRIKE := {
	"melee_slash": Vector2(0.45, 1.00),
	"melee_diagonal": Vector2(0.30, 0.54),
	"melee_chop": Vector2(0.70, 1.30),
}
const SWING_CYCLE := ["melee_slash", "melee_diagonal", "melee_chop"]
const UPPER := ["spine_", "clavicle_", "upperarm_", "lowerarm_", "hand_", "index_", "middle_", "ring_", "pinky_", "thumb_", "neck_", "head"]
const IDLE_V := 0.15
const AIR_GRACE := 0.18  # seconds without floor before a fall gets its own clip
const RUN_IN := 2.5
const RUN_OUT := 2.1
const SPRINT_IN := 6.8
const SPRINT_OUT := 6.2
const LAYER_ON := 0.45
const LAYER_OFF := 0.25

static var _upper_lib: AnimationLibrary = null

var rig: Node3D
var model: HumanoidModel
var upper: AnimationPlayer = null

var _t: float = 0.0
var _scale: float = 1.0
var _tick: int = 0
var _gait: String = ""  # the loop in use: lets the run/walk change have a margin
var _lock_until: float = 0.0
var _dodging: bool = false
var _dead: bool = false
var _air_max: float = 0.0
var _was_air: bool = false
var _lifted: bool = false  # this airborne spell began with a jump
var _hurt_prev: float = 0.0
var _hurt_cd: float = 0.0
var _hit_flip: bool = false
var _swing_prev: float = 0.0
var _swinging: bool = false
var _swing_i: int = 0
var _swing_t: float = -9.0
var _act := {}  # the running bow or sword action: clip, rate, start, dur, loop, kind
var _act_layered: bool = false
var _aim_on: bool = false
var _release_due: bool = false
var _upper_off_at: float = -1.0
var _phase: float = -1.0
var _phase_clip: String = ""
var _plant_i: int = 0


func setup(r: Node3D, m: HumanoidModel) -> void:
	rig = r
	model = m


func animate(delta: float, st: Dictionary) -> void:
	_t += delta
	_tick += 1
	if _tick % 16 == 1:
		_scale = maxf(0.2, model.global_basis.get_scale().y * float(model.info.get("stature", 1.0)))
	var speed: float = st.get("speed", 0.0)
	if _dead_check():
		return
	_modifiers()
	_hurt_edge(delta)
	_dodge_edge(st)
	_swing_edge(st)
	_aim_edge(st, speed)
	_tick_action(speed)
	_resume_aim(speed)
	var full_action: bool = not _act.is_empty() and not _act_layered
	if _t >= _lock_until and not full_action and not _dodging:
		_locomotion(st, speed)
	_footsteps()
	_fade_upper()


# --- locomotion -----------------------------------------------------------------------
func _locomotion(st: Dictionary, speed: float) -> void:
	if bool(st.get("block", false)):
		_gait = ""
		model.play("block", 0.08)
		return
	if not st.get("on_floor", true):
		_air(st)
		return
	if _was_air:
		_was_air = false
		if _air_max > 0.35 and speed < 2.0:
			_one_shot("jump_land", 2.6, 0.42, 0.08)
			_air_max = 0.0
			return
		_air_max = 0.0
	if bool(st.get("swim", false)):
		model.play("swim" if speed > 0.3 else "swim_idle", 0.25)
		_gait = ""
		return
	var crouch: float = st.get("crouch", 0.0)
	if crouch > 0.2:
		_walk_clip("crouch_walk" if speed > IDLE_V else "crouch_idle", speed)
		return
	if speed < IDLE_V:
		_gait = ""
		model.play(_idle_clip(st), 0.25)
		return
	_walk_clip(_pick_gait(st, speed), speed)


func _pick_gait(st: Dictionary, speed: float) -> String:
	var walk: String = st.get("gait", "walk")
	var run_in: float = (RUN_OUT if _gait == "run" or _gait == "sprint" else RUN_IN) * _scale
	var sprint_in: float = (SPRINT_OUT if _gait == "sprint" else SPRINT_IN) * _scale
	if speed < run_in:
		return walk
	return "sprint" if speed >= sprint_in else "run"


func _walk_clip(clip: String, speed: float) -> void:
	_gait = clip
	var nat: float = float(NATURAL.get(clip, 0.0)) * _scale
	var rate := 1.0
	if nat > 0.0:
		rate = clampf(speed / nat, 0.45, 2.2 if clip != "run" else 1.5)
	model.play(clip, 0.2, rate)


func _idle_clip(st: Dictionary) -> String:
	var action: String = st.get("action", "")
	if action != "" and model.has_clip(action):
		return action
	match String(st.get("stance", "")):
		"bow":
			return "bow_idle"
		"sword":
			return "sword_idle"
	return "idle"


func _air(st: Dictionary) -> void:
	var air_t: float = st.get("air_time", 0.0)
	_air_max = maxf(_air_max, air_t)
	if not _was_air:
		_was_air = true
		_lifted = bool(st.get("rising", false))
		_gait = ""
		# Only a real jump winds up; a kerb or a bump keeps the current clip for a moment.
		if _lifted:
			_one_shot("jump_start", 2.4, 0.5, 0.08)
			return
	if air_t < AIR_GRACE and not _lifted:
		return
	model.play("jump_idle", 0.2)


## A clip played through once on the whole body; locomotion resumes when it is over.
func _one_shot(clip: String, rate: float, hold: float, blend: float) -> void:
	_end_action(false)
	model.play_once(clip, blend, rate)
	_lock_until = _t + hold
	_gait = ""


# --- one-off reactions --------------------------------------------------------------------
func _dead_check() -> bool:
	var amount: float = rig.get("dead_amount")
	if amount > 0.1:
		if not _dead:
			_dead = true
			_end_action(false)
			_release_bow_state()
			# The upper layer would otherwise play over the death clip for its fade.
			if upper != null:
				upper.stop()
			_upper_off_at = -1.0
			# A body does not keep aiming or looking: release both layers.
			model.set_aim_pitch(0.0, 0.0)
			model.set_look(Vector3.ZERO, 0.0)
			model.play_once("death", 0.1, 1.0)
			if amount >= 0.99:
				model.anim_player.seek(model.clip_length("death"), true)
		return true
	if _dead and amount < 0.02:
		_dead = false
		_gait = ""
		_release_bow_state()
	return _dead


## A body, or a body just revived, is not aiming: forget the draw so the bow pose does not
## come back for the half second the aim weight takes to fall.
func _release_bow_state() -> void:
	_aim_on = false
	_release_due = false
	_act_layered = false
	rig.set("aim_weight", 0.0)


func _hurt_edge(delta: float) -> void:
	var h: float = rig.get("hurt_amount")
	if h > 0.001:
		rig.set("hurt_amount", maxf(0.0, h - delta * 3.2))
	if h > _hurt_prev + 0.05 and _t >= _hurt_cd:
		_hurt_cd = _t + 0.3
		if h >= 0.8:
			_one_shot("knockback", 1.2, 0.7, 0.06)
		else:
			_hit_flip = not _hit_flip
			_one_shot("hit_b" if _hit_flip else "hit", 1.2, 0.34, 0.05)
	_hurt_prev = float(rig.get("hurt_amount"))


func _dodge_edge(st: Dictionary) -> void:
	var d: float = st.get("dodge", 0.0)
	if d > 0.001 and not _dodging:
		_dodging = true
		var dur: float = st.get("dodge_time", 0.44)
		_end_action(false)
		model.play_once("roll", 0.06, clampf(model.clip_length("roll") / dur, 1.0, 3.6))
		_gait = ""
	elif d <= 0.001 and _dodging:
		_dodging = false
		_lock_until = 0.0


## A rising attack_swing starts the next clip of the slash, diagonal, chop cycle, played
## so the weapon hand is at full speed when the caller's damage window opens.
func _swing_edge(st: Dictionary) -> void:
	var sw: float = rig.get("attack_swing")
	if sw < _swing_prev - 0.3 or sw <= 0.001:
		_swinging = false
	if not _swinging and sw > 0.02 and sw >= _swing_prev:
		_swinging = true
		if _t - _swing_t > 2.0:
			_swing_i = 0
		_swing_t = _t
		var clip: String = SWING_CYCLE[_swing_i % SWING_CYCLE.size()]
		_swing_i += 1
		var strike: Vector2 = STRIKE[clip]
		var rate := clampf(strike.x / maxf(float(st.get("windup", 0.25)), 0.05), 0.8, 3.2)
		_start_action(clip, rate, strike.y / rate, false, "melee", float(st.get("speed", 0.0)))
	_swing_prev = sw


# --- bow ---------------------------------------------------------------------------------
func _aim_edge(st: Dictionary, speed: float) -> void:
	var aw: float = rig.get("aim_weight")
	if not _aim_on and aw > 0.05:
		_aim_on = true
		_start_draw(st, speed)
	elif _aim_on and aw < 0.02:
		_aim_on = false
		if not _act.is_empty() and _act.kind == "aim":
			_end_action(true)
	if _release_due:
		_release_due = false
		if _aim_on or aw > 0.02:
			_start_action("bow_release", 2.2, 0.55, false, "release", speed)


## A one-shot (hit, jump, roll) ends the running draw or aim; when it is over and the bow
## is still up, the aim pose comes straight back.
func _resume_aim(speed: float) -> void:
	if _aim_on and _act.is_empty() and _t >= _lock_until and not _dodging:
		_start_action("bow_aim", 1.0, 1.0, true, "aim", speed)


func _start_draw(st: Dictionary, speed: float) -> void:
	var rate: float = model.clip_length("bow_draw") / maxf(float(st.get("draw_time", 0.8)), 0.2)
	_start_action("bow_draw", rate, model.clip_length("bow_draw") / rate, false, "draw", speed)


## The arrow has left the string: play the release, then draw the next arrow if the bow
## is still up. Called by whoever fires (player.gd, enemy.gd), not inferred.
func release() -> void:
	_release_due = true


func _tick_action(speed: float) -> void:
	if _act.is_empty():
		return
	var elapsed: float = _t - float(_act.start)
	if _act.loop or elapsed < float(_act.dur):
		var want: bool = speed > (LAYER_OFF if _act_layered else LAYER_ON)
		if want != _act_layered:
			_act_layered = want
			_route_action(elapsed)
		return
	var kind: String = _act.kind
	_end_action(true)
	if kind == "draw" and _aim_on:
		_start_action("bow_aim", 1.0, 1.0, true, "aim", speed)
	elif kind == "release" and _aim_on:
		_start_draw({"draw_time": 0.8}, speed)


func _start_action(clip: String, rate: float, dur: float, loop: bool, kind: String, speed: float) -> void:
	_act = {"clip": clip, "rate": rate, "start": _t, "dur": dur, "loop": loop, "kind": kind}
	_act_layered = speed > LAYER_ON
	_route_action(0.0)


## Put the running action on whichever player it belongs on, at the right point in it.
func _route_action(elapsed: float) -> void:
	var clip: String = _act.clip
	var rate: float = _act.rate
	var pos: float = elapsed * rate
	if _act.loop and model.clip_length(clip) > 0.0:
		pos = fposmod(pos, model.clip_length(clip))
	if _act_layered:
		_ensure_upper()
		_upper_off_at = -1.0
		_match_upper_to_main()
		upper.play(clip, 0.15, rate)
		if pos > 0.0:
			upper.seek(pos, true)
		_gait = ""
	else:
		_to_full_body(clip, rate, pos)


func _to_full_body(clip: String, rate: float, pos: float) -> void:
	_start_upper_fade()
	_gait = ""
	model.play_once(clip, 0.12, rate)
	if pos > 0.0:
		model.anim_player.seek(pos, true)


func _end_action(blend_back: bool) -> void:
	if _act.is_empty():
		return
	_act = {}
	_start_upper_fade()
	_gait = ""
	if blend_back:
		_lock_until = 0.0


# --- the upper-body layer -----------------------------------------------------------------
func _ensure_upper() -> void:
	if upper != null:
		return
	upper = AnimationPlayer.new()
	upper.name = "UpperPlayer"
	model.model_instance.add_child(upper)
	upper.add_animation_library("", _upper_library())
	upper.callback_mode_process = model.anim_player.callback_mode_process


func _match_upper_to_main() -> void:
	var cur := model.anim_player.current_animation
	if cur != "" and upper.has_animation(cur) and not upper.is_playing():
		upper.play(cur, 0.0)
		upper.seek(model.anim_player.current_animation_position, true)


## Let the layer fall back to the clip the legs are playing before it is switched off, so
## the arms do not snap to the base pose.
func _start_upper_fade() -> void:
	if upper == null or not upper.is_playing():
		return
	var cur := model.anim_player.current_animation
	if cur != "" and upper.has_animation(cur):
		upper.play(cur, 0.2, model.anim_player.speed_scale)
		upper.seek(model.anim_player.current_animation_position, false)
	_upper_off_at = _t + 0.25


func _fade_upper() -> void:
	if upper != null and _upper_off_at >= 0.0 and _t >= _upper_off_at:
		_upper_off_at = -1.0
		upper.stop()


func set_upper_mode(mode: int) -> void:
	if upper != null:
		upper.callback_mode_process = mode


func advance_upper(delta: float) -> void:
	if upper != null and upper.is_playing():
		upper.advance(delta)


## The shared clips with every track outside the spine, arms and head removed.
static func _upper_library() -> AnimationLibrary:
	if _upper_lib != null:
		return _upper_lib
	_upper_lib = AnimationLibrary.new()
	var lib := HumanoidModel.library()
	for clip in lib.get_animation_list():
		var anim := lib.get_animation(clip).duplicate() as Animation
		for t in range(anim.get_track_count() - 1, -1, -1):
			var bone := String(anim.track_get_path(t)).get_slice(":", 1)
			var keep := false
			for prefix: String in UPPER:
				if bone.begins_with(prefix):
					keep = true
					break
			if not keep:
				anim.remove_track(t)
		_upper_lib.add_animation(clip, anim)
	return _upper_lib


# --- footsteps and the per-frame layers -----------------------------------------------------
func _footsteps() -> void:
	var cur := model.anim_player.current_animation
	if not PLANTS.has(cur) or _t < _lock_until or (not _act.is_empty() and not _act_layered):
		_phase = -1.0
		return
	var length := model.clip_length(cur)
	if length <= 0.0:
		return
	var phase := model.anim_player.current_animation_position / length
	if _phase >= 0.0 and cur == _phase_clip:
		for f: float in PLANTS[cur]:
			var crossed := (_phase <= f and f < phase) if phase >= _phase else (f >= _phase or f < phase)
			if crossed:
				_plant_i += 1
				_emit_step("L" if _plant_i % 2 == 0 else "R")
	_phase = phase
	_phase_clip = cur


func _emit_step(side: String) -> void:
	var bone := "foot_l" if side == "L" else "foot_r"
	var p := model.bone_global(bone).origin
	p.y = rig.global_position.y
	rig.emit_signal("footstep", side, p, _ground_speed())


func _ground_speed() -> float:
	var rate := model.anim_player.speed_scale
	return float(NATURAL.get(model.anim_player.current_animation, 1.0)) * _scale * rate


func _modifiers() -> void:
	var aw: float = rig.get("aim_weight")
	var look_w: float = rig.get("look_weight")
	if aw > 0.01:
		var basis: Basis = rig.global_transform.basis.orthonormalized()
		var local: Vector3 = basis.inverse() * (rig.get("aim_dir") as Vector3).normalized()
		model.set_aim_pitch(asin(clampf(local.y, -1.0, 1.0)), aw)
		var head: Vector3 = rig.get("head").global_position
		var aimed: Vector3 = head + (rig.get("aim_dir") as Vector3) * 12.0
		model.set_look(aimed.lerp(rig.get("look_target"), 1.0 - aw), maxf(aw, look_w))
	else:
		model.set_aim_pitch(0.0, 0.0)
		model.set_look(rig.get("look_target"), look_w)
	if _tick % 6 == 1:
		var holds: Dictionary = rig.get("hand_attach")
		for side: String in ["L", "R"]:
			model.set_grip(side, holds.has(side) and _holds_visible(holds[side] as Node3D))


## A hand closes only round something that is drawn: a hidden sword is not in the fist.
static func _holds_visible(attach: Node3D) -> bool:
	for c in attach.get_children():
		if c is Node3D and (c as Node3D).visible:
			return true
	return false
