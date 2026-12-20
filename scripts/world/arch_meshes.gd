class_name ArchMeshes
extends RefCounted
## The rakshasa camp's hide lean-to and the small scatter meshes (stakes, bones,
## milestones, flagstones, stepping stones) drawn through MultiMeshes.

## Crude hide lean-to for the rakshasa camp: three raked poles, a stretched hide, and a
## bone or two pushed into the earth beside it.
static func hide_lean_to(seed_i: int) -> Node3D:
	var k := ArchKit.Kit.new()
	var rg := ArchMats.rng(seed_i + 4747)
	var w: float = rg.randf_range(2.0, 2.9)
	var d: float = rg.randf_range(1.6, 2.3)
	var h: float = rg.randf_range(1.5, 2.0)
	var back := Vector3(-d * 0.5, 0.0, 0.0)
	var ridge_a := Vector3(-d * 0.12, h, -w * 0.5)
	var ridge_b := Vector3(-d * 0.12, h, w * 0.5)
	k.tube("wood", [ridge_a - Vector3(0, 0, 0.15), ridge_b + Vector3(0, 0, 0.15)], 0.07, 6)
	for sgn in [-1.0, 1.0]:
		var top: Vector3 = ridge_a if sgn < 0 else ridge_b
		k.tube("wood", [Vector3(back.x - 0.25, -0.25, sgn * (w * 0.5 + 0.15)), top], 0.065, 6)
		k.tube("wood", [Vector3(d * 0.55, -0.25, sgn * (w * 0.5 - 0.10)), top], 0.06, 6)
	# hide sheet from the ridge down to the ground at the front
	var segs := 4
	for s in range(segs):
		var u0: float = float(s) / float(segs)
		var u1: float = float(s + 1) / float(segs)
		var z0: float = lerpf(-w * 0.5, w * 0.5, u0)
		var z1: float = lerpf(-w * 0.5, w * 0.5, u1)
		var sag0: float = sin(u0 * PI) * 0.14
		var sag1: float = sin(u1 * PI) * 0.14
		k.quadp(
			"hide",
			Vector3(-d * 0.12, h - sag0, z0),
			Vector3(-d * 0.12, h - sag1, z1),
			Vector3(d * 0.55, 0.02, z1 * 0.92),
			Vector3(d * 0.55, 0.02, z0 * 0.92)
		)
		k.quadp(
			"hide",
			Vector3(-d * 0.12, h - sag1, z1),
			Vector3(-d * 0.12, h - sag0, z0),
			Vector3(back.x - 0.2, 0.02, z0 * 0.9),
			Vector3(back.x - 0.2, 0.02, z1 * 0.9)
		)
	for i in range(rg.randi_range(1, 3)):
		k.tube(
			"bone",
			[
				Vector3(rg.randf_range(0.6, 1.6), -0.1, rg.randf_range(-1.4, 1.4)),
				Vector3(rg.randf_range(0.6, 1.6), rg.randf_range(0.3, 0.7), rg.randf_range(-1.4, 1.4))
			],
			0.045,
			5
		)
	return k.node("LeanTo")


## Sharpened stake driven into the ground, point up. MultiMesh source.
static func stake_mesh(seed_i: int) -> ArrayMesh:
	var k := ArchKit.Kit.new()
	var rg := ArchMats.rng(seed_i + 1717)
	var h: float = rg.randf_range(1.2, 2.0)
	var r: float = rg.randf_range(0.055, 0.085)
	k.lathe(
		"wood",
		PackedVector2Array([Vector2(r, -0.5), Vector2(r * 1.05, h * 0.6), Vector2(r * 0.8, h * 0.86), Vector2(0.008, h)]),
		7,
		Transform3D.IDENTITY,
		false,
		false,
		true
	)
	if rg.randf() < 0.30:
		k.tube("bone", [Vector3(-0.10, h - 0.28, 0.0), Vector3(0.12, h - 0.10, 0.05)], 0.05, 5)
	return k.commit()


