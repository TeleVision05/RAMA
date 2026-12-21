class_name FloraScatter
extends RefCounted
## Where the flora-pass species grow. Called from Vegetation._bake_scatter after the main
## forest, with the same occupancy grid, so spacing is shared with every other tree.
## `veg` is the Vegetation node, taken untyped because Vegetation references this file.
##
## The idea is Valmiki's geography, not a noise field:
##   pipal       village green and shrine, sparsely in the forest
##   ashoka      gardens: a ring round the village, the sacred grove, the hermitage camp
##   arjuna,jamun   the river banks, in drifts
##   bamboo      damp forest, in clumps
##   plantain    beside the huts and the fields
##   tulsi       at the village, the shrine and the hermitage
##   kusha       meadow, field margin and the river's edge (the sacrificial grass)
##   lotus       the grove pond and the shallows of the river
##   thorn scrub (bush, dry-tinted) the badlands and boulder country


static func place(veg, occ: Dictionary, rng: RandomNumberGenerator) -> void:
	var T = TreeBuilder.Species
	_ashoka_garden(veg, occ, rng)
	_rings(veg, occ, rng, WorldMap.P_VILLAGE, 28.0, 64.0, T.PIPAL, 9, 8.0)
	_rings(veg, occ, rng, WorldMap.P_SHRINE, 24.0, 52.0, T.PIPAL, 6, 8.0)
	_rings(veg, occ, rng, WorldMap.P_VILLAGE, 30.0, 78.0, T.ASHOKA, 9, 7.0)
	_rings(veg, occ, rng, WorldMap.P_HIDDEN_GROVE, 8.0, 50.0, T.ASHOKA, 9, 6.0)
	_rings(veg, occ, rng, WorldMap.P_FOREST_CAMP, 10.0, 46.0, T.ASHOKA, 5, 7.0)
	_rings(veg, occ, rng, WorldMap.P_VILLAGE, 27.0, 52.0, T.PLANTAIN, 24, 2.6)
	_rings(veg, occ, rng, WorldMap.P_FIELDS, 8.0, 52.0, T.PLANTAIN, 10, 3.0)
	_rings(veg, occ, rng, WorldMap.P_VILLAGE, 27.0, 46.0, T.TULSI, 16, 1.6)
	_rings(veg, occ, rng, WorldMap.P_SHRINE, 23.0, 40.0, T.TULSI, 9, 1.6)
	_rings(veg, occ, rng, WorldMap.P_FOREST_CAMP, 6.0, 34.0, T.TULSI, 8, 1.6)
	_river_banks(veg, occ, rng)
	_bamboo(veg, occ, rng)
	_kusha(veg, occ, rng)
	_thorn_scrub(veg, occ, rng)
	_lotus(veg, occ, rng)


## The Ashoka garden at Lanka: the story's own grove (StoryPlanGarden), grown here so it is the
## forest's ashoka, dense dark crowns with orange-red blossom, and not a model of ours. The
## first tree is the great one over Sita's plinth.
static func _ashoka_garden(veg, occ: Dictionary, rng: RandomNumberGenerator) -> void:
	for t in StoryPlanGarden.trees(veg.map):
		var p: Vector2 = t.p
		if veg.map.water_depth_at(p.x, p.y) > 0.0:
			continue
		veg._add(p, TreeBuilder.Species.ASHOKA, rng.randi() % 3, float(t.scale), occ, 1.0)


## `count` plants dropped in an annulus round `centre`; the site rules still apply.
static func _rings(
	veg, occ: Dictionary, rng: RandomNumberGenerator, centre: Vector2, r0: float, r1: float, species: int, count: int, spacing: float
) -> void:
	var tries := count * 12
	var placed := 0
	var plantlike := species == TreeBuilder.Species.PLANTAIN or species == TreeBuilder.Species.TULSI
	while tries > 0 and placed < count:
		tries -= 1
		var a := rng.randf() * TAU
		var r := rng.randf_range(r0, r1)
		var p := centre + Vector2(cos(a), sin(a)) * r
		if not veg._site_ok(p, 4.0 if plantlike else 8.0, 0.40):
			continue
		var before: int = veg._pos.size()
		veg._add(p, species, rng.randi() % 3, rng.randf_range(0.85, 1.25), occ, spacing)
		if veg._pos.size() > before:
			placed += 1


## Arjuna and jamun along the Godavari, in drifts of two to four with gaps between.
static func _river_banks(veg, occ: Dictionary, rng: RandomNumberGenerator) -> void:
	var pts: Array[Vector2] = veg.map.river_points()
	var i := 1
	while i < pts.size() - 2:
		var dir := pts[i + 1] - pts[i - 1]
		if dir.length_squared() > 1e-6 and rng.randf() < 0.8:
			var perp := dir.normalized().orthogonal()
			var species := TreeBuilder.Species.ARJUNA if rng.randf() < 0.55 else TreeBuilder.Species.JAMUN
			for k in range(rng.randi_range(1, 3)):
				var side := 1.0 if rng.randf() < 0.5 else -1.0
				var p := pts[i] + perp * side * rng.randf_range(10.0, 24.0) + dir.normalized() * rng.randf_range(-5.0, 5.0)
				if veg._site_ok(p, 8.0, 0.38):
					veg._add(p, species, rng.randi() % 3, rng.randf_range(0.85, 1.25), occ, 4.0)
		i += 2


