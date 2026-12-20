class_name NPC
extends CharacterBody3D
## A person of Panchavati.
##
## Everything a villager needs to feel inhabited rather than placed: a ProcRig body
## with its own proportions and cloth, a DAILY SCHEDULE keyed to the sky clock, a
## wander that only ever steps on ground the WorldMap says is walkable, head-tracking
## and greetings for the player, and a panic that sends them running home when a
## rakshasa comes out of the treeline.
##
## The one rule applies here too: every position an NPC moves to is validated against
## the WorldMap first (depth, slope, bounds), and the feet conform through
## `rig.ground_fn`. Nothing floats, nothing wades into the Godavari by accident.

enum Role { ELDER, POTTER, WEAVER, FARMER, HERDER, FISHERMAN, MOTHER, CHILD, GUARD, TRAVELLER, HERMIT }
## The little repeating motion that says "this person has a job".
enum Work { NONE, WHEEL, LOOM, HOE, CAST, CARRY, WATCH, LEAN, BLESS, PLAY, HERD }
enum St { SLEEP, WAKE, WORK, SOCIAL, RETURN, TALK, FLEE }

const ST_NAMES := ["sleep", "wake", "work", "social", "return", "talk", "flee"]

# --- perception ------------------------------------------------------------
const LOOK_DIST := 7.0  # head turns to follow the player inside this
const GREET_DIST := 4.4  # a spoken greeting fires here
const GREET_RESET := 9.5  # ... and re-arms once you are back outside this
const FLEE_DIST := 18.0  # a rakshasa this close and they run
const FLEE_CLEAR := 28.0  # ... and keep running until it is this far

# --- locomotion ------------------------------------------------------------
const SPEED_AMBLE := 0.95
const SPEED_WALK := 1.42
const SPEED_HURRY := 2.20
const SPEED_RUN := 4.30
const ACCEL := 9.0
const TURN_RATE := 7.0
const ARRIVE := 0.55
const GRAVITY := 22.0
const SLOW_PERIOD := 0.33
const BARK_TIME := 3.6

# --- identity (set by NPCDirector via configure) ----------------------------
var id: String = "villager"
var display_name: String = "Villager"
var role: int = Role.FARMER
var work_kind: int = Work.NONE
var dialogue_id: String = ""
var home_pos: Vector3 = Vector3.ZERO
var work_pos: Vector3 = Vector3.ZERO
var social_pos: Vector3 = Vector3.ZERO
var night_pos: Vector3 = Vector3.ZERO  # where the nocturnal ones keep watch
var refuge_pos: Vector3 = Vector3.ZERO  # where they run when frightened
var wander_radius: float = 3.5
var nocturnal: bool = false  # guards, hermits and travellers keep watch
var prop_kind: String = "none"
var greetings: Array = []  # said the first time you come near
var greetings_met: Array = []  # said afterwards
var alarm_lines: Array = ["Rakshasas! Run!"]
var look_cfg: Dictionary = {}
var interact_range: float = 3.4
## The roster may name a cast model outright ("cast"); otherwise CastNpc picks one.
var cast: String = ""

# --- refs ------------------------------------------------------------------
var map: WorldMap
var sky: SkySystem
var rig: ProcRig
## Distance level of detail (NPCLod.Level); the director sets it from the player's distance.
var lod: int = NPCLod.Level.NEAR
var _lod_geoms: Array = []
var _lod_acc: float = 0.0
var _lod_tick: int = 0
var prop: Node3D
var bark: Label3D

# --- runtime ---------------------------------------------------------------
var state: int = St.WORK
var _goal: Vector3 = Vector3.ZERO
var _speed: float = SPEED_WALK
var _moving: bool = false
var _pause: float = 0.0
var _face_yaw: float = 0.0
var _t: float = 0.0
var _wt: float = 0.0  # work-motion clock, only runs while working
var _slow: float = 0.0
var _rng := RandomNumberGenerator.new()

var _player: Node3D = null
var _threat: Node3D = null
var _threat_clear: float = 0.0
var _greeted: bool = false
var _talking: bool = false
var _indoors: bool = false
var _bark_t: float = 0.0
var _stuck: float = 0.0
var _stuck_count: int = 0
var _last_check: Vector3 = Vector3.ZERO
var _active: bool = true
var _look_w: float = 0.0
var _alarm_cool: float = 0.0
var _scan_yaw: float = 0.0
## Which cast model this villager wears, and how tall the body is (metres).
var cast_id: String = ""
var _body_height: float = 1.8
var _prop_parts: Dictionary = {}


