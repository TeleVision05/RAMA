extends Node
## Every story set from two angles in full daylight, plus the spawn point, the green by the
## elder and the nearest set-built hut, into build/sets_shots/. Prints what lies within 2.5 m
## of the spawn so a stray prop on the player's feet is named, and where each gather spot is.
## Run: tools/gd.sh scene res://tests/probes/sets_shots.tscn --embedded
## (or Godot --path . --embedded -d --ignore-error-breaks --skip-breakpoints --audio-driver Dummy)

const OUT := "res://build/sets_shots/"

var _game: Game
var _cam: Camera3D
var _map: WorldMap


func _ready() -> void:
	await get_tree().process_frame
	_run()


func _settle(p: Player, pos: Vector3) -> void:
	p.global_position = pos
	_game.world.terrain.update_focus(pos, true)
	for i in range(8):
		for n in [_game.vegetation, _game.vfx, _game.wildlife, _game.solids]:
			if n and n.has_method("update_focus"):
				n.update_focus(pos)
		await get_tree().physics_frame


func _shot(shot_name: String, base: Vector3, eye: Vector3, look: Vector3) -> void:
	await _settle(_game.player, base + Vector3(0, 0.2, 0))
	_cam.look_at_from_position(base + eye, base + look, Vector3.UP)
	for i in range(24):
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(OUT + shot_name + ".png")
	print("shot ", shot_name)


func _boot() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	_game = Game.new()
	_game.spawn_hud = false
	add_child(_game)
	await get_tree().process_frame
	await get_tree().process_frame
	_game.player.lock_input(true)
	_game.world.sky.paused = true
	_game.world.sky.set_time(11.5)
	_cam = Camera3D.new()
	_cam.fov = 50.0
	_cam.near = 0.1
	_cam.far = 900.0
	add_child(_cam)
	_cam.current = true
	_map = _game.world.map


func _run() -> void:
	await _boot()
	var sp: Vector3 = _game.spawn_point()
	_dump_near(_game, sp)
	_dump_spots()
	await _shot("spawn_a", Vector3(sp.x, _map.height_at(sp.x, sp.z), sp.z), Vector3(3, 2.2, 3), Vector3(0, 0.4, 0))
	var sq := Vector3(-120.4, _map.height_at(-120.4, 52.8), 52.8)
	await _shot("elder_a", sq, Vector3(4, 5.5, 6), Vector3(0, 0, 0))
	await _shot("elder_b", sq, Vector3(-7, 9, -8), Vector3(0, 0, 0))
	await _shoot_sets()
	print("RESULT: PASS")
	get_tree().quit()


## Two views of every set that was built, from above and to either side, looking at the
## point the set wants seen (the setu's causeway, for one, runs away from its centre).
func _shoot_sets() -> void:
	var n := 0
	for st in _game.settlement.story_sets.sets:
		if st.centre == Vector2.INF:
			print("NOT BUILT: ", st.name, " - ", st.note)
			continue
		n += 1
		var c: Vector2 = st.look
		var g: float = _map.height_at(c.x, c.y)
		var d: float = maxf(float(st.radius) * 1.5, 15.0)
		for k in range(2):
			var a: float = 0.7 + float(k) * 3.4
			var eye := Vector3(cos(a) * d * 0.55, d * 1.0 + 4.0, sin(a) * d * 0.55)
			await _shot("set%02d_%s" % [n, str(k)], Vector3(c.x, g, c.y), eye, Vector3(0, 1.8, 0))
	print("sets shot: ", n)


func _dump_near(n: Node, c: Vector3) -> void:
	var skip: bool = n is Camera3D or n is Player or str(n.get_path()).contains("Rama")
	if n is Node3D and not skip and not (n is Game):
		var d: float = (n as Node3D).global_position.distance_to(c)
		if d < 2.5:
			print("near spawn %.1f m: %s (%s)" % [d, n.get_path(), n.get_class()])
	for k in n.get_children():
		_dump_near(k, c)


## Where each gather spot is, and how close it comes to the spawn.
func _dump_spots() -> void:
	for sp in get_tree().get_nodes_in_group("interactable"):
		if sp is GatherSpot:
			var p := Vector2(sp.global_position.x, sp.global_position.z)
			var from_spawn: float = p.distance_to(VillageBuilder.SPAWN_HINT)
			print("gather %s %s at %s: spawn %.1f m, path %.1f m" % [sp.item_id, sp.spot_id, p, from_spawn, _map.path_dist(p)])
