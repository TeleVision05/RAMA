class_name ArchMisc
extends RefCounted
## Procedural odds and ends that have no period model yet: stone steps, field bunds, washing lines and fire pits.


static func steps_geom(k: ArchKit.Kit, a: Vector3, b: Vector3, width: float, base_drop: float, balustrade: bool = true) -> void:
	var lo: Vector3 = a if a.y <= b.y else b
	var hi: Vector3 = b if a.y <= b.y else a
	var flat := Vector3(hi.x - lo.x, 0.0, hi.z - lo.z)
	var run: float = flat.length()
	if run < 0.2:
		return
	var fwd: Vector3 = flat / run
	var side: Vector3 = fwd.cross(Vector3.UP).normalized()
	var rise: float = hi.y - lo.y
	var n: int = clampi(int(ceil(rise / 0.195)), 2, 44)
	var riser: float = rise / float(n)
	var tread: float = run / float(n)
	var bottom: float = lo.y - base_drop
	var bs := Basis(side, Vector3.UP, -fwd)
	for i in range(n):
		var d0: float = float(i) * tread
		var seg: float = run - d0
		var top: float = lo.y + riser * float(i + 1)
		# The mid-height is ABSOLUTE. Adding it to `lo` (which already carries a world
		# height) launched the knoll stair fifty metres into the sky and buried the
		# temple's own steps by the same amount, since both call this with real world Y.
		var c: Vector3 = lo + fwd * (d0 + seg * 0.5)
		c.y = (bottom + top) * 0.5
		k.box("stone", Transform3D(bs, c), Vector3(width, top - bottom, seg))
	if not balustrade:
		return
	var thick: float = 0.38
	var rail: float = 0.62
	for sgn in [-1.0, 1.0]:
		var off: Vector3 = side * (sgn * (width * 0.5 + thick * 0.5 - 0.02))
		var a0: Vector3 = lo + off - fwd * 0.10
		var b0: Vector3 = hi + off + fwd * 0.10
		# top edge follows the ramp; bottom edge is the flight's own base
		var pts := [a0 + Vector3(0, rail, 0), b0 + Vector3(0, rail + riser, 0), Vector3(b0.x, bottom, b0.z), Vector3(a0.x, bottom, a0.z)]
		var half: Vector3 = side * (thick * 0.5)
		var inn: Array = []
		var outn: Array = []
		for q in pts:
			inn.append(q - half)
			outn.append(q + half)
		k.quadp("carved", inn[3], inn[2], inn[1], inn[0])
		k.quadp("carved", outn[0], outn[1], outn[2], outn[3])
		k.quadp("carved", inn[0], inn[1], outn[1], outn[0])
		k.quadp("carved", outn[3], outn[2], inn[2], inn[3])
		k.quadp("carved", outn[0], outn[3], inn[3], inn[0])
		k.quadp("carved", inn[1], inn[2], outn[2], outn[1])
		# newel at the foot, sunk to the flight's own base so it can never float
		var ntop: float = a0.y + rail + 0.30
		k.box("stone", Transform3D(Basis.IDENTITY, Vector3(a0.x, (bottom + ntop) * 0.5, a0.z)), Vector3(0.56, ntop - bottom, 0.56))
		k.box("carved", Transform3D(Basis.IDENTITY, Vector3(a0.x, ntop + 0.16, a0.z)), Vector3(0.46, 0.32, 0.46))


## Plain stair cut into the shrine knoll: stepped earth and stone, no carved balustrade.
static func stone_steps(from: Vector3, to: Vector3, width: float = 3.0) -> Node3D:
	var k := ArchKit.Kit.new()
	steps_geom(k, from, to, width, 1.6, false)
	return k.node("Steps")


## Earth bund: the low ridge that walls a paddy plot. Points are ground level.
static func bund(points: Array, base_w: float = 0.95, top_w: float = 0.45, height: float = 0.34) -> Node3D:
	if points.size() < 2:
		return Node3D.new()
	var k := ArchKit.Kit.new()
	var n: int = points.size()
	var lo_l: Array = []
	var lo_r: Array = []
	var hi_l: Array = []
	var hi_r: Array = []
	for i in range(n):
		var fwd: Vector3
		if i == 0:
			fwd = points[1] - points[0]
		elif i == n - 1:
			fwd = points[i] - points[i - 1]
		else:
			fwd = points[i + 1] - points[i - 1]
		fwd.y = 0.0
		var s: Vector3 = fwd.normalized().cross(Vector3.UP).normalized()
		lo_l.append(points[i] - s * base_w * 0.5 - Vector3(0, 0.14, 0))
		lo_r.append(points[i] + s * base_w * 0.5 - Vector3(0, 0.14, 0))
		hi_l.append(points[i] - s * top_w * 0.5 + Vector3(0, height, 0))
		hi_r.append(points[i] + s * top_w * 0.5 + Vector3(0, height, 0))
	# Winding runs ACROSS the ridge first: going along it first put every normal
	# under the ground and the whole paddy read as black lines from above.
	for i in range(n - 1):
		k.quadp("dirt", lo_l[i], hi_l[i], hi_l[i + 1], lo_l[i + 1])
		k.quadp("dirt", hi_l[i], hi_r[i], hi_r[i + 1], hi_l[i + 1])
		k.quadp("dirt", hi_r[i], lo_r[i], lo_r[i + 1], hi_r[i + 1])
	k.quadp("dirt", lo_r[0], hi_r[0], hi_l[0], lo_l[0])
	k.quadp("dirt", lo_l[n - 1], hi_l[n - 1], hi_r[n - 1], lo_r[n - 1])
	return k.node("Bund")


# ===========================================================================
# Ruins


