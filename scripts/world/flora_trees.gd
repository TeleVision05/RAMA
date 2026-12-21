class_name FloraTrees
extends RefCounted
## The broadleaf species added by the flora pass: pipal, ashoka, jamun, arjuna. Each is a
## parametric trunk, a ring of limbs that run out under the crown, and a crown of
## leaf-cluster cards (FloraCards) on an ellipsoid shell. What makes them different trees
## is the table below, not code: trunk proportions, bark, crown shape and droop.
##
## Valmiki's forests, in the order the table is written:
##   PIPAL   (ashvattha)  pale smooth bark, a wide spreading crown of pale heart leaves
##   ASHOKA  (Saraca)     a short bole under a dense dark dome, studded with orange-red flowers
##   JAMUN                tall straight bole, narrow dense dark oval crown
##   ARJUNA               high buttressed trunk with fluted base, flat umbrella crown with hanging shoots
##
## No reference to TreeBuilder (it references this).


## Per-species numbers. `v` is the variant 0..2 and nudges size; every variant also gets its
## own RNG stream in TreeBuilder.mesh, so the three differ in branching too.
static func params(species: int, v: int) -> Dictionary:
	var f := float(v)
	match species:
		FloraSpecies.PIPAL:
			return {
				"trunk":
				{
					"h": 6.4 + f * 0.7,
					"base_r": 0.52,
					"top": 0.46,
					"flare": 1.5,
					"wander": 0.9,
					"sides": 8,
					"bark_v": 2.4,
					"flute": 0.8,
					"rings": 8
				},
				"crown": {"r": 5.4 + f * 0.5, "h": 3.1 + f * 0.2, "up": 1.5, "count": 70, "thick": 0.7, "lift": 0.1, "droop": 0.30},
				"limbs": {"n": 6, "y0": 0.62, "y1": 0.95, "up": 0.7, "len": 0.80, "rad": 0.20},
			}
		FloraSpecies.ASHOKA:
			return {
				"trunk":
				{
					"h": 2.1 + f * 0.25,
					"base_r": 0.26,
					"top": 0.62,
					"flare": 0.6,
					"wander": 0.4,
					"sides": 7,
					"bark_v": 2.0,
					"flute": 0.3,
					"rings": 5
				},
				"crown": {"r": 3.2 + f * 0.3, "h": 3.0 + f * 0.25, "up": 2.4, "count": 78, "thick": 0.72, "lift": 0.15, "droop": 0.22},
				"limbs": {"n": 5, "y0": 0.55, "y1": 0.95, "up": 1.0, "len": 0.85, "rad": 0.18},
			}
		FloraSpecies.JAMUN:
			return {
				"trunk":
				{
					"h": 6.2 + f * 0.8,
					"base_r": 0.46,
					"top": 0.42,
					"flare": 1.0,
					"wander": 0.5,
					"sides": 8,
					"bark_v": 2.6,
					"flute": 0.5,
					"rings": 8
				},
				"crown": {"r": 3.8 + f * 0.3, "h": 4.4 + f * 0.4, "up": 2.7, "count": 84, "thick": 0.74, "lift": 0.2, "droop": 0.28},
				"limbs": {"n": 5, "y0": 0.55, "y1": 0.92, "up": 1.1, "len": 0.65, "rad": 0.2},
			}
		_:  # ARJUNA
			return {
				"trunk":
				{
					"h": 8.2 + f * 0.8,
					"base_r": 0.58,
					"top": 0.40,
					"flare": 2.1,
					"wander": 0.5,
					"sides": 9,
					"bark_v": 3.2,
					"flute": 1.1,
					"rings": 9
				},
				"crown": {"r": 5.0 + f * 0.5, "h": 2.7 + f * 0.2, "up": 0.7, "count": 72, "thick": 0.72, "lift": 0.0, "droop": 0.55},
				"limbs": {"n": 6, "y0": 0.70, "y1": 0.96, "up": 0.5, "len": 0.85, "rad": 0.18},
			}


static func build(bark, leaf, rng: RandomNumberGenerator, species: int, variant: int, lod: int) -> void:
	var P := params(species, variant)
	var tp: Dictionary = P.trunk
	var cr: Dictionary = P.crown
	var lm: Dictionary = P.limbs
	var pts := FloraKit.trunk(bark, rng, tp, lod)
	var h: float = tp.h
	var hub := Vector3(pts[pts.size() - 1].x * 0.7, h + float(cr.up), pts[pts.size() - 1].z * 0.7)
	var full := lod == 0
	var lp := {
		"segs": 4 if full else 2,
		"sides": 5 if full else 4,
		"tip": 0.30,
		"grav": 0.04,
		"wobble": 0.28,
		"flex0": 0.12,
		"flex_step": 0.22,
		"flex_span": 0.24,
		"ao0": 0.55,
		"bark_v": 2.2,
		"flute": 0.2,
		"max_depth": 1 if full else 0,
		"children": 2,
		"align": 0.55,
		"child_up": 0.4,
		"child_len": 0.56,
		"child_rad": 0.56,
	}
	var tips: Array = []
	var n: int = int(lm.n) if full else maxi(3, int(lm.n) / 2)
	for i in range(n):
		var ang := TAU * (float(i) + rng.randf_range(-0.2, 0.2)) / float(n)
		var y: float = h * rng.randf_range(float(lm.y0), float(lm.y1))
		var dir := Vector3(cos(ang), float(lm.up) * rng.randf_range(0.6, 1.1), sin(ang)).normalized()
		FloraKit.limb(
			bark,
			rng,
			lp,
			Vector3(pts[pts.size() - 1].x * 0.6, y, pts[pts.size() - 1].z * 0.6),
			dir,
			float(cr.r) * float(lm.len),
			float(tp.base_r) * float(lm.rad),
			0,
			tips
		)

	var cfg := FloraSpecies.card_spec(species, lod)
	FloraKit.shell(leaf, rng, hub, float(cr.r), float(cr.h), int(cr.count), cfg, float(cr.thick), float(cr.lift), float(cr.droop))
	# A second, tighter shell above the bole keeps the crown solid when seen from below.
	FloraKit.shell(
		leaf, rng, hub - Vector3(0, float(cr.h) * 0.35, 0), float(cr.r) * 0.62, float(cr.h) * 0.5, int(cr.count) / 3, cfg, 0.9, -0.2, 0.4
	)
	var per: int = 2 if full else 1
	for i in range(mini(tips.size(), 14 if full else 5)):
		FloraKit.shell(leaf, rng, tips[i] + Vector3(0, -0.3, 0), 0.9, 0.8, per, cfg, 0.6, 0.0, float(cr.droop))


## Billboard-LOD numbers: crown half-width/half-height/centre and the trunk stub.
static func far_shape(species: int, variant: int) -> Dictionary:
	var P := params(species, variant)
	var cr: Dictionary = P.crown
	var h: float = P.trunk.h
	return {
		"cr": float(cr.r),
		"ch": float(cr.h),
		"cy": h + float(cr.up),
		"trunk_top": h + float(cr.up) * 0.4,
		"trunk_w": float(P.trunk.base_r) * 2.0,
	}
