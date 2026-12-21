extends Node
## An arrow seen from the side: in flight (frozen mid-air), and stuck in the ground.
##
##   Godot --embedded -d --audio-driver Dummy --fixed-fps 60 --path . \
##     res://scenes/arrow_shots.tscn -- --quiet-test --tag=after

const AT := Vector2(-114, 66)


func _ready() -> void:
	_run()


func _tag() -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--tag="):
			return a.trim_prefix("--tag=")
	return "now"


func _shot(name: String) -> void:
	for i in range(8):
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("res://build/screenshots/%s_%s.png" % [name, _tag()])
	print("shot " + name)


func _run() -> void:
	var game := Game.new()
	game.spawn_hud = false
	add_child(game)
	for i in range(40):
		await get_tree().process_frame
	var y: float = game.world.map.height_at(AT.x, AT.y)
	var from := Vector3(AT.x, y + 3.0, AT.y)
	var cam := Camera3D.new()
	cam.fov = 40.0
	add_child(cam)
	cam.current = true
	var a := Arrow.spawn(game, from, Vector3(24, 3, 0), game.player, 20.0, 1.0)
	a.world = game.world
	for i in range(4):
		await get_tree().physics_frame
	a.set_physics_process(false)
	cam.look_at_from_position(a.global_position + Vector3(0, 0.2, 3.2), a.global_position)
	await _shot("arrow_flight")
	var b := Arrow.spawn(game, from, Vector3(10, -12, 0), game.player, 20.0, 1.0)
	b.world = game.world
	for i in range(45):
		await get_tree().physics_frame
	cam.look_at_from_position(b.global_position + Vector3(0.4, 0.5, 1.8), b.global_position)
	await _shot("arrow_stuck")
	print("RESULT: PASS")
	get_tree().quit()
