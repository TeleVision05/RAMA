class_name StorySets
extends RefCounted
## The places the six kandas are played in, dressed from PropLibrary models: Vishvamitra's
## hermitage, Janaka's bow hall, the court of Ayodhya, Guha's landing, Rama's two hermitages,
## Shabari's hut, the vanara hill, the shore with Nala's causeway, and Lanka.
##
## The world map has no Mithila, Siddhashrama, Ayodhya or Lanka of its own: the quests name
## its places and play their scenes at fixed points (the village hearth, the vigil spot, the
## shore, the badlands). StoryPlan sites each set NEAR the point its scene plays at, on flat
## ground clear of the roads and the spawn circle; the set then faces that point so the player
## meets it from the open side. Props that would land on a quest point, an NPC's post or a
## gather spot are refused one by one.
##
## Everything goes through `put`, which refuses a prop that would stand on a road, on the
## spawn circle, on a quest point or in the water, and records what it placed (`placed`) and
## what it refused (`skipped`) so tests and the probe can audit the result.

const NEAR_PATH := 3.2  # a prop never stands closer than this (plus its radius) to a road
const KEEP_CLEAR := 3.0  # ... or to a quest objective, an NPC's post, a gather spot
const MAX_RISE := 0.9  # tallest slope a single prop may be levelled over

var s: Settlement
var village: VillageBuilder
var sets: Array = []  # {name, beat, place, centre: Vector2, radius, note}
var placed: Array = []  # {set, prop, pos: Vector3, lo, hi}
var skipped: Array = []  # {set, prop, why}
var _claims: Array = []
var _keep: Array = []
var info: Dictionary = {}  # facts about a built set that the tests check (the causeway)
var _cur: Dictionary = {}


func _init(settlement: Settlement, village_builder: VillageBuilder) -> void:
	s = settlement
	village = village_builder


func build() -> void:
	_collect_keep_clear()
	StorySetsBala.new(self).build()
	StorySetsAyodhya.new(self).build()
	StorySetsSouth.new(self).build()
	for st in sets:
		print("[story sets] %s at %s r %.0f" % [st.name, st.centre, st.radius])
		s._poi.append(
			{
				"name": st.name,
				"position": s._gv(st.centre),
				"radius": st.radius,
				"kind": "story_set"
			}
		)
	for k in skipped:
		print("[story sets] refused %s / %s: %s" % [k.set, k.prop, k.why])
	print(
		"[story sets] %d sets, %d props, %d refused" % [sets.size(), placed.size(), skipped.size()]
	)


# ---------------------------------------------------------------------------
# What a set must keep clear of
# ---------------------------------------------------------------------------
func _collect_keep_clear() -> void:
	_keep.clear()
	for q in VillageBuilder.RESERVED:
		_keep.append(Vector2(q[0], q[1]))
	var quests: Dictionary = QuestData.all()
	for qid in quests:
		for o in (quests[qid] as Quest).objectives:
			if (o as Quest.Objective).has_where:
				_keep.append((o as Quest.Objective).where)
	for e in StoryRoster.entries(func(p: Vector2, _r: float) -> Vector2: return p):
		_keep.append(e["home"])
		_keep.append(e["work"])
	for sp in StoryDirector.SPOTS:
		_keep.append(StoryDirector.GATHER_AT + (sp[1] as Vector2))


func keep_clear_points() -> Array:
	return _keep


# ---------------------------------------------------------------------------
# Siting: StoryPlan fixed every set's ground from the map alone, before the forest and the
# village were built, so both already keep clear of it.
# ---------------------------------------------------------------------------
## The planned entry for a set id: {centre, radius, ok, ...}.
func planned(id: String) -> Dictionary:
	return StoryPlan.sites(s.map).get(id, {"centre": Vector2.INF, "radius": 0.0, "ok": false})


func claim(p: Vector2, r: float) -> void:
	_claims.append({"p": p, "r": r})


# ---------------------------------------------------------------------------
# Placing
# ---------------------------------------------------------------------------
func begin(
	set_name: String,
	beat: String,
	place: String,
	centre: Vector2,
	radius: float,
	note: String = "",
	look: Vector2 = Vector2.INF
) -> void:
	_cur = {
		"name": set_name,
		"beat": beat,
		"place": place,
		"centre": centre,
		"radius": radius,
		"note": note,
		"look": centre if look == Vector2.INF else look
	}
	sets.append(_cur)
	claim(centre, radius)


func missing(set_name: String, beat: String, place: String, note: String) -> void:
	skipped.append({"set": set_name, "prop": "(whole set)", "why": note})
	sets.append(
		{
			"name": set_name,
			"beat": beat,
			"place": place,
			"centre": Vector2.INF,
			"radius": 0.0,
			"note": note
		}
	)


## World position of local (u forward, v right) from a centre facing `yaw`.
static func at(c: Vector2, yaw: float, u: float, v: float) -> Vector2:
	return c + Vector2(cos(yaw), -sin(yaw)) * u + Vector2(sin(yaw), cos(yaw)) * v


