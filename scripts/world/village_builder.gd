class_name VillageBuilder
extends RefCounted
## Lays out Panchavati as a planned place, in the manner of the early village of the
## Bharhut and Sanchi reliefs: houses in a ring around an open green, the sacred tree
## shrine and the well on the green, a torana where the approach path enters, granaries
## and carts out at the edge, the hermitage a little apart.
##
## It works through the Settlement that owns it (ground queries, level placement, merge
## helpers) and draws from its own seeded RNG, so adding a house here does not shift
## where the ruins or the camp put their stones.

const SPAWN_HINT := Vector2(-114.0, 66.0)  # Game._find_spawn: P_VILLAGE + (6, 22)
## The camera starts a few metres behind the player; nothing is placed inside this ring.
## It is wider than the 6 m asked for because _find_spawn can slide a few metres to dry ground.
const SPAWN_CLEAR := 7.5
const BANYAN := Vector2(-105.0, 55.0)  # Vegetation's hero banyan: P_VILLAGE + (15, 11)
const BANYAN_CLEAR := 9.5
## Where Interactables stands things on the green: [x, z, radius].
const RESERVED := [
	[-114.0, 50.0, 2.6], [-127.0, 60.0, 2.6], [-117.5, 57.5, 3.2], [-108.0, 38.0, 3.2], [-128.0, 48.0, 2.8], [-116.0, 41.0, 2.0]
]

var s: Settlement
var _rg := RandomNumberGenerator.new()
var _taken: Array = []  # {p: Vector2, r: float}
var _huts: Array = []  # {p: Vector2, yaw: float}
## Where the hermit's parnashala stands (Rama's, in the Aranya): {p, yaw}, empty until built.
var hermitage: Dictionary = {}


func _init(settlement: Settlement) -> void:
	s = settlement
	_rg.seed = Settlement.VILLAGE_SEED ^ 0x9E3779
	_reserve_gather_spots()


## The forest-day gather spots are fixed offsets from the hearth chosen by the story, which
## knows nothing of the huts. Left alone, one hut stood on a spot and another spot sat at the
## player's spawn. They are claimed first, so every building and prop keeps off them.
## (Read through load() because StoryDirector needs the autoloads, which a bare SceneTree
## script lacks; with them missing there is nothing to reserve.)
func _reserve_gather_spots() -> void:
	for d in StoryPlan.discs(s.map):
		_taken.append({"p": d[0], "r": float(d[1])})
	var sd: GDScript = load("res://scripts/story/story_director.gd")
	if sd == null or not sd.can_instantiate():
		return
	var consts: Dictionary = sd.get_script_constant_map()
	var at: Vector2 = consts.get("GATHER_AT", Vector2.INF)
	for sp in consts.get("SPOTS", []):
		_taken.append({"p": at + (sp[1] as Vector2), "r": 3.2})


# ---------------------------------------------------------------------------
# Placement rules
# ---------------------------------------------------------------------------
func near_spawn(p: Vector2, r: float = 0.0) -> bool:
	return p.distance_to(SPAWN_HINT) < SPAWN_CLEAR + r


## Whether a footprint of radius r centred at p is buildable ground clear of everything.
func ok(p: Vector2, r: float, max_slope: float = 0.16, max_rise: float = 1.4) -> bool:
	return why_not(p, r, max_slope, max_rise) == ""


func why_not(p: Vector2, r: float, max_slope: float = 0.16, max_rise: float = 1.4) -> String:
	if not s.map.in_bounds(p.x, p.y):
		return "bounds"
	if near_spawn(p, r):
		return "spawn"
	if p.distance_to(BANYAN) < BANYAN_CLEAR + r:
		return "banyan"
	if s.map.slope_at(p.x, p.y) > max_slope:
		return "slope"
	if s.map.river_dist(p) < 21.0:
		return "river"
	if s.map.path_dist(p) < 2.0 + r * 0.35:
		return "road"
	var e := s._extent(p, r, r)
	if e.y - e.x > max_rise:
		return "rise"
	for q in RESERVED:
		if p.distance_to(Vector2(q[0], q[1])) < float(q[2]) + r:
			return "reserved"
	for t in _taken:
		if p.distance_to(t.p) < float(t.r) + r:
			return "taken"
	return ""


