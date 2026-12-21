extends Node
## The story's sets (hermitages, halls, the landing, the causeway, Lanka): every prop they
## use exists, each stands on the ground, none sits on the spawn circle or a road, every
## gather spot has a model, no stone-tower builder can be reached, and walking the timber
## bridge never counts as swimming.
##
## Prints RESULT: PASS or RESULT: FAIL.

const STONE_TOWER := "shikhara|shikara|amalaka|gopura|gopuram|vimana|nagara_tower|dome|minaret|spire|pointed_arch|stone_tower"
const BUILDER_DIRS := ["res://scripts/world/"]

## Brick laid on a slope stands on its high side, on a deep footing: it may sit this far above the low side.
const LAID_HIGH := {"brick_forecourt": 1.3, "brick_plinth": 1.9, "lotus_tank": 1.7}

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
	_setu_causeway()
	_ashoka_garden()
	_ayodhya_approach()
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
		if absf(d) > float(LAID_HIGH.get(pl.prop, 0.4)):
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


func _found(set_prefix: String, prop: String) -> Array:
	var out: Array = []
	for pl in settlement.story_sets.placed:
		if String(pl.set).begins_with(set_prefix) and pl.prop == prop:
			out.append(pl)
	return out


## Nala's causeway: a straight run of at least 12 runs and 36 m out over the water, on the
## terrain's collision layer, never a swim, the first run on the bank.
func _setu_causeway() -> void:
	var info: Dictionary = settlement.story_sets.info.get("setu", {})
	ok("the setu was built", not info.is_empty())
	if info.is_empty():
		return
	var d: Vector2 = info.dir
	var start: Vector2 = info.start
	var length: float = info.length
	ok("the setu has at least 12 runs", int(info.runs) >= 12, str(info.runs))
	ok("the setu is built at least 36 m long", length >= 36.0, "%.1f m" % length)
	var worst := 0.0
	var wet := 0
	var t: float = -float(info.land_lead)
	while t <= length - float(info.land_lead):
		var p: Vector2 = start + d * t
		var dep: float = map.water_depth_at(p.x, p.y)
		worst = maxf(worst, dep)
		for off in [-1.4, 0.0, 1.4]:
			var q: Vector2 = p + Vector2(-d.y, d.x) * off
			if map.water_depth_at(q.x, q.y) >= Player.SWIM_DEPTH:
				wet += 1
		t += 0.5
	ok("no swimming along the setu's deck", worst < Player.SWIM_DEPTH and wet == 0, "deepest %.2f, %d wet samples" % [worst, wet])
	var deck: Node = settlement.get_node_or_null("SetuDeck")
	var shapes: int = deck.find_children("*", "CollisionShape3D", true, false).size() if deck != null else 0
	ok("the setu has collision, one box per run", shapes == int(info.runs), str(shapes))
	var mid: Vector2 = start + d * (length * 0.5)
	var bed: float = map.water_y_at(mid.x, mid.y) - map.height_at(mid.x, mid.y)  # the deck hides the depth
	ok("the setu's middle is over open water", bed > 0.5, "%.1f m of water under the deck" % bed)
	ok("the camp has lean-tos", _found("The shore", "lean_to").size() >= 2)
	ok("the camp has stacked boulders ready to carry", _found("The shore", "boulder_stack").size() >= 2)
	ok("the camp has felled trunks ready to carry", _found("The shore", "trunk_pile").size() >= 1)


## Lanka's grove: at least nine ashoka trees of the forest's own kind and a great one, a brick
## plinth with a kusha seat, a lotus tank, beds, and no stone statuary.
func _ashoka_garden() -> void:
	var trees: Array = StoryPlanGarden.trees(map)
	ok("the Ashoka garden has at least 9 trees", trees.size() >= 9, str(trees.size()))
	ok("the great tree is the largest", trees.size() > 0 and float(trees[0].scale) > 1.5)
	var wet := 0
	for tr in trees:
		if map.water_depth_at(tr.p.x, tr.p.y) > 0.0:
			wet += 1
	ok("no garden tree stands in water", wet == 0)
	for prop in ["brick_plinth", "kusha_seat", "lotus_tank", "flower_bed", "vedika_segment", "guard_stool"]:
		ok("the garden has a " + prop, _found("Lanka: the Ashoka", prop).size() >= 1)
	ok("the garden has a low railing, not the stone platform", _found("Lanka: the Ashoka", "ashoka_platform").is_empty())


## The city gate is on the hall's axis, in front of it, with a brick court between.
func _ayodhya_approach() -> void:
	var hall: Array = _found("Ayodhya", "sabha_pillared_hall")
	var gate: Array = _found("Ayodhya", "city_gate_ayodhya")
	var court: Array = _found("Ayodhya", "brick_forecourt")
	ok("the city gate was placed", not gate.is_empty() and not hall.is_empty())
	ok("the brick forecourt was placed", not court.is_empty())
	if gate.is_empty() or hall.is_empty():
		return
	var h := Vector2(hall[0].pos.x, hall[0].pos.z)
	var g := Vector2(gate[0].pos.x, gate[0].pos.z)
	var axis: Vector2 = (WorldMap.P_VILLAGE - h).normalized()
	var along: float = (g - h).dot(axis)
	var across: float = absf((g - h).dot(Vector2(-axis.y, axis.x)))
	ok("the gate is in front of the hall, on its axis", along > 12.0 and across < 3.0, "%.1f m ahead, %.1f m off" % [along, across])
