class_name StoryPlanShore
extends RefCounted
## Where Nala's causeway runs out. It has to be a long straight run across real water, so
## the bank is found from the river itself: from points along the channel, outward on both
## sides, along a few headings, keeping the run with the longest unbroken water and the bank
## nearest the setu's quest point that is flat enough for the vanara camp behind it.
##
## Map only, no autoloads (the forest and the village read the result before the sets exist).
## Returns {centre, radius, ok, dir, start, water_len}. `centre` is the camp's middle, a few
## metres behind `start`, the dry bank where the first run is laid; `water_len` is how far
## the water runs along `dir` before the far bank.

const OBJECTIVE := Vector2(-68.0, 16.0)  # the setu quest point
const MIN_WATER := 46.0  # a built length of 36 m and some unfinished water beyond it
const CAMP_BACK := 8.0  # the camp's middle, behind the bank
const RADIUS := 15.0
## Turns from straight across the channel. Not more than about 30 degrees: it must cross the
## water toward the far bank, not run down the reach.
const HEADINGS := [0.0, 0.2, -0.2, 0.4, -0.4, 0.6, -0.6, 0.8, -0.8, 1.0, -1.0]


static func find(map: WorldMap, plan: Dictionary) -> Dictionary:
	var best: Dictionary = {}
	var best_score := 1.0e9
	var pts: Array[Vector2] = map.river_points()
	var n: int = pts.size()
	var bridge: Array = SettlementFord.banks(map)
	for i in range(2, n - 2, 2):
		var rp: Vector2 = pts[i]
		if rp.distance_to(OBJECTIVE) > 220.0:
			continue
		var t: Vector2 = (pts[i + 2] - pts[i - 2]).normalized()
		for sgn in [1.0, -1.0]:
			for a in HEADINGS:
				var d: Vector2 = (Vector2(-t.y, t.x) * sgn).rotated(a)
				var res: Dictionary = _try(map, plan, bridge, rp, d)
				if res.is_empty():
					continue
				var score: float = res.centre.distance_to(OBJECTIVE) + absf(a) * 30.0
				if score < best_score:
					best_score = score
					best = res
	if best.is_empty():
		return {"centre": Vector2.INF, "radius": RADIUS, "ok": false, "dir": Vector2.RIGHT}
	return best


static func _try(map: WorldMap, plan: Dictionary, bridge: Array, rp: Vector2, d: Vector2) -> Dictionary:
	if map.water_depth_at(rp.x, rp.y) <= 0.0:
		return {}
	var start := _bank_start(map, rp, d)
	if start == Vector2.INF:
		return {}
	var wlen := _water_run(map, start, d)
	if wlen < MIN_WATER:
		return {}
	var camp: Vector2 = _camp_for(map, plan, start, d)
	if camp == Vector2.INF:
		return {}
	if not _line_ok(map, plan, bridge, start, d, minf(wlen, 64.0)):
		return {}
	var mid: Vector2 = (camp + start) * 0.5
	return {
		"centre": mid,
		"radius": maxf(RADIUS, camp.distance_to(start) * 0.5 + 10.0),
		"ok": true,
		"dir": d,
		"start": start,
		"camp": camp,
		"water_len": wlen
	}


## Walk back from the channel until the first real bank: dry, and above the water.
static func _bank_start(map: WorldMap, rp: Vector2, d: Vector2) -> Vector2:
	var t := 1.0
	while t < 70.0:
		var p: Vector2 = rp - d * t
		if not map.in_bounds(p.x, p.y):
			return Vector2.INF
		if map.water_depth_at(p.x, p.y) <= 0.0:
			var h: float = map.height_at(p.x, p.y)
			var w: float = map.water_y_at(p.x, p.y)
			if h > w + 0.15 and h < w + 1.6:
				return p
			return Vector2.INF
		t += 1.0
	return Vector2.INF


## Metres of unbroken water from `start` along `d`: 0 if an island or a bar cuts it short.
static func _water_run(map: WorldMap, start: Vector2, d: Vector2) -> float:
	var t := 3.0
	var seen := false
	while t < 130.0:
		var p: Vector2 = start + d * t
		if not map.in_bounds(p.x, p.y):
			return 0.0
		var dep: float = map.water_depth_at(p.x, p.y)
		if dep > 0.3:
			seen = true
		elif seen and dep <= 0.0:
			return t
		elif t > 8.0 and not seen:
			return 0.0
		t += 1.0
	return t


## The first of a few places behind and beside the bank that is level enough for the camp.
static func _camp_for(map: WorldMap, plan: Dictionary, start: Vector2, d: Vector2) -> Vector2:
	var side := Vector2(-d.y, d.x)
	for ab in [[CAMP_BACK, 0.0], [5.0, 10.0], [5.0, -10.0], [9.0, 0.0], [2.0, 13.0], [2.0, -13.0]]:
		var camp: Vector2 = start - d * float(ab[0]) + side * float(ab[1])
		if _camp_ok(map, plan, camp):
			return camp
	return Vector2.INF


static func _camp_ok(map: WorldMap, plan: Dictionary, camp: Vector2) -> bool:
	if not map.in_bounds(camp.x, camp.y) or map.water_depth_at(camp.x, camp.y) > 0.0:
		return false
	if camp.distance_to(VillageBuilder.SPAWN_HINT) < VillageBuilder.SPAWN_CLEAR + 14.0:
		return false
	if map.path_dist(camp) < 6.0:
		return false
	if map.slope_at(camp.x, camp.y) > 0.3 or StoryPlan.rise(map, camp, 4.5) > 2.2:
		return false
	for e in plan.values():
		if e.ok and camp.distance_to(e.centre) < float(e.radius) + RADIUS * 0.9:
			return false
	for q in StoryPlan.POINTS:
		if camp.distance_to(q) < 9.0:
			return false
	return true


## Every few metres along the run: clear of the bridge and of the other sets' ground.
static func _line_ok(
	_map: WorldMap, plan: Dictionary, bridge: Array, start: Vector2, d: Vector2, run: float
) -> bool:
	var t := 0.0
	while t <= run:
		var p: Vector2 = start + d * t
		if _seg_dist(p, bridge[0], bridge[1]) < 8.0:
			return false
		for e in plan.values():
			if e.ok and p.distance_to(e.centre) < float(e.radius) + 3.0:
				return false
		t += 4.0
	return true


static func _seg_dist(p: Vector2, a: Vector2, b: Vector2) -> float:
	var ab: Vector2 = b - a
	var k: float = clampf((p - a).dot(ab) / maxf(ab.length_squared(), 0.001), 0.0, 1.0)
	return p.distance_to(a + ab * k)
