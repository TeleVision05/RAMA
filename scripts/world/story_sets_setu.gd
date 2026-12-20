class_name StorySetsSetu
extends RefCounted
## The shore of Nala's causeway: a straight run of piled boulders and bound trunks going out
## over the water from the bank, low and rough, its far end still unfinished, and on the bank
## the vanara camp with the boulders and trunks waiting to be carried.
##
## The causeway is laid here rather than through StorySets.put: it stands in the water, each
## run follows the water's own height, and it carries its own collision (one box per run,
## on the terrain's layer, so the player simply stands on it) and a dry strip so the
## water-depth check does not call a walker on it a swimmer.

const RUN_LEN := 3.6  # the prop's length along the causeway
const DECK_TOP := 0.42  # the walking surface above a run's origin
const LAND_LEAD := 1.5  # how far the first run reaches back over the bank
const DECK_HALF := 1.5  # half the width of the collision and of the dry strip, plus a margin

var ss: StorySets


func _init(sets: StorySets) -> void:
	ss = sets


func build() -> void:
	var nm := "The shore of Nala's setu"
	var plan: Dictionary = ss.planned("shore")
	if not plan.ok:
		ss.missing(nm, "Yuddha Kanda: the setu", "a river reach", "no 46 m run of open water found")
		return
	var d: Vector2 = plan.dir
	ss.begin(
		nm,
		"Yuddha Kanda: Nala's causeway",
		"the Godavari, on the long reach below the village (the map has no sea)",
		plan.centre,
		plan.radius,
		"the river stands in for the sea",
		plan.start + d * 14.0 - Vector2(-d.y, d.x) * 6.0
	)
	var runs: int = clampi(int((float(plan.water_len) - 10.0) / RUN_LEN), 12, 16)
	_causeway(plan.start, d, runs)
	_camp(plan.camp, plan.start, d)


func _causeway(start: Vector2, d: Vector2, runs: int) -> void:
	var m: WorldMap = ss.s.map
	var rg := RandomNumberGenerator.new()
	rg.seed = 7701
	var body := StaticBody3D.new()
	body.name = "SetuDeck"
	body.collision_layer = 1  # the terrain's layer: the player stands on it
	body.collision_mask = 0
	ss.s.add_child(body)
	var ys := _deck_heights(m, start, d, runs, rg)
	var yaw: float = atan2(-d.y, d.x)
	for i in range(runs):
		var c: Vector2 = start + d * (RUN_LEN * (float(i) + 0.5) - LAND_LEAD)
		var pitch: float = atan2(float(ys[i + 1]) - float(ys[i]), RUN_LEN)
		var mid_y: float = (float(ys[i]) + float(ys[i + 1])) * 0.5 - DECK_TOP
		var xf := Transform3D(
			Basis(Vector3.UP, yaw) * Basis(Vector3.BACK, pitch), Vector3(c.x, mid_y, c.y)
		)
		_run(xf, "setu_run_a" if i % 2 == 0 else "setu_run_b")
		_footing(xf, c)
		_deck_box(body, xf)
	var length: float = RUN_LEN * float(runs)
	m.add_dry_strip(start - d * LAND_LEAD, start + d * (length - LAND_LEAD), DECK_HALF + 0.4)
	ss.info["setu"] = {
		"start": start, "dir": d, "runs": runs, "length": length, "land_lead": LAND_LEAD
	}
	_unfinished_end(start + d * (length - LAND_LEAD), d, ys[runs])


## Deck height at each run boundary: the bank's own height where the first run meets it,
## the water's height plus a hand's breadth after that, with a little roughness.
func _deck_heights(
	m: WorldMap, start: Vector2, d: Vector2, runs: int, rg: RandomNumberGenerator
) -> Array:
	var ys: Array = []
	for i in range(runs + 1):
		var p: Vector2 = start + d * (RUN_LEN * float(i) - LAND_LEAD)
		ys.append(m.water_y_at(p.x, p.y) + DECK_TOP + rg.randf_range(-0.05, 0.05))
	var w0: float = m.water_y_at(start.x, start.y)
	ys[0] = clampf(m.height_at(start.x - d.x * LAND_LEAD, start.y - d.y * LAND_LEAD) + 0.05, w0 + 0.3, w0 + 1.7)
	ys[1] = lerpf(float(ys[0]), float(ys[2]), 0.5)
	return ys


func _run(xf: Transform3D, prop: String) -> void:
	var n: Node3D = PropLibrary.make(prop)
	if n == null:
		return
	n.transform = xf
	ss.s.add_child(n)
	ss.s._vis(n, 320.0)


## The rubble under a run, as deep as the water there.
func _footing(xf: Transform3D, c: Vector2) -> void:
	var depth: float = ss.s.map.water_depth_at(c.x, c.y)
	if depth < 0.4:
		return
	var n: Node3D = PropLibrary.make("setu_footing")
	if n == null:
		return
	var k: float = clampf((depth + 0.8) / 5.0, 0.2, 1.7)
	n.transform = xf * Transform3D(Basis.from_scale(Vector3(1.0, k, 1.0)), Vector3.ZERO)
	ss.s.add_child(n)
	ss.s._vis(n, 220.0)


func _deck_box(body: StaticBody3D, xf: Transform3D) -> void:
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = Vector3(RUN_LEN + 0.1, 0.3, 2.0 * DECK_HALF)
	cs.shape = bs
	cs.transform = xf * Transform3D(Basis.IDENTITY, Vector3(0.0, DECK_TOP - 0.15, 0.0))
	body.add_child(cs)