# ===========================================================================
#  construction
# ===========================================================================
func configure(d: Dictionary) -> void:
	for k in d:
		if k == "look":
			look_cfg = d[k]
		else:
			set(String(k), d[k])


## Build the body. Call after `configure` and after the node is in the tree.
func build() -> void:
	add_to_group("npc")
	add_to_group("interactable")
	name = "NPC_" + id

	motion_mode = CharacterBody3D.MOTION_MODE_GROUNDED
	floor_max_angle = deg_to_rad(58.0)
	floor_snap_length = 0.7
	slide_on_ceiling = false
	collision_layer = 4  # the player's mask includes 4, so they are solid
	collision_mask = 1 | 8  # terrain and buildings, but not each other

	var height: float = float(look_cfg.get("height", 1.72))
	var named: bool = cast != "" or CastNpc.NAMED.has(id)
	cast_id = CastNpc.cast_for(cast, id, display_name, Role.keys()[role].to_lower(), hash(id))
	var cscale := CastNpc.scale_for(cast_id, named, role == Role.CHILD, height, hash(id))
	_body_height = CastRig.body_height(cast_id) * cscale
	height = _body_height
	var col := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = clampf(0.30 * (height / 1.80), 0.18, 0.36)
	cap.height = maxf(height * 0.95, cap.radius * 2.0 + 0.10)
	col.shape = cap
	col.position = Vector3(0, cap.height * 0.5, 0)
	add_child(col)

	_rng.seed = hash(id)
	_face_yaw = _rng.randf() * TAU
	rotation.y = _face_yaw

	rig = ProcRig.new()
	rig.name = "Rig"
	rig.configure({"model": cast_id, "cast_scale": cscale, "seed": hash(id)})
	add_child(rig)
	rig.build()
	rig.footstep.connect(_on_footstep)
	_attach_prop()
	_build_bark(height)

	_goal = global_position
	_last_check = global_position
	set_physics_process(true)


func set_world(m: WorldMap, s: SkySystem) -> void:
	map = m
	sky = s
	if rig:
		rig.ground_fn = func(x, z): return m.height_at(x, z)


func _build_bark(height: float) -> void:
	bark = Label3D.new()
	bark.name = "Bark"
	bark.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	# Sized off a real head rather than off a screenshot: 0.048 m per em puts a short
	# line at about 0.5 m, roughly a shoulder's width, which is what a spoken line
	# should look like above somebody. At 0.0019 it was half their body height.
	bark.font_size = 40
	bark.pixel_size = 0.0012
	bark.outline_size = 12
	bark.outline_modulate = Color(0.06, 0.04, 0.03, 0.92)
	bark.modulate = Color(1.0, 0.955, 0.86)
	bark.width = 320.0
	bark.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	bark.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	bark.position = Vector3(0, height + 0.44, 0)
	bark.visible = false
	add_child(bark)


# --- held props ------------------------------------------------------------
func _attach_prop() -> void:
	var scale_f: float = clampf(_body_height / 1.80, 0.6, 1.15)
	_prop_parts = CastNpc.attach_prop(rig, prop_kind, scale_f)
	prop = _prop_parts.get("prop")


## A terracotta water pot: shoulder, neck and a flared lip.
static func pot_mesh(scale_f: float = 1.0) -> Node3D:
	var root := Node3D.new()
	root.name = "Pot"
	var body := MeshInstance3D.new()
	body.mesh = (
		MeshKit
		. profile_loft(
			0.30,
			[
				[0.00, 0.052, 0.052],
				[0.10, 0.098, 0.098],
				[0.30, 0.140, 0.140],
				[0.50, 0.152, 0.152],
				[0.70, 0.128, 0.128],
				[0.84, 0.072, 0.072],
				[0.93, 0.066, 0.066],
				[1.00, 0.090, 0.090],
			],
			14
		)
	)
	body.material_override = Mats.pbr("terracotta", 1.6)
	root.add_child(body)
	root.scale = Vector3.ONE * scale_f
	return root


