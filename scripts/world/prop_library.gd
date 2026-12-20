class_name PropLibrary
extends RefCounted
## Loads and caches the period props built by tools/assets/props (GLB in
## assets/models/props). Each call to make() returns a fresh instance, so the same
## house can stand twelve times and still be moved, rotated and scaled on its own.
##
## Models are authored front-to-Blender--Y, which imports facing +Z. Arch turns them so a
## building's front faces local +X, the convention the settlement code was written for;
## PropLibrary hands back the model exactly as authored.

const DIR := "res://assets/models/props/"

static var _scenes: Dictionary = {}  # name -> PackedScene, or null for "missing"
## Colour lives in a shared palette texture and each surface points its UVs at one texel, so
## every prop in the game draws with a handful of materials. StaticMerge batches by material
## instance (and MeshKit.bake keeps UVs but not vertex colours), so a village of 25 buildings
## costs a few hundred draws instead of thousands.
const PAL_SIZE := 64

static var _mats: Dictionary = {}  # class key -> shared material
static var _pal_img: Image
static var _pal_tex: ImageTexture
static var _pal_index: Dictionary = {}  # Color.to_html() -> texel index


static func has(prop_name: String) -> bool:
	return _load(prop_name) != null


## A fresh instance named after the prop, or null (with a warning) if it is not built.
static func make(prop_name: String) -> Node3D:
	var ps: PackedScene = _load(prop_name)
	if ps == null:
		push_warning("PropLibrary: no prop '%s' in %s" % [prop_name, DIR])
		return null
	var n := ps.instantiate() as Node3D
	if n == null:
		push_warning("PropLibrary: '%s' did not instantiate as a Node3D" % prop_name)
		return null
	n.name = prop_name
	return n


## The first mesh of a prop, for scatter systems that draw one mesh many times.
static func mesh_of(prop_name: String) -> Mesh:
	var n := make(prop_name)
	if n == null:
		return null
	var mi := _first_mesh(n)
	var m: Mesh = mi.mesh if mi != null else null
	n.free()
	return m


## Every mesh of a prop merged into one, with per-surface materials, in prop space.
static func baked_mesh(prop_name: String) -> ArrayMesh:
	var n := make(prop_name)
	if n == null:
		return null
	var out := ArrayMesh.new()
	_bake_into(n, Transform3D.IDENTITY, out)
	n.free()
	return out


static func _bake_into(n: Node, xf: Transform3D, out: ArrayMesh) -> void:
	for c in n.get_children():
		var cx: Transform3D = xf
		if c is Node3D:
			cx = xf * (c as Node3D).transform
		if c is MeshInstance3D and (c as MeshInstance3D).mesh != null:
			var src: Mesh = (c as MeshInstance3D).mesh
			for s in range(src.get_surface_count()):
				var arr: Array = src.surface_get_arrays(s)
				var vs: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
				var ns: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
				for i in range(vs.size()):
					vs[i] = cx * vs[i]
					if i < ns.size():
						ns[i] = (cx.basis * ns[i]).normalized()
				arr[Mesh.ARRAY_VERTEX] = vs
				arr[Mesh.ARRAY_NORMAL] = ns
				arr[Mesh.ARRAY_TANGENT] = null
				out.add_surface_from_arrays(src.surface_get_primitive_type(s), arr)
				out.surface_set_material(out.get_surface_count() - 1, src.surface_get_material(s))
		_bake_into(c, cx, out)


static func _first_mesh(n: Node) -> MeshInstance3D:
	if n is MeshInstance3D and (n as MeshInstance3D).mesh != null:
		return n as MeshInstance3D
	for c in n.get_children():
		var r := _first_mesh(c)
		if r != null:
			return r
	return null


static func _load(prop_name: String) -> PackedScene:
	if _scenes.has(prop_name):
		return _scenes[prop_name]
	var path := DIR + prop_name + ".glb"
	var ps: PackedScene = null
	if ResourceLoader.exists(path):
		ps = load(path) as PackedScene
	if ps != null:
		_share_materials(ps)
	_scenes[prop_name] = ps
	return ps


## Mesh resources are shared by every instance of the scene, so rewriting them once here
## is enough for all later make() calls.
static func _share_materials(ps: PackedScene) -> void:
	_ensure_palette()
	var probe := ps.instantiate()
	for mi in _meshes_under(probe):
		_recolour(mi.mesh as ArrayMesh)
	_pal_tex.update(_pal_img)
	probe.free()


static func _ensure_palette() -> void:
	if _pal_img == null:
		_pal_img = Image.create(PAL_SIZE, PAL_SIZE, false, Image.FORMAT_RGBA8)
		_pal_tex = ImageTexture.create_from_image(_pal_img)


static func _meshes_under(n: Node) -> Array:
	var out: Array = []
	if n is MeshInstance3D and (n as MeshInstance3D).mesh is ArrayMesh:
		out.append(n)
	for c in n.get_children():
		out.append_array(_meshes_under(c))
	return out


## Point every surface at its palette texel and swap in the shared material of its class.
static func _recolour(m: ArrayMesh) -> void:
	var surfaces: Array = []
	for s in range(m.get_surface_count()):
		var src := m.surface_get_material(s) as BaseMaterial3D
		var col := src.albedo_color if src else Color.WHITE
		surfaces.append({"prim": m.surface_get_primitive_type(s), "arrays": m.surface_get_arrays(s), "mat": _class_material(src), "col": col})
	m.clear_surfaces()
	for sf in surfaces:
		var arrays: Array = sf.arrays
		if sf.mat.albedo_texture == _pal_tex:
			var uv := _texel_uv(sf.col)
			var n: int = (arrays[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()
			var uvs := PackedVector2Array()
			uvs.resize(n)
			uvs.fill(uv)
			arrays[Mesh.ARRAY_TEX_UV] = uvs
		m.add_surface_from_arrays(sf.prim, arrays)
		m.surface_set_material(m.get_surface_count() - 1, sf.mat)


static func _texel_uv(c: Color) -> Vector2:
	var key := c.to_html(false)
	if not _pal_index.has(key):
		var i := _pal_index.size()
		_pal_index[key] = i
		_pal_img.set_pixel(i % PAL_SIZE, i / PAL_SIZE, Color(c.r, c.g, c.b, 1.0))
	var idx: int = _pal_index[key]
	return Vector2((idx % PAL_SIZE + 0.5) / PAL_SIZE, (idx / PAL_SIZE + 0.5) / PAL_SIZE)


## Opaque matte, polished metal and each distinct glow share one material apiece;
## anything see-through keeps a material of its own.
static func _class_material(src: BaseMaterial3D) -> BaseMaterial3D:
	if src == null:
		return _palette_material("matte", 0.9, 0.0)
	if src.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED or src.albedo_color.a < 0.99:
		return src
	if src.emission_enabled:
		var key := "glow|%s" % src.emission.to_html(false)
		if not _mats.has(key):
			var g := _palette_material(key, 0.6, 0.0)
			g.emission_enabled = true
			g.emission = src.emission
			g.emission_energy_multiplier = src.emission_energy_multiplier
			_mats[key] = g
		return _mats[key]
	if src.metallic > 0.4:
		return _palette_material("metal", 0.42, 0.85)
	return _palette_material("matte", 0.9, 0.0)


static func _palette_material(key: String, rough: float, metal: float) -> BaseMaterial3D:
	if not _mats.has(key):
		var m := StandardMaterial3D.new()
		m.albedo_texture = _pal_tex
		m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
		m.roughness = rough
		m.metallic = metal
		_mats[key] = m
	return _mats[key]
