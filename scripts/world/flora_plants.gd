class_name FloraPlants
extends RefCounted
## The non-tree plants of the Ramayana's landscape: bamboo clumps, plantain (banana) by
## the huts, tulsi, kusha/darbha grass and lotus on still water. All draw with the same
## card shader and atlases as the trees (tools/assets/flora/gen_leaf_cards.py).
##
## No reference to TreeBuilder (it references this); `s` is a TreeBuilder.Surf, untyped.


static func build(bark, leaf, rng: RandomNumberGenerator, species: int, variant: int, lod: int) -> void:
	match species:
		FloraSpecies.BAMBOO:
			_bamboo(bark, leaf, rng, variant, lod)
		FloraSpecies.PLANTAIN:
			_plantain(bark, leaf, rng, variant, lod)
		FloraSpecies.TULSI:
			_tulsi(bark, leaf, rng, variant, lod)
		FloraSpecies.KUSHA:
			_kusha(leaf, rng, variant, lod)
		_:
			_lotus(leaf, rng, variant, lod)


# --- Bamboo ----------------------------------------------------------------
## A clump: culms leave a tight ring, rise nearly straight, bow outward in the top third
## and carry drooping sprays of narrow leaves. Node swellings are a radius zig-zag.
static func _bamboo(bark, leaf, rng: RandomNumberGenerator, variant: int, lod: int) -> void:
	var full := lod == 0
	var n: int = (9 + variant * 2) if full else 5
	var cfg := FloraSpecies.card_spec(FloraSpecies.BAMBOO, lod)
	var rings: int = 17 if full else 6
	var clump_hub := Vector3(0, 5.0, 0)
	for c in range(n):
		var a := rng.randf() * TAU
		var base := Vector3(cos(a), 0.0, sin(a)) * rng.randf_range(0.0, 0.85)
		var height: float = rng.randf_range(7.0, 10.5) + float(variant) * 0.6
		var out := Vector3(cos(a), 0.0, sin(a))
		var bow: float = rng.randf_range(0.8, 2.2)
		var pts := PackedVector3Array()
		var radii := PackedFloat32Array()
		var flex := PackedFloat32Array()
		var ao := PackedFloat32Array()
		var r0: float = rng.randf_range(0.04, 0.06)
		for i in range(rings):
			var t := float(i) / float(rings - 1)
			pts.push_back(base + out * (bow * pow(t, 2.6)) + Vector3(0, height * t - 0.3, 0))
			var node: float = 1.0 + (0.28 if (i % 2 == 0 and full) else 0.0)
			radii.push_back(lerpf(r0, r0 * 0.45, t) * node)
			flex.push_back(t * t * 0.5)
			ao.push_back(lerpf(0.55, 1.0, t))
		FloraKit.tube(bark, pts, radii, flex, ao, 5 if full else 4, 1.4, 0.0, 0.0)
		var sprays: int = 6 if full else 2
		for k in range(sprays):
			var t2: float = 0.52 + 0.48 * float(k) / float(sprays)
			var p: Vector3 = pts[int(t2 * float(rings - 1))]
			var grow := (out * 0.9 + Vector3(rng.randf_range(-0.5, 0.5), 0.5, rng.randf_range(-0.5, 0.5))).normalized()
			FloraCards.cluster(leaf, rng, p, grow, clump_hub, cfg, 0.9, 0.65 + 0.35 * t2)