func claim(p: Vector2, r: float) -> void:
	_taken.append({"p": p, "r": r})


func _seed_of_kind(kind: String, from_seed: int) -> int:
	var sd := from_seed
	while Arch.hut_kind(sd) != kind:
		sd += 1
	return sd


# ---------------------------------------------------------------------------
# The village
# ---------------------------------------------------------------------------
func build_village() -> void:
	var sq := Settlement.SQUARE
	_place_green(sq)
	_place_houses(sq)
	_place_granaries(sq)
	_place_work_ground(sq)
	_place_hermitage(sq)
	_place_pen(sq)
	_place_torana(sq)
	_place_scatter(sq)
	s._poi.append({"name": "Panchavati", "position": s._gv(sq), "radius": 62.0, "kind": "village"})


## The sacred tree shrine at the middle of the green, its entrance toward the approach
## from the south, and the well a little to the side so the shrine keeps the centre.
func _place_green(sq: Vector2) -> void:
	var yaw: float = Settlement._yaw_to(sq, SPAWN_HINT)
	var sh := Arch.shrine()
	s._place_level(sh, sq, yaw, 4.3, 4.3, 0.0, 0.7, 1.0)
	s._vis(sh, 420.0)
	claim(sq, 6.0)
	s._poi.append({"name": "The Sacred Tree", "position": s._gv(sq), "radius": 9.0, "kind": "landmark"})
	var wp := sq
	for k in range(24):
		var a: float = 3.5 + float(k) * 0.55
		var cand: Vector2 = sq + Vector2(cos(a), sin(a)) * (8.4 + float(k / 8))
		if ok(cand, 2.4, 0.2, 1.5):
			wp = cand
			break
	var w := Arch.well()
	s._place_level(w, wp, _rg.randf_range(0.0, TAU), 2.3, 2.3, 0.05)
	s._vis(w, 320.0)
	claim(wp, 2.6)
	s._poi.append({"name": "The Village Well", "position": s._gv(wp), "radius": 6.0, "kind": "landmark"})
	for i in range(6):
		var a2: float = TAU * float(i) / 6.0 + _rg.randf_range(-0.35, 0.35)
		var q: Vector2 = wp + Vector2(cos(a2), sin(a2)) * _rg.randf_range(2.1, 3.0)
		if not near_spawn(q) and q.distance_to(sq) > 5.5:
			s._place_prop(Arch.water_pot(i + 1), q, _rg.randf_range(0.0, TAU), 0.8)


func _place_houses(sq: Vector2) -> void:
	var seed_i := 3
	var placed := 0
	# Inner ring facing the green, then a looser outer arc.
	var rings := [[13, 16.5, 19.0, 0.0], [9, 28.0, 30.5, 0.2]]
	for ring in rings:
		var n: int = ring[0]
		for i in range(n):
			var kind := "round" if (i + int(ring[3] * 10.0)) % 2 == 0 else "long"
			var a: float = float(ring[3]) + TAU * float(i) / float(n) + _rg.randf_range(-0.07, 0.07)
			var rad: float = (ring[1] if kind == "round" else ring[2]) + _rg.randf_range(-0.6, 0.8)
			var placed_ok := false
			for tryi in range(9):
				var bump: float = [0.0, 3.0, -2.0][tryi % 3]
				var turn: float = [0.0, 0.11, -0.11][tryi / 3]
				var p: Vector2 = sq + Vector2(cos(a + turn), sin(a + turn)) * (rad + bump)
				var foot: float = 4.0 if kind == "round" else 4.9
				if not ok(p, foot):
					continue
				seed_i = _seed_of_kind(kind, seed_i + 1)
				var ext := Arch.hut_extent(seed_i)
				var yaw: float = Settlement._yaw_to(p, sq) + _rg.randf_range(-0.12, 0.12)
				var h := Arch.hut(seed_i)
				s._place_level(h, p, yaw, ext.x, ext.y, 0.12)
				s._vis(h, 420.0)
				claim(p, foot)
				_huts.append({"p": p, "yaw": yaw, "kind": kind})
				placed += 1
				placed_ok = true
				break
			if not placed_ok:
				continue
	print("[village] %d houses" % placed)