static func washing_line(seed_i: int = 0, span: float = 4.5) -> Node3D:
	var k := ArchKit.Kit.new()
	var rg := ArchMats.rng(seed_i + 9090)
	var h: float = rg.randf_range(1.75, 2.05)
	for sgn in [-1.0, 1.0]:
		k.tube("wood", [Vector3(sgn * span * 0.5, -0.35, 0), Vector3(sgn * span * 0.5 + rg.randf_range(-0.08, 0.08), h, 0)], 0.065, 6)
		k.tube("wood", [Vector3(sgn * span * 0.5, h - 0.5, 0), Vector3(sgn * (span * 0.5 + 0.55), -0.25, 0)], 0.04, 5)
	var line: Array = []
	for i in range(13):
		var t: float = float(i) / 12.0
		line.append(Vector3(lerpf(-span * 0.5, span * 0.5, t), h - 0.06 - sin(t * PI) * 0.16, 0.0))
	k.tube("rope", line, 0.024, 4)
	var cols := ["cloth_s", "cloth_i", "cloth_w"]
	for i in range(rg.randi_range(3, 5)):
		var t2: float = rg.randf_range(0.14, 0.86)
		var idx: int = int(t2 * 12.0)
		var p: Vector3 = line[idx]
		var cw: float = rg.randf_range(0.5, 0.9)
		var ch: float = rg.randf_range(0.7, 1.3)
		var key: String = cols[rg.randi() % 3]
		var segs := 4
		for s in range(segs):
			var u0: float = float(s) / float(segs)
			var u1: float = float(s + 1) / float(segs)
			var w0: float = sin(u0 * PI) * 0.05
			var w1: float = sin(u1 * PI) * 0.05
			k.quadp(
				key,
				Vector3(p.x - cw * 0.5 + cw * u0, p.y, w0),
				Vector3(p.x - cw * 0.5 + cw * u1, p.y, w1),
				Vector3(p.x - cw * 0.5 + cw * u1, p.y - ch, w1 * 1.8),
				Vector3(p.x - cw * 0.5 + cw * u0, p.y - ch, w0 * 1.8)
			)
	return k.node("WashingLine")


## Stone-ringed firepit with ash, charred logs and a cooking tripod.
static func firepit(seed_i: int = 0, tripod: bool = true) -> Node3D:
	var k := ArchKit.Kit.new()
	var rg := ArchMats.rng(seed_i + 6060)
	var R: float = rg.randf_range(0.78, 1.02)
	var n: int = rg.randi_range(8, 11)
	# a ring of rounded field stones, each one a little dome, sunk into the ground
	for i in range(n):
		var th: float = TAU * float(i) / float(n) + rg.randf_range(-0.12, 0.12)
		var r: float = R + rg.randf_range(-0.05, 0.06)
		var cx: float = r * cos(th)
		var cz: float = -r * sin(th)
		var sh: float = rg.randf_range(0.20, 0.34)
		var m: int = 6
		var rings: Array = []
		var rr: Array = []
		for j in range(m):
			rr.append(rg.randf_range(0.17, 0.27))
		for li in range(3):
			var u: float = float(li) / 2.0
			var ring: Array = []
			for j in range(m):
				var t2: float = TAU * float(j) / float(m)
				var rad: float = rr[j] * (1.0 - u * u * 0.55)
				ring.append(Vector3(cx + rad * cos(t2), -0.16 + sh * (u * 1.12), cz - rad * sin(t2)))
			rings.append(ring)
		k.band("stone", rings[0], rings[1], 0.0)
		k.band("stone", rings[1], rings[2], 0.0)
		k.cap("stone", rings[2], true)
	# a dished bed of ash sitting proud of the ground, ringed with charcoal
	k.lathe(
		"ash",
		PackedVector2Array([Vector2(0.0, 0.015), Vector2(R * 0.45, 0.005), Vector2(R * 0.78, 0.045), Vector2(R * 0.90, 0.09)]),
		14,
		Transform3D.IDENTITY,
		true,
		false,
		false
	)
	# burnt logs lying across the bed, not radiating from the middle like a star
	for i in range(4):
		var th2: float = rg.randf_range(0.0, PI)
		var off: float = rg.randf_range(-0.30, 0.30) * R
		var l: float = rg.randf_range(0.30, 0.46) * R * 2.0
		var dir := Vector3(cos(th2), 0.0, -sin(th2))
		var per := Vector3(-dir.z, 0.0, dir.x)
		var y: float = 0.08 + float(i) * 0.045
		var a: Vector3 = per * off + dir * (-l * 0.5) + Vector3(0, y, 0)
		var b: Vector3 = per * off + dir * (l * 0.5) + Vector3(0, y + rg.randf_range(-0.03, 0.03), 0)
		k.tube("char", [a, b], rg.randf_range(0.048, 0.072), 5)
	if tripod:
		var apex := Vector3(0.0, R * 1.75, 0.0)
		for i in range(3):
			var th3: float = TAU * float(i) / 3.0 + 0.4
			k.tube("wood", [Vector3(cos(th3) * R * 1.15, -0.10, -sin(th3) * R * 1.15), apex], 0.055, 5)
		k.tube("rope", [apex, apex - Vector3(0, 0.34, 0)], 0.020, 4)
		var py: float = R * 1.75 - 0.66
		k.lathe(
			"pot",
			PackedVector2Array(
				[
					Vector2(0.03, py),
					Vector2(0.14, py + 0.03),
					Vector2(0.225, py + 0.15),
					Vector2(0.215, py + 0.28),
					Vector2(0.17, py + 0.33),
					Vector2(0.195, py + 0.36)
				]
			),
			12,
			Transform3D.IDENTITY,
			true,
			true,
			false
		)
		k.cap("char", ArchKit.loop3(ArchKit.circle_poly(0.16, 12), py + 0.31), true)
	return k.node("Firepit")