# --- Plantain --------------------------------------------------------------
static func _plantain(bark, leaf, rng: RandomNumberGenerator, variant: int, lod: int) -> void:
	var full := lod == 0
	var h: float = rng.randf_range(2.5, 3.3) + float(variant) * 0.25
	var pts := PackedVector3Array()
	var radii := PackedFloat32Array()
	var flex := PackedFloat32Array()
	var ao := PackedFloat32Array()
	var rings := 6 if full else 3
	for i in range(rings):
		var t := float(i) / float(rings - 1)
		pts.push_back(Vector3(0, lerpf(-0.2, h, t), 0))
		radii.push_back(lerpf(0.21, 0.12, t))
		flex.push_back(t * 0.15)
		ao.push_back(lerpf(0.6, 1.0, t))
	FloraKit.tube(bark, pts, radii, flex, ao, 8 if full else 5, 1.2, 0.1, 0.0)
	var crown := Vector3(0, h, 0)
	var n: int = (8 if full else 5) + (variant % 2)
	for i in range(n):
		var yaw := TAU * (float(i) + rng.randf_range(-0.25, 0.25)) / float(n)
		var pitch: float = rng.randf_range(0.45, 1.25)  # radians above horizontal at the base
		_paddle(leaf, rng, crown, yaw, pitch, rng.randf_range(2.1, 2.9), rng.randf_range(0.62, 0.82), full)


## One banana leaf: an arched strip, folded along its midrib, drooping toward the tip.
static func _paddle(
	leaf, rng: RandomNumberGenerator, at: Vector3, yaw: float, pitch: float, length: float, width: float, full: bool
) -> void:
	var rows: int = 6 if full else 3
	var fwd := Vector3(cos(yaw), 0.0, sin(yaw))
	var side := Vector3(-fwd.z, 0.0, fwd.x)
	var uvr := FloraCards.cell_uv(rng.randi() % 4)
	var phase := rng.randf()
	var hue := 0.5 + rng.randf_range(-0.2, 0.2)
	var droop: float = rng.randf_range(1.5, 2.3)
	var p := at
	var ids: Array = []
	var cur_pitch := pitch
	for j in range(rows + 1):
		var t := float(j) / float(rows)
		if j > 0:
			cur_pitch = pitch - droop * t
			p += (fwd * cos(cur_pitch) + Vector3.UP * sin(cur_pitch)) * (length / float(rows))
		var tang := (fwd * cos(cur_pitch) + Vector3.UP * sin(cur_pitch)).normalized()
		var nrm := tang.cross(side).normalized()
		if nrm.y < 0.0:
			nrm = -nrm
		var w: float = width * 0.5 * (0.35 + 0.65 * sin(minf(t * 1.1 + 0.12, 1.0) * PI * 0.55 + 0.4)) if t < 0.99 else width * 0.18
		for i in range(3):
			var cx := float(i - 1)
			var q := p + side * (cx * w) + nrm * (0.07 * width * (1.0 - absf(cx)))
			var col := Color(clampf(0.25 + t * 0.75, 0.0, 1.0), 0.9, hue, phase)
			var uv := Vector2(uvr.position.x + uvr.size.x * (0.5 + cx * 0.25), uvr.position.y + uvr.size.y * (1.0 - t))
			ids.push_back(leaf.vert(q, nrm, side, col, uv))
	for j in range(rows):
		for i in range(2):
			var a: int = ids[j * 3 + i]
			var b: int = ids[j * 3 + i + 1]
			var c: int = ids[(j + 1) * 3 + i + 1]
			var d: int = ids[(j + 1) * 3 + i]
			leaf.quad(a, b, c, d, Vector3.UP)


# --- Tulsi and kusha -------------------------------------------------------
static func _tulsi(bark, leaf, rng: RandomNumberGenerator, _variant: int, lod: int) -> void:
	var full := lod == 0
	var h := rng.randf_range(0.55, 0.85)
	var pts := PackedVector3Array([Vector3(0, -0.1, 0), Vector3(0, h * 0.5, 0), Vector3(0, h, 0)])
	FloraKit.tube(
		bark,
		pts,
		PackedFloat32Array([0.03, 0.022, 0.014]),
		PackedFloat32Array([0.0, 0.2, 0.4]),
		PackedFloat32Array([0.6, 0.8, 1.0]),
		4,
		0.6,
		0.0,
		0.0
	)
	var cfg := FloraSpecies.card_spec(FloraSpecies.TULSI, lod)
	FloraKit.shell(leaf, rng, Vector3(0, h * 0.6, 0), 0.30, h * 0.5, 9 if full else 4, cfg, 0.8, 0.2, 0.15)


