class_name SettlementSolids
extends RefCounted
## Collision descriptors for the settlement, derived from the baked meshes themselves so
## they cannot drift from what is drawn. Small props and anything low enough to step over
## are skipped, as are the shrine steps, which have to stay walkable.
##
## Two kinds of mesh become obstacles:
##   * `*_solid*`: a building's mass. At least 1.3 m tall (0.6 m if it says "solid") and
##     0.9 m across, so a thin rail or a low plinth is never a wall.
##   * `*_solid_wall*`: one run of wall, cut as its own mesh by the prop generator so a
##     doorway can stay open. Allowed to be thin (a 0.1 m bamboo wall) as long as it is a
##     person-high run, 1.0 m or more.

const NO_COLLIDE := [
	"pot",
	"basket",
	"lamp",
	"rack",
	"fence",
	"line",
	"step",
	"stair",
	"cart",
	"firepit",
	"bone",
	"stake",
	"marker",
	"milestone",
	"bund",
	"sheaf",
	"mat",
	"torana",
	"soft"  # the imported props name their non-structural meshes *_soft: thatch, rails, rope, decor
]
const WALL_TAG := "solid_wall"
const WALL_MIN_HEIGHT := 1.0
const WALL_MIN_THICKNESS := 0.08


static func collect(root: Node) -> Array:
	var out: Array = []
	_walk(root, out, {})
	return out


static func _excluded(nm: String) -> bool:
	for bad in NO_COLLIDE:
		if nm.contains(bad):
			return true
	return false


## Whether a mesh named `nm` with this world-scale size is an obstacle.
static func is_obstacle(nm: String, mesh_name: String, size: Vector3) -> bool:
	if _excluded(nm):
		return false
	if nm.contains(WALL_TAG):
		return (
			size.y >= WALL_MIN_HEIGHT
			and maxf(size.x, size.z) >= 0.3
			and minf(size.x, size.z) >= WALL_MIN_THICKNESS
		)
	# A prop mesh that names itself *_solid (a well's brick parapet) is an obstacle from 0.6 m.
	var min_h: float = 0.6 if mesh_name.contains("solid") else 1.3
	return size.y >= min_h and minf(size.x, size.z) >= 0.9


static func _walk(n: Node, out: Array, seen: Dictionary) -> void:
	for c in n.get_children():
		if c is MeshInstance3D and (c as MeshInstance3D).mesh != null:
			_add_mesh(c as MeshInstance3D, String(n.name), out, seen)
		if c.get_child_count() > 0:
			_walk(c, out, seen)


static func _add_mesh(
	mi: MeshInstance3D, parent_name: String, out: Array, seen: Dictionary
) -> void:
	var nm := (mi.name + " " + parent_name).to_lower()
	var ab := mi.get_aabb()
	var size: Vector3 = ab.size * mi.global_transform.basis.get_scale()
	if not is_obstacle(nm, mi.name.to_lower(), size):
		return
	var centre: Vector3 = mi.global_transform * (ab.position + ab.size * 0.5)
	# One building is several *_solid meshes (one per material) whose bounds are
	# near-identical; a single body is enough and the body pool is finite.
	var cell := Vector3i(roundi(centre.x * 10.0), roundi(centre.y * 5.0), roundi(centre.z * 10.0))
	var key := "%s|%d|%d" % [cell, roundi(size.x * 5.0), roundi(size.z * 5.0)]
	if seen.has(key):
		return
	seen[key] = true
	# The box keeps the mesh's full local footprint and turns with the building
	# (SolidStreamer applies the basis), so a rotated hut blocks only its own ground.
	out.append({"pos": centre, "box": size, "basis": mi.global_transform.basis.orthonormalized()})
