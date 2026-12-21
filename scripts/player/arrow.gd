class_name Arrow
extends Node3D
## A ballistic arrow. Moves by swept raycast rather than by physics body so it cannot
## tunnel through a thin target at 74 m/s, and so the hit point is exact.

const TIP := 0.505  # metres from the arrow's origin to its point, along -Z
const EMBED := 0.105  # how far the point goes into what it hits
const PICKUP_RADIUS := 1.3
const PICKUP_DELAY := 0.5  # so a point-blank shot is seen to land first
const LIE_TIME := 180.0  # how long the player's arrows wait to be picked up
const MAX_LYING := 40

var velocity: Vector3 = Vector3.ZERO
var damage: float = 20.0
var charge: float = 1.0
var astra_kind: int = 0
var pierced_ids: Dictionary = {}
var shooter: Node = null
var world: WorldRoot = null
var gravity: float = 13.0
var life: float = 12.0
var stuck: bool = false
var recoverable: bool = false  # one of the player's: it can go back in the quiver
var _stuck_t: float = 0.0
var _anchor: Node3D = null  # the enemy it is stuck in, if any
var _anchor_xf: Transform3D
var _trail: Node3D
var _chakra_a: Node3D = null
var _chakra_b: Node3D = null


static func spawn(
	parent: Node, origin: Vector3, vel: Vector3, shooter_n: Node, dmg: float, chg: float, astra: int = 0
) -> Arrow:
	var a := Arrow.new()
	a.velocity = vel
	a.damage = dmg
	a.charge = chg
	a.shooter = shooter_n
	a.astra_kind = astra
	a.recoverable = shooter_n != null and shooter_n.is_in_group("player")
	parent.add_child(a)
	a.global_position = origin
	a._point_along(vel)
	a._build()
	return a


func _build() -> void:
	add_to_group("arrow")
	process_physics_priority = 10  # follow an enemy after it has moved
	EventBus.game_loaded.connect(_on_game_loaded)
	var vis := Weapons.arrow()
	add_child(vis)
	# Style trail and arrowhead glow based on astra_kind.
	var trail_col := Color(1.0, 0.94, 0.78, 0.38)
	var trail_w := 0.035
	var trail_len := 1.4
	if astra_kind == 1:
		trail_col = Color(1.0, 0.45, 0.08, 0.72)
		trail_w = 0.085
		trail_len = 2.1
		_add_astra_head_vfx(Color(1.0, 0.52, 0.12, 0.85), 0.11, 2.2, 5.5, false)
	elif astra_kind == 2:
		trail_col = Color(0.18, 0.78, 1.0, 0.68)
		trail_w = 0.080
		trail_len = 2.0
		_add_astra_head_vfx(Color(0.22, 0.82, 1.0, 0.82), 0.10, 1.8, 5.0, true)
	elif astra_kind == 3:
		trail_col = Color(0.55, 1.0, 0.82, 0.70)
		trail_w = 0.095
		trail_len = 2.6
		gravity = 2.5
		_add_astra_head_vfx(Color(0.62, 1.0, 0.86, 0.80), 0.09, 1.6, 4.5, true)
	elif astra_kind == 4:
		trail_col = Color(1.0, 0.92, 0.42, 0.88)
		trail_w = 0.14
		trail_len = 3.2
		gravity = 1.5
		_add_astra_head_vfx(Color(1.0, 0.95, 0.55, 0.92), 0.16, 3.6, 8.0, true)

	_trail = _make_trail(trail_col, trail_w, trail_len)
	add_child(_trail)
	AudioDirector.play_3d("arrow_flight", global_position, -14.0 if astra_kind == 0 else -8.0)


## Two strips crossed along the arrow's own Z, so the streak always lies behind the shaft.
## It was once a FIXED_Y billboard, which stands a card upright whatever way it flies.
static func _make_trail(col: Color, width: float, length: float) -> Node3D:
	var root := Node3D.new()
	root.name = "Trail"
	root.position = Vector3(0, 0, 0.75)
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	for roll in [0.0, PI * 0.5]:
		var strip := MeshInstance3D.new()
		strip.mesh = MeshKit.quad(width, length)
		strip.material_override = m
		strip.basis = Basis(Vector3.BACK, roll) * Basis(Vector3.RIGHT, PI * 0.5)
		root.add_child(strip)
	return root


