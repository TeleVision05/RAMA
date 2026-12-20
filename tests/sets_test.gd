extends Node
## The story's sets (hermitages, halls, the landing, the causeway, Lanka): every prop they
## use exists, each stands on the ground, none sits on the spawn circle or a road, every
## gather spot has a model, no stone-tower builder can be reached, and walking the timber
## bridge never counts as swimming.
##
## Prints RESULT: PASS or RESULT: FAIL.

const SKIP_ROAD_FOR := ["setu_segment"]  # the causeway runs into the river, off every road
const STONE_TOWER := "shikhara|shikara|amalaka|gopura|gopuram|vimana|nagara_tower|dome|minaret|spire|pointed_arch|stone_tower"
const BUILDER_DIRS := ["res://scripts/world/"]

var fails: Array[String] = []
var settlement: Settlement
var map: WorldMap


func _ready() -> void:
	await get_tree().process_frame
	map = WorldMap.load_or_bake(false)
	settlement = Settlement.new()
	add_child(settlement)
	settlement.setup(map)
	_sets_exist()
	_props_exist()
	_on_the_ground()
	_clear_of_spawn_and_roads()
	_gather_models()
	_gather_spots_clear_of_spawn()
	_no_stone_towers()
	_bridge_is_dry()
	print("RESULT: %s" % ("FAIL" if not fails.is_empty() else "PASS"))
	for f in fails:
		print("  ! " + f)
	get_tree().quit(1 if not fails.is_empty() else 0)


func ok(name: String, v: bool, detail: String = "") -> void:
	print("  [%s] %-62s %s" % ["PASS" if v else "FAIL", name, detail])
	if not v:
		fails.append(name + ((" - " + detail) if detail != "" else ""))


func _sets_exist() -> void:
	var plan: Dictionary = StoryPlan.sites(map)
	var missing: Array = []
	for id in plan:
		if not plan[id].ok:
			missing.append(id)
	ok("every planned set found ground", missing.is_empty(), str(missing))
	var sets: Array = settlement.story_sets.sets
	var built := 0
	for st in sets:
		if st.centre != Vector2.INF:
			built += 1
	ok(
		"every set was built (%d of %d)" % [built, sets.size()],
		built == sets.size() and built >= 10
	)
	var per: Dictionary = {}
	for pl in settlement.story_sets.placed:
		per[pl.set] = int(per.get(pl.set, 0)) + 1
	for st in sets:
		ok(
			"set has props: " + String(st.name),
			int(per.get(st.name, 0)) >= 2,
			str(per.get(st.name, 0))
		)


func _props_exist() -> void:
	var bad: Array = []
	for pl in settlement.story_sets.placed:
		if not PropLibrary.has(pl.prop):
			bad.append(pl.prop)
	ok("every placed prop is in PropLibrary", bad.is_empty(), str(bad))
	var gone: Array = []
	for k in settlement.story_sets.skipped:
		if k.why == "missing":
			gone.append(k.prop)
	ok("no prop was refused as missing", gone.is_empty(), str(gone))


func _on_the_ground() -> void:
	var far: Array = []
	for pl in settlement.story_sets.placed:
		if pl.abs:
			continue
		# a levelled building is sunk to the lowest ground under it; a loose prop rests on the ground
		var d: float = float(pl.pos.y) - (float(pl.ground) if pl.loose else float(pl.lo))
		if absf(d) > 0.4:
			far.append("%s/%s %.2f" % [pl.set, pl.prop, d])
	ok("every prop is within 0.4 m of the ground it stands on", far.is_empty(), str(far))


func _clear_of_spawn_and_roads() -> void:
	var on_spawn: Array = []
	var on_road: Array = []
	for pl in settlement.story_sets.placed:
		var p := Vector2(pl.pos.x, pl.pos.z)
		if p.distance_to(VillageBuilder.SPAWN_HINT) < VillageBuilder.SPAWN_CLEAR:
			on_spawn.append("%s/%s" % [pl.set, pl.prop])
		if not pl.on_path and map.path_dist(p) < StorySets.NEAR_PATH:
			on_road.append("%s/%s %.1f" % [pl.set, pl.prop, map.path_dist(p)])
	ok("no set prop in the spawn circle", on_spawn.is_empty(), str(on_spawn))
	ok("no set prop on a road", on_road.is_empty(), str(on_road))


func _gather_models() -> void:
	var bad: Array = []
	for kind in GatherSpot.KINDS:
		var prop: String = String(GatherSpot.KINDS[kind].get("prop", ""))
		if prop == "" or not PropLibrary.has(prop):
			bad.append(kind)
	ok("every gather kind has a model", bad.is_empty(), str(bad))
	var spot := GatherSpot.new()
	spot.setup("forest_fruit", "spot_test")
	add_child(spot)
	var meshes: Array = spot.find_children("*", "MeshInstance3D", true, false)
	ok(
		"a gather spot shows that model, not a sphere",
		meshes.size() > 0 and not (meshes[0].mesh is SphereMesh)
	)
	ok(
		"a gather spot has a glint that does not rely on colour",
		spot.find_children("*", "CPUParticles3D", true, false).size() == 1
	)
	spot.queue_free()


func _gather_spots_clear_of_spawn() -> void:
	var near: Array = []
	for sp in StoryDirector.SPOTS:
		var p: Vector2 = StoryDirector.GATHER_AT + (sp[1] as Vector2)
		if p.distance_to(VillageBuilder.SPAWN_HINT) < VillageBuilder.SPAWN_CLEAR:
			near.append(p)
	ok("no gather spot inside the spawn circle", near.is_empty(), str(near))


func _no_stone_towers() -> void:
	var re := RegEx.new()
	re.compile("(?i)func\\s+\\w*(%s)\\w*" % STONE_TOWER)
	var hits: Array = []
	for dir in BUILDER_DIRS:
		for f in DirAccess.get_files_at(dir):
			# the building code only: ground3d_flora.gd's _dome is the dome of a flower head
			var builds: bool = (
				f.begins_with("arch")
				or f.begins_with("settlement")
				or f.begins_with("story_")
				or f.begins_with("village")
			)
			if not f.ends_with(".gd") or not builds:
				continue
			var src := FileAccess.get_file_as_string(dir + f)
			for m in re.search_all(src):
				hits.append("%s: %s" % [f, m.get_string()])
	ok("no stone-tower or dome builder in the building code", hits.is_empty(), str(hits))
	var methods: Array = []
	for cls in [Arch, ArchMisc, ArchMeshes]:
		for m in (cls as GDScript).get_script_method_list():
			if re.search("func " + String(m.name)) != null:
				methods.append(m.name)
	ok("no stone-tower builder is reachable through Arch", methods.is_empty(), str(methods))


func _bridge_is_dry() -> void:
	var banks: Array = SettlementFord.banks(map)
	var worst := 0.0
	for i in range(61):
		var p: Vector2 = (banks[0] as Vector2).lerp(banks[1], float(i) / 60.0)
		worst = maxf(worst, map.water_depth_at(p.x, p.y))
	ok(
		"walking the bridge deck never reads as swimming",
		worst < Player.SWIM_DEPTH,
		"deepest %.2f m on the deck, swims above %.2f" % [worst, Player.SWIM_DEPTH]
	)