## Place one prop. `yaw` turns it about Y with its front (open side) to local +X at yaw 0.
## o: hx, hz (levelling half-extents, default 1.0), sink, rad (clearance radius), loose
## (true: sits on the ground and leans with it), wet (may stand in shallow water), scale,
## y_off, keep (true: ignore the quest-point clearance), sep (put_first: gap to keep from other
## sets), y_abs (world height of the origin). Returns the node, or null if refused.
func put(prop: String, p: Vector2, yaw: float, o: Dictionary = {}) -> Node3D:
	var rad: float = float(
		o.get("rad", maxf(float(o.get("hx", 0.8)), float(o.get("hz", 0.8))) * 0.8)
	)
	var why: String = _refuse(p, rad, yaw, o)
	if why != "":
		skipped.append({"set": _cur.get("name", "?"), "prop": prop, "why": why})
		return null
	var n: Node3D = Arch.model(prop)
	if n == null or n.get_child_count() == 0:
		skipped.append({"set": _cur.get("name", "?"), "prop": prop, "why": "missing"})
		return null
	var sc: float = float(o.get("scale", 1.0))
	if sc != 1.0:
		(n.get_child(0) as Node3D).scale = Vector3.ONE * sc
	var hx: float = float(o.get("hx", 0.8))
	var hz: float = float(o.get("hz", 0.8))
	var e: Vector2 = s._extent(p, hx, hz, yaw)
	if bool(o.get("loose", false)):
		s._place_prop(n, p, yaw, float(o.get("tilt", 0.5)), float(o.get("y_off", 0.0)))
	else:
		s._place_level(
			n,
			p,
			yaw,
			hx,
			hz,
			float(o.get("sink", 0.1)),
			float(o.get("bias", 0.0)),
			float(o.get("skirt", 0.0))
		)
	if o.has("y_abs"):
		n.position.y = float(o["y_abs"])
	s._vis(n, float(o.get("vis", 380.0)))
	(
		placed
		. append(
			{
				"set": _cur.get("name", "?"),
				"prop": prop,
				"pos": n.position,
				"lo": e.x,
				"hi": e.y,
				"abs": o.has("y_abs"),
				"loose": bool(o.get("loose", false)),
				"ground": s.map.height_at(p.x, p.y),
				"on_path": bool(o.get("on_path", false)),
				"rad": rad,
			}
		)
	)
	return n


func _refuse(p: Vector2, rad: float, yaw: float, o: Dictionary) -> String:
	var map: WorldMap = s.map
	if not map.in_bounds(p.x, p.y):
		return "bounds"
	if p.distance_to(VillageBuilder.SPAWN_HINT) < VillageBuilder.SPAWN_CLEAR + rad:
		return "spawn"
	if map.path_dist(p) < NEAR_PATH + rad * 0.6 and not bool(o.get("on_path", false)):
		return "road"
	if map.water_depth_at(p.x, p.y) > (1.6 if bool(o.get("wet", false)) else 0.05):
		return "water"
	if not bool(o.get("keep", false)):
		for k in _keep:
			if p.distance_to(k) < KEEP_CLEAR + rad * 0.7:
				return "quest point %s" % k
	if bool(o.get("loose", false)):
		return ""
	var e: Vector2 = s._extent(p, float(o.get("hx", 0.8)), float(o.get("hz", 0.8)), yaw)
	if e.y - e.x > float(o.get("max_rise", MAX_RISE)):
		return "rise %.2f" % (e.y - e.x)
	return ""


## Whether p is within `margin` of another set's ground (not the set being built).
func near_other_set(p: Vector2, margin: float) -> bool:
	for i in range(_claims.size() - 1):
		var t: Dictionary = _claims[i]
		if p.distance_to(t.p) < float(t.r) + margin:
			return true
	return false


## Try a prop at each of several (u, v) places in the set's frame and keep the first that is
## accepted, and not crowding another set. None fitting is recorded as one refusal.
func put_first(prop: String, c: Vector2, yaw: float, spots: Array, o: Dictionary = {}) -> Node3D:
	var rad: float = float(
		o.get("rad", maxf(float(o.get("hx", 0.8)), float(o.get("hz", 0.8))) * 0.8)
	)
	for uv in spots:
		var p: Vector2 = at(c, yaw, uv.x, uv.y)
		if _refuse(p, rad, yaw, o) == "" and not near_other_set(p, float(o.get("sep", rad))):
			return put(prop, p, yaw, o)
	skipped.append({"set": _cur.get("name", "?"), "prop": prop, "why": "no clear spot"})
	return null


## Lay a table of props in a set's own frame. Each row: [prop, u, v, turn degrees, options].
func lay(c: Vector2, yaw: float, rows: Array) -> void:
	for r in rows:
		var o: Dictionary = r[4] if r.size() > 4 else {}
		put(r[0], at(c, yaw, r[1], r[2]), yaw + deg_to_rad(float(r[3])), o)
