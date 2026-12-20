class_name Settlement
extends Node3D
## Every man-made place in the Vale: Panchavati village, the shrine on its knoll, the
## ruins, the rakshasa camp, the paddy fields, and the wayside furniture that makes the
## roads feel travelled.
##
## Placement rules, without exception:
##   * Ground height comes from WorldMap.height_at. Nothing here invents a height.
##   * Buildings are LEVELLED (they never tilt) and are sunk to the LOWEST ground under
##     their footprint, so a building can be neither afloat nor half-buried. Small
##     buildings with a deep buried plinth take a `bias` that lifts them back toward the
##     high side of the footprint - see _place_level.
##   * Loose props are aligned to the local ground normal, partially, the way a dropped
##     pot settles rather than sticking out perpendicular to a slope.
##   * Every scatter is driven by one seeded RNG, so the village is the same village on
##     every run.

const VILLAGE_SEED: int = 0x50414E43  # "PANC"

# Composed places. These are hand-chosen against the baked heightfield: the village
# square sits on the flat river terrace, the temple on the level lobe of the knoll
# plateau clear of the road cut that climbs to it.
const SQUARE := Vector2(-123.0, 55.0)  # open ground: banyan and well
const SQUARE_CLEAR: float = 11.0
const TEMPLE := Vector2(154.0, -78.5)  # temple plinth centre, faces east
const TEMPLE_HX: float = 8.4
const TEMPLE_HZ: float = 6.9
const KNOLL_STAIR_A := Vector2(159.6, -66.2)  # foot, in the road cut
const KNOLL_STAIR_B := Vector2(166.0, -66.2)  # head, on the plateau

var map: WorldMap
var _rng: RandomNumberGenerator
var _poi: Array = []
var _village: VillageBuilder
## The story's sets (hermitages, the bow hall, Guha's ford...), kept so tests can audit them.
## Untyped on purpose: StorySets reads the quests and the cast, which need the autoloads, so a
## bare SceneTree script (which has none) must still be able to compile Settlement.
var story_sets


# ---------------------------------------------------------------------------
func setup(world_map: WorldMap) -> void:
	map = world_map
	_rng = RandomNumberGenerator.new()
	_rng.seed = VILLAGE_SEED
	var t0 := Time.get_ticks_msec()
	_village = VillageBuilder.new(self)
	_village.build_village()
	VillageBuilder.new(self).build_shrine()
	SettlementRuins.new(self).build()
	SettlementCamp.new(self).build()
	var land := SettlementFields.new(self)
	land.build_fields()
	land.build_wayside()
	SettlementFord.new(self).build()
	var sets_script: GDScript = load("res://scripts/world/story_sets.gd")
	if sets_script != null and sets_script.can_instantiate():
		story_sets = sets_script.new(self, _village)
		story_sets.build()
	else:
		push_warning("Settlement: story sets need the autoloads; skipped")
	print(
		(
			"[settlement] built %d nodes in %d ms, %d POI"
			% [get_child_count(), Time.get_ticks_msec() - t0, _poi.size()]
		)
	)


func points_of_interest() -> Array:
	return _poi


## Collision descriptors for anything the player should not walk through, derived from
## the baked meshes themselves so it cannot drift from what is drawn (see SettlementSolids).
func solid_colliders() -> Array:
	return SettlementSolids.collect(self)


# ---------------------------------------------------------------------------
# Ground queries
# ---------------------------------------------------------------------------
func _g(x: float, z: float) -> Vector3:
	return Vector3(x, map.height_at(x, z), z)


func _gv(p: Vector2) -> Vector3:
	return Vector3(p.x, map.height_at(p.x, p.y), p.y)


## Lowest / highest ground under a rectangular footprint, sampled on a grid.
func _extent(c: Vector2, hx: float, hz: float, yaw: float = 0.0) -> Vector2:
	var lo: float = 1.0e9
	var hi: float = -1.0e9
	var cs: float = cos(yaw)
	var sn: float = sin(yaw)
	for j in range(5):
		for i in range(5):
			var lx: float = lerpf(-hx, hx, float(i) / 4.0)
			var lz: float = lerpf(-hz, hz, float(j) / 4.0)
			var wx: float = c.x + lx * cs - lz * sn
			var wz: float = c.y + lx * sn + lz * cs
			var h: float = map.height_at(wx, wz)
			lo = minf(lo, h)
			hi = maxf(hi, h)
	return Vector2(lo, hi)


## Level a building: upright, sunk to the lowest ground it stands on.
##
## `bias` lifts it back toward the HIGHEST ground under the footprint, and `skirt` is how
## far the building's own buried apron reaches below its origin, which caps the lift so
## no daylight can ever appear on the downhill side. Sitting on the lowest ground is the
## safe default for anything with a tall wall, but for a small object on a slope it
## buries the uphill half: a wayside shrine 2.6 m across on a 0.4 m grade had the lamp on
## its own plinth 6 cm under the dirt. bias 0.0 is exactly the old behaviour.
func _place_level(
	n: Node3D,
	p: Vector2,
	yaw: float,
	hx: float,
	hz: float,
	sink: float = 0.10,
	bias: float = 0.0,
	skirt: float = 0.0
) -> Node3D:
	var e := _extent(p, hx, hz, yaw)
	var lift: float = clampf((e.y - e.x) * bias, 0.0, maxf(skirt - 0.15, 0.0))
	n.transform = Transform3D(Basis(Vector3.UP, yaw), Vector3(p.x, e.x + lift - sink, p.y))
	add_child(n)
	return n


