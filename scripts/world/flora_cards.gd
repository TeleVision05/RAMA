class_name FloraCards
extends RefCounted
## Leaf-cluster cards: the canopy primitive.
##
## WHY CARDS AGAIN. Canopies used to be built of single leaves, each two to ten flat
## triangles with an opaque texture, so every outline was a straight-edged diamond and no
## amount of texture resolution could round it (diagnosis in the commit message). A card
## moves the outline into an alpha channel: one card carries a dozen antialiased leaves of
## the species' true shape (tools/assets/flora/gen_leaf_cards.py), and an alpha scissor
## on a mip-mapped 512 px cell keeps that outline smooth at any distance.
##
## WHY THEY ARE NOT FLAT. The old complaint about cards was that they were 2D. Three
## things answer it: a card is a CURVED sheet (3 x 3 vertices, bulged across and drooping
## along its length); a cluster is two or three cards fanned about the growth axis and
## tilted off it, so a ray from any side crosses several at different depths; and the
## vertex normals are blended toward the direction away from the crown centre, so a card
## lights like a piece of the crown's surface rather than like a plank.
##
## Nothing here references TreeBuilder (TreeBuilder references this): `s` is a
## TreeBuilder.Surf taken untyped, used only through .vert() and .quad().
##
## VERTEX COLOUR CONTRACT, shared with foliage.gdshader:
##   r flex (wind), g baked AO, b per-card hue jitter, a per-cluster flutter phase.

## Atlas is 2 x 2 cells; the inset keeps bilinear and mip taps from bleeding into a
## neighbour cell.
const CELL_INSET := 0.006


static func cell_uv(cell: int) -> Rect2:
	var cx := float(cell % 2) * 0.5
	var cy := float(cell / 2) * 0.5
	return Rect2(cx + CELL_INSET, cy + CELL_INSET, 0.5 - CELL_INSET * 2.0, 0.5 - CELL_INSET * 2.0)


## Card parameters shared by every species; callers override per species.
static func card_cfg() -> Dictionary:
	return {
		"size": 1.4,  # card width in metres; height is size * aspect
		"aspect": 0.85,
		"cards": 2,  # cards per cluster
		"bulge": 0.10,  # centre column pushed out, as a fraction of width
		"droop": 0.30,  # top edge folded outward/down, as a fraction of height
		"tilt": 0.55,  # radians each card leans off the growth axis
		"segs": 2,  # 2 -> 3 x 3 vertices (8 tris); 1 -> one quad (2 tris)
		"normal_blend": 0.72,  # 0 = geometric card normal, 1 = pure away-from-crown
		"cells": [0, 1, 2, 3],  # atlas cells this species draws from
		"flower_cells": [],  # cells used with probability flower_frac
		"flower_frac": 0.0,
		"hue_spread": 0.22,
	}


static func card_tris(cfg: Dictionary) -> int:
	var sg: int = int(cfg.segs)
	return int(cfg.cards) * sg * sg * 2


## One cluster rooted at `at`, growing along `grow`. `hub` is the crown centre used for
## the outward normals and for deciding which face of a card is "outside".
static func cluster(
	s, rng: RandomNumberGenerator, at: Vector3, grow: Vector3, hub: Vector3, cfg: Dictionary, flex: float, ao: float
) -> void:
	var g := grow.normalized()
	if g.length_squared() < 1e-8:
		g = Vector3.UP
	var out := at - hub
	if out.length_squared() < 1e-6:
		out = g
	out = out.normalized()
	var side0 := g.cross(Vector3.UP)
	if side0.length_squared() < 1e-6:
		side0 = g.cross(Vector3.RIGHT)
	side0 = side0.normalized().rotated(g, rng.randf() * TAU)
	var phase := rng.randf()
	var n: int = int(cfg.cards)
	for k in range(n):
		var yaw := PI * (float(k) + rng.randf_range(-0.2, 0.2)) / float(n)
		var right := side0.rotated(g, yaw)
		# Lean the card's growth axis away from the cluster axis, alternating sides.
		var lean: float = float(cfg.tilt) * (1.0 if k % 2 == 0 else -0.6) * rng.randf_range(0.6, 1.2)
		var up := g.rotated(right, lean).normalized()
		_card(s, rng, at, right, up, out, cfg, flex, ao, phase, _pick_cell(rng, cfg))


static func _pick_cell(rng: RandomNumberGenerator, cfg: Dictionary) -> int:
	var fl: Array = cfg.flower_cells
	if not fl.is_empty() and rng.randf() < float(cfg.flower_frac):
		return int(fl[rng.randi() % fl.size()])
	var cells: Array = cfg.cells
	return int(cells[rng.randi() % cells.size()])


static func _card(
	s,
	rng: RandomNumberGenerator,
	at: Vector3,
	right: Vector3,
	up: Vector3,
	out: Vector3,
	cfg: Dictionary,
	flex: float,
	ao: float,
	phase: float,
	cell: int
) -> void:
	var w: float = float(cfg.size) * rng.randf_range(0.85, 1.12)
	var h: float = w * float(cfg.aspect)
	var fwd := right.cross(up).normalized()  # card plane normal (either side)
	if fwd.dot(out) < 0.0:
		fwd = -fwd
	var segs: int = int(cfg.segs)
	var uvr := cell_uv(cell)
	var hue: float = 0.5 + rng.randf_range(-1.0, 1.0) * float(cfg.hue_spread)
	var nb: float = float(cfg.normal_blend)
	var ids: Array = []
	for j in range(segs + 1):
		var v := float(j) / float(segs)  # 0 base .. 1 tip
		for i in range(segs + 1):
			var u := float(i) / float(segs)  # 0 left .. 1 right
			var cx := u * 2.0 - 1.0
			# Across: the centre column bulges toward the viewer so the sheet has a
			# crown, not a crease. Along: the tip folds outward and down.
			var p := at + right * (cx * w * 0.5) + up * (v * h)
			p += fwd * (w * float(cfg.bulge) * (1.0 - cx * cx) * (0.35 + 0.65 * v))
			p += fwd * (h * float(cfg.droop) * v * v) - Vector3.UP * (h * float(cfg.droop) * 0.55 * v * v)
			var outward := (p - at + out * (h * 0.5)).normalized()
			var nrm := fwd.lerp(outward.lerp(out, 0.45), nb).normalized()
			var col := Color(clampf(flex * (0.25 + 0.75 * v) + 0.0, 0.0, 1.0), clampf(ao * (0.78 + 0.22 * v), 0.0, 1.0), hue, phase)
			var uv := Vector2(uvr.position.x + uvr.size.x * u, uvr.position.y + uvr.size.y * (1.0 - v))
			ids.push_back(s.vert(p, nrm, right, col, uv))
	var stride := segs + 1
	for j in range(segs):
		for i in range(segs):
			var a: int = ids[j * stride + i]
			var b: int = ids[j * stride + i + 1]
			var c: int = ids[(j + 1) * stride + i + 1]
			var d: int = ids[(j + 1) * stride + i]
			s.quad(a, b, c, d, fwd)
