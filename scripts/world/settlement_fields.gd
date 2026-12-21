class_name SettlementFields
extends RefCounted
## The paddy fields and the wayside furniture (village gate, small shrines, milestones),
## split out of Settlement. Works through the Settlement that owns it.

var s: Settlement


func _init(settlement: Settlement) -> void:
	s = settlement


# ---------------------------------------------------------------------------
# The paddy fields
# ---------------------------------------------------------------------------
func build_fields() -> void:
	var rg := s._rng
	var c := WorldMap.P_FIELDS
	var ang: float = -0.28
	var ax := Vector2(cos(ang), sin(ang))
	var az := Vector2(-sin(ang), cos(ang))
	var plots := 0
	for gy in range(-2, 3):
		for gx in range(-2, 3):
			if plots >= 9:
				break
			var w: float = 13.0 + float((gx + gy) % 3) * 2.6
			var h: float = 11.0 + float((gx * 2 + gy) % 3) * 2.2
			var cu: float = float(gx) * 17.5 + rg.randf_range(-1.2, 1.2)
			var cv: float = float(gy) * 14.5 + rg.randf_range(-1.2, 1.2)
			var centre: Vector2 = c + ax * cu + az * cv
			if not _plot_ok(centre, w, h, ang):
				continue
			plots += 1
			var b := Arch.bund(_plot_ring(centre, w, h, ax, az), 0.82, 0.40, 0.24)
			s.add_child(b)
			s._vis(b, 300.0)
	# two racks on the field edge
	for i in range(2):
		var q: Vector2 = c + ax * (float(i) * 22.0 - 11.0) + az * 24.0
		if s.map.slope_at(q.x, q.y) > 0.14:
			continue
		var r := Arch.drying_rack(i * 31 + 8)
		s._place_prop(r, q, rg.randf_range(0.0, TAU), 0.3)
		s._vis(r, 190.0)
	s._poi.append(
		{"name": "The Paddy Fields", "position": s._gv(c), "radius": 46.0, "kind": "field"}
	)


## A plot only works on genuinely level, dry, road-free ground.
func _plot_ok(centre: Vector2, w: float, h: float, ang: float) -> bool:
	var e := s._extent(centre, w * 0.5, h * 0.5, -ang)
	if e.y - e.x > 1.5:
		return false
	if s.map.river_dist(centre) < 16.0 or s.map.path_dist(centre) < 7.0:
		return false
	# a story set's ground (the court of Ayodhya) is not a paddy plot
	for d in StoryPlan.discs(s.map):
		if centre.distance_to(d[0]) < float(d[1]) + maxf(w, h) * 0.5:
			return false
	return centre.distance_to(WorldMap.P_FIELDS) <= 46.0


## Ground-level points round a plot, closed.
func _plot_ring(centre: Vector2, w: float, h: float, ax: Vector2, az: Vector2) -> Array:
	var ring: Array = []
	var corners := [
		Vector2(-w * 0.5, -h * 0.5),
		Vector2(w * 0.5, -h * 0.5),
		Vector2(w * 0.5, h * 0.5),
		Vector2(-w * 0.5, h * 0.5)
	]
	for ci in range(4):
		var a0: Vector2 = corners[ci]
		var b0: Vector2 = corners[(ci + 1) % 4]
		var steps: int = maxi(2, int(a0.distance_to(b0) / 2.4))
		for k in range(steps):
			var lp: Vector2 = a0.lerp(b0, float(k) / float(steps))
			ring.append(s._gv(centre + ax * lp.x + az * lp.y))
	ring.append(ring[0])
	return ring


# ---------------------------------------------------------------------------
# Wayside: gates, milestones, small shrines
# ---------------------------------------------------------------------------
func build_wayside() -> void:
	var samples: Array = s._road_samples(4.0)
	_village_gate(samples)
	_wayside_shrines(samples)
	_milestones(samples)


## The gate where the eastern road enters Panchavati.
func _village_gate(samples: Array) -> void:
	var best_gate: Dictionary = {}
	var best_d: float = 1e9
	for smp in samples:
		var d: float = smp.p.distance_to(WorldMap.P_VILLAGE)
		if d < 20.0 or d > 34.0 or smp.p.x < WorldMap.P_VILLAGE.x:
			continue
		var e := s._extent(smp.p, 3.0, 3.0)
		if e.y - e.x > 0.9:
			continue
		if absf(d - 26.0) < best_d:
			best_d = absf(d - 26.0)
			best_gate = smp
	if best_gate.is_empty():
		return
	var gp: Vector2 = best_gate.p
	var g := Arch.gate(9)
	s._place_level(g, gp, atan2(-best_gate.dir.y, best_gate.dir.x), 1.0, 2.6, 0.05)
	s._poi.append(
		{"name": "The Village Gate", "position": s._gv(gp), "radius": 8.0, "kind": "gate"}
	)


## Where the roads fork, climb or leave a settlement.
func _wayside_shrines(samples: Array) -> void:
	var shrine_at := [
		Vector2(-74.0, 27.0),
		Vector2(-10.0, -6.0),
		Vector2(96.0, -44.0),
		Vector2(-168.0, 6.0),
		Vector2(24.0, -140.0)
	]
	var si := 0
	for target in shrine_at:
		var near: Dictionary = {}
		var nd: float = 1e9
		for smp in samples:
			var d2: float = smp.p.distance_to(target)
			if d2 < nd:
				nd = d2
				near = smp
		if near.is_empty() or nd > 12.0:
			continue
		var side: Vector2 = Vector2(-near.dir.y, near.dir.x)
		var q: Vector2 = near.p + side * 4.2
		if s.map.slope_at(q.x, q.y) > 0.30 or s.map.is_underwater(q.x, q.y):
			q = near.p - side * 4.2
		if s.map.slope_at(q.x, q.y) > 0.34 or s.map.is_underwater(q.x, q.y):
			continue
		si += 1
		var ws := Arch.shrine_small(si * 7)
		s._place_level(ws, q, Settlement._yaw_to(q, near.p), 1.7, 1.7, 0.08, 0.9, 0.80)
		s._vis(ws, 280.0)
		s._poi.append(
			{"name": "Wayside Shrine", "position": s._gv(q), "radius": 5.0, "kind": "wayside"}
		)


## A stone every fifty paces or so, on the shoulder of every road.
func _milestones(samples: Array) -> void:
	var stones: Array = []
	var acc: float = 0.0
	var last: Vector2 = samples[0].p
	for smp in samples:
		acc += smp.p.distance_to(last)
		last = smp.p
		if acc < 46.0:
			continue
		acc = 0.0
		var side2: Vector2 = Vector2(-smp.dir.y, smp.dir.x)
		var sgn: float = 1.0 if stones.size() % 2 == 0 else -1.0
		var q2: Vector2 = smp.p + side2 * sgn * 3.0
		if (
			not s.map.in_bounds(q2.x, q2.y)
			or s.map.is_underwater(q2.x, q2.y)
			or s.map.slope_at(q2.x, q2.y) > 0.45
		):
			continue
		stones.append(s._scatter_xform(q2, atan2(-smp.dir.y, smp.dir.x), 0.7, -0.02, 0.88, 1.16))
	if not stones.is_empty():
		s._mm("Milestones", Arch.milestone_mesh(4), stones, 260.0)