## Point first: -Z along `dir`, including straight up and straight down.
func _point_along(dir: Vector3) -> void:
	if dir.length_squared() < 0.001:
		return
	var up := Vector3.UP if absf(dir.normalized().y) < 0.999 else Vector3.FORWARD
	global_basis = Basis.looking_at(dir, up)


func _add_astra_head_vfx(col: Color, radius: float, energy: float, light_range: float, rings: bool) -> void:
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	var corona := MeshInstance3D.new()
	corona.mesh = MeshKit.sphere(radius, 12, 8)
	corona.material_override = m
	corona.position = Vector3(0, 0, -0.40)
	add_child(corona)
	if rings:
		var r1 := MeshInstance3D.new()
		r1.mesh = MeshKit.tube(0.025, [[0.0, radius * 1.65], [1.0, radius * 1.65]], 14)
		r1.material_override = m
		r1.position = Vector3(0, 0, -0.38)
		r1.rotation = Vector3(PI * 0.5, 0, 0)
		add_child(r1)
		_chakra_a = r1
		if astra_kind == 4:
			var r2 := MeshInstance3D.new()
			r2.mesh = MeshKit.tube(0.025, [[0.0, radius * 2.25], [1.0, radius * 2.25]], 16)
			r2.material_override = m
			r2.position = Vector3(0, 0, -0.38)
			r2.rotation = Vector3(0.6, 0.4, 0.0)
			add_child(r2)
			_chakra_b = r2
	var light := OmniLight3D.new()
	light.light_color = Color(col.r, col.g, col.b)
	light.light_energy = energy
	light.omni_range = light_range
	light.position = Vector3(0, 0, -0.40)
	add_child(light)


func _physics_process(delta: float) -> void:
	if stuck:
		_rest(delta)
		return
	life -= delta
	if life <= 0.0:
		queue_free()
		return

	if _chakra_a != null:
		_chakra_a.rotate_z(delta * 10.0)
	if _chakra_b != null:
		_chakra_b.rotate_x(delta * 8.0)

	velocity.y -= gravity * delta
	var from := global_position
	var to := from + velocity * delta

	# Check sacred or environmental arrow targets (e.g. Sapta Tala trees, shrine targets).
	for tgt in get_tree().get_nodes_in_group("arrow_target"):
		if not is_instance_valid(tgt) or not (tgt is Node3D):
			continue
		var tid: int = tgt.get_instance_id()
		if pierced_ids.has(tid):
			continue
		var thit := _segment_capsule(from, to, (tgt as Node3D).global_position, 0.9, 4.5)
		if thit.hit:
			pierced_ids[tid] = true
			if tgt.has_method("on_arrow_hit"):
				tgt.on_arrow_hit(astra_kind, self)
			if astra_kind < 3:
				if astra_kind >= 1:
					_spawn_astra_explosion(thit.point)
				queue_free()
				return

	# Enemies first: a direct hit should register even if terrain is just behind.
	var best_d := INF
	var best_e: Node = null
	var best_p := Vector3.ZERO
	for e in get_tree().get_nodes_in_group("enemy"):
		if not is_instance_valid(e) or not (e is Node3D) or e == shooter:
			continue
		if pierced_ids.has(e.get_instance_id()):
			continue
		var hit := _segment_capsule(from, to, (e as Node3D).global_position, 0.55, 1.85)
		if hit.hit and hit.t < best_d:
			best_d = hit.t
			best_e = e
			best_p = hit.point
	if best_e:
		_impact_enemy(best_e, best_p)
		if is_queued_for_deletion():
			return

	# Then the world.
	var space := get_world_3d().direct_space_state
	var q := PhysicsRayQueryParameters3D.create(from, to)
	q.collision_mask = 1 | 8
	q.exclude = [self]
	var r := space.intersect_ray(q)
	if r:
		_impact_world(r.position, r.get("normal", Vector3.UP), r.get("collider"))
		return

	global_position = to
	_point_along(velocity)
	if _trail:
		_trail.scale.z = clampf(velocity.length() / 60.0, 0.3, 1.4)


