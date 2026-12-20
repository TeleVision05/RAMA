class_name CastGear
extends RefCounted
## Weapons in the hands of a model-mode rig. The grip nodes (`hand_attach[side]`) are
## already in the closed fist: +Y runs along the held shaft toward the thumb side.
## A sword or staff in that frame sits as a person holds it; a bow is held upright with
## its string toward the archer, which the aiming pose only gives it if it is turned.

const STRING_REST_Z := -0.14  # Weapons.bow() puts the string on its tips, -Z of the belly
const STRING_MAX_PULL := 1.30
const TIP_Y := 0.78  # half the stave, where Weapons.bow() nocks the string


## Put a bow (and optionally a sword) in the hands of `rig`. Returns {"bow", "sword"}.
static func arm_player(rig: Node3D) -> Dictionary:
	var bow := Weapons.bow()
	(rig.get("hand_attach")["L"] as Node3D).add_child(bow)
	var sword := Weapons.sword()
	(rig.get("hand_attach")["R"] as Node3D).add_child(sword)
	# The fist closes round the sword's grip, which sits just below its guard.
	sword.position = Vector3(0, 0.045, 0)
	sword.visible = false
	return {"bow": bow, "sword": sword}


## A bow on an archer: same grip, thicker stave so it reads at distance.
static func arm_archer(rig: Node3D, scale_f: float) -> Node3D:
	var bow := Weapons.bow(scale_f)
	bow.scale = Vector3(scale_f * 1.45, scale_f, scale_f * 1.45)
	(rig.get("hand_attach")["L"] as Node3D).add_child(bow)
	return bow


## A held weapon with its blade out of the thumb side of the fist.
static func arm_blade(rig: Node3D, blade: Node3D) -> void:
	(rig.get("hand_attach")["R"] as Node3D).add_child(blade)
	blade.position = Vector3(0, 0.045, 0)


## Each frame while a bow is in the left hand. `aim_w` is the rig's aim weight (0..1),
## `charge` how far it is drawn (0..1). With the bow up it is turned to stand upright, its
## belly toward the target, and the string is pulled to the drawing hand.
static func pose_bow(rig: Node3D, bow: Node3D, aim_w: float, charge: float) -> void:
	if bow == null or not bow.visible:
		return
	var parent := bow.get_parent() as Node3D
	# Carried: the stave upright, leaning a little forward, belly forward, so the bow
	# hangs from the fist the way a person holds it between shots.
	var fwd: Vector3 = -rig.global_basis.z
	var stave: Vector3 = (Vector3.UP * 0.94 + fwd * 0.34).normalized()
	var belly: Vector3 = (fwd - stave * fwd.dot(stave)).normalized()
	var out := Basis(stave.cross(belly).normalized(), stave, belly).orthonormalized()
	if aim_w > 0.02:
		var f: Vector3 = (rig.get("aim_dir") as Vector3).normalized()
		var right: Vector3 = f.cross(Vector3.UP)
		if right.length_squared() > 0.001:
			right = right.normalized()
			var up: Vector3 = right.cross(f).normalized()
			var aimed := Basis(up.cross(f).normalized(), up, f).orthonormalized()
			out = out.slerp(aimed, clampf(aim_w, 0.0, 1.0))
	bow.global_basis = out * Basis.from_scale(parent.global_basis.get_scale() * bow.scale)
	_pull_string(rig, bow, charge)


static func _pull_string(rig: Node3D, bow: Node3D, charge: float) -> void:
	var rest := bow.get_node_or_null("String") as Node3D
	if rest == null:
		return
	var upper := bow.get_node_or_null("StringUpper") as MeshInstance3D
	if upper == null:
		upper = _string_segment(bow, "StringUpper", rest)
		_string_segment(bow, "StringLower", rest)
	var lower := bow.get_node("StringLower") as MeshInstance3D
	var nock := Vector3(0, 0, STRING_REST_Z)
	var holds: Variant = rig.get("hand_attach")
	var draw: Node3D = (holds["R"] as Node3D) if holds is Dictionary else null
	if draw != null and charge > 0.02:
		var local: Vector3 = bow.global_transform.affine_inverse() * draw.global_position
		var pulled := clampf(local.z, STRING_REST_Z - STRING_MAX_PULL, STRING_REST_Z)
		nock.z = lerpf(STRING_REST_Z, pulled, clampf(charge * 4.0, 0.0, 1.0))
	var tip := TIP_Y
	_span(upper, Vector3(0, tip, STRING_REST_Z), nock)
	_span(lower, Vector3(0, -tip, STRING_REST_Z), nock)


## The bow's own string is one straight tube; a drawn bow needs it bent at the nock, so
## it is swapped for two thin cylinders that are re-aimed each frame.
static func _string_segment(bow: Node3D, seg_name: String, rest: Node3D) -> MeshInstance3D:
	rest.visible = false
	var mi := MeshInstance3D.new()
	mi.name = seg_name
	var cyl := CylinderMesh.new()
	cyl.top_radius = 0.0022
	cyl.bottom_radius = 0.0022
	cyl.height = 1.0
	cyl.radial_segments = 4
	cyl.rings = 1
	mi.mesh = cyl
	var src := (rest.get_child(0) if rest.get_child_count() > 0 else rest) as MeshInstance3D
	mi.material_override = src.material_override
	bow.add_child(mi)
	return mi


static func _span(mi: MeshInstance3D, a: Vector3, b: Vector3) -> void:
	var d := b - a
	var len := d.length()
	if len < 0.001:
		return
	var y := d / len
	var x := y.cross(Vector3.RIGHT if absf(y.x) < 0.9 else Vector3.UP).normalized()
	var z := x.cross(y)
	mi.transform = Transform3D(Basis(x, y * len, z), (a + b) * 0.5)
