class_name ArchMats
extends RefCounted
## Materials and seeded RNG shared by the procedural architecture builders that remain
## (ruins, camp furniture, steps, fences). The period buildings are GLB models now.

static var _mats: Dictionary = {}


static func mat(key: String) -> Material:
	if _mats.has(key):
		return _mats[key]
	var m: Material = null
	match key:
		"clay":
			m = Mats.pbr("clay_wall", 0.40)
		"clay_dark":
			var c := (Mats.pbr("clay_wall", 0.40) as StandardMaterial3D).duplicate()
			c.albedo_color = Color(0.34, 0.30, 0.26)
			m = c
		"thatch":
			m = Mats.pbr("thatch", 0.55)
		"thatch_fine":
			m = Mats.pbr("thatch", 1.6)
		"wood":
			m = Mats.pbr("wood_beam", 0.85)
		"stone":
			m = Mats.pbr("temple_stone", 0.32)
		"stone_fine":
			m = Mats.pbr("temple_stone", 0.70)
		"carved":
			m = Mats.pbr("carved_stone", 0.36)
		"carved_fine":
			m = Mats.pbr("carved_stone", 0.85)
		"terracotta":
			m = Mats.pbr("terracotta", 0.65)
		"pot":
			# terracotta_albedo is a bright orange roof-tile sheet. At uv_scale 1.5 a
			# 40 cm water pot spans less than one texture repeat, so it came out flat
			# saturated orange: from ten metres the pots by the well read as pumpkins
			# lying on the grass, and at dusk they looked emissive. Tighter UVs so the
			# mottling actually shows at pot scale, and a tint that drops it to the
			# value of unglazed fired clay.
			var pt := (Mats.pbr("terracotta", 3.4) as StandardMaterial3D).duplicate()
			pt.albedo_color = Color(0.56, 0.50, 0.48)
			# terracotta_rough is a glossy sheet meant for fired roof tiles. On a lathed
			# pot it put a highlight all down one side, which is what made the pots read
			# as balloons rather than as clay. Unglazed water pots are dead matte.
			pt.roughness_texture = null
			pt.roughness = 0.96
			pt.metallic_specular = 0.25
			m = pt
		"cane":
			# baskets borrowed the thatch sheet untinted and read as blocks of butter
			var cn := (Mats.pbr("thatch", 3.2) as StandardMaterial3D).duplicate()
			cn.albedo_color = Color(0.70, 0.58, 0.40)
			m = cn
		"brick":
			m = Mats.pbr("brick_ruin", 0.48)
		"carved_ruin":
			var cr := (Mats.pbr("carved_stone", 0.34) as StandardMaterial3D).duplicate()
			cr.albedo_color = Color(0.72, 0.73, 0.65)
			m = cr
		"stone_ruin":
			# The ruin floor and its rubble were sharing the temple's dressed stone, so
			# a hall abandoned for centuries was brighter and cleaner than the shrine
			# that is still in use. Weather it: darker, greyer, no gloss.
			var sr := (Mats.pbr("temple_stone", 0.30) as StandardMaterial3D).duplicate()
			sr.albedo_color = Color(0.70, 0.71, 0.63)
			m = sr
		"brass":
			m = Mats.brass()
		"dirt":
			m = Mats.pbr("dirt", 0.30)
		"bed":
			# Exposed rubble bedding under a ruined pavement.
			#
			# It started as `dirt`, whose sheet averages sRGB (91, 50, 30) - a strong red
			# laterite. Spread over a 21 x 13 m platform in sunlight that read as a sheet
			# of red plastic laid on the grass, and no albedo tint fixes it: a tint can
			# only scale the channels, and this needs the red pulled DOWN relative to the
			# other two. `rock` averages (115, 105, 85), which is the neutral grey-tan of
			# stone dust and broken mortar, so the bed uses that instead and is only
			# darkened enough to sit under the surviving slabs.
			var bd := (Mats.pbr("rock", 0.42) as StandardMaterial3D).duplicate()
			bd.albedo_color = Color(0.82, 0.80, 0.76)
			m = bd
		"mud":
			m = Mats.pbr("mud_river", 0.35)
		"hide":
			# The raw demon hide reads cold grey in sunlight, which looked like sheet
			# metal on a lean-to. Warm it toward tanned leather.
			var h := (Mats.pbr("demon_hide", 0.45, "demon_hide") as StandardMaterial3D).duplicate()
			h.cull_mode = BaseMaterial3D.CULL_DISABLED
			h.albedo_color = Color(0.86, 0.66, 0.50)
			m = h
		"cloth_s":
			m = _cloth("cloth_saffron")
		"cloth_i":
			m = _cloth("cloth_indigo")
		"cloth_w":
			m = _cloth("cloth_white")
		"rope":
			m = Mats.flat(Color(0.70, 0.60, 0.42), 0.95)
		"bone":
			m = Mats.flat(Color(0.80, 0.77, 0.68), 0.65)
		"ash":
			m = Mats.flat(Color(0.56, 0.53, 0.49), 1.0)
		"char":
			m = Mats.flat(Color(0.31, 0.25, 0.21), 0.92)
		"dark":
			m = Mats.flat(Color(0.035, 0.030, 0.026), 1.0)
		"flame":
			var f := StandardMaterial3D.new()
			f.albedo_color = Color(1.0, 0.72, 0.30)
			f.emission_enabled = true
			f.emission = Color(1.0, 0.66, 0.24)
			f.emission_energy_multiplier = 6.0
			f.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			m = f
		_:
			m = Mats.flat(Color(0.6, 0.6, 0.6))
	_mats[key] = m
	return m


static func _cloth(base: String) -> Material:
	var c := (Mats.pbr(base, 0.9, base) as StandardMaterial3D).duplicate()
	c.cull_mode = BaseMaterial3D.CULL_DISABLED
	return c


static func rng(seed_i: int) -> RandomNumberGenerator:
	var r := RandomNumberGenerator.new()
	r.seed = hash(seed_i * 2654435761 + 1013904223)
	return r
