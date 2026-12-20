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
		var gv: Array = _ground_view(st)
		if not gv.is_empty():
			await _ground_shot("set%02d_g" % n, gv[0], gv[1])
		var iv: Array = _inner_view(st)
		if not iv.is_empty():
			await _ground_shot("set%02d_in" % n, iv[0], iv[1])
		if String(st.name).begins_with("The shore"):
			await _deck_shots(n)
	print("sets shot: ", n)


## A player's-eye view (1.7 m up) for the sets the high-angle shots hide: [eye, target].
func _ground_view(st: Dictionary) -> Array:
	var c: Vector2 = st.centre
	var nm: String = st.name
	var sets_node = _game.settlement.story_sets
	if nm.begins_with("Ayodhya"):
		var u: Vector2 = (WorldMap.P_VILLAGE - c).normalized()
		return [c + u * 29.0, c + u * -7.0]
	if nm.begins_with("Rama's hermitage"):
		var h: Dictionary = sets_node.village.hermitage
		return [StorySets.at(h.p, h.yaw, 17.0, -9.0), StorySets.at(h.p, h.yaw, 8.0, 0.0)]
	if nm.begins_with("The shore"):
		var info: Dictionary = sets_node.info.get("setu", {})
		if info.is_empty():
			return []
		var d: Vector2 = info.dir
		return [info.start - d * 15.0 + Vector2(-d.y, d.x) * 4.0, info.start + d * 30.0]
	if nm.begins_with("Lanka: the Ashoka"):
		var u2: Vector2 = (StoryPlanGarden.LANKA - c).normalized()
		return [c + u2 * 20.0, c]
	return []


## A second player's-eye view from inside the set, for the garden.
func _inner_view(st: Dictionary) -> Array:
	if String(st.name).begins_with("Lanka: the Ashoka"):
		var f: Dictionary = StoryPlanGarden.frame(_map)
		return [StoryPlanGarden.at(f, 11.0, 0.0), StoryPlanGarden.at(f, -3.0, 0.0)]
	return []


## Standing on the causeway's last run, looking out at the unfinished end, and then back.
func _deck_shots(n: int) -> void:
	var info: Dictionary = _game.settlement.story_sets.info["setu"]
	var d: Vector2 = info.dir
	var end: Vector2 = info.start + d * (float(info.length) - float(info.land_lead) - 9.0)
	var g: float = _map.height_at(end.x, end.y)
	var deck: float = _map.water_y_at(end.x, end.y) + 0.45
	_game.player.visible = false
	var base := Vector3(end.x, g, end.y)
	var up := Vector3(0, deck - g + 1.7, 0)
	await _shot("set%02d_end" % n, base, up, Vector3(d.x * 10.0, deck - g - 0.5, d.y * 10.0))
	await _shot("set%02d_back" % n, base, up, Vector3(-d.x * 30.0, deck - g + 0.5, -d.y * 30.0))
	_game.player.visible = true


func _ground_shot(shot_name: String, eye2: Vector2, look2: Vector2) -> void:
	var g: float = _map.height_at(eye2.x, eye2.y)
	var base := Vector3(eye2.x, g, eye2.y)
	var look := Vector3(look2.x - eye2.x, _map.height_at(look2.x, look2.y) + 2.2 - g, look2.y - eye2.y)
	_game.player.visible = false  # the camera stands where the player would, so Rama is not in front of it
	await _shot(shot_name, base, Vector3(0, 1.7, 0), look)
	_game.player.visible = true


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
