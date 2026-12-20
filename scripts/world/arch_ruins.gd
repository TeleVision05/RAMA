class_name ArchRuins
extends RefCounted
## The collapsed hall: broken pillars, wall fragments, a fallen lintel and rubble.

static func pillar(k: ArchKit.Kit, xf: Transform3D, h: float, cut: float = 1.0e9, suffix: String = "") -> void:
	var k_st: String = "stone" + suffix
	var k_cv: String = "carved" + suffix
	var o: Vector3 = xf.origin
	var b: Basis = xf.basis
	var at := func(y: float) -> Transform3D: return Transform3D(b, o + b * Vector3(0, y, 0))
	if 0.0 < cut:
		k.box(k_cv, at.call(0.11), Vector3(0.56, 0.22, 0.56))
	if 0.22 < cut:
		k.box(k_st, at.call(0.36), Vector3(0.48, 0.28, 0.48))
	var s0: float = 0.50
	var s1: float = s0 + (h - s0 - 0.86) * 0.46
	var s2: float = h - 0.86
	if s0 < cut:
		k.lathe(k_st, PackedVector2Array([Vector2(0.205, s0), Vector2(0.195, minf(s1, cut))]), 8, xf, false, false, false)
	if s1 < cut:
		k.lathe(
			k_cv,
			PackedVector2Array(
				[
					Vector2(0.20, s1),
					Vector2(0.225, minf(s1 + 0.07, cut)),
					Vector2(0.225, minf(s1 + 0.20, cut)),
					Vector2(0.19, minf(s1 + 0.27, cut))
				]
			),
			16,
			xf,
			false,
			false,
			false
		)
	if s1 + 0.27 < cut:
		k.lathe(k_st, PackedVector2Array([Vector2(0.185, s1 + 0.27), Vector2(0.168, minf(s2, cut))]), 16, xf, true, false, false)
	if s2 < cut:
		k.lathe(
			k_cv,
			PackedVector2Array(
				[
					Vector2(0.168, s2),
					Vector2(0.24, s2 + 0.10),
					Vector2(0.34, s2 + 0.26),
					Vector2(0.30, s2 + 0.36),
					Vector2(0.235, s2 + 0.46)
				]
			),
			16,
			xf,
			true,
			false,
			false
		)
	if h - 0.42 < cut:
		k.box(k_st, at.call(h - 0.32), Vector3(0.62, 0.20, 0.62))
		k.box(k_cv, at.call(h - 0.10), Vector3(0.52, 0.24, 0.52))
		for sgn in [-1.0, 1.0]:
			k.box(k_cv, Transform3D(b, o + b * Vector3(0, h - 0.14, sgn * 0.44)), Vector3(0.36, 0.30, 0.42))


## Stepped moulded course used all over the temple: a slab with a chamfered top edge.

# ===========================================================================
## An eroded section of wall: brick courses with a jagged broken crest, a stone base
## course, and enough height below zero that the caller can sink it into the ground.
static func ruin_wall(seed_i: int) -> Node3D:
	var k := ArchKit.Kit.new()
	var rg := ArchMats.rng(seed_i + 8081)
	var length: float = rg.randf_range(3.4, 7.5)
	var thick: float = rg.randf_range(0.70, 1.05)
	var hmax: float = rg.randf_range(1.6, 3.4)
	var bw: float = 0.78
	var cols: int = maxi(4, int(length / bw))
	var lean: float = rg.randf_range(-0.045, 0.045)
	var xf0 := Transform3D(Basis(Vector3.BACK, lean), Vector3.ZERO)
	# dressed stone footing, half swallowed by the ground
	k.box("stone", xf0 * Transform3D(Basis.IDENTITY, Vector3(0, -0.62, 0)), Vector3(length + 0.4, 1.7, thick + 0.30))
	var ph: float = rg.randf_range(0.0, 6.0)
	var fall: float = 1.0 if rg.randf() < 0.5 else -1.0
	for c in range(cols):
		var w: float = length / float(cols)
		var x: float = -length * 0.5 + w * (float(c) + 0.5)
		var t: float = float(c) / float(maxi(1, cols - 1))
		var tt: float = t if fall > 0.0 else 1.0 - t
		# crest: collapsed at one end, ragged everywhere
		var prof: float = 0.10 + 0.90 * pow(tt, 0.75)
		prof += 0.22 * sin(ph + tt * 5.3) + 0.13 * sin(ph * 1.7 + tt * 11.0)
		var h: float = hmax * clampf(prof, 0.06, 1.05)
		var courses: int = maxi(1, int(h / 0.31))
		for r in range(courses):
			if rg.randf() < 0.09 and r > 0:
				continue
			var y0: float = 0.14 + float(r) * 0.31
			var jx: float = rg.randf_range(-0.05, 0.05)
			var jz: float = rg.randf_range(-0.07, 0.07)
			var key: String = "stone" if (r == 0 or rg.randf() < 0.12) else "brick"
			k.box(
				key,
				xf0 * Transform3D(Basis(Vector3.UP, rg.randf_range(-0.045, 0.045)), Vector3(x + jx, y0 + 0.155, jz)),
				Vector3(w * 0.97, 0.30, thick + rg.randf_range(-0.10, 0.07)),
				Vector2(x * 0.8, y0 * 0.8)
			)
	# rubble spilled at the foot on the collapsed side
	for i in range(7):
		var bx: float = rg.randf_range(-length * 0.5, length * 0.5)
		var bz: float = (thick * 0.5 + rg.randf_range(0.20, 1.5)) * (1.0 if rg.randf() < 0.5 else -1.0)
		k.box(
			"brick",
			Transform3D(
				Basis(Vector3(rg.randf_range(-1, 1), rg.randf_range(-1, 1), rg.randf_range(-1, 1)).normalized(), rg.randf_range(0.0, 1.4)),
				Vector3(bx, rg.randf_range(-0.04, 0.09), bz)
			),
			Vector3(0.60, 0.28, 0.38),
			Vector2(rg.randf_range(0, 3), rg.randf_range(0, 3))
		)
	return k.node("RuinWall")