## The far end: heaps of dropped boulders breaking the surface, a few logs afloat, and a pile
## on the last run waiting to be tipped in. Nothing walkable past the last run.
func _unfinished_end(end: Vector2, d: Vector2, deck_y: float) -> void:
	var m: WorldMap = ss.s.map
	var side := Vector2(-d.y, d.x)
	var heaps: Array = [Vector2(2.6, 0.7), Vector2(5.8, -1.0), Vector2(4.4, 3.4), Vector2(8.0, 1.6)]
	for h in heaps:
		var p: Vector2 = end + d * float(h.x) + side * float(h.y)
		if m.water_depth_at(p.x, p.y) < 0.4:
			continue
		var depth: float = m.water_depth_at(p.x, p.y)
		var n: Node3D = PropLibrary.make("setu_spill")
		if n == null:
			continue
		var k: float = clampf((depth + 0.7) / 4.8, 0.25, 1.7)
		var wy: float = m.water_y_at(p.x, p.y) - 0.25
		var yaw: float = float(h.x) * 1.7
		n.transform = Transform3D(
			Basis(Vector3.UP, yaw) * Basis.from_scale(Vector3(1.0, k, 1.0)), Vector3(p.x, wy, p.y)
		)
		ss.s.add_child(n)
		ss.s._vis(n, 260.0)
	for h in [Vector2(3.0, -3.2), Vector2(7.5, -3.6), Vector2(6.0, 5.2), Vector2(10.0, 0.2)]:
		var q: Vector2 = end + d * float(h.x) + side * float(h.y)
		if m.water_depth_at(q.x, q.y) < 0.5:
			continue
		var lg: Node3D = PropLibrary.make("float_log")
		if lg == null:
			continue
		lg.transform = Transform3D(
			Basis(Vector3.UP, float(h.x) * 0.9), Vector3(q.x, m.water_y_at(q.x, q.y) + 0.02, q.y)
		)
		ss.s.add_child(lg)
		ss.s._vis(lg, 220.0)
	var pile: Node3D = PropLibrary.make("boulder_stack")
	if pile != null:
		var pp: Vector2 = end - d * 1.6
		pile.transform = Transform3D(
			Basis(Vector3.UP, atan2(-d.y, d.x)) * Basis.from_scale(Vector3.ONE * 0.8),
			Vector3(pp.x, deck_y + 0.0, pp.y)
		)
		ss.s.add_child(pile)
		ss.s._vis(pile, 260.0)


## The camp on the bank: lean-tos round a cook fire, boulder stacks and trunk piles by the
## causeway's foot, ready to be carried out, a rack and a basket, and Rama's ratha drawn up.
## Each prop tries a few places in turn (put_first), since the bank is bent and steep here.
func _camp(camp: Vector2, start: Vector2, d: Vector2) -> void:
	var yaw: float = atan2(-d.y, d.x)  # facing the water
	var fire: Node3D = Arch.firepit(3)
	ss.s._place_prop(fire, camp + d * 1.5, 0.0, 0.3)
	ss.s._vis(fire, 200.0)
	var lean := {"hx": 2.1, "hz": 2.0, "rad": 2.4, "max_rise": 2.4}
	for row in [[-3.5, -6.0], [-3.5, 6.0], [-3.5, 0.0]]:
		var spots: Array = []
		for k in [Vector2(0, 0), Vector2(-3, 0), Vector2(0, 3), Vector2(0, -3), Vector2(-3, 3), Vector2(-3, -3)]:
			spots.append(Vector2(row[0], row[1]) + k)
		ss.put_first("lean_to", camp, yaw, spots, lean)
	var carry := {"loose": true, "rad": 1.4, "tilt": 0.3}
	for sgn in [1.0, -1.0]:
		var sp: Array = [Vector2(-3, 4.5), Vector2(-4, 6), Vector2(-2, 7), Vector2(-5, 3.5), Vector2(-6, 6)]
		sp = sp.map(func(v: Vector2) -> Vector2: return Vector2(v.x, v.y * sgn))
		ss.put_first("boulder_stack", start, yaw, sp, carry)
		var pp: Array = [Vector2(-7, 5.5), Vector2(-8, 7), Vector2(-6, 9), Vector2(-9, 4.5)]
		pp = pp.map(func(v: Vector2) -> Vector2: return Vector2(v.x, v.y * sgn))
		ss.put_first("trunk_pile", start, yaw + PI * 0.5, pp, {"loose": true, "rad": 1.6, "tilt": 0.3})
	ss.put_first(
		"drying_rack",
		camp,
		yaw,
		[Vector2(0, 10.5), Vector2(0, -10.5), Vector2(3, 9)],
		{"hx": 0.6, "hz": 1.7, "rad": 1.8, "sink": 0.0}
	)
	ss.put("basket", camp + d * 2.8 + Vector2(-d.y, d.x) * 2.0, yaw, {"loose": true, "rad": 0.3})
	var cart: Array = [Vector2(-9, -4), Vector2(-9, 5), Vector2(-7, 9), Vector2(-7, -9), Vector2(-12, 0), Vector2(-12, 8), Vector2(-12, -8)]
	ss.put_first("ratha", camp, yaw, cart, {"hx": 1.1, "hz": 2.8, "rad": 2.6, "sink": 0.05, "max_rise": 2.0})