## Weathered bone, for the camp floor.
static func bone_mesh(seed_i: int) -> ArrayMesh:
	var k := ArchKit.Kit.new()
	var rg := ArchMats.rng(seed_i + 2727)
	var L: float = rg.randf_range(0.35, 0.85)
	var r: float = rg.randf_range(0.030, 0.055)
	k.lathe(
		"bone",
		PackedVector2Array(
			[
				Vector2(r * 1.9, 0.0),
				Vector2(r * 2.1, r * 1.2),
				Vector2(r, r * 2.6),
				Vector2(r, L - r * 2.6),
				Vector2(r * 2.0, L - r * 1.2),
				Vector2(r * 1.8, L)
			]
		),
		7,
		Transform3D(Basis(Vector3.BACK, PI * 0.5), Vector3.ZERO),
		true,
		true,
		true
	)
	return k.commit()


## Roadside milestone: a rough dressed pillar with a chamfered cap.
static func milestone_mesh(seed_i: int) -> ArrayMesh:
	var k := ArchKit.Kit.new()
	var rg := ArchMats.rng(seed_i + 8383)
	var h: float = rg.randf_range(0.66, 0.98)
	var w: float = rg.randf_range(0.24, 0.32)
	var d: float = w * rg.randf_range(0.58, 0.78)
	var yaw: float = rg.randf_range(0.0, 0.7)
	var lo := ArchKit.ensure_cw([Vector2(w, d), Vector2(-w, d), Vector2(-w, -d), Vector2(w, -d)])
	var hi := ArchKit.ensure_cw(
		[Vector2(w * 0.86, d * 0.86), Vector2(-w * 0.86, d * 0.86), Vector2(-w * 0.86, -d * 0.86), Vector2(w * 0.86, -d * 0.86)]
	)
	var xf := Transform3D(Basis(Vector3.UP, yaw), Vector3.ZERO)
	k.band("stone", ArchKit.loop3(lo, -0.45, xf), ArchKit.loop3(hi, h - 0.09, xf), 0.0)
	k.band("carved", ArchKit.loop3(hi, h - 0.09, xf), ArchKit.loop3(ArchKit.scale_poly(hi, 0.72), h, xf), 0.0)
	k.cap("carved", ArchKit.loop3(ArchKit.scale_poly(hi, 0.72), h, xf), true)
	return k.commit()


## Flat paving slab, for the shrine forecourt and processional path.
static func flagstone_mesh(seed_i: int) -> ArrayMesh:
	var k := ArchKit.Kit.new()
	var rg := ArchMats.rng(seed_i + 5252)
	var n := 5
	var lo: Array = []
	var hi: Array = []
	for i in range(n):
		var th: float = TAU * float(i) / float(n) + rg.randf_range(-0.15, 0.15)
		var r: float = rg.randf_range(0.42, 0.68)
		lo.append(Vector3(r * cos(th), -0.30, -r * sin(th)))
		hi.append(Vector3(r * 0.97 * cos(th), rg.randf_range(-0.01, 0.03), -r * 0.97 * sin(th)))
	k.band("stone", lo, hi, 0.0)
	k.cap("stone", hi, true)
	return k.commit()


## Rounded boulder used as a stepping stone in the shallows.
static func stepping_stone_mesh(seed_i: int) -> ArrayMesh:
	var k := ArchKit.Kit.new()
	var rg := ArchMats.rng(seed_i + 9393)
	var n := 7
	var rings: Array = []
	for si in range(4):
		var u: float = float(si) / 3.0
		var ring: Array = []
		for i in range(n):
			var th: float = TAU * float(i) / float(n)
			var r: float = rg.randf_range(0.55, 0.85) * (1.0 - u * u * 0.45)
			ring.append(Vector3(r * cos(th), -0.9 + u * 1.25, -r * sin(th)))
		rings.append(ring)
	for si in range(3):
		k.band("stone", rings[si], rings[si + 1], 0.0)
	k.cap("stone", rings[3], true)
	return k.commit()