## A coiled reed basket.
static func basket_mesh() -> Node3D:
	var root := Node3D.new()
	root.name = "Basket"
	var body := MeshInstance3D.new()
	body.mesh = (
		MeshKit
		. profile_loft(
			0.22,
			[
				[0.00, 0.085, 0.085],
				[0.20, 0.125, 0.125],
				[0.70, 0.158, 0.158],
				[1.00, 0.172, 0.172],
			],
			14
		)
	)
	body.material_override = Mats.pbr("thatch", 2.4)
	root.add_child(body)
	var rim := MeshInstance3D.new()
	rim.mesh = MeshKit.tube(0.024, [[0.0, 0.178], [1.0, 0.176]], 16, 1.0)
	rim.material_override = Mats.pbr("wood_beam", 3.0)
	rim.position = Vector3(0, 0.208, 0)
	root.add_child(rim)
	return root


## A short curved sickle: a wooden haft and an iron crescent.
static func sickle_mesh() -> Node3D:
	var root := Node3D.new()
	root.name = "Sickle"
	var haft := MeshInstance3D.new()
	haft.mesh = MeshKit.tube(0.17, [[0.0, 0.018], [1.0, 0.015]], 8)
	haft.material_override = Mats.pbr("wood_beam", 5.0)
	haft.position = Vector3(0, -0.085, 0)
	root.add_child(haft)
	var blade := MeshInstance3D.new()
	blade.mesh = MeshKit.tube(0.30, [[0.0, 0.017], [0.5, 0.013], [1.0, 0.004]], 6, 0.30, Vector3(0.20, 0, 0.0))
	blade.material_override = Mats.flat(Color(0.55, 0.54, 0.52), 0.36, 0.85)
	blade.position = Vector3(0, 0.085, 0)
	root.add_child(blade)
	return root


## A bundled cast net on a float ring.
static func net_mesh() -> Node3D:
	var root := Node3D.new()
	root.name = "Net"
	var m := Mats.flat(Color(0.74, 0.68, 0.52), 0.92)
	var bundle := MeshInstance3D.new()
	bundle.mesh = MeshKit.ovoid(0.105, 0.26, 0.5, 10, 8)
	bundle.material_override = m
	bundle.position = Vector3(0, -0.12, 0.02)
	root.add_child(bundle)
	for i in range(4):
		var a: float = TAU * float(i) / 4.0
		var f := MeshInstance3D.new()
		f.mesh = MeshKit.sphere(0.024, 6, 5)
		f.material_override = Mats.pbr("wood_beam", 4.0)
		f.position = Vector3(cos(a) * 0.09, -0.23, sin(a) * 0.09)
		root.add_child(f)
	return root


# ===========================================================================
#  interactable contract
# ===========================================================================
func interact_prompt() -> String:
	return "Speak with %s" % display_name


func can_interact(_player: Node) -> bool:
	return _active and not _indoors and not _talking and state != St.FLEE and dialogue_id != ""


func interact(player: Node) -> void:
	if not can_interact(player):
		return
	var ds := DialogueSystem.instance(self)
	ds.start(dialogue_id, self, player)


## Turn to face a point and stand still for a moment. The hook for anything that
## needs a villager's attention: a cutscene, a quest beat, a screenshot.
func face_point(p: Vector3) -> void:
	_face_yaw = _yaw_to(p)
	rotation.y = _face_yaw
	_moving = false
	_pause = maxf(_pause, 4.0)
	if rig:
		rig.look_target = p
		rig.look_weight = 1.0
		_look_w = 1.0


## Called by DialogueSystem so the villager stands still and looks at you while you
## are talking to them, instead of ambling off mid-sentence.
func set_talking(on: bool) -> void:
	_talking = on
	if on:
		_moving = false
		_pause = 0.6
		hide_bark()
	else:
		_pause = 1.2


# ===========================================================================
#  streaming
# ===========================================================================
func set_active(on: bool) -> void:
	if on == _active:
		return
	_active = on
	visible = on and not _indoors
	set_physics_process(on)
	if on:
		# Coming back into range: skip them forward to wherever the clock says they
		# should be, so the village is never caught mid-yesterday.
		snap_to_schedule()


func is_active() -> bool:
	return _active


## Called by the director a few times a second with the distance to the player.
func update_lod(distance: float) -> void:
	var want := NPCLod.level_for(distance, lod)
	if want == lod:
		return
	if _lod_geoms.is_empty():
		_lod_geoms = NPCLod.collect(rig)
	lod = want
	_lod_acc = 0.0
	NPCLod.apply(rig, _lod_geoms, lod)
	# Away from the player the clips are stepped by hand, a few times a second.
	rig.set_pose_manual(lod != NPCLod.Level.NEAR)