## A temple pillar snapped off at a jagged height. Built as a real carved pillar so the
## fragment reads as part of the same order as the shrine.
static func broken_pillar(seed_i: int) -> Node3D:
	var k := ArchKit.Kit.new()
	var rg := ArchMats.rng(seed_i + 6161)
	var full: float = rg.randf_range(3.4, 4.6)
	# The surviving fragment. At 0.22 of a shaft these were knee-high stubs that read as
	# burnt fence posts from any distance; a ruined hall is legible because some of its
	# columns are still most of the way up.
	var h: float = full * rg.randf_range(0.34, 0.95)
	pillar(k, Transform3D(Basis.IDENTITY, Vector3(0, -0.30, 0)), full, h + 0.30, "_ruin")
	# fracture: a rough tilted cap where the shaft snapped
	var n := 7
	var bot: Array = []
	var top: Array = []
	var tilt := Vector3(rg.randf_range(-0.10, 0.10), 0.0, rg.randf_range(-0.10, 0.10))
	for i in range(n):
		var th: float = TAU * float(i) / float(n)
		var r: float = 0.175 + rg.randf_range(-0.03, 0.03)
		var px: float = r * cos(th)
		var pz: float = -r * sin(th)
		bot.append(Vector3(px, h - 0.14, pz))
		top.append(Vector3(px * 0.94, h + tilt.x * px + tilt.z * pz + rg.randf_range(-0.06, 0.09), pz * 0.94))
	k.band("stone_ruin", bot, top, 0.0)
	k.cap("stone_ruin", top, true)
	# the piece that fell, lying beside it
	if rg.randf() < 0.7:
		var seg: float = rg.randf_range(0.9, 2.0)
		var ang: float = rg.randf_range(0.0, TAU)
		var d: float = rg.randf_range(0.9, 2.2)
		k.lathe(
			"stone_ruin",
			PackedVector2Array([Vector2(0.20, -seg * 0.5), Vector2(0.185, seg * 0.5)]),
			8,
			Transform3D(Basis(Vector3.UP, ang) * Basis(Vector3.BACK, PI * 0.5), Vector3(cos(ang) * d, 0.20, -sin(ang) * d)),
			false,
			true,
			true
		)
	return k.node("BrokenPillar")


## A carved lintel or architrave lying where it fell, cracked into two pieces.
static func fallen_lintel(seed_i: int) -> Node3D:
	var k := ArchKit.Kit.new()
	var rg := ArchMats.rng(seed_i + 5151)
	var total: float = rg.randf_range(2.6, 4.4)
	var a: float = total * rg.randf_range(0.42, 0.6)
	var b: float = total - a - rg.randf_range(0.05, 0.30)
	var sec: float = rg.randf_range(0.56, 0.78)
	k.box(
		"carved_ruin",
		Transform3D(
			Basis(Vector3.UP, rg.randf_range(-0.06, 0.06)).rotated(Vector3.BACK, rg.randf_range(-0.10, 0.10)),
			Vector3(-total * 0.5 + a * 0.5, sec * 0.42, 0.0)
		),
		Vector3(a, sec, sec * 1.15)
	)
	k.box(
		"carved_ruin",
		Transform3D(
			Basis(Vector3.UP, rg.randf_range(0.05, 0.22)).rotated(Vector3.BACK, rg.randf_range(-0.14, 0.14)),
			Vector3(total * 0.5 - b * 0.5, sec * 0.40, rg.randf_range(-0.25, 0.25))
		),
		Vector3(b, sec, sec * 1.15)
	)
	k.box(
		"stone_ruin",
		Transform3D(Basis(Vector3.UP, rg.randf_range(0, TAU)), Vector3(rg.randf_range(-0.6, 0.6), sec * 0.2, rg.randf_range(0.5, 1.1))),
		Vector3(0.44, 0.22, 0.36)
	)
	return k.node("FallenLintel")


## An irregular cut stone block, for MultiMesh rubble scatter.
static func stone_block_mesh(seed_i: int) -> ArrayMesh:
	var k := ArchKit.Kit.new()
	var rg := ArchMats.rng(seed_i + 4004)
	var n := 6
	var lo: Array = []
	var hi: Array = []
	var h: float = rg.randf_range(0.22, 0.42)
	for i in range(n):
		var th: float = TAU * float(i) / float(n)
		var r: float = rg.randf_range(0.30, 0.55)
		lo.append(Vector3(r * cos(th), 0.0, -r * sin(th)))
		var r2: float = r * rg.randf_range(0.72, 0.95)
		hi.append(Vector3(r2 * cos(th), h + rg.randf_range(-0.05, 0.05), -r2 * sin(th)))
	k.band("stone_ruin", lo, hi, 0.0)
	k.cap("stone_ruin", hi, true)
	k.cap("stone_ruin", lo, false)
	return k.commit()