## Bamboo likes damp ground: clumps where the forest is thick and the soil is wet or near water.
static func _bamboo(veg, occ: Dictionary, rng: RandomNumberGenerator) -> void:
	var step := 11.0
	var g := int(WorldMap.WORLD_SIZE / step)
	for j in range(g):
		for i in range(g):
			var p := Vector2(-WorldMap.HALF + (float(i) + rng.randf()) * step, -WorldMap.HALF + (float(j) + rng.randf()) * step)
			var fd: float = veg.map.forest_density(p)
			var d_riv: float = veg.map.river_dist(p)
			var damp: float = clampf(veg.map.wet_at(p.x, p.y) * 1.2 + (1.0 - d_riv / 110.0) * 0.5, 0.0, 1.0)
			if fd < 0.3 or rng.randf() > 0.55 * damp:
				continue
			if veg._site_ok(p, 8.0, 0.42):
				veg._add(p, TreeBuilder.Species.BAMBOO, rng.randi() % 3, rng.randf_range(0.9, 1.25), occ, 4.0)


static func _kusha(veg, occ: Dictionary, rng: RandomNumberGenerator) -> void:
	var step := 6.0
	var g := int(WorldMap.WORLD_SIZE / step)
	for j in range(g):
		for i in range(g):
			var p := Vector2(-WorldMap.HALF + (float(i) + rng.randf()) * step, -WorldMap.HALF + (float(j) + rng.randf()) * step)
			var b: int = veg.map.biome_at(p.x, p.y)
			var chance := 0.0
			if b == WorldMap.Biome.MEADOW:
				chance = 0.13
			elif b == WorldMap.Biome.FIELD:
				chance = 0.05
			if veg.map.river_dist(p) < 34.0:
				chance += 0.10
			if p.distance_to(WorldMap.P_SHRINE) < 60.0:
				chance += 0.12
			if rng.randf() < chance and veg._site_ok(p, 3.0, 0.45):
				veg._add(p, TreeBuilder.Species.KUSHA, rng.randi() % 3, rng.randf_range(0.8, 1.4), occ, 1.3)


## Dry boulder country: low, wiry, small-leaved scrub. It is the BUSH species; the
## per-instance dryness already pulls its leaves toward straw out there.
static func _thorn_scrub(veg, occ: Dictionary, rng: RandomNumberGenerator) -> void:
	var step := 3.6
	var g := int(WorldMap.WORLD_SIZE / step)
	for j in range(g):
		for i in range(g):
			var p := Vector2(-WorldMap.HALF + (float(i) + rng.randf()) * step, -WorldMap.HALF + (float(j) + rng.randf()) * step)
			var d_bad := p.distance_to(WorldMap.P_BADLANDS)
			var b: int = veg.map.biome_at(p.x, p.y)
			var chance := 0.0
			if d_bad < 170.0:
				chance = 0.16 * (1.0 - d_bad / 170.0)
			if b == WorldMap.Biome.ROCK:
				chance += 0.10
			if rng.randf() < chance and veg._site_ok(p, 3.0, 0.6):
				veg._add(p, TreeBuilder.Species.BUSH, rng.randi() % 2, rng.randf_range(0.55, 1.0), occ, 1.8)


## Lotus: patches on the grove pond and in the shallows at the river's edge.
static func _lotus(veg, occ: Dictionary, rng: RandomNumberGenerator) -> void:
	var c: Vector2 = RiverWater.GROVE_POND
	var low: float = veg.map.height_at(c.x, c.y)
	for gz in range(-10, 11):
		for gx in range(-10, 11):
			var q := c + Vector2(float(gx), float(gz)) * 2.0
			low = minf(low, veg.map.height_at(q.x, q.y))
	var level: float = low + 0.30
	for k in range(26):
		var a := rng.randf() * TAU
		var p := c + Vector2(cos(a), sin(a)) * rng.randf_range(0.0, 11.0)
		var h: float = veg.map.height_at(p.x, p.y)
		if h < level - 0.08 and h > level - 1.3:
			veg._add(p, TreeBuilder.Species.LOTUS, rng.randi() % 3, rng.randf_range(0.9, 1.4), occ, 3.4, level + 0.02)
	var pts: Array[Vector2] = veg.map.river_points()
	var i := 0
	while i < pts.size():
		if rng.randf() < 0.20:
			var p2 := pts[i] + Vector2(rng.randf_range(-6.0, 6.0), rng.randf_range(-6.0, 6.0))
			var depth: float = veg.map.water_depth_at(p2.x, p2.y)
			if depth > 0.15 and depth < 0.65:
				veg._add(
					p2,
					TreeBuilder.Species.LOTUS,
					rng.randi() % 3,
					rng.randf_range(0.9, 1.3),
					occ,
					3.4,
					veg.map.water_y_at(p2.x, p2.y) + 0.02
				)
		i += 1
