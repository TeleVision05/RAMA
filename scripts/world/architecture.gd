class_name Arch
extends RefCounted
## The public face of the Vale's man-made things. Buildings and furniture are real
## models authored by tools/assets/props (timber, bamboo, thatch, brick: the world of
## the Bharhut and Sanchi reliefs) and loaded through PropLibrary; this class keeps the
## signatures the Settlement and the tests were written against.
##
## Conventions the old procedural builders had, kept so placement code did not change:
##   * a building's front (door, gate passage, shrine entrance) faces local +X, so the
##     model, which is authored front-to--Y, is turned a quarter turn here;
##   * the origin is at ground level, and anything with a buried footing carries it below 0;
##   * every builder takes a seed and varies the instance with it (variant, size).
##
## What is still procedural lives in ArchMisc and ArchMeshes.

const FRONT_TURN := PI * 0.5  # Blender -Y (front) -> Godot +Z; +90 degrees about Y -> +X

const HUTS_ROUND := ["hut_round", "hut_round_b"]
const HUTS_LONG := ["hut_long", "hut_long_b"]


static func rng(seed_i: int) -> RandomNumberGenerator:
	return ArchMats.rng(seed_i)


static func mat(key: String) -> Material:
	return ArchMats.mat(key)


## One prop in a named wrapper, with an optional quarter turn and a seeded size jitter.
## The jitter lives on the MODEL node, because Settlement rewrites the wrapper's own
## transform when it places a building.
static func _prop(prop_name: String, node_name: String, seed_i: int, turn: float = 0.0, jitter: float = 0.0) -> Node3D:
	var root := Node3D.new()
	root.name = node_name
	var m := PropLibrary.make(prop_name)
	if m == null:
		return root
	var s: float = 1.0 + (rng(seed_i + 77).randf_range(-jitter, jitter) if jitter > 0.0 else 0.0)
	m.transform = Transform3D(Basis(Vector3.UP, turn) * Basis.from_scale(Vector3.ONE * s), Vector3.ZERO)
	root.add_child(m)
	return root


## Any prop, turned like every building: its front (and open long side) faces local +X.
static func model(prop_name: String, jitter_seed: int = 0, jitter: float = 0.0) -> Node3D:
	return _prop(prop_name, prop_name, jitter_seed, FRONT_TURN, jitter)


static func _pick(names: Array, seed_i: int) -> String:
	for n in names:
		if not PropLibrary.has(n):
			return names[0]
	return names[rng(seed_i + 5).randi() % names.size()]


## Which model a hut seed gets: round and long houses mix roughly evenly.
static func hut_kind(seed_i: int) -> String:
	return "round" if rng(seed_i * 3 + 1).randf() < 0.5 else "long"


## Half-extents of the ground a hut seed occupies, front axis then side axis, in the
## wrapper's frame (front is local +X). Used to level and space buildings.
static func hut_extent(seed_i: int) -> Vector2:
	return Vector2(3.2, 3.2) if hut_kind(seed_i) == "round" else Vector2(3.4, 4.2)


static func hut(seed_i: int) -> Node3D:
	var pool: Array = HUTS_ROUND if hut_kind(seed_i) == "round" else HUTS_LONG
	return _prop(_pick(pool, seed_i), "Hut", seed_i, FRONT_TURN, 0.07)


static func granary(seed_i: int) -> Node3D:
	return _prop("granary", "Granary", seed_i, FRONT_TURN, 0.08)


static func well() -> Node3D:
	return _prop("well", "Well", 0, 0.0, 0.0)


## The sacred-tree shrine, the Vale's one place of worship on the knoll. `foundation`
## is kept for the old call; the model carries its own buried footing.
static func shrine(_foundation: float = 2.6) -> Node3D:
	return _prop("tree_shrine", "Shrine", 0, FRONT_TURN, 0.0)


## The same platform and railing with the middle left open, for a tree planted by the game.
static func shrine_open() -> Node3D:
	return _prop("tree_shrine_open", "ShrineOpen", 0, FRONT_TURN, 0.0)


