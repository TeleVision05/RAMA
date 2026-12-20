class_name FloraMats
extends RefCounted
## Shader parameters for card foliage. TreeBuilder creates, caches and registers the
## material (it owns the wind/sun/LOD-focus broadcast); this fills it in.


static func configure_card(m: ShaderMaterial, species: int, lod: int, ramp: Dictionary, lod_jitter: float, sway: float) -> void:
	var t := FloraSpecies.card_table(species)
	m.shader = load("res://shaders/foliage.gdshader")
	m.set_shader_parameter("albedo_tex", Mats.tex(str(t.tex)))
	m.set_shader_parameter("use_normal_map", false)
	m.set_shader_parameter("two_sided", true)
	m.set_shader_parameter("tint_a", t.tint_a)
	m.set_shader_parameter("tint_b", t.tint_b)
	# The card atlas is already painted in finished colours, so the gain that the old
	# lamina textures needed (1.7-2.2, to survive AGX) would blow it out to cream.
	m.set_shader_parameter("albedo_gain", float(t.gain))
	m.set_shader_parameter("roughness_value", 0.80)
	# Alpha scissor on a mip chain loses coverage with distance, so the cutoff relaxes.
	m.set_shader_parameter("alpha_cut", [0.50, 0.42, 0.30][lod])
	m.set_shader_parameter("ao_strength", 0.42)
	m.set_shader_parameter("leaf_var", 0.30)
	m.set_shader_parameter("translucency_color", Color(t.trans.x, t.trans.y, t.trans.z))
	m.set_shader_parameter("translucency", 1.25)
	m.set_shader_parameter("transmit_strength", 0.55 if lod < 2 else 0.0)
	m.set_shader_parameter("bend_scale", 0.40 + sway * 0.8)
	m.set_shader_parameter("lod_fade", ramp.r)
	m.set_shader_parameter("lod_jitter", lod_jitter)
	m.set_shader_parameter("dither_fade", ramp.d)
	m.set_shader_parameter("dither_invert", ramp.inv)
