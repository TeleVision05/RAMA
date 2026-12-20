class_name StoryPlan
extends RefCounted
## Where each story set stands. Worked out from the WorldMap alone (ground, roads, water, a
## few fixed story points), with no autoload, so that the forest and the village, which are
## built before the sets, can keep clear of the sets' ground: no tree grows through a
## hermitage and no hut is built on Janaka's hall. Cached on the map.
##
## An entry is {id, centre, radius, ok}. `ok` is false when no ground was good enough; the
## set is then reported as not built instead of being forced onto a slope.

const META := "story_plan"
const VIGIL_AT := Vector2(-150.0, 22.0)  # BalaData.VIGIL_AT
const BOW_AT := Vector2(-108.0, 38.0)  # BalaData.BOW_AT
const RISHYA := Vector2(-280.0, 90.0)  # KishkindhaData.RISHYA
const LANKA := Vector2(214.0, 178.0)  # the badlands, where the siege is played
## Story points a set must not sit on (the sets themselves are placed round these).
const POINTS := [
	Vector2(-136.0, 32.0),
	Vector2(-172.0, 12.0),
	Vector2(-176.0, 20.0),
	Vector2(-196.0, -34.0),
	Vector2(-290.0, 96.0),
	Vector2(-317.0, 123.0),  # Shabari's post
	Vector2(-266.0, 98.0),  # Sugriva's
	Vector2(-24.0, 14.0),  # Guha's
	Vector2(-42.0, 18.0),  # Vibhishana's
	Vector2(-86.0, 20.0),  # Vasishtha's
	Vector2(-68.0, 16.0),  # the setu objective
]

# id, target, radius, options (see _site_ok). Tried in this order; later sets keep off earlier ones.
const TABLE := [
	[
		"siddhashrama",
		VIGIL_AT,
		11.0,
		{"min_d": 9.0, "max_d": 70.0, "pref": 3.4, "river": 6.0, "slope": 0.26, "rise": 0.9}
	],
	[
		"mithila",
		BOW_AT,
		12.0,
		{"min_d": 8.0, "max_d": 44.0, "pref": 0.4, "river": 12.0, "rise": 0.7}
	],
	[
		"ayodhya",
		Vector2(-120.0, 44.0),
		22.0,
		{"min_d": 24.0, "max_d": 110.0, "pref": 2.4, "river": 12.0, "rise": 0.9}
	],
	[
		"shabari",
		Vector2(-317.0, 123.0),
		7.0,
		{"min_d": 9.0, "max_d": 34.0, "pref": 1.0, "river": 8.0, "rise": 0.7}
	],
	[
		"rishyamukha",
		RISHYA,
		9.0,
		{"min_d": 8.0, "max_d": 44.0, "pref": 5.0, "river": 5.0, "slope": 0.3, "rise": 1.2}
	],
	[
		"lanka_garden",
		LANKA,
		9.0,
		{"min_d": 12.0, "max_d": 130.0, "pref": 3.6, "river": 3.0, "slope": 0.4, "rise": 2.0}
	],
	[
		"lanka_pavilion",
		LANKA,
		10.0,
		{"min_d": 16.0, "max_d": 130.0, "pref": 0.4, "river": 3.0, "slope": 0.4, "rise": 2.0}
	],
]


## id -> {centre: Vector2, radius: float, ok: bool}. `bank` entries (Guha's landing, the
## shore) also carry water_dir and, for the shore, dir (along the causeway).
static func sites(map: WorldMap) -> Dictionary:
	if map.has_meta(META):
		return map.get_meta(META)
	var out: Dictionary = {}
	for row in TABLE:
		var c: Vector2 = _find(map, out, row[1], float(row[2]), row[3])
		out[row[0]] = {"centre": c, "radius": float(row[2]), "ok": c != Vector2.INF}
	_banks(map, out)
	map.set_meta(META, out)
	return out


## Every planned disc as [centre, radius], for the forest and the village to avoid.
static func discs(map: WorldMap) -> Array:
	var out: Array = []
	var all: Dictionary = sites(map)
	for id in all:
		var e: Dictionary = all[id]
		if e.ok:
			out.append([e.centre, e.radius])
	return out


static func _claimed(plan: Dictionary, p: Vector2, r: float) -> bool:
	for id in plan:
		var e: Dictionary = plan[id]
		if e.ok and p.distance_to(e.centre) < float(e.radius) + r * 0.9:
			return true
	return false


static func _find(
	map: WorldMap, plan: Dictionary, target: Vector2, r: float, o: Dictionary
) -> Vector2:
	var d: float = float(o.get("min_d", 0.0))
	var max_d: float = float(o.get("max_d", 40.0))
	var pref: float = float(o.get("pref", 0.0))
	var ring := 0
	while d <= max_d:
		var n: int = maxi(12, int(TAU * maxf(d, 3.0) / 2.5))
		for k in range(n):
			var a: float = pref + TAU * float(k) / float(n) + float(ring) * 0.37
			var p: Vector2 = target + Vector2(cos(a), sin(a)) * d
			if _site_ok(map, plan, p, r, o):
				return p
		d += 1.5
		ring += 1
	return Vector2.INF