## The hilltop chaitya: a timber and brick apsidal hall under a barrel-vaulted thatch roof,
## inside its railing, with a torana at the stair. Its facade faces local +X like the rest.
static func chaitya() -> Node3D:
	return _prop("apsidal_chaitya", "Chaitya", 0, FRONT_TURN, 0.0)


static func shrine_small(seed_i: int = 0) -> Node3D:
	return _prop(_pick(["shrine_small", "shrine_small_b"], seed_i), "WaysideShrine", seed_i, FRONT_TURN, 0.06)


static func gate(seed_i: int = 0) -> Node3D:
	return _prop("torana_gate", "Gate", seed_i, FRONT_TURN, 0.04)


static func parnashala(seed_i: int = 0) -> Node3D:
	return _prop("parnashala", "Parnashala", seed_i, FRONT_TURN, 0.04)


## Forest shelter of poles and leaf thatch.
static func lean_to(seed_i: int) -> Node3D:
	return _prop("lean_to", "LeanTo", seed_i, FRONT_TURN, 0.1)


static func cart(seed_i: int = 0) -> Node3D:
	return _prop("bullock_cart", "Cart", seed_i, 0.0, 0.05)


static func drying_rack(seed_i: int = 0) -> Node3D:
	return _prop("drying_rack", "DryingRack", seed_i, 0.0, 0.12)


static func market_stall(seed_i: int = 0) -> Node3D:
	return _prop("market_stall", "MarketStall", seed_i, FRONT_TURN, 0.05)


static func loom(seed_i: int = 0) -> Node3D:
	return _prop("loom", "Loom", seed_i, 0.0, 0.05)


static func quern(seed_i: int = 0) -> Node3D:
	return _prop("quern", "Quern", seed_i, 0.0, 0.1)


static func storage_jar(seed_i: int = 0) -> Node3D:
	return _prop("storage_jar", "StorageJar", seed_i, 0.0, 0.15)


static func kalasha(seed_i: int = 0) -> Node3D:
	return _prop("kalasha", "Kalasha", seed_i, 0.0, 0.1)


static func water_pot(seed_i: int = 0) -> Node3D:
	return _prop("pot_water", "Pot", seed_i, 0.0, 0.2)


static func basket(seed_i: int = 0) -> Node3D:
	return _prop("basket", "Basket", seed_i, 0.0, 0.2)


## Mesh sources for MultiMesh scatter: the model's own mesh, drawn many times.
static func water_pot_mesh(_seed_i: int) -> Mesh:
	return PropLibrary.baked_mesh("pot_water")


static func basket_mesh(_seed_i: int) -> Mesh:
	return PropLibrary.baked_mesh("basket")


## A standing lamp. `lit` adds a warm light, which is what makes the village read after dark.
static func oil_lamp(lit: bool = false) -> Node3D:
	var root := _prop("oil_lamp", "Lamp", 0, 0.0, 0.0)
	if lit:
		var l := OmniLight3D.new()
		l.light_color = Color(1.0, 0.68, 0.34)
		l.light_energy = 2.4
		l.omni_range = 6.5
		l.omni_attenuation = 1.6
		l.shadow_enabled = false
		l.position = Vector3(0, 1.15, 0)
		root.add_child(l)
	return root


## Wattle fence along a polyline of ground-level points: one model segment per edge,
## stretched to fit and turned to follow it. Points are world positions.
static func fence(points: Array, height: float = 1.15, seed_i: int = 0) -> Node3D:
	var root := Node3D.new()
	root.name = "Fence"
	for i in range(points.size() - 1):
		var a: Vector3 = points[i]
		var b: Vector3 = points[i + 1]
		var d: Vector3 = b - a
		var run := Vector2(d.x, d.z).length()
		if run < 0.3:
			continue
		var seg := PropLibrary.make("wattle_fence")
		if seg == null:
			return root
		var yaw: float = atan2(-d.z, d.x)
		var hs: float = height / 1.05 * rng(seed_i + i).randf_range(0.92, 1.08)
		seg.transform = Transform3D(Basis(Vector3.UP, yaw) * Basis.from_scale(Vector3(run / 2.4, hs, 1.0)), (a + b) * 0.5)
		root.add_child(seg)
	return root