func _impact_enemy(e: Node, p: Vector3) -> void:
	var head: bool = p.y > (e as Node3D).global_position.y + 1.42
	var mult := 1.85 if head else 1.0
	if astra_kind == 4:
		mult *= 1.5
	var dmg := damage * mult
	if e.has_method("take_damage"):
		e.take_damage(dmg, shooter, p, head or astra_kind == 4)
	AudioDirector.play_3d("arrow_hit_flesh", p, 0.0)
	EventBus.hit_feedback.emit(p, 0.6 + charge * 0.4, "arrow_hit")
	if astra_kind >= 1:
		_spawn_astra_explosion(p)
	if astra_kind == 3 or astra_kind == 4:
		pierced_ids[e.get_instance_id()] = true
		if e is CharacterBody3D and velocity.length_squared() > 0.01:
			(e as CharacterBody3D).velocity += velocity.normalized() * 7.5 + Vector3.UP * 2.0
		if pierced_ids.size() < 7:
			return
		queue_free()
		return
	_stick_in(e as Node3D, p)


func _impact_world(p: Vector3, _n: Vector3, collider: Object) -> void:
	if astra_kind >= 1:
		_spawn_astra_explosion(p)
	_point_along(velocity)
	var dir := -global_basis.z
	_come_to_rest()
	global_position = p - dir * (TIP - EMBED)
	var stone := false
	if world:
		var b := world.map.biome_at(p.x, p.z)
		stone = b == WorldMap.Biome.ROCK or b == WorldMap.Biome.MOUNTAIN
	if collider and collider is Node and (collider as Node).is_in_group("wood"):
		AudioDirector.play_3d("arrow_hit_wood", p, -3.0)
	else:
		AudioDirector.play_3d("arrow_hit_stone" if stone else "arrow_hit_wood", p, -5.0)


## Stop flying: drop the trail and any astra glow, and start waiting to be collected.
func _come_to_rest() -> void:
	stuck = true
	velocity = Vector3.ZERO
	for c in get_children():
		if c.name != "Arrow":
			c.queue_free()
	_trail = null
	_chakra_a = null
	_chakra_b = null
	if recoverable:
		add_to_group("stuck_arrow")
		var lying := get_tree().get_nodes_in_group("stuck_arrow")
		if lying.size() > MAX_LYING:
			lying[0].queue_free()


## Lodge in an enemy's body and ride along with it. `p` is where the flight met the
## enemy's hit capsule, which is wider than the body, so the point is drawn in to it.
func _stick_in(e: Node3D, p: Vector3) -> void:
	_point_along(velocity)
	var dir := -global_basis.z
	var base := e.global_position
	var axis := Vector3(base.x, clampf(p.y, base.y + 0.3, base.y + 1.55), base.z)
	_come_to_rest()
	global_position = axis + (p - axis).limit_length(0.25) - dir * (TIP - EMBED)
	_anchor = e
	_anchor_xf = e.global_transform.affine_inverse() * global_transform


func _rest(delta: float) -> void:
	_stuck_t += delta
	if _stuck_t > (LIE_TIME if recoverable else 14.0):
		queue_free()
		return
	if _anchor != null:
		# A dead enemy leaves the "enemy" group and its body slumps and later sinks, so
		# the arrow falls beside it where it can still be picked up.
		if is_instance_valid(_anchor) and _anchor.is_in_group("enemy"):
			global_transform = _anchor.global_transform * _anchor_xf
			return
		_anchor = null
		_fall_to_ground()
	_try_collect()


func _fall_to_ground() -> void:
	var from := global_position + Vector3.UP * 0.5
	var q := PhysicsRayQueryParameters3D.create(from, from + Vector3.DOWN * 40.0, 1 | 8)
	var hit := get_world_3d().direct_space_state.intersect_ray(q)
	if hit:
		global_position = (hit.position as Vector3) + Vector3.UP * 0.03
	var flat := Vector3(-global_basis.z.x, 0.0, -global_basis.z.z)
	_point_along(flat if flat.length_squared() > 0.001 else Vector3.FORWARD)