## Teleport onto the current schedule anchor, grounded.
func snap_to_schedule() -> void:
	if map == null:
		return
	var sc := _schedule()
	var p: Vector2 = Vector2(sc.pos.x, sc.pos.z)
	var f := _walkable_near(p, maxf(sc.radius, 1.0))
	global_position = Vector3(f.x, map.height_at(f.x, f.y) + 0.10, f.y)
	velocity = Vector3.ZERO
	_goal = global_position
	_moving = false
	_pause = _rng.randf_range(0.4, 2.0)


# ===========================================================================
#  simulation
# ===========================================================================
func _physics_process(delta: float) -> void:
	if map == null:
		return
	_t += delta
	_alarm_cool = maxf(0.0, _alarm_cool - delta)
	_slow -= delta
	if _slow <= 0.0:
		_slow_tick(SLOW_PERIOD + absf(_slow))
		_slow = SLOW_PERIOD
	_plan(delta)
	_steer(delta)
	_drive_rig(delta)
	_tick_bark(delta)


## The 3 Hz brain: who is nearby, is anything dangerous, are we indoors.
func _slow_tick(dt: float) -> void:
	if _threat != null and not is_instance_valid(_threat):
		_threat = null
	if _player == null or not is_instance_valid(_player):
		_player = get_tree().get_first_node_in_group("player") as Node3D

	# --- danger -----------------------------------------------------------
	var nearest: Node3D = null
	var nd: float = 1.0e9
	for e in get_tree().get_nodes_in_group("enemy"):
		if not is_instance_valid(e) or not (e is Node3D):
			continue
		if e.has_method("is_alive") and not e.is_alive():
			continue
		var d: float = global_position.distance_to((e as Node3D).global_position)
		if d < nd:
			nd = d
			nearest = e as Node3D
	if nearest != null and nd < FLEE_DIST:
		if _threat == null:
			_alarm()
		_threat = nearest
		_threat_clear = 0.0
	elif _threat != null:
		if nearest == null or nd > FLEE_CLEAR:
			_threat_clear += dt
			if _threat_clear > 2.5:
				_threat = null
		else:
			_threat_clear = 0.0

	# --- the player -------------------------------------------------------
	if _player and _threat == null:
		var pd: float = global_position.distance_to(_player.global_position)
		if not _greeted and pd < GREET_DIST and not _indoors and _active:
			_greeted = true
			_greet()
		elif _greeted and pd > GREET_RESET:
			_greeted = false

	# --- stuck ------------------------------------------------------------
	if _moving:
		if global_position.distance_to(_last_check) < 0.055:
			_stuck += dt
			if _stuck > 1.2:
				_stuck = 0.0
				_unstick()
		else:
			_stuck = 0.0
			_stuck_count = 0
	else:
		_stuck = 0.0
	_last_check = global_position


func _greet() -> void:
	var pool: Array = greetings_met if bool(GameState.get_flag("met_" + id, false)) else greetings
	if pool.is_empty():
		pool = greetings
	if pool.is_empty():
		return
	var line := String(pool[_rng.randi() % pool.size()])
	say(line)
	AudioDirector.play_3d("ui_hover", global_position + Vector3(0, 1.4, 0), -21.0)
	EventBus.npc_greeted.emit(id, display_name, line)


func _alarm() -> void:
	if _alarm_cool > 0.0:
		return
	_alarm_cool = 6.0
	if not alarm_lines.is_empty():
		say(String(alarm_lines[_rng.randi() % alarm_lines.size()]), 2.6)
	AudioDirector.play_3d("ui_close", global_position + Vector3(0, 1.4, 0), -14.0)
	EventBus.npc_alarmed.emit(id, _threat)


# --- schedule ---------------------------------------------------------------
## Where this person is supposed to be at the current hour, and how far they may
## drift from it.
func _schedule() -> Dictionary:
	var h: float = sky.time_of_day if sky else 12.0
	if h < 5.4 or h >= 20.9:
		if nocturnal:
			# The guard holds the gate, the hermit keeps his vigil, the traveller
			# sleeps by the square because he has nowhere else to be.
			return {"pos": night_pos, "st": St.WORK, "radius": minf(wander_radius, 2.4), "speed": SPEED_AMBLE}
		return {"pos": home_pos, "st": St.SLEEP, "radius": 0.8, "speed": SPEED_WALK}
	if h < 7.3:
		# Out of the door at first light: stretch, sweep the step, fetch water.
		return {"pos": home_pos, "st": St.WAKE, "radius": 2.6, "speed": SPEED_AMBLE}
	if h < 17.1:
		return {"pos": work_pos, "st": St.WORK, "radius": wander_radius, "speed": SPEED_WALK}
	if h < 19.7:
		return {"pos": social_pos, "st": St.SOCIAL, "radius": 5.0, "speed": SPEED_AMBLE}
	return {"pos": home_pos, "st": St.RETURN, "radius": 1.6, "speed": SPEED_HURRY}