## Granaries stand behind the houses, out at the edge of the settled ground.
func _place_granaries(sq: Vector2) -> void:
	var count := 0
	for i in range(_huts.size()):
		if count >= 4:
			break
		var h: Dictionary = _huts[i]
		var back: float = h.yaw + PI + _rg.randf_range(-0.5, 0.5)
		var q: Vector2 = h.p + Vector2(cos(back), -sin(back)) * _rg.randf_range(7.5, 9.5)
		if q.distance_to(sq) < 21.0 or not ok(q, 2.8):
			continue
		count += 1
		claim(q, 2.8)
		var g := Arch.granary(i * 13 + 5)
		s._place_level(g, q, _rg.randf_range(0.0, TAU), 2.2, 2.2, 0.05)
		s._vis(g, 300.0)


## Racks, looms, jars, fires and a market stall: what the households do outdoors.
func _place_work_ground(sq: Vector2) -> void:
	var counts := {"rack": 0, "loom": 0, "quern": 0, "jar": 0, "fire": 0, "line": 0}
	for h in _huts:
		var yaw: float = h.yaw
		for t in range(3):
			var a: float = yaw + _rg.randf_range(-1.25, 1.25)
			var d: float = _rg.randf_range(5.4, 8.6)
			var q: Vector2 = h.p + Vector2(cos(a), -sin(a)) * d
			if q.distance_to(sq) < 11.0 or not ok(q, 1.6, 0.14, 0.6):
				continue
			var kind: String = ["rack", "loom", "fire", "quern", "jar", "line"][_rg.randi() % 6]
			if counts[kind] >= (6 if kind == "rack" else 3):
				continue
			counts[kind] += 1
			claim(q, 1.6)
			var yw: float = _rg.randf_range(0.0, TAU)
			var n: Node3D
			match kind:
				"rack":
					n = Arch.drying_rack(counts[kind] * 3)
				"loom":
					n = Arch.loom(counts[kind])
				"quern":
					n = Arch.quern(counts[kind])
				"jar":
					n = Arch.storage_jar(counts[kind])
				"fire":
					n = Arch.firepit(counts[kind] * 11, counts[kind] % 2 == 0)
				_:
					n = Arch.washing_line(counts[kind] * 5, _rg.randf_range(4.0, 6.0))
			s._place_prop(n, q, yw, 0.4)
			s._vis(n, 190.0)
	# the market stall stands at the edge of the green, between shrine and houses
	for k in range(16):
		var a2: float = 0.4 + float(k) * 0.4
		var q2: Vector2 = sq + Vector2(cos(a2), sin(a2)) * 10.5
		if ok(q2, 2.2, 0.15, 0.8):
			var ms := Arch.market_stall(3)
			s._place_level(ms, q2, Settlement._yaw_to(q2, sq), 1.5, 2.0, 0.04)
			s._vis(ms, 260.0)
			claim(q2, 2.4)
			break


## The hermit's hut stands a little apart, west of the green, with its yard fence and a
## lean-to for the brothers' watch.
func _place_hermitage(sq: Vector2) -> void:
	var target: Vector2 = sq + Vector2(-19.0, -2.0)
	for k in range(30):
		var a: float = float(k) * 0.9
		var cand: Vector2 = target + Vector2(cos(a), sin(a)) * float(k) * 0.9
		if ok(cand, 5.2, 0.12, 0.9):
			var pn := Arch.parnashala(2)
			hermitage = {"p": cand, "yaw": Settlement._yaw_to(cand, sq)}
			s._place_level(pn, cand, Settlement._yaw_to(cand, sq), 3.6, 3.6, 0.1)
			s._vis(pn, 380.0)
			claim(cand, 5.2)
			s._poi.append({"name": "The Parnashala", "position": s._gv(cand), "radius": 9.0, "kind": "landmark"})
			var lq: Vector2 = cand + Vector2(-6.5, 5.5)
			if ok(lq, 2.6, 0.2, 1.0):
				var lt := Arch.lean_to(4)
				s._place_level(lt, lq, Settlement._yaw_to(lq, cand), 2.0, 1.8, 0.1)
				s._vis(lt, 260.0)
				claim(lq, 2.6)
			return