## Timber trestle footbridge: a chain of flat 4 m deck bays that follow the camber, a
## trestle under every joint and a log-crib abutment at each end. Built along local +X,
## centred on the origin; the deck is walkable (one StaticBody3D box per bay).
static func bridge(length: float, camber: float = 1.25, pier_depth: float = 7.0) -> Node3D:
	var root := Node3D.new()
	root.name = "Bridge"
	var body := StaticBody3D.new()
	body.name = "BridgeDeck"
	body.collision_layer = 1  # the same layer as terrain, so the player simply stands on it
	body.collision_mask = 0
	root.add_child(body)
	var half: float = length * 0.5
	var n: int = maxi(2, int(round(length / 4.0)))
	var bay_len: float = length / float(n)
	for i in range(n):
		var x0: float = -half + bay_len * float(i)
		var x1: float = x0 + bay_len
		var y0: float = _camber_y(x0, half, camber)
		var y1: float = _camber_y(x1, half, camber)
		var pitch: float = atan2(y1 - y0, bay_len)
		var xf := Transform3D(Basis(Vector3.BACK, pitch), Vector3((x0 + x1) * 0.5, (y0 + y1) * 0.5, 0.0))
		var bay := PropLibrary.make("bridge_timber")
		if bay != null:
			bay.transform = (xf * Transform3D(Basis.from_scale(Vector3(bay_len / 4.0, 1.0, 1.0)), Vector3.ZERO))
			root.add_child(bay)
		_deck_box(body, xf, bay_len)
		if i > 0:
			var bent := PropLibrary.make("bridge_bent")
			if bent != null:
				bent.transform = Transform3D(Basis.from_scale(Vector3(1.0, pier_depth / 8.0, 1.0)), Vector3(x0, y0, 0.0))
				root.add_child(bent)
	for sgn in [-1.0, 1.0]:
		var ab := PropLibrary.make("bridge_abutment")
		if ab != null:
			ab.transform = Transform3D(Basis(Vector3.UP, 0.0 if sgn > 0.0 else PI), Vector3(sgn * (half + 1.0), 0.0, 0.0))
			root.add_child(ab)
	return root


static func _camber_y(x: float, half: float, camber: float) -> float:
	var u: float = clampf(x / half, -1.0, 1.0)
	return camber * (1.0 - u * u)


static func _deck_box(body: StaticBody3D, xf: Transform3D, bay_len: float) -> void:
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = Vector3(bay_len + 0.1, 0.3, 2.1)
	cs.shape = bs
	cs.transform = xf * Transform3D(Basis.IDENTITY, Vector3(0.0, -0.15, 0.0))
	body.add_child(cs)


# --- Still procedural: delegated so callers keep one entry point ----------------------
static func stone_steps(from: Vector3, to: Vector3, width: float = 3.0) -> Node3D:
	return ArchMisc.stone_steps(from, to, width)


static func bund(points: Array, base_w: float = 0.95, top_w: float = 0.45, height: float = 0.34) -> Node3D:
	return ArchMisc.bund(points, base_w, top_w, height)


static func washing_line(seed_i: int = 0, span: float = 4.5) -> Node3D:
	return ArchMisc.washing_line(seed_i, span)


static func firepit(seed_i: int = 0, tripod: bool = true) -> Node3D:
	return ArchMisc.firepit(seed_i, tripod)


## The rakshasa camp keeps its stretched-hide shelter; the leaf lean_to is the hermits'.
static func hide_lean_to(seed_i: int) -> Node3D:
	return ArchMeshes.hide_lean_to(seed_i)


static func stake_mesh(seed_i: int) -> ArrayMesh:
	return ArchMeshes.stake_mesh(seed_i)


static func bone_mesh(seed_i: int) -> ArrayMesh:
	return ArchMeshes.bone_mesh(seed_i)


static func milestone_mesh(seed_i: int) -> ArrayMesh:
	return ArchMeshes.milestone_mesh(seed_i)


static func flagstone_mesh(seed_i: int) -> ArrayMesh:
	return ArchMeshes.flagstone_mesh(seed_i)


static func stepping_stone_mesh(seed_i: int) -> ArrayMesh:
	return ArchMeshes.stepping_stone_mesh(seed_i)
