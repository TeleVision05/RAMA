class_name SettlementRuins
extends RefCounted
## The Broken Hall: what is left of a timber-and-brick hall in the clearing north-west of
## the village. Weathered brick platforms with their edges robbed out, ragged brick wall
## fragments (the cover for the fighting that happens here), charred timber posts lying
## where they fell, railing runs with the rails down, and loose brick. No stone tower, no
## carved pillar: the people of this world built in timber and brick.
##
## Keeps the footprint the old stone version had (22 x 14 m, long axis at 0.42 rad), so the
## clearing, the road spur and the quest that crosses it do not move.

const ANGLE := 0.42
const HX := 11.0
const HZ := 7.0
## Wall fragments on the old plan: [along, across, quarter turns].
const WALL_SLOTS := [
	[-12.5, -8.6, 0.0],
	[-4.0, -8.6, 0.0],
	[7.2, -8.6, 0.0],
	[-12.5, 8.6, 0.0],
	[3.0, 8.6, 0.0],
	[11.5, 8.6, 0.0],
	[-13.4, -3.0, PI * 0.5],
	[-13.4, 4.5, PI * 0.5],
	[13.4, 1.5, PI * 0.5],
]

var s: Settlement
var _c: Vector2
var _ax: Vector2
var _az: Vector2


func _init(settlement: Settlement) -> void:
	s = settlement
	_c = WorldMap.P_RUINS
	_ax = Vector2(cos(ANGLE), sin(ANGLE))
	_az = Vector2(-sin(ANGLE), cos(ANGLE))


func at(u: float, v: float) -> Vector2:
	return _c + _ax * u + _az * v


func build() -> void:
	_platforms()
	_walls()
	_timbers()
	_rails()
	_rubble()
	s._poi.append(
		{"name": "The Broken Hall", "position": s._gv(_c), "radius": 32.0, "kind": "ruin"}
	)


## Two rows of platform remnants where the floor of the hall was. Some are gone entirely.
func _platforms() -> void:
	var rg := s._rng
	var n := 0
	for row in range(2):
		for i in range(3):
			var p: Vector2 = at(
				-7.2 + 7.2 * float(i) + rg.randf_range(-0.8, 0.8),
				-3.3 + 6.6 * float(row) + rg.randf_range(-0.5, 0.5)
			)
			n += 1
			if rg.randf() < 0.18:
				continue
			var e := s._extent(p, 3.0, 2.0, -ANGLE)
			if e.y - e.x > 1.3:
				continue
			var pf := PropLibrary.make("ruin_platform_%s" % ("a" if n % 2 == 0 else "b"))
			if pf == null:
				continue
			s._place_level(pf, p, -ANGLE + rg.randf_range(-0.12, 0.12), 3.0, 2.0, 0.12)
			s._vis(pf, 300.0)


## Brick wall fragments, standing high enough to be cover. They collide.
func _walls() -> void:
	var rg := s._rng
	for i in range(WALL_SLOTS.size()):
		var ws: Array = WALL_SLOTS[i]
		var p: Vector2 = at(ws[0], ws[1])
		if s.map.slope_at(p.x, p.y) > 0.34:
			continue
		var w := PropLibrary.make("ruin_wall_%s" % ("a" if i % 3 != 1 else "b"))
		if w == null:
			continue
		s._place_level(w, p, -ANGLE - float(ws[2]) + rg.randf_range(-0.08, 0.08), 3.4, 0.8, 0.10)
		s._vis(w, 320.0)


## Charred posts lying where they rolled, inside the hall and just outside it.
func _timbers() -> void:
	var rg := s._rng
	for i in range(9):
		var p: Vector2 = at(rg.randf_range(-HX, HX), rg.randf_range(-HZ - 2.0, HZ + 2.0))
		var post := PropLibrary.make("fallen_post")
		if post == null or s.map.slope_at(p.x, p.y) > 0.4:
			continue
		s._place_prop(post, p, rg.randf_range(0.0, TAU), 0.85, 0.0)
		s._vis(post, 260.0)


## Railing runs along the old edge of the platform, most of the rails down.
func _rails() -> void:
	var rg := s._rng
	for i in range(5):
		var side: float = -1.0 if i % 2 == 0 else 1.0
		var p: Vector2 = at(-9.0 + 4.5 * float(i), side * (HZ + 1.2))
		var rail := PropLibrary.make("broken_vedika")
		if rail == null or s.map.slope_at(p.x, p.y) > 0.4:
			continue
		s._place_prop(rail, p, -ANGLE + rg.randf_range(-0.2, 0.2), 0.85, 0.0)
		s._vis(rail, 260.0)


func _rubble() -> void:
	var rg := s._rng
	var mesh: Mesh = PropLibrary.mesh_of("brick_rubble")
	if mesh == null:
		return
	var rub: Array = []
	for i in range(52):
		var a2: float = rg.randf_range(0.0, TAU)
		var r2: float = sqrt(rg.randf()) * 22.0
		var q: Vector2 = _c + Vector2(cos(a2), sin(a2) * 0.8) * r2
		if s.map.slope_at(q.x, q.y) > 0.4:
			continue
		rub.append(s._scatter_xform(q, rg.randf_range(0.0, TAU), 0.9, -0.02, 0.8, 1.7))
	s._mm("RuinRubble", mesh, rub, 230.0)
