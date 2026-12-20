extends Node
## Environment look check: boots the real Game and photographs fixed views of the
## natural world. Run: Godot --path . tests/probes/env_shots.tscn -- --out=before
## Every shot is a view + time of day; the same list is used before and after a change.

const SHOTS := [
	{"n": "01_village_edge", "p": Vector2(-126, 56), "yaw": 2.55, "pitch": -0.06, "h": 10.0},
	{"n": "02_deep_forest", "p": Vector2(-214, -6), "yaw": 0.60, "pitch": -0.02, "h": 11.0},
	{"n": "03_river_bank", "p": Vector2(-60, 46), "yaw": 2.20, "pitch": -0.06, "h": 9.0},
	{"n": "04_field_noon", "p": Vector2(-66, 33), "yaw": 1.35, "pitch": -0.04, "h": 12.5},
	{"n": "05_dusk", "p": Vector2(-90, 60), "yaw": 1.55, "pitch": -0.05, "h": 18.3},
	{"n": "05b_golden_hour", "p": Vector2(-90, 60), "yaw": 1.55, "pitch": -0.05, "h": 17.3},
	{"n": "06_shrine", "p": Vector2(120, -34), "yaw": -0.85, "pitch": 0.04, "h": 15.0},
	{"n": "07_ruins_badlands", "p": Vector2(-160, -128), "yaw": 0.45, "pitch": -0.03, "h": 14.0},
]

var _out := "after"


func _ready() -> void:
	var only := ""
	var extra := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			_out = a.substr(6)
		elif a.begins_with("--only="):
			only = a.substr(7)
		elif a.begins_with("--at="):
			extra = a.substr(5)  # x,z,yaw,pitch,h,name
	var shots: Array = []
	if extra != "":
		var f := extra.split(",")
		shots.append({"n": f[5], "p": Vector2(float(f[0]), float(f[1])), "yaw": float(f[2]), "pitch": float(f[3]), "h": float(f[4])})
	else:
		for s in SHOTS:
			if only == "" or String(s.n).contains(only):
				shots.append(s)
	_run(shots)


func _run(shots: Array) -> void:
	var game := Game.new()
	add_child(game)
	await get_tree().process_frame
	await get_tree().process_frame
	var p := game.player
	var cam := game.cam
	game.world.sky.paused = true
	p.lock_input(true)
	var dir := "res://build/env_shots/%s" % _out
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(dir))
	for s in shots:
		var gy: float = game.world.map.height_at(s.p.x, s.p.y)
		p.global_position = Vector3(s.p.x, gy + 0.15, s.p.y)
		p.velocity = Vector3.ZERO
		p.facing_yaw = s.yaw
		cam.yaw = s.yaw
		cam.pitch = s.pitch
		game.world.sky.set_time(s.h)
		game.world.terrain.update_focus(p.global_position, true)
		for i in range(3):
			for n in [game.vegetation, game.vfx, game.wildlife, game.water]:
				if n and n.has_method("update_focus"):
					n.update_focus(p.global_position)
			await get_tree().physics_frame
		for i in range(40):
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("%s/%s.png" % [dir, s.n])
		var st: Dictionary = game.vegetation.stats()
		print("shot %s tree_tris=%d grass_tris=%d by_lod=%s" % [s.n, st.tree_triangles, st.grass_triangles, str(st.by_lod)])
		if s.n.begins_with("01"):
			print("placed ", st.by_species)
	get_tree().quit()