## Walking over one of your own arrows puts it back in the quiver, if there is room.
func _try_collect() -> void:
	if not recoverable or _stuck_t < PICKUP_DELAY or GameState.arrows >= GameState.max_arrows:
		return
	var p := get_tree().get_first_node_in_group("player") as Node3D
	if p == null or (p.has_method("is_dead") and p.is_dead()):
		return
	var off := global_position - p.global_position
	if Vector2(off.x, off.z).length() > PICKUP_RADIUS or off.y < -0.8 or off.y > 2.6:
		return
	GameState.arrows += 1
	AudioDirector.play_2d("ui_click", -6.0)
	EventBus.notify.emit("Arrow recovered", "It is back in your quiver.", "info")
	recoverable = false
	queue_free()


func _on_game_loaded(_slot: int) -> void:
	queue_free()  # the save's quiver count already says how many arrows there are


func _spawn_astra_explosion(pos: Vector3) -> void:
	if get_parent() == null:
		return
	var col := Color(1.0, 0.55, 0.12, 0.78)
	var radius := 4.8
	if astra_kind == 2:
		col = Color(0.18, 0.80, 1.0, 0.75)
		radius = 4.8
	elif astra_kind == 3:
		col = Color(0.55, 1.0, 0.82, 0.72)
		radius = 4.2
	elif astra_kind == 4:
		col = Color(1.0, 0.94, 0.45, 0.88)
		radius = 7.5

	# Short-lived expanding burst visual.
	var burst := MeshInstance3D.new()
	burst.mesh = MeshKit.sphere(0.65, 14, 10)
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	burst.material_override = m
	get_parent().add_child(burst)
	burst.global_position = pos
	var tw := burst.create_tween()
	var end_scale := radius * 1.15
	tw.set_parallel(true)
	tw.tween_property(burst, "scale", Vector3.ONE * end_scale, 0.45).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(m, "albedo_color:a", 0.0, 0.45)
	tw.chain().tween_callback(burst.queue_free)

	# Divya Astra elemental area effects.
	for e in get_tree().get_nodes_in_group("enemy"):
		if not is_instance_valid(e) or not (e is Node3D) or e == shooter:
			continue
		var ep: Vector3 = (e as Node3D).global_position
		var dist: float = ep.distance_to(pos)
		if dist > radius:
			continue
		if astra_kind == 1:
			if e.has_method("take_damage"):
				e.take_damage(damage * 0.75, shooter, ep + Vector3(0, 1.0, 0), false)
			if e.has_method("apply_status"):
				e.apply_status("burn", 4.0)
		elif astra_kind == 2:
			if e.has_method("take_damage"):
				e.take_damage(damage * 0.55, shooter, ep + Vector3(0, 1.0, 0), false)
			if e.has_method("apply_status"):
				e.apply_status("slow", 5.0)
		elif astra_kind == 3:
			var push_dir := (ep - pos).normalized()
			push_dir.y = 0.35
			if e is CharacterBody3D:
				(e as CharacterBody3D).velocity += push_dir.normalized() * 12.0
			if e.has_method("apply_status"):
				e.apply_status("stagger", 2.0)
		elif astra_kind == 4:
			if e.has_method("take_damage"):
				e.take_damage(damage * 1.35, shooter, ep + Vector3(0, 1.0, 0), true)
			if e.has_method("apply_status"):
				e.apply_status("stun", 3.5)

	if astra_kind == 1:
		# Ignite any nearby lamp or campfire.
		for n in get_tree().get_nodes_in_group("interactable"):
			if is_instance_valid(n) and n is Node3D and (n as Node3D).global_position.distance_to(pos) <= radius + 1.5:
				if n.has_method("ignite_from_astra"):
					n.ignite_from_astra()
	elif astra_kind == 2:
		# Varunastra's healing mist restores grace to the shooter.
		if is_instance_valid(shooter) and shooter.has_method("heal"):
			shooter.heal(12.0)
			GameState.stamina = minf(GameState.max_stamina, GameState.stamina + 20.0)


## Swept sphere-vs-capsule test, returning the first hit along the segment.
static func _segment_capsule(a: Vector3, b: Vector3, base: Vector3, radius: float, height: float) -> Dictionary:
	var steps := 5
	for i in range(steps + 1):
		var t: float = float(i) / float(steps)
		var p: Vector3 = a.lerp(b, t)
		var y: float = clampf(p.y, base.y + radius, base.y + height - radius)
		var c := Vector3(base.x, y, base.z)
		if p.distance_to(c) <= radius:
			return {"hit": true, "t": t, "point": p}
	return {"hit": false, "t": INF, "point": Vector3.ZERO}
