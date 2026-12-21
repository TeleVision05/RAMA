extends Node
## The minimap during play and the full map, as the player sees them.
##
##   Godot --embedded -d --audio-driver Dummy --fixed-fps 60 --path . \
##     res://scenes/map_shots.tscn -- --quiet-test


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_run()


func _shot(name: String) -> void:
	for i in range(40):
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("res://build/screenshots/%s.png" % name)
	print("shot " + name)


func _run() -> void:
	var game := Game.new()
	add_child(game)
	for i in range(5):
		await get_tree().process_frame
	DirAccess.make_dir_recursive_absolute("res://build/screenshots")
	for id in ["village", "ford", "shrine", "forest_camp", "fields"]:
		GameState.discover(id, str(QuestData.PLACES[id].name))
	await _shot("map_minimap")
	var hud := game.hud as HUD
	hud.open_panel((hud.compass as NavCompass).map_panel)
	await _shot("map_full")
	print("RESULT: PASS")
	get_tree().quit()
