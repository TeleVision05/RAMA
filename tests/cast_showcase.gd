extends SceneTree
## Visual check of the cast: stands a row of characters on a stage, each playing a clip,
## and writes screenshots to build/cast_shots/. Not part of the pass/fail suite.
##
##   Godot --path . --script tests/cast_showcase.gd -- [ids=rama,sita,...] [clips=idle,walk,...]

const DEFAULT_IDS := "rama,lakshmana,sita,hanuman,ravana,vishvamitra,villager_m,rakshasa"
const DEFAULT_CLIPS := "idle,walk,talk,run,sword_idle,sit,harvest,melee_slash"
const SPACING := 1.5

var _models: Array[HumanoidModel] = []


func _initialize() -> void:
	var ids := _arg("ids", DEFAULT_IDS).split(",")
	var clips := _arg("clips", DEFAULT_CLIPS).split(",")
	_build_stage(ids.size())
	for i in ids.size():
		var model := HumanoidModel.build(ids[i])
		if model == null:
			print("MISSING ", ids[i])
			continue
		root.add_child(model)
		model.position = Vector3((float(i) - float(ids.size() - 1) * 0.5) * SPACING, 0, 0)
		model.play(clips[i % clips.size()])
		if clips[i % clips.size()].begins_with("bow") or clips[i % clips.size()].begins_with("sword"):
			model.set_grip("L", true)
			model.set_grip("R", true)
		_models.append(model)
	_shoot.call_deferred(ids.size())


func _arg(key: String, fallback: String) -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with(key + "="):
			return a.substr(key.length() + 1)
	return fallback


func _build_stage(count: int) -> void:
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color(0.62, 0.66, 0.70)
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color(0.70, 0.72, 0.78)
	env.environment.ambient_light_energy = 0.55
	env.environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	root.add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-48, 150, 0)
	sun.light_energy = 1.25
	sun.shadow_enabled = true
	root.add_child(sun)
	var ground := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(float(count) * SPACING + 8.0, 12.0)
	ground.mesh = plane
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.42, 0.38, 0.30)
	mat.roughness = 1.0
	ground.material_override = mat
	root.add_child(ground)
	var cam := Camera3D.new()
	cam.name = "ShowCam"
	cam.fov = 32.0
	root.add_child(cam)
	cam.current = true


func _shoot(count: int) -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://build/cast_shots"))
	var cam := root.get_node("ShowCam") as Camera3D
	var width: float = float(count) * SPACING
	var views := {
		"front": [Vector3(0, 1.25, width * 1.05 + 3.2), Vector3(0, 0.95, 0)],
		"three_quarter": [Vector3(width * 0.55, 1.6, width * 0.80 + 2.6), Vector3(0, 0.95, 0)],
		"back": [Vector3(0, 1.4, -(width * 1.05 + 3.2)), Vector3(0, 0.95, 0)],
	}
	for i in 40:
		await process_frame
	for view: String in views:
		cam.position = views[view][0]
		cam.look_at(views[view][1])
		for i in 6:
			await process_frame
		var img := root.get_viewport().get_texture().get_image()
		img.save_png("res://build/cast_shots/%s.png" % view)
		print("SHOT build/cast_shots/%s.png" % view)
	var first := _models[0] if not _models.is_empty() else null
	if first != null:
		print("CLIPS ", first.anim_player.get_animation_list().size(), " springs=", first.springs != null)
	quit()