func _plan(delta: float) -> void:
	if _threat != null and not is_instance_valid(_threat):
		_threat = null
	var sc := _schedule()
	var want_state: int = sc.st

	if _talking:
		want_state = St.TALK
	elif _threat != null:
		want_state = St.FLEE

	if want_state != state:
		state = want_state
		_pause = 0.0
		_moving = false
		if state != St.WORK:
			_wt = 0.0
		_repick()

	match state:
		St.TALK:
			_moving = false
			if _player:
				_face_yaw = _yaw_to(_player.global_position)
		St.FLEE:
			_speed = SPEED_RUN
			_pause = 0.0
			# Head for cover: the village square, angled away from whatever is chasing.
			var away := global_position - _threat.global_position
			away.y = 0.0
			if away.length() < 0.1:
				away = Vector3.FORWARD
			var to_ref := refuge_pos - global_position
			to_ref.y = 0.0
			var dir := away.normalized()
			if to_ref.length() > 3.0 and to_ref.normalized().dot(away.normalized()) > -0.25:
				dir = to_ref.normalized()
			var p := Vector2(global_position.x, global_position.z) + Vector2(dir.x, dir.z) * 7.0
			var f := _walkable_near(p, 5.0)
			_goal = Vector3(f.x, map.height_at(f.x, f.y), f.y)
			_moving = true
			_face_yaw = _yaw_to(_goal)
		_:
			_speed = sc.speed
			if _moving:
				var flat := Vector2(_goal.x - global_position.x, _goal.z - global_position.z)
				if flat.length() < ARRIVE:
					_moving = false
					_pause = _pause_for(state)
				else:
					_face_yaw = _yaw_to(_goal)
			else:
				_pause -= delta
				if _pause <= 0.0:
					_repick()

	# Indoors at night, once they have actually reached the door.
	var want_in: bool = state == St.SLEEP and global_position.distance_to(home_pos) < 2.2
	if want_in != _indoors:
		_indoors = want_in
		visible = _active and not _indoors
		if _indoors:
			hide_bark()


## Blocked by a bank, a wall or a rock. Try to step around it; if that keeps failing
## and nobody is near enough to notice, take the schedule anchor directly rather than
## stand in a corner for the rest of the day.
func _unstick() -> void:
	_stuck_count += 1
	if _stuck_count >= 4:
		var unseen := true
		if _player != null and is_instance_valid(_player):
			unseen = global_position.distance_to(_player.global_position) > 26.0
		if unseen:
			_stuck_count = 0
			snap_to_schedule()
			return
	var here := Vector2(global_position.x, global_position.z)
	var to_goal := Vector2(_goal.x - global_position.x, _goal.z - global_position.z)
	if to_goal.length() < 0.1:
		to_goal = Vector2(1.0, 0.0)
	to_goal = to_goal.normalized()
	# A detour is a step around an obstacle, not a licence to leave the village. Without
	# the leash a villager who gets stuck repeatedly walks a random 2.5-5.5 m every
	# time, and the weaver ended up 9.2 m off her loom at noon with a 2.4 m wander
	# radius. Two passes, so a genuinely boxed-in villager can still break out.
	var sc := _schedule()
	var anchor := Vector2(sc.pos.x, sc.pos.z)
	var leash: float = maxf(sc.radius, 1.0) + 6.0
	for pass_i in range(2):
		for i in range(12):
			var side: float = 1.0 if i % 2 == 0 else -1.0
			var p := here + to_goal.rotated(deg_to_rad(30.0 + float(i) * 11.0) * side) * _rng.randf_range(2.5, 5.5)
			if pass_i == 0 and p.distance_to(anchor) > leash:
				continue
			if _walkable(p) and _clear_line(here, p):
				_goal = Vector3(p.x, map.height_at(p.x, p.y), p.y)
				_moving = true
				_face_yaw = _yaw_to(_goal)
				return
	_repick()