static func _kusha(leaf, rng: RandomNumberGenerator, variant: int, lod: int) -> void:
	var cfg := FloraCards.card_cfg()
	cfg["size"] = 0.85 + float(variant) * 0.1
	cfg["aspect"] = 1.05
	cfg["cards"] = 3 if lod == 0 else 2
	cfg["bulge"] = 0.04
	cfg["droop"] = 0.32
	cfg["tilt"] = 0.25
	cfg["segs"] = 2 if lod == 0 else 1
	cfg["hue_spread"] = 0.12
	var n: int = 4 if lod == 0 else 2
	for i in range(n):
		var a := rng.randf() * TAU
		var p := Vector3(cos(a), 0.0, sin(a)) * rng.randf_range(0.0, 0.35)
		FloraCards.cluster(leaf, rng, p, Vector3.UP, Vector3(0, -0.5, 0), cfg, 0.9, 0.9)


# --- Lotus -----------------------------------------------------------------
## A raft of pads lying on the water plane (y = 0 is the water surface) with a few flowers.
static func _lotus(leaf, rng: RandomNumberGenerator, variant: int, lod: int) -> void:
	var full := lod == 0
	var pads: int = (8 + variant) if full else 5
	for i in range(pads):
		var a := rng.randf() * TAU
		var c := Vector3(cos(a), 0.0, sin(a)) * (0.4 + 1.9 * sqrt(rng.randf()))
		_pad(leaf, rng, c, rng.randf_range(0.30, 0.52), 12 if full else 8)
	var cfg := FloraCards.card_cfg()
	cfg["size"] = 0.85
	cfg["aspect"] = 1.0
	cfg["cards"] = 2
	cfg["bulge"] = 0.0
	cfg["droop"] = 0.0
	cfg["tilt"] = 0.0
	cfg["segs"] = 1
	cfg["cells"] = [2, 3]
	cfg["hue_spread"] = 0.05
	for i in range(3 if full else 1):
		var a2 := rng.randf() * TAU
		var p := Vector3(cos(a2), 0.0, sin(a2)) * rng.randf_range(0.5, 1.8)
		FloraCards.cluster(leaf, rng, p, Vector3.UP, Vector3(0, -1.0, 0), cfg, 0.1, 1.0)


static func _pad(leaf, rng: RandomNumberGenerator, c: Vector3, radius: float, sides: int) -> void:
	var uvr := FloraCards.cell_uv(rng.randi() % 2)
	var uc := uvr.get_center()
	var col := Color(0.05, 1.0, 0.5 + rng.randf_range(-0.15, 0.15), rng.randf())
	var yaw := rng.randf() * TAU
	var centre: int = leaf.vert(c + Vector3(0, 0.025, 0), Vector3.UP, Vector3.RIGHT, col, uc)
	var ring: Array = []
	for k in range(sides):
		var th := yaw + TAU * float(k) / float(sides)
		var d := Vector3(cos(th), 0.0, sin(th))
		var uv := uc + Vector2(cos(th - yaw), sin(th - yaw)) * (uvr.size.x * 0.47)
		ring.push_back(leaf.vert(c + d * radius + Vector3(0, 0.045, 0), (Vector3.UP + d * 0.25).normalized(), Vector3.RIGHT, col, uv))
	for k in range(sides):
		var a: int = ring[k]
		var b: int = ring[(k + 1) % sides]
		if _up(leaf, centre, a, b):
			leaf.tri(centre, a, b)
		else:
			leaf.tri(centre, b, a)


## True when (a, b, c) wound this way is front-facing for a viewer above. Godot front faces
## are clockwise, so the visible side is where (b-a) x (c-a) points AWAY.
static func _up(leaf, a: int, b: int, c: int) -> bool:
	var cr: Vector3 = (leaf.v[b] - leaf.v[a]).cross(leaf.v[c] - leaf.v[a])
	return cr.y < 0.0
