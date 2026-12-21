extends Node
## Photographs the cast in the game's own world and lighting, from a free camera, into
## build/integ_shots/. Run it rendered:
##   Godot --path . --embedded -d --ignore-error-breaks --skip-breakpoints --audio-driver Dummy res://scenes/cast_shots.tscn
## Optional: --only=name1,name2

const DIR := "res://build/integ_shots"

var game: Game
var cam: Camera3D
var only: Array = []


func _ready() -> void:
	_run()


func _want(n: String) -> bool:
	return only.is_empty() or only.has(n)


func _run() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--only="):
			only = a.substr(7).split(",")
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(DIR))
	game = Game.new()
	add_child(game)
	await _frames(8)
	game.world.sky.paused = true
	game.world.sky.set_time(10.6)
	if _want("camera"):
		await _game_camera()
	cam = Camera3D.new()
	cam.fov = 50.0
	cam.near = 0.05
	cam.far = 1500.0
	add_child(cam)
	cam.current = true
	var p := game.player
	await _physics(40)
	if _want("rama"):
		await _rama(p)
	if _want("npcs"):
		await _npcs(p)
	if _want("leads"):
		await _leads(p)
	if _want("enemies"):
		await _enemies(p)
	get_tree().quit(0)


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _physics(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


## Camera at `off` (in the subject's yaw frame) looking at the subject's chest; renders and saves.
func _shot(name: String, who: Node3D, off: Vector3, look_h: float = 1.0, frames: int = 4) -> void:
	for i in frames:
		_aim_cam(who, off, look_h)
		await get_tree().process_frame
	_aim_cam(who, off, look_h)
	game.world.terrain.update_focus(cam.global_position, true)
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	img.save_png(ProjectSettings.globalize_path("%s/%s.png" % [DIR, name]))
	print("[shot] %s/%s.png" % [DIR, name])


func _aim_cam(who: Node3D, off: Vector3, look_h: float) -> void:
	var eye := who.global_position + who.global_basis * off
	cam.look_at_from_position(eye, who.global_position + Vector3(0, look_h, 0), Vector3.UP)


func _press(action: String, on: bool) -> void:
	if on:
		Input.action_press(action)
	else:
		Input.action_release(action)


func _rama(p: Player) -> void:
	p.rotation.y = 0.0
	p.using_bow = true
	await _physics(30)
	# Facing -Z; the camera stands front-right so the bow (left hand) is visible.
	await _shot("rama_stand_bow", p, Vector3(2.4, 1.2, -2.8))
	_press("move_forward", true)
	_press("sprint", true)
	await _physics(45)
	await _shot("rama_run", p, Vector3(3.2, 1.2, -1.6), 1.0, 1)
	_press("sprint", false)
	_press("aim", true)
	await _physics(50)
	await _shot("rama_aim_walk", p, Vector3(2.6, 1.3, -2.2), 1.2, 1)
	# Hit while aiming: photographed just after the hit clip is over.
	p.take_damage(8.0)
	var th := Time.get_ticks_msec()
	while Time.get_ticks_msec() - th < 520:
		await get_tree().process_frame
	await _shot("rama_hit_while_aiming", p, Vector3(2.6, 1.3, -2.2), 1.2, 0)
	_press("move_forward", false)
	_press("aim", false)
	await _physics(30)
	Input.action_press("swap_weapon")
	await _physics(2)
	Input.action_release("swap_weapon")
	await _physics(30)
	await _shot("rama_sword_stand", p, Vector3(2.4, 1.2, -2.8))
	Input.action_press("attack")
	await _physics(2)
	Input.action_release("attack")
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < 300:
		await get_tree().process_frame
	await _shot("rama_sword_swing", p, Vector3(2.6, 1.2, -2.2), 1.1, 0)


func _npcs(p: Player) -> void:
	var picks := {"ghatikara": Vector3(0.0, 1.3, -3.0), "halin": Vector3(0.0, 1.3, -3.0), "suryadatta": Vector3(0.0, 1.3, -3.0)}
	for id: String in picks:
		var n: NPC = game.npcs.get_npc(id)
		if n == null:
			continue
		n.set_active(true)
		p.global_position = n.global_position + Vector3(3.0, 0.0, 3.0)
		if id == "suryadatta":
			n.set_talking(true)
		await _physics(60)
		await _shot("npc_" + id, n, picks[id], 1.0, 2)
		if id == "suryadatta":
			n.set_talking(false)


func _leads(p: Player) -> void:
	var h: NPC = game.npcs.get_npc("hanuman")
	var s: NPC = game.npcs.get_npc("sita")
	if h == null or s == null:
		print("[leads] roster lacks hanuman or sita")
		return
	p.rotation.y = 0.0
	p.using_bow = true
	var right := p.global_basis.x
	for n: NPC in [h, s]:
		n.set_active(true)
		n._moving = false
		n._pause = 999.0
	h.global_position = p.global_position + right * 1.7 + Vector3(0, 0, -0.3)
	s.global_position = p.global_position - right * 1.7 + Vector3(0, 0, -0.3)
	h.global_position.y = game.world.map.height_at(h.global_position.x, h.global_position.z)
	s.global_position.y = game.world.map.height_at(s.global_position.x, s.global_position.z)
	await _physics(5)
	var eye := p.global_position + Vector3(2.2, 1.7, -5.2)
	h.face_point(eye)
	s.face_point(eye)
	p.rotation.y = atan2(-(eye.x - p.global_position.x), -(eye.z - p.global_position.z))
	await _physics(40)
	cam.fov = 42.0
	cam.look_at_from_position(eye, p.global_position + Vector3(0, 1.05, 0), Vector3.UP)
	game.world.terrain.update_focus(eye, true)
	await _frames(6)
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(ProjectSettings.globalize_path(DIR + "/leads_rama_hanuman_sita.png"))
	print("[shot] leads_rama_hanuman_sita.png")
	cam.fov = 50.0


func _enemies(p: Player) -> void:
	var dirn: EnemyDirector = game.enemies
	await _fight(p, dirn, EnemyTypes.Kind.WARRIOR, "t", "enemy_warrior_attack", -3.0, 9.0, 1.0)
	await _fight(p, dirn, EnemyTypes.Kind.ARCHER, "t", "enemy_archer_attack", 3.0, 12.0, 1.0)
	await _fight(p, dirn, EnemyTypes.Kind.ELITE, "boss_ravana", "enemy_boss_ravana", 0.0, 14.0, 1.45)


## One enemy attacks the player; photographed when its swing (or draw) is well along.
func _fight(p: Player, dirn: EnemyDirector, kind: int, gid: String, shot_name: String, dx: float, dz: float, sc: float) -> void:
	var spot: Vector3 = dirn.find_ground_spot(Vector2(p.global_position.x + dx, p.global_position.z - dz), 6.0)
	var e := dirn.spawn_at(kind, spot, gid)
	e.scale = Vector3.ONE * sc
	e.alert_from(p.global_position, true)
	for i in 1500:
		await get_tree().physics_frame
		GameState.health = GameState.MAX_HEALTH
		if e.state == Enemy.St.ATTACK and e._swing + e._aim_w > 0.28:
			break
	var off := Vector3(3.2, 1.4, -4.0) * sc
	await _shot(shot_name, e, off, 1.1 * sc, 1)
	e.queue_free()
	await _physics(20)


## What the player's own camera sees at spawn, then pressed against the nearest solid
## (a hut wall) from behind the player: the baseline shot had the camera inside the wall.
func _game_camera() -> void:
	var p := game.player
	await _physics(90)
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(ProjectSettings.globalize_path(DIR + "/camera_spawn.png"))
	print("[shot] camera_spawn.png")
	await _against_wall(p, "camera_wall", 1)
	await _against_wall(p, "camera_corner", 3)


## Stand the player where at least `need` of eight 0.9 m rays at chest height hit a solid
## (1 = against a wall, 3 = in a corner), then let the real camera settle and photograph.
func _against_wall(p: Player, shot_name: String, need: int) -> void:
	var space := p.get_world_3d().direct_space_state
	var origin := p.global_position
	var best := Vector3.INF
	var best_n := 0
	for ix in range(-24, 25):
		for iz in range(-24, 25):
			var c := origin + Vector3(ix, 0.0, iz)
			c.y = game.world.map.height_at(c.x, c.z)
			var clear := PhysicsShapeQueryParameters3D.new()
			var ball := SphereShape3D.new()
			ball.radius = 0.3
			clear.shape = ball
			clear.transform = Transform3D(Basis.IDENTITY, c + Vector3(0, 1.0, 0))
			clear.collision_mask = 1 | 8
			if not space.intersect_shape(clear, 1).is_empty():
				continue
			var n := 0
			var away := Vector3.ZERO
			for k in 8:
				var d := Vector3(sin(TAU * k / 8.0), 0, cos(TAU * k / 8.0))
				var q := PhysicsRayQueryParameters3D.create(c + Vector3(0, 1.0, 0), c + Vector3(0, 1.0, 0) + d * 0.9)
				q.collision_mask = 8
				if not space.intersect_ray(q).is_empty():
					n += 1
					away += d
			if n >= need and n > best_n and away.length() > 0.5:
				best_n = n
				best = c
				p.set_meta("wall_dir", away.normalized())
				if n >= need + 1:
					break
		if best_n >= need + 1:
			break
	if best == Vector3.INF:
		print("[camera] no spot found for %s" % shot_name)
		return
	p.global_position = best
	var wd: Vector3 = p.get_meta("wall_dir")
	game.cam.yaw = atan2(wd.x, wd.z)
	await _physics(120)
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(ProjectSettings.globalize_path("%s/%s.png" % [DIR, shot_name]))
	print("[shot] %s.png (%d rays hit)" % [shot_name, best_n])