## Loose prop: sits on the ground and leans partway toward the surface normal.
func _prop_xform(p: Vector2, yaw: float, tilt: float = 0.55, y_off: float = 0.0) -> Transform3D:
	var nrm: Vector3 = map.normal_at(p.x, p.y)
	var up: Vector3 = Vector3.UP.lerp(nrm, tilt).normalized()
	var fwd := Vector3(cos(yaw), 0.0, -sin(yaw))
	var right: Vector3 = up.cross(fwd)
	if right.length_squared() < 1e-6:
		right = Vector3.RIGHT
	right = right.normalized()
	var f2: Vector3 = right.cross(up).normalized()
	return Transform3D(Basis(right, up, -f2), Vector3(p.x, map.height_at(p.x, p.y) + y_off, p.y))


## A scattered instance. Same grounding as _prop_xform, plus a per-instance size.
##
## Every MultiMesh here draws ONE source mesh, so without this the fifty-two rubble
## blocks in the ruins are literally the same stone stamped fifty-two times and read as
## sugar cubes laid out on the grass. Every source mesh is modelled with its base at or
## below y = 0 and its buried part below that, so scaling it cannot lift it off the
## ground. The scale is slightly anisotropic: uniform scaling still reads as one object
## at different distances.
func _scatter_xform(
	p: Vector2, yaw: float, tilt: float, y_off: float, lo: float, hi: float
) -> Transform3D:
	var t := _prop_xform(p, yaw, tilt, y_off)
	var sc: float = _rng.randf_range(lo, hi)
	t.basis = (
		t.basis
		* Basis.from_scale(
			Vector3(
				sc * _rng.randf_range(0.90, 1.12),
				sc * _rng.randf_range(0.86, 1.15),
				sc * _rng.randf_range(0.90, 1.12)
			)
		)
	)
	return t


## Tip a grounded transform away from vertical, `ang` radians in the compass direction
## `towards`. Used to drive palisade stakes in leaning outward from the fire; a ring of
## dead-vertical poles reads as a garden trellis.
static func _lean(t: Transform3D, towards: Vector2, ang: float) -> Transform3D:
	var out := Vector3(towards.x, 0.0, towards.y)
	if out.length_squared() < 1e-8:
		return t
	var axis: Vector3 = Vector3.UP.cross(out.normalized())
	if axis.length_squared() < 1e-8:
		return t
	t.basis = Basis(axis.normalized(), ang) * t.basis
	return t


func _place_prop(
	n: Node3D, p: Vector2, yaw: float, tilt: float = 0.55, y_off: float = 0.0
) -> Node3D:
	n.transform = _prop_xform(p, yaw, tilt, y_off)
	add_child(n)
	return n


static func _yaw_to(from: Vector2, to: Vector2) -> float:
	var d: Vector2 = to - from
	if d.length_squared() < 1e-8:
		return 0.0
	d = d.normalized()
	return atan2(-d.y, d.x)


## MultiMesh with a real custom AABB and a visibility range, as the budget demands.
func _mm(
	nm: String, mesh: Mesh, xforms: Array, vis_end: float = 0.0, shadows: bool = true
) -> MultiMeshInstance3D:
	var mmi := MultiMeshInstance3D.new()
	mmi.name = nm
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = mesh
	mm.instance_count = xforms.size()
	var mesh_aabb: AABB = mesh.get_aabb()
	var total := AABB()
	for i in range(xforms.size()):
		var t: Transform3D = xforms[i]
		mm.set_instance_transform(i, t)
		var a: AABB = t * mesh_aabb
		total = a if i == 0 else total.merge(a)
	mmi.multimesh = mm
	mmi.custom_aabb = total.grow(0.5)
	if vis_end > 0.0:
		mmi.visibility_range_end = vis_end
		mmi.visibility_range_end_margin = vis_end * 0.15
		mmi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
	if not shadows:
		mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mmi)
	return mmi


func _vis(n: Node3D, end_dist: float) -> void:
	if n is GeometryInstance3D:
		n.visibility_range_end = end_dist
		n.visibility_range_end_margin = end_dist * 0.15
		n.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
	for c in n.get_children():
		if c is Node3D:
			_vis(c, end_dist)


## Dense samples along every road, with the direction of travel.
func _road_samples(spacing: float) -> Array:
	var out: Array = []
	for poly in map.paths():
		var pts: Array = poly
		for i in range(pts.size() - 1):
			var a: Vector2 = pts[i]
			var b: Vector2 = pts[i + 1]
			var d: float = a.distance_to(b)
			var n: int = maxi(1, int(d / spacing))
			for s in range(n):
				var t: float = float(s) / float(n)
				out.append({"p": a.lerp(b, t), "dir": (b - a).normalized()})
	return out
