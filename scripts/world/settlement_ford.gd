class_name SettlementFord
extends RefCounted
## The timber bridge at the ford, split out of Settlement. Span the Godavari where the east
## road crosses it. The banks are found by walking outward from the ford until the ground
## climbs clear of the local water surface, so the bridge is exactly as long as the river is
## wide at that point and both of its feet land on real ground.

## Half the deck's width, plus a little, for the water-depth exemption below.
const DECK_HALF := 1.3

var s: Settlement


func _init(settlement: Settlement) -> void:
	s = settlement


func build() -> void:
	var c := WorldMap.P_FORD
	var banks: Array = SettlementFord.banks(s.map)
	var a: Vector2 = banks[0]
	var b: Vector2 = banks[1]
	var ya: float = s.map.height_at(a.x, a.y) + 0.28
	var yb: float = s.map.height_at(b.x, b.y) + 0.28
	var length: float = a.distance_to(b)
	var mid_y: float = (ya + yb) * 0.5
	# the deck must clear the water at mid-span whatever the banks are doing
	var camber: float = clampf(s.map.water_y_at(c.x, c.y) + 1.55 - mid_y, 0.8, 2.6)
	var dir: Vector2 = (b - a).normalized()
	var br := Arch.bridge(length, camber, 8.0)
	var basis := (
		Basis(Vector3.UP, atan2(-dir.y, dir.x)) * Basis(Vector3.BACK, atan2(yb - ya, length))
	)
	br.transform = Transform3D(basis, Vector3((a.x + b.x) * 0.5, mid_y, (a.y + b.y) * 0.5))
	s.add_child(br)
	# The player is swimming whenever the map says the water under it is deeper than its
	# swim depth, whatever it is standing on. Over the channel that is up to 3.7 m, so a
	# walker on the deck would be flagged as swimming for 26 m of the span. The deck is
	# dry ground: tell the map.
	s.map.add_dry_strip(a, b, DECK_HALF)
	_shallows(a, b, dir)
	s._poi.append(
		{
			"name": "The Ford of the Godavari",
			"position": s._gv(c),
			"radius": 20.0,
			"kind": "crossing"
		}
	)
	var top := Vector3((a.x + b.x) * 0.5, mid_y + camber, (a.y + b.y) * 0.5)
	s._poi.append(
		{"name": "The Timber Bridge", "position": top, "radius": 12.0, "kind": "landmark"}
	)


## Both feet of the bridge, [west, east], from the map alone.
static func banks(map: WorldMap) -> Array:
	var c := WorldMap.P_FORD
	var d: Vector2 = (Vector2(-10.0, -6.0) - Vector2(-52.0, 17.0)).normalized()
	return [_bank(map, c, d, -1.0), _bank(map, c, d, 1.0)]


## The first real bank walking out from the ford in direction `sgn`: above water here AND
## still above it two metres further on.
static func _bank(map: WorldMap, c: Vector2, d: Vector2, sgn: float) -> Vector2:
	var t: float = 2.0
	while t < 34.0:
		var q: Vector2 = c + d * sgn * t
		var q2: Vector2 = c + d * sgn * (t + 2.0)
		var here_ok: bool = map.height_at(q.x, q.y) > map.water_y_at(q.x, q.y) + 0.25
		if here_ok and map.height_at(q2.x, q2.y) > map.water_y_at(q2.x, q2.y) + 0.35:
			return q + d * sgn * 1.6
		t += 0.5
	return c + d * sgn * 30.0


## Boulders in the shallows on either bank, where people still wade across.
func _shallows(a: Vector2, b: Vector2, dir: Vector2) -> void:
	var rg := s._rng
	var stones: Array = []
	var side: Vector2 = Vector2(-dir.y, dir.x)
	for i in range(14):
		var t2: float = rg.randf_range(0.0, 1.0)
		var q3: Vector2 = (
			a.lerp(b, t2) + side * rg.randf_range(6.0, 13.0) * (1.0 if i % 2 == 0 else -1.0)
		)
		if not s.map.in_bounds(q3.x, q3.y) or s.map.water_depth_at(q3.x, q3.y) > 1.3:
			continue
		stones.append(s._scatter_xform(q3, rg.randf_range(0.0, TAU), 0.6, -0.25, 0.66, 1.45))
	if not stones.is_empty():
		s._mm("FordStones", Arch.stepping_stone_mesh(7), stones, 200.0)