func _place_pen(sq: Vector2) -> void:
	for k in range(20):
		var a: float = 2.2 + float(k) * 0.31
		var c: Vector2 = sq + Vector2(cos(a), sin(a)) * 31.0
		if not ok(c, 8.5, 0.15, 1.5):
			continue
		var pen: Array = []
		for i in range(11):
			var a3: float = TAU * float(i) / 11.0
			var rr: float = 6.0 + sin(a3 * 3.0) * 1.3
			pen.append(s._gv(c + Vector2(cos(a3) * rr * 1.2, sin(a3) * rr)))
		pen.append(pen[0])
		var fn := Arch.fence(pen, 1.15, 21)
		s.add_child(fn)
		s._vis(fn, 240.0)
		claim(c, 8.5)
		return


## A torana across the way in from the south, where the player first meets the village.
func _place_torana(sq: Vector2) -> void:
	var dir: Vector2 = (sq - SPAWN_HINT).normalized()
	var perp := Vector2(-dir.y, dir.x)
	for step in range(0, 14):
		var dist: float = 12.5 - float(step) * 0.5
		var c: Vector2 = SPAWN_HINT + dir * dist
		if near_spawn(c, 3.5):
			continue
		var clear := true
		for sgn in [-1.0, 0.0, 1.0]:
			var q: Vector2 = c + perp * sgn * 3.0
			for r in RESERVED:
				if q.distance_to(Vector2(r[0], r[1])) < float(r[2]) + 1.6:
					clear = false
			if q.distance_to(sq) < 8.0:
				clear = false
		if not clear:
			continue
		var gt := Arch.gate(3)
		s._place_level(gt, c, Settlement._yaw_to(c, sq), 0.9, 3.4, 0.05)
		s._vis(gt, 420.0)
		claim(c, 3.2)
		s._poi.append({"name": "Village Torana", "position": s._gv(c), "radius": 6.0, "kind": "landmark"})
		return


## Carts at the road edge, lamps at doorways, pots and baskets where people set them down.
func _place_scatter(sq: Vector2) -> void:
	var carts := 0
	for smp in s._road_samples(11.0):
		if carts >= 2:
			break
		var p2: Vector2 = smp.p
		if p2.distance_to(WorldMap.P_VILLAGE) > 40.0:
			continue
		var side2: Vector2 = Vector2(-smp.dir.y, smp.dir.x)
		var q2: Vector2 = p2 + side2 * (5.4 if carts == 0 else -5.6)
		if q2.distance_to(sq) < 14.0 or not ok(q2, 2.0, 0.12, 0.7):
			continue
		carts += 1
		claim(q2, 2.2)
		var c := Arch.cart(carts * 17)
		s._place_prop(c, q2, atan2(-smp.dir.y, smp.dir.x) + PI * 0.5, 0.45)
		s._vis(c, 220.0)
	var lamps := 0
	for h in _huts:
		if lamps >= 4 or _rg.randf() > 0.6:
			continue
		var lq: Vector2 = (
			h.p + Vector2(cos(h.yaw), -sin(h.yaw)) * 4.4 + Vector2(cos(h.yaw + 1.5), -sin(h.yaw + 1.5)) * _rg.randf_range(-1.0, 1.0)
		)
		if near_spawn(lq):
			continue
		lamps += 1
		var dl := Arch.oil_lamp(true)
		s._place_prop(dl, lq, 0.0, 0.9)
		s._vis(dl, 150.0)
	var pot_x: Array = []
	var bas_x: Array = []
	for h in _huts:
		for t in range(3):
			var a4: float = h.yaw + _rg.randf_range(-0.9, 0.9)
			var q4: Vector2 = h.p + Vector2(cos(a4), -sin(a4)) * _rg.randf_range(4.6, 6.0)
			if near_spawn(q4):
				continue
			if _rg.randf() < 0.62:
				pot_x.append(s._scatter_xform(q4, _rg.randf_range(0.0, TAU), 0.8, 0.0, 0.78, 1.30))
			else:
				bas_x.append(s._scatter_xform(q4, _rg.randf_range(0.0, TAU), 0.8, 0.0, 0.80, 1.24))
	for i in range(8):
		var q6: Vector2 = sq + Vector2(_rg.randf_range(-14, 14), _rg.randf_range(-14, 14))
		if q6.distance_to(sq) < 8.0 or near_spawn(q6):
			continue
		bas_x.append(s._scatter_xform(q6, _rg.randf_range(0.0, TAU), 0.8, 0.0, 0.80, 1.24))
	s._mm("VillagePots", Arch.water_pot_mesh(4), pot_x, 165.0)
	s._mm("VillageBaskets", Arch.basket_mesh(6), bas_x, 150.0)