static func _site_ok(map: WorldMap, plan: Dictionary, p: Vector2, r: float, o: Dictionary) -> bool:
	if (
		not map.in_bounds(p.x, p.y)
		or p.distance_to(VillageBuilder.SPAWN_HINT) < VillageBuilder.SPAWN_CLEAR + r
	):
		return false
	if p.distance_to(VillageBuilder.BANYAN) < VillageBuilder.BANYAN_CLEAR + r * 0.5:
		return false
	if (
		map.slope_at(p.x, p.y) > float(o.get("slope", 0.2))
		or map.path_dist(p) < minf(r * 0.5, 9.0) + 2.0
	):
		return false
	if (
		map.water_depth_at(p.x, p.y) > 0.0
		or map.river_dist(p) < float(o.get("river", 14.0)) + r * 0.3
	):
		return false
	if _claimed(plan, p, r) or p.distance_to(WorldMap.P_SHRINE) < r + 14.0:
		return false
	for q in POINTS:
		if p.distance_to(q) < r * 0.8 + 3.0:
			return false
	for q in VillageBuilder.RESERVED:
		if p.distance_to(Vector2(q[0], q[1])) < r * 0.8 + 3.0:
			return false
	for q in _gather_points():
		if p.distance_to(q) < r * 0.8 + 3.0:
			return false
	return rise(map, p, r * 0.7) <= float(o.get("rise", 0.6))


## The forest-day gather spots. StoryDirector needs the autoloads, so it is read through
## load(): with them missing (a bare SceneTree script) there are none to avoid.
static func _gather_points() -> Array:
	var sd: GDScript = load("res://scripts/story/story_director.gd")
	if sd == null or not sd.can_instantiate():
		return []
	var consts: Dictionary = sd.get_script_constant_map()
	var out: Array = []
	for sp in consts.get("SPOTS", []):
		out.append(consts.get("GATHER_AT", Vector2.ZERO) + (sp[1] as Vector2))
	return out


## Highest minus lowest ground under a square of half-side `h` centred on p.
static func rise(map: WorldMap, p: Vector2, h: float) -> float:
	var lo := 1.0e9
	var hi := -1.0e9
	for j in range(5):
		for i in range(5):
			var g: float = map.height_at(
				p.x + lerpf(-h, h, float(i) / 4.0), p.y + lerpf(-h, h, float(j) / 4.0)
			)
			lo = minf(lo, g)
			hi = maxf(hi, g)
	return hi - lo


# ---------------------------------------------------------------------------
# Water's edge: Guha's landing and the shore of the setu
# ---------------------------------------------------------------------------
static func _banks(map: WorldMap, out: Dictionary) -> void:
	var guha: Vector2 = WorldMap.P_FORD + Vector2(10.0, 6.0)
	var b: Dictionary = bank_site(map, out, guha, {"min_d": 6.0, "max_d": 46.0, "gap": 4.0})
	if b.is_empty():
		out["guha"] = {"centre": Vector2.INF, "radius": 9.0, "ok": false}
	else:
		out["guha"] = {"centre": b.at, "radius": 9.0, "ok": true, "water_dir": b.water_dir}
	out["shore"] = _shore(map, out)


## Open ground along a bank: dry, with water a few metres off in some direction.
static func bank_site(
	map: WorldMap, plan: Dictionary, target: Vector2, o: Dictionary
) -> Dictionary:
	var d: float = float(o.get("min_d", 0.0))
	while d <= float(o.get("max_d", 40.0)):
		var n: int = maxi(12, int(TAU * maxf(d, 3.0) / 2.0))
		for k in range(n):
			var a: float = TAU * float(k) / float(n)
			var p: Vector2 = target + Vector2(cos(a), sin(a)) * d
			var res: Dictionary = _bank_at(map, plan, p, float(o.get("gap", 3.0)))
			if not res.is_empty():
				return res
		d += 2.0
	return {}


static func _bank_at(map: WorldMap, plan: Dictionary, p: Vector2, gap: float) -> Dictionary:
	if (
		not map.in_bounds(p.x, p.y)
		or map.water_depth_at(p.x, p.y) > 0.0
		or map.slope_at(p.x, p.y) > 0.22
	):
		return {}
	if (
		p.distance_to(VillageBuilder.SPAWN_HINT) < VillageBuilder.SPAWN_CLEAR + 6.0
		or map.path_dist(p) < 6.2
	):
		return {}
	if _claimed(plan, p, 6.0) or map.height_at(p.x, p.y) < map.water_y_at(p.x, p.y) + 0.25:
		return {}
	for k in range(16):
		var w := Vector2(cos(TAU * float(k) / 16.0), sin(TAU * float(k) / 16.0))
		var q: Vector2 = p + w * (gap + 1.5)
		if (
			map.water_depth_at(q.x, q.y) > 0.4
			and map.water_depth_at(p.x + w.x * 0.5, p.y + w.y * 0.5) <= 0.05
		):
			return {"at": p, "water_dir": w}
	return {}


## Dry ground on the river bank a little way up or down from the bridge: the causeway runs out
## from here along the bridge's own axis.
static func _shore(map: WorldMap, out: Dictionary) -> Dictionary:
	var banks: Array = SettlementFord.banks(map)
	var a: Vector2 = banks[0]
	var dir: Vector2 = (banks[1] - a).normalized()
	var side := Vector2(-dir.y, dir.x)
	for sg in [1.0, -1.0]:
		for off in [16.0, 20.0, 24.0, 28.0]:
			var q: Vector2 = a + side * sg * off
			if map.water_depth_at(q.x, q.y) > 0.0:
				q += dir * 2.0
			var dry: bool = (
				map.water_depth_at(q.x, q.y) <= 0.0
				and map.height_at(q.x, q.y) > map.water_y_at(q.x, q.y) + 0.2
			)
			if dry and map.path_dist(q) > 8.0 and not _claimed(out, q, 14.0):
				return {"centre": q, "radius": 14.0, "ok": true, "dir": dir}
	return {"centre": Vector2.INF, "radius": 14.0, "ok": false, "dir": dir}