func _pause_for(st: int) -> float:
	match st:
		St.WORK:
			return _rng.randf_range(4.0, 9.0)
		St.SOCIAL:
			return _rng.randf_range(3.0, 7.0)
		St.WAKE:
			return _rng.randf_range(2.0, 5.0)
		St.SLEEP:
			return _rng.randf_range(6.0, 12.0)
	return _rng.randf_range(1.5, 3.5)


## Choose the next place to stand, on ground the map says is walkable.
func _repick() -> void:
	var sc := _schedule()
	var anchor := Vector2(sc.pos.x, sc.pos.z)
	var radius: float = sc.radius
	if role == Role.CHILD and state == St.WORK:
		radius = maxf(radius, 7.0)
	var here := Vector2(global_position.x, global_position.z)
	var target := anchor
	if radius > 0.9:
		for i in range(14):
			var a: float = _rng.randf() * TAU
			var r: float = sqrt(_rng.randf()) * radius
			var p := anchor + Vector2(cos(a), sin(a)) * r
			if not _walkable(p):
				continue
			if not _clear_line(here, p):
				continue
			if p.distance_to(here) < 0.9:
				continue
			target = p
			break
	target = _walkable_near(target, 3.0)
	_goal = Vector3(target.x, map.height_at(target.x, target.y), target.y)
	_moving = true
	if role == Role.CHILD and state == St.WORK:
		_speed = SPEED_RUN * 0.62
	_face_yaw = _yaw_to(_goal)


func _walkable(p: Vector2) -> bool:
	if not map.in_bounds(p.x, p.y):
		return false
	if map.water_depth_at(p.x, p.y) > 0.06:
		return false
	if map.slope_at(p.x, p.y) > 0.36:
		return false
	# Fishermen work the bank; everyone else keeps a respectful distance from a
	# river that has drowned people.
	var min_river: float = 2.2 if role == Role.FISHERMAN else 5.0
	if map.river_dist(p) < min_river:
		return false
	return true


## No stepping over the river or off a cliff on the way, either.
func _clear_line(a: Vector2, b: Vector2) -> bool:
	var n: int = int(maxf(2.0, a.distance_to(b) / 1.6))
	for i in range(1, n + 1):
		var p := a.lerp(b, float(i) / float(n))
		if not map.in_bounds(p.x, p.y):
			return false
		if map.water_depth_at(p.x, p.y) > 0.20:
			return false
		if map.slope_at(p.x, p.y) > 0.44:
			return false
	return true


## Spiral out from `p` until the ground is walkable. Used for spawning and for
## recovering when a schedule anchor lands somewhere silly.
func _walkable_near(p: Vector2, max_r: float) -> Vector2:
	if _walkable(p):
		return p
	var r: float = 0.8
	while r <= max_r:
		for i in range(10):
			var a: float = TAU * float(i) / 10.0 + r
			var q := p + Vector2(cos(a), sin(a)) * r
			if _walkable(q):
				return q
		r += 0.9
	return p


func _yaw_to(target: Vector3) -> float:
	var d := target - global_position
	d.y = 0.0
	if d.length_squared() < 0.0004:
		return _face_yaw
	return atan2(-d.x, -d.z)


# --- motion ----------------------------------------------------------------
func _steer(delta: float) -> void:
	var want := Vector3.ZERO
	if _moving:
		var to := _goal - global_position
		to.y = 0.0
		var d := to.length()
		if d > ARRIVE:
			want = to / d * _speed
	velocity.x = move_toward(velocity.x, want.x, ACCEL * delta)
	velocity.z = move_toward(velocity.z, want.z, ACCEL * delta)
	if is_on_floor():
		velocity.y = -0.6
	else:
		velocity.y -= GRAVITY * delta
	move_and_slide()

	var turn: float = TURN_RATE * (1.7 if state == St.FLEE else 1.0) * delta
	rotation.y = _approach_angle(rotation.y, _face_yaw, turn)


static func _approach_angle(cur: float, target: float, max_step: float) -> float:
	var d: float = wrapf(target - cur, -PI, PI)
	return cur + clampf(d, -max_step, max_step)


