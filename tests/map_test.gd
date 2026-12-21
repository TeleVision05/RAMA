extends Node
## The player can find their way: a minimap that is always there with the objective's
## direction and distance, and a full map on M. Drives the real game and a real key.

var game: Game
var hud: HUD
var nav: NavCompass
var fails: Array[String] = []


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_run()


func _check(ok: bool, what: String) -> void:
	if not ok:
		fails.append(what)


func _frames(n: int) -> void:
	for i in range(n):
		await get_tree().process_frame


func _press(key: Key) -> void:
	for down in [true, false]:
		var e := InputEventKey.new()
		e.physical_keycode = key
		e.keycode = key
		e.pressed = down
		Input.parse_input_event(e)
		Input.flush_buffered_events()
		await _frames(2)


func _run() -> void:
	game = Game.new()
	add_child(game)
	await _frames(20)
	hud = game.hud as HUD
	nav = hud.compass as NavCompass if hud != null else null
	if nav == null or nav.minimap == null:
		fails.append("the game has no minimap on its HUD")
	else:
		_check_picture()
		await _check_minimap()
		await _check_full_map()
	for f in fails:
		print("  ! " + f)
	print("RESULT: %s" % ("PASS" if fails.is_empty() else "FAIL"))
	get_tree().quit(0 if fails.is_empty() else 1)


## The picture tells water, road and land apart, at places known to be each.
func _check_picture() -> void:
	var map: WorldMap = game.world.map
	var river: Vector2 = map.river_points()[map.river_points().size() / 2]
	_check(MapArt.colour_at(map, river) == MapArt.WATER, "the river is not drawn as water at %s" % river)
	var road := Vector2.INF
	for p in map.paths()[0]:
		if map.water_depth_at(p.x, p.y) <= 0.0 and map.path_at(p.x, p.y) > 0.3:
			road = p
			break
	_check(road != Vector2.INF and MapArt.colour_at(map, road) == MapArt.ROAD, "roads are not drawn")
	_check(nav.minimap.art != null, "the minimap has no picture of the world")


func _check_minimap() -> void:
	var mm := nav.minimap
	_check(mm.is_visible_in_tree(), "the minimap is not on screen during play")
	var at := Vector2(game.player.global_position.x, game.player.global_position.z)
	hud.set_objective_marker(Vector3(at.x + 60.0, 0.0, at.y), "")
	game.cam.yaw = 0.0  # looking north
	await _frames(60)
	var goal := mm.to_map(mm.objective)
	_check(goal.x > 20.0 and absf(goal.y) < 5.0, "facing north, an objective to the east should be on the right, got %s" % goal)
	_check(mm.distance_text().ends_with("60 m"), "objective distance reads '%s', expected 60 m" % mm.distance_text())
	game.cam.yaw = -PI * 0.5  # looking east
	await _frames(60)
	goal = mm.to_map(mm.objective)
	_check(goal.y < -20.0 and absf(goal.x) < 5.0, "facing the objective, it should be at the top, got %s" % goal)


func _check_full_map() -> void:
	var panel := nav.map_panel
	GameState.discover("shrine", "Chitrakuta")
	_check(not panel.visible, "the full map is open before M was pressed")
	await _press(KEY_M)
	_check(panel.visible and hud.top_panel() == panel, "M did not open the map")
	_check(get_tree().paused, "the game keeps running behind the open map")
	var names: Array = panel.places.map(func(p): return p.name)
	_check(names.has("Chitrakuta"), "a discovered place is missing from the map: %s" % [names])
	_check(not names.has("Lanka"), "an undiscovered place is on the map")
	_check(panel.objective != Vector2.INF, "the objective is missing from the full map")
	_check(panel.map_rect().has_point(panel.to_screen(panel.origin)), "Rama is drawn outside the map")
	game.player.facing_yaw = -PI * 0.5
	await _frames(3)
	_check(panel.facing.x > 0.9, "facing east, the player arrow points %s" % panel.facing)
	await _press(KEY_M)
	_check(not panel.visible and not get_tree().paused, "M did not close the map")
	await _press(KEY_M)
	await _press(KEY_ESCAPE)
	_check(not panel.visible and not hud.is_menu_open(), "Esc did not close the map")
