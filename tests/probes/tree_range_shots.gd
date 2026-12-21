extends Node
## Trees at near, mid and far range, in the real game, from fixed cameras, so the same
## frame can be compared before and after a foliage change.
##
##   Godot --embedded -d --audio-driver Dummy --fixed-fps 60 --path . \
##     res://scenes/tree_range_shots.tscn -- --quiet-test --tag=before

## [name, ground position of the eye, ground position looked at, eye height, hour]
const SHOTS := [
	["near", Vector2(-214, -6), Vector2(-204, -2), 2.4, 13.0],
	["mid", Vector2(-66, 33), Vector2(-110, 0), 3.0, 11.0],
	["far", Vector2(104, -144), Vector2(-40, -20), 8.0, 11.0],
	["meadow", Vector2(-38, 10), Vector2(-150, -60), 5.0, 10.0],
	["village", Vector2(-114, 66), Vector2(-40, 130), 3.0, 9.0],
]


func _ready() -> void:
	_run()


func _tag() -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--tag="):
			return a.trim_prefix("--tag=")
	return "now"


func _run() -> void:
	var game := Game.new()
	add_child(game)
	await get_tree().process_frame
	await get_tree().process_frame
	game.world.sky.paused = true
	game.player.lock_input(true)
	var cam := Camera3D.new()
	cam.fov = 60.0
	cam.far = 900.0
	add_child(cam)
	var map: WorldMap = game.world.map
	var tag := _tag()
	DirAccess.make_dir_recursive_absolute("res://build/screenshots")
	for s in SHOTS:
		var eye: Vector2 = s[1]
		var at: Vector2 = s[2]
		var ground := Vector3(eye.x, map.height_at(eye.x, eye.y) + 0.15, eye.y)
		game.player.global_position = ground
		game.player.visible = false
		game.world.sky.set_time(float(s[4]))
		game.world.terrain.update_focus(ground, true)
		game.vegetation.update_focus(ground, true)
		var target := Vector3(at.x, map.height_at(at.x, at.y) + 4.0, at.y)
		cam.look_at_from_position(ground + Vector3.UP * float(s[3]), target, Vector3.UP)
		cam.current = true
		for i in range(40):
			game.player.velocity = Vector3.ZERO
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("res://build/screenshots/trees_%s_%s.png" % [tag, s[0]])
		print("shot %s %s" % [tag, s[0]])
	print("RESULT: PASS")
	get_tree().quit()
