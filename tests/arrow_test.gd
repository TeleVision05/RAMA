extends Node3D
## Arrows fly point first, stick where they hit (ground, wall, enemy) and can be picked
## up again. A bare floor, a wall, a stand-in enemy and a stand-in player.

const TIP := 0.505  # metres from the origin to the point of Weapons.arrow()

var fails: Array[String] = []
var archer: Node3D


class Dummy:
	extends Node3D

	func take_damage(_a: float, _s: Node = null, _p: Vector3 = Vector3.ZERO, _c: bool = false) -> void:
		pass


func _ready() -> void:
	_run()


func _check(ok: bool, what: String) -> void:
	if not ok:
		fails.append(what)


func _steps(n: int) -> void:
	for i in range(n):
		await get_tree().physics_frame


func _slab(at: Vector3, size: Vector3) -> void:
	var body := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	shape.shape = box
	body.add_child(shape)
	add_child(body)
	body.global_position = at


func _shoot(from: Vector3, vel: Vector3) -> Arrow:
	return Arrow.spawn(self, from, vel, archer, 20.0, 1.0)


func _tip(a: Arrow) -> Vector3:
	return a.global_position - a.global_basis.z * TIP


func _run() -> void:
	_slab(Vector3(0, -0.5, 0), Vector3(400, 1, 400))
	_slab(Vector3(0, 3, -30), Vector3(10, 6, 1))
	archer = Node3D.new()
	archer.add_to_group("player")
	add_child(archer)
	archer.global_position = Vector3(100, 0, 100)
	await _steps(3)
	await _flight()
	await _sticking()
	await _enemy()
	await _collecting()
	for f in fails:
		print("  ! " + f)
	print("RESULT: %s" % ("PASS" if fails.is_empty() else "FAIL"))
	get_tree().quit(0 if fails.is_empty() else 1)


## Point first all along the arc, and nothing on it stands upright.
func _flight() -> void:
	var a := _shoot(Vector3(-40, 5, 0), Vector3(20, 14, 0))
	var worst := 1.0
	for i in range(90):
		await _steps(1)
		if a.stuck:
			break
		worst = minf(worst, (-a.global_basis.z).dot(a.velocity.normalized()))
	_check(worst > 0.995, "the nose leaves the flight path (alignment %.3f)" % worst)
	var meshes := a.find_children("*", "MeshInstance3D", true, false)
	for node in meshes:
		var m := (node as MeshInstance3D).material_override as BaseMaterial3D
		var upright := m != null and m.billboard_mode != BaseMaterial3D.BILLBOARD_DISABLED
		_check(not upright, "a part of the arrow is a billboard, which stands up whatever way it flies")
	a.queue_free()
	var up := _shoot(Vector3(-40, 2, 0), Vector3(0, 30, 0))
	await _steps(5)
	_check((-up.global_basis.z).dot(Vector3.UP) > 0.99, "a shot straight up does not point up")
	up.queue_free()


func _sticking() -> void:
	var dir := Vector3(1, -1, 0).normalized()
	var a := _shoot(Vector3(0, 4, 0), dir * 30.0)
	await _steps(40)
	_check(is_instance_valid(a) and a.stuck, "the arrow did not stick in the ground")
	_check(_tip(a).y < 0.0 and _tip(a).y > -0.2, "the point is not just in the ground: y=%.2f" % _tip(a).y)
	_check((-a.global_basis.z).dot(dir) > 0.95, "stuck in the ground at the wrong angle: %s" % -a.global_basis.z)
	var w := _shoot(Vector3(0, 2, -20), Vector3(0, 0, -50))
	await _steps(30)
	_check(w.stuck and absf(_tip(w).z + 29.5) < 0.2, "not stuck in the wall face: tip z=%.2f" % _tip(w).z)
	a.queue_free()
	w.queue_free()


func _enemy() -> void:
	var e := Dummy.new()
	e.add_to_group("enemy")
	add_child(e)
	e.global_position = Vector3(20, 0, 0)
	var a := _shoot(Vector3(20, 1.2, 8), Vector3(0, 1.0, -40))
	await _steps(30)
	_check(is_instance_valid(a) and a.stuck, "the arrow does not stay in the enemy it hit")
	if not is_instance_valid(a):
		return
	var before := a.global_position
	e.global_position += Vector3(3, 0, 2)
	await _steps(3)
	_check((a.global_position - before).distance_to(Vector3(3, 0, 2)) < 0.05, "the arrow does not move with the enemy")
	e.remove_from_group("enemy")  # what dying does
	await _steps(3)
	_check(a.global_position.y < 0.2, "a dead enemy's arrow hangs in the air at y=%.2f" % a.global_position.y)
	e.queue_free()
	await _steps(3)
	_check(is_instance_valid(a), "the arrow vanished with the body")
	a.queue_free()


func _collecting() -> void:
	var a := _shoot(Vector3(40, 3, 0), Vector3(0, -30, -10))
	await _steps(60)
	GameState.arrows = GameState.max_arrows
	archer.global_position = Vector3(a.global_position.x, 0, a.global_position.z)
	await _steps(5)
	_check(is_instance_valid(a), "an arrow was taken into a full quiver")
	GameState.arrows = GameState.max_arrows - 1
	var notes: Array = []
	EventBus.notify.connect(func(t: String, _b: String, _k: String): notes.append(t))
	await _steps(5)
	_check(not is_instance_valid(a), "walking over the arrow does not pick it up")
	_check(GameState.arrows == GameState.max_arrows, "the quiver did not gain the arrow")
	_check(notes.has("Arrow recovered"), "no note that the arrow was recovered")
	archer.global_position = Vector3(100, 0, 100)
	var b := _shoot(Vector3(40, 3, 0), Vector3(0, -30, -10))
	await _steps(20)
	EventBus.game_loaded.emit(0)
	await _steps(3)
	_check(not is_instance_valid(b), "a lying arrow survives loading a save")