# ---------------------------------------------------------------------------
# The shrine on the knoll
# ---------------------------------------------------------------------------
func build_shrine() -> void:
	var tp := Settlement.TEMPLE
	# The chaitya: a timber and brick apsidal hall, facade to the east, inside its railing. The
	# model's footprint runs 8.9 m behind its origin and 8.8 m in front (the stair), so the
	# origin sits 0.3 m west of the plinth centre to keep the stair clear of the quest points.
	var sh := Arch.chaitya()
	s._place_level(sh, tp + Vector2(-0.3, 0.0), 0.0, 8.4, 4.5, 0.15)
	s._vis(sh, 460.0)
	var a: Vector3 = s._gv(Settlement.KNOLL_STAIR_A)
	var b: Vector3 = s._gv(Settlement.KNOLL_STAIR_B)
	s.add_child(Arch.stone_steps(a, b + Vector3(0, 0.05, 0), 3.6))
	# A torana at the head of the stair, straddling the processional path.
	var gt := Arch.gate(3)
	s._place_level(gt, Vector2(166.4, -72.4), PI * 0.5, 0.9, 3.4, 0.05)
	s._vis(gt, 380.0)
	var st := Arch.gate(5)
	s._place_level(st, Vector2(158.8, -66.2), PI * 0.5, 0.8, 3.4, 0.05)
	_flagstones()
	for i in range(6):
		var t: float = float(i) / 5.0
		s._place_prop(Arch.oil_lamp(true), Vector2(167.9, lerpf(-68.5, -79.5, t)), 0.0, 1.0)
	var wp := Vector2(157.5, -62.0)
	var ws := Arch.shrine_small(4)
	# shrine_small carries a 0.8 m buried footing, so it can be lifted most of the way to the
	# high side of its footprint without ever showing daylight underneath.
	s._place_level(ws, wp, Settlement._yaw_to(wp, Settlement.KNOLL_STAIR_A), 1.7, 1.7, 0.05, 0.9, 0.80)
	var base: Vector3 = s._gv(tp)
	s._poi.append({"name": "The Shrine of the Rising Sun", "position": base + Vector3(0, 0.6, 0), "radius": 30.0, "kind": "shrine"})
	s._poi.append({"name": "The Knoll Stair", "position": a, "radius": 10.0, "kind": "landmark"})


## Flagstone processional: north-south along the plateau lip, then west to the shrine.
func _flagstones() -> void:
	var route: Array = []
	for i in range(15):
		route.append(Vector2(166.4, lerpf(-67.0, -79.0, float(i) / 14.0)))
	for i in range(1, 9):
		route.append(Vector2(lerpf(166.4, 159.6, float(i) / 8.0), -79.0))
	var flags: Array = []
	for c in route:
		for t in range(3):
			var q: Vector2 = c + Vector2(_rg.randf_range(-1.5, 1.5), _rg.randf_range(-0.55, 0.55))
			flags.append(s._scatter_xform(q, _rg.randf_range(0.0, TAU), 1.0, 0.04, 0.82, 1.26))
	s._mm("ShrineFlagstones", Arch.flagstone_mesh(2), flags, 220.0, false)
