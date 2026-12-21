extends SceneTree
## Distant trees must not turn into screen-door mesh. The hand-over shader discards a
## share of a tree's pixels for as long as it sits inside a fade ramp, so:
##   - the billboard layer must not start fading out anywhere the player can see, which
##     on this map is anything up to the diagonal of the world;
##   - the mesh/billboard cross-fade must be too narrow to hold a whole stand in it.
## Run:  Godot --headless --path . --script tests/foliage_distance_test.gd

const MAX_BAND := 0.05  # metres, full width of the MID/FAR cross-fade

var _failures: Array[String] = []


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var diagonal := WorldMap.WORLD_SIZE * sqrt(2.0)
	for species in range(TreeBuilder.SPECIES_COUNT):
		if TreeBuilder.is_clutter(species):
			continue
		var label := str(TreeBuilder.SPECIES_NAMES[species])
		var far: ShaderMaterial = TreeBuilder.leaf_material(species, TreeBuilder.Lod.FAR)
		_check_far(label, far.get_shader_parameter("lod_fade"), diagonal)
		var bark: ShaderMaterial = TreeBuilder.bark_material(species, TreeBuilder.Lod.FAR)
		_check_far(label + " bark", bark.get_shader_parameter("lod_fade"), diagonal)
		var mid: Vector4 = TreeBuilder.lod_ramp(species, TreeBuilder.Lod.MID).r
		if mid.y - mid.x > MAX_BAND:
			_failures.append("%s: mesh/billboard cross-fade is %.1f m wide (at most %.1f)" % [label, mid.y - mid.x, MAX_BAND])
	for f in _failures:
		print("  ! " + f)
	print("RESULT: %s" % ("PASS" if _failures.is_empty() else "FAIL"))
	quit(0 if _failures.is_empty() else 1)


func _check_far(label: String, fade: Vector4, diagonal: float) -> void:
	if fade.z < diagonal:
		_failures.append("%s: billboard starts dissolving at %.0f m; the map is %.0f m across" % [label, fade.z, diagonal])
