extends SceneTree
## Species studio sheet: every species on flat ground under the real sky, three FULL variants
## and one MID, one PNG per species in build/env_shots/species/. Contact-sheet them with
## python3 tools/assets/contact_sheet.py (or PIL). Not headless: it needs a renderer.
##   ~/tools/Godot.app/Contents/MacOS/Godot --path . --script tests/probes/flora_sheet.gd [-- only=<name>]

const OUT := "res://build/env_shots/species/%s.png"

var _cam: Camera3D
var _root: Node3D


func _init() -> void:
	var only := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("only="):
			only = a.substr(5)
	var root := get_root()
	root.size = Vector2i(900, 700)
	_root = Node3D.new()
	root.add_child(_root)
	var sky := SkySystem.new()
	_root.add_child(sky)
	var ground := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(400, 400)
	ground.mesh = pm
	ground.material_override = Mats.pbr("grass", 60.0)
	_root.add_child(ground)
	_cam = Camera3D.new()
	_cam.fov = 38.0
	_cam.far = 600.0
	root.add_child(_cam)
	_cam.current = true
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://build/env_shots/species"))
	await process_frame
	sky.paused = true
	sky.set_time(10.6)
	TreeBuilder.set_wind(Vector2(0.82, 0.57), 0.3, 1.0)
	for sp in range(TreeBuilder.SPECIES_COUNT):
		var nm: String = TreeBuilder.SPECIES_NAMES[sp]
		if (only != "" and nm != only) or sp == TreeBuilder.Species.ROCK or sp == TreeBuilder.Species.DEAD:
			continue
		await _species(sp, nm)
	quit()


func _species(sp: int, nm: String) -> void:
	var holder := Node3D.new()
	_root.add_child(holder)
	var ab := TreeBuilder.mesh(sp, 0, 0).get_aabb()
	var span := maxf(ab.size.x, ab.size.z) * 1.15 + 1.0
	var big := maxf(ab.size.y, span * 0.6)
	var lods := [0, 0, 0, 1]
	for i in range(4):
		var va: int = mini(i, 2)
		_spawn(holder, TreeBuilder.mesh(sp, va, lods[i]), Vector3((float(i) - 1.5) * span, 0, 0), float(i) * 0.37 + 0.2)
	var d: float = maxf(span * 3.0, big * 1.0) / (2.0 * tan(deg_to_rad(_cam.fov) * 0.5))
	_cam.global_position = Vector3(0, big * 0.42, d)
	_cam.look_at(Vector3(0, big * 0.4, 0), Vector3.UP)
	for i in range(10):
		await process_frame
	await RenderingServer.frame_post_draw
	get_root().get_texture().get_image().save_png(OUT % nm)
	print("[sheet] ", nm)
	holder.queue_free()


func _spawn(parent: Node3D, m: ArrayMesh, pos: Vector3, seedf: float) -> void:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = m
	mm.instance_count = 1
	mm.set_instance_transform(0, Transform3D(Basis(Vector3.UP, seedf * 4.0), pos))
	mm.set_instance_custom_data(0, Color(fmod(seedf * 3.7, 1.0), 1.0, fmod(seedf * 1.7, 1.0), 0.15))
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.custom_aabb = AABB(pos + Vector3(-30, -2, -30), Vector3(60, 60, 60))
	parent.add_child(mi)