# --- presentation ----------------------------------------------------------
func _drive_rig(delta: float) -> void:
	if lod != NPCLod.Level.NEAR:
		# Far villagers are a few pixels tall: skip the pose entirely when hidden, and
		# update it every few ticks (with the time that passed) when merely distant.
		_lod_acc += delta
		_lod_tick += 1
		if lod == NPCLod.Level.FAR or _lod_tick % NPCLod.MID_EVERY != 0:
			return
		delta = _lod_acc
		_lod_acc = 0.0
	var sp := Vector2(velocity.x, velocity.z).length()

	# Head tracking: they notice you well before you are close enough to talk.
	var want_look: float = 0.0
	var look_at_p := global_position + Vector3(0, 1.5, 0) - global_transform.basis.z * 4.0
	if _threat != null and is_instance_valid(_threat):
		want_look = 1.0
		look_at_p = _threat.global_position + Vector3(0, 1.2, 0)
	elif _talking and _player:
		want_look = 1.0
		look_at_p = _player.global_position + Vector3(0, 1.52, 0)
	elif _player and not _indoors:
		var d: float = global_position.distance_to(_player.global_position)
		if d < LOOK_DIST:
			want_look = clampf(1.0 - (d - 1.0) / LOOK_DIST, 0.0, 1.0)
			look_at_p = _player.global_position + Vector3(0, 1.52, 0)
	if want_look < 0.01 and work_kind == Work.WATCH and not _moving:
		# A guard with nobody to watch sweeps the road.
		_scan_yaw = sin(_t * 0.32) * 1.0
		want_look = 0.55
		look_at_p = (global_position + Vector3(0, 1.5, 0) + (global_transform.basis * Vector3(sin(_scan_yaw), 0.0, -cos(_scan_yaw))) * 6.0)
	_look_w = lerpf(_look_w, want_look, 1.0 - pow(0.002, delta))
	rig.look_weight = _look_w
	rig.look_target = look_at_p

	if state == St.WORK:
		_wt += delta
	var act := CastNpc.action_for(work_kind, ST_NAMES[state], Role.keys()[role].to_lower(), _talking, false, hash(id))
	if _moving or state == St.FLEE:
		act["action"] = ""
	(
		rig
		. animate(
			delta,
			{
				"speed": sp,
				"on_floor": is_on_floor(),
				"air_time": 0.0,
				"dodge": 0.0,
				"crouch": 0.0,
				"action": act["action"],
				"gait": "run" if state == St.FLEE else act["gait"],
				"stance": act["stance"],
			}
		)
	)
	CastNpc.keep_upright(rig, _prop_parts)


func _on_footstep(_side: String, pos: Vector3, sp: float) -> void:
	if sp < 0.35 or not _active or _indoors:
		return
	var surf := "grass"
	match map.biome_at(pos.x, pos.z):
		WorldMap.Biome.PATH, WorldMap.Biome.VILLAGE, WorldMap.Biome.FIELD:
			surf = "dirt"
		WorldMap.Biome.ROCK, WorldMap.Biome.MOUNTAIN:
			surf = "stone"
		WorldMap.Biome.SAND, WorldMap.Biome.RIVERBED:
			surf = "dirt"
	AudioDirector.play_3d("footstep_%s_%d" % [surf, 1 + (_rng.randi() % 4)], pos, lerpf(-24.0, -15.0, clampf(sp / 4.0, 0.0, 1.0)))


# --- barks -----------------------------------------------------------------
## Say a line above their head for a few seconds.
func say(line: String, secs: float = BARK_TIME) -> void:
	if bark == null:
		return
	bark.text = line
	bark.visible = true
	bark.modulate.a = 0.0
	_bark_t = secs


func hide_bark() -> void:
	_bark_t = 0.0
	if bark:
		bark.visible = false


func _tick_bark(delta: float) -> void:
	if bark == null or not bark.visible:
		return
	_bark_t -= delta
	var a: float = bark.modulate.a
	if _bark_t <= 0.0:
		a = maxf(0.0, a - delta * 3.4)
		if a <= 0.01:
			bark.visible = false
	else:
		a = minf(1.0, a + delta * 5.0)
	bark.modulate.a = a


# --- queries (for tests, HUD and the quest system) --------------------------
func state_name() -> String:
	var i: int = clampi(state, 0, ST_NAMES.size() - 1)
	return ST_NAMES[i]


func is_indoors() -> bool:
	return _indoors


func is_talking() -> bool:
	return _talking


func is_fleeing() -> bool:
	return state == St.FLEE


func schedule_anchor() -> Vector3:
	return _schedule().pos


func goal() -> Vector3:
	return _goal
