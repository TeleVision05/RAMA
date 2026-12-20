extends SceneTree
## Renders a model-mode ProcRig holding gear, to find how a weapon should sit in a grip.
##   Godot --path . --script tests/probes/cast_gear_probe.gd -- id=rama state=aim bow=0,0,0 sword=0,0,0 out=name
## state: idle | walk | run | aim | aimwalk | swing | sword. bow/sword are euler degrees
## applied to the weapon under the hand's Attach node.

var rig: ProcRig
var _state := "idle"
var bow: Node3D


func _arg(key: String, fallback: String) -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with(key + "="):
			return a.substr(key.length() + 1)
	return fallback


func _vec(s: String) -> Vector3:
	var p := s.split(",")
	return Vector3(deg_to_rad(float(p[0])), deg_to_rad(float(p[1])), deg_to_rad(float(p[2])))


func _initialize() -> void:
	_stage()
	rig = ProcRig.new()
	rig.configure({"model": _arg("id", "rama"), "seed": 3})
	root.add_child(rig)
	rig.build()
	_state = _arg("state", "idle")
	bow = Weapons.bow()
	rig.hand_attach["L"].add_child(bow)
	bow.rotation = _vec(_arg("bow", "0,0,0"))
	bow.position = _pos(_arg("bowpos", "0,0,0"))
	var sword := Weapons.sword()
	rig.hand_attach["R"].add_child(sword)
	sword.rotation = _vec(_arg("sword", "0,0,0"))
	sword.position = _pos(_arg("swordpos", "0,0,0"))
	bow.visible = _state != "sword" and _state != "swing"
	sword.visible = not bow.visible
	_run.call_deferred()


func _pos(s: String) -> Vector3:
	var p := s.split(",")
	return Vector3(float(p[0]), float(p[1]), float(p[2]))


func _stage() -> void:
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color(0.62, 0.66, 0.70)
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color(0.75, 0.75, 0.8)
	env.environment.ambient_light_energy = 0.6
	root.add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-48, 150, 0)
	root.add_child(sun)
	var ground := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(20, 20)
	ground.mesh = plane
	root.add_child(ground)
	var cam := Camera3D.new()
	cam.name = "ShowCam"
	cam.fov = 30.0
	root.add_child(cam)
	cam.current = true


func _st(frame: int) -> Dictionary:
	match _state:
		"walk":
			return {"speed": 1.1}
		"run":
			return {"speed": 5.1}
		"aim", "aimwalk":
			rig.aim_weight = 1.0
			rig.aim_dir = Vector3(0, 0.0, -1)
			return {"speed": 1.85 if _state == "aimwalk" else 0.0, "stance": "bow"}
		"swing":
			if frame % 90 == 5:
				rig.attack_swing = 0.05
			var f := frame % 90
			rig.attack_swing = clampf(float(f - 5) / 40.0, 0.0, 1.0) if f >= 5 and f < 45 else 0.0
			return {"speed": 0.0, "windup": 0.25, "stance": "sword"}
		"sword":
			return {"speed": 0.0, "stance": "sword"}
	return {"speed": 0.0}


func _run() -> void:
	var cam := root.get_node("ShowCam") as Camera3D
	var shots: Array = _arg("views", "front,side").split(",")
	var views := {
		"front": [Vector3(0, 1.3, -4.2), Vector3(0, 1.0, 0)],
		"side": [Vector3(4.2, 1.3, 0), Vector3(0, 1.0, 0)],
		"threeq": [Vector3(2.6, 1.6, -3.2), Vector3(0, 1.0, 0)],
		"back": [Vector3(0, 1.3, 4.2), Vector3(0, 1.0, 0)],
		"close": [Vector3(1.4, 1.5, -2.0), Vector3(0, 1.3, -0.4)],
	}
	var frame := 0
	var at := int(_arg("frame", "100"))
	var tag := _arg("out", "probe")
	for v: String in shots:
		cam.position = views[v][0]
		cam.look_at(views[v][1])
		while frame < at:
			rig.animate(1.0 / 60.0, _st(frame))
			if _arg("pose", "1") == "1":
				CastGear.pose_bow(rig, bow, rig.aim_weight, float(_arg("charge", "0")))
			frame += 1
			await process_frame
		for i in 3:
			await process_frame
		var img := root.get_viewport().get_texture().get_image()
		var path := ProjectSettings.globalize_path("res://build/integ_shots/%s_%s.png" % [tag, v])
		DirAccess.make_dir_recursive_absolute(path.get_base_dir())
		img.save_png(path)
		print("SHOT ", path)
		at += 0
	quit()
