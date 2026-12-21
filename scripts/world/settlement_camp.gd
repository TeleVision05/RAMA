class_name SettlementCamp
extends RefCounted
## The rakshasa camp, split out of Settlement: a hearth, hide lean-tos, a leaning palisade
## and scattered bones on the floor of a steep ravine. Works through the Settlement that
## owns it (ground queries, level placement, MultiMesh helper) and its seeded RNG.

var s: Settlement


func _init(settlement: Settlement) -> void:
	s = settlement


## The camp sits on the floor of a steep ravine. Rather than guess where that floor is,
## scan for it: the flattest low cells within the hollow become the usable ground.
func find_floor(c: Vector2, radius: float, max_slope: float, max_rise: float) -> Array:
	var base: float = s.map.height_at(c.x, c.y)
	var out: Array = []
	var step: float = 2.0
	var n: int = int(radius / step)
	for j in range(-n, n + 1):
		for i in range(-n, n + 1):
			var q := c + Vector2(float(i) * step, float(j) * step)
			if q.distance_to(c) > radius or not s.map.in_bounds(q.x, q.y):
				continue
			if s.map.slope_at(q.x, q.y) > max_slope:
				continue
			if s.map.height_at(q.x, q.y) - base > max_rise:
				continue
			out.append(q)
	return out


func build() -> void:
	var c := WorldMap.P_FOREST_CAMP
	var floor_pts: Array = find_floor(c, 26.0, 0.34, 5.0)
	if floor_pts.is_empty():
		floor_pts = [c]
	var f := Arch.firepit(77, true)
	s._place_prop(f, c, s._rng.randf_range(0.0, TAU), 0.6)
	s._vis(f, 200.0)
	var placed: Array = _lean_tos(floor_pts, c)
	_palisade(floor_pts, c, placed)
	_hide_rack(floor_pts, c)
	s._poi.append(
		{"name": "The Rakshasa Camp", "position": s._gv(c), "radius": 24.0, "kind": "camp"}
	)


## Lean-tos, pushed against the walls of the ravine and facing the fire.
func _lean_tos(floor_pts: Array, hearth: Vector2) -> Array:
	var placed: Array = []
	for idx in range(floor_pts.size()):
		if placed.size() >= 4:
			break
		var q: Vector2 = floor_pts[(idx * 37) % floor_pts.size()]
		var d: float = q.distance_to(hearth)
		if d < 4.5 or d > 10.0:
			continue
		var bad := false
		for t in placed:
			if q.distance_to(t) < 5.5:
				bad = true
		if bad:
			continue
		placed.append(q)
		var lt := Arch.hide_lean_to(placed.size() * 9 + 4)
		s._place_level(lt, q, Settlement._yaw_to(q, hearth), 1.8, 1.6, 0.15)
		s._vis(lt, 220.0)
	return placed


## The nearest buildable radius to `want` along one bearing out of the hearth, or INF.
##
## March out along the bearing rather than snapping to find_floor's 2 m lattice, which
## collapsed four neighbouring angles onto one cell and left fourteen poles three metres apart.
func _stake_spot(hearth: Vector2, dir: Vector2, want: float) -> Vector2:
	var base_h: float = s.map.height_at(hearth.x, hearth.y)
	var best := Vector2.INF
	var best_d: float = 3.0
	var r2: float = want - 3.0
	while r2 <= want + 3.0:
		var cand: Vector2 = hearth + dir * r2
		var ok: bool = s.map.in_bounds(cand.x, cand.y) and s.map.slope_at(cand.x, cand.y) <= 0.26
		if ok and s.map.height_at(cand.x, cand.y) - base_h <= 5.0 and absf(r2 - want) < best_d:
			best_d = absf(r2 - want)
			best = cand
		r2 += 0.25
	return best


## The palisade, and the bones scattered inside it.
##
## Two wrong versions came before this one. A ring by angle put half the stakes up a
## 40-degree ravine wall. Scattering them over every flat cell fixed the grounding but gave
## thirty sharpened poles standing a metre and a half apart on open grass, which reads as
## dropped pencils: a palisade is legible only when the stakes are a LINE and close enough
## to touch. So: sweep the perimeter by angle, snap each bearing to buildable ground, and
## let the angles where the floor has run out stay empty, which is what makes it read as a
## half-finished rakshasa work rather than as fence panels.
func _palisade(floor_pts: Array, hearth: Vector2, placed: Array) -> void:
	var rg := s._rng
	var stakes: Array = []
	var used: Array = []
	var ring_n := 64
	for ri in range(ring_n):
		var ang2: float = TAU * float(ri) / float(ring_n)
		var dir2 := Vector2(cos(ang2), sin(ang2))
		var best: Vector2 = _stake_spot(hearth, dir2, 9.4 + 1.1 * sin(ang2 * 3.0 + 0.6))
		if best == Vector2.INF:
			continue
		var q2: Vector2 = best + Vector2(rg.randf_range(-0.30, 0.30), rg.randf_range(-0.30, 0.30))
		var clash := false
		for t in used:
			clash = clash or q2.distance_to(t) < 0.55
		for t in placed:
			clash = clash or q2.distance_to(t) < 2.4
		if clash:
			continue
		used.append(q2)
		# driven in leaning OUTWARD from the fire, the way a stake is set against a charge
		var xf: Transform3D = s._scatter_xform(
			q2, ang2 + rg.randf_range(-0.5, 0.5), 0.20, -0.14, 0.80, 1.34
		)
		stakes.append(Settlement._lean(xf, dir2, rg.randf_range(0.13, 0.30)))
		if stakes.size() >= 46:
			break
	var bones: Array = _bones(floor_pts, hearth)
	if not stakes.is_empty():
		s._mm("CampStakes", Arch.stake_mesh(3), stakes, 220.0)
	if not bones.is_empty():
		s._mm("CampBones", Arch.bone_mesh(5), bones, 130.0, false)


func _bones(floor_pts: Array, hearth: Vector2) -> Array:
	var rg := s._rng
	var bones: Array = []
	for idx in range(floor_pts.size()):
		var q3: Vector2 = floor_pts[(idx * 11 + 3) % floor_pts.size()]
		if q3.distance_to(hearth) > 9.0 or s.map.slope_at(q3.x, q3.y) > 0.3:
			continue
		var at: Vector2 = q3 + Vector2(rg.randf_range(-0.8, 0.8), rg.randf_range(-0.8, 0.8))
		bones.append(s._scatter_xform(at, rg.randf_range(0.0, TAU), 1.0, 0.02, 0.68, 1.38))
		if bones.size() >= 30:
			break
	return bones


## A rack of drying hides, so the camp reads as occupied.
func _hide_rack(floor_pts: Array, hearth: Vector2) -> void:
	for idx in range(floor_pts.size()):
		var q4: Vector2 = floor_pts[(idx * 47 + 13) % floor_pts.size()]
		var d4: float = q4.distance_to(hearth)
		if d4 < 4.0 or d4 > 8.0 or s.map.slope_at(q4.x, q4.y) > 0.22:
			continue
		var r4 := Arch.drying_rack(919)
		s._place_prop(r4, q4, Settlement._yaw_to(q4, hearth), 0.3)
		s._vis(r4, 200.0)
		return
