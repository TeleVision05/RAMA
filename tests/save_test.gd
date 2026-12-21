extends Node


## Save/load must round-trip the live world, not just the dictionary.
func _ready() -> void:
	_run()


func _run() -> void:
	var game := Game.new()
	add_child(game)
	await get_tree().process_frame
	await get_tree().process_frame
	var fails: Array[String] = []
	var p := game.player
	p.lock_input(true)

	# Put the world into a distinctive state.
	var here := Vector3(150.0, 0.0, -66.0)
	here.y = game.world.map.height_at(here.x, here.z) + 0.2
	p.global_position = here
	p.facing_yaw = 1.234
	game.world.sky.set_time(19.75)
	GameState.health = 42.0
	GameState.arrows = 7
	GameState.max_arrows = 65
	GameState.add_item("temple_bell", 1)
	GameState.discover("shrine", "The Forgotten Shrine")
	GameState.set_flag("bell_returned", true)
	StoryState.add_virtue("karuna", 17)
	StoryState.add_bond("hanuman", 12)
	StoryState.record_choice("bala_tataka", "turn")
	StoryState.unlock("tataka")
	GameState.quests["forest_path"] = {"state": "active", "objectives": {"talk": 1, "investigate": 0}}
	await get_tree().physics_frame

	if not game.save_game(3):
		fails.append("save_game returned false")

	# Trash the live state, then load it back.
	GameState.reset()
	p.global_position = game.spawn_point()
	game.world.sky.set_time(6.0)
	await get_tree().physics_frame
	if not game.load_game(3):
		fails.append("load_game returned false")
	await get_tree().physics_frame
	await get_tree().physics_frame

	print("pos  %s (wanted ~%s)" % [p.global_position, here])
	print("time %.2f  health %.1f  arrows %d" % [game.world.sky.time_of_day, GameState.health, GameState.arrows])
	print("items %s  discovered %s  flags %s" % [GameState.inventory, GameState.discovered.keys(), GameState.flags])
	print("quests %s" % GameState.quests)

	if p.global_position.distance_to(here) > 1.5:
		fails.append("player position not restored (%s vs %s)" % [p.global_position, here])
	if absf(game.world.sky.time_of_day - 19.75) > 0.4:
		fails.append("time of day not restored (%.2f)" % game.world.sky.time_of_day)
	# Health regenerates out of combat, so a couple of frames after the load it will
	# have crept up; the assertion is that it came back near 42, not exactly at it.
	if absf(GameState.health - 42.0) > 1.5:
		fails.append("health not restored (%.2f)" % GameState.health)
	if GameState.arrows != 7:
		fails.append("arrows not restored")
	if GameState.max_arrows != 65:
		fails.append("quiver size not restored")
	if GameState.item_count("temple_bell") != 1:
		fails.append("inventory not restored")
	if not GameState.discovered.has("shrine"):
		fails.append("discoveries not restored")
	if GameState.get_flag("bell_returned") != true:
		fails.append("flags not restored")
	if not GameState.quests.has("forest_path"):
		fails.append("quest state not restored")
	elif String(GameState.quests["forest_path"].get("state", "")) != "active":
		fails.append("quest state wrong after load")

	# The story's block rides in the same file.
	if StoryState.virtue("karuna") != 67 or StoryState.bond("hanuman") != 52:
		fails.append("virtues or bonds not restored (%d, %d)" % [StoryState.virtue("karuna"), StoryState.bond("hanuman")])
	if not StoryState.chose("bala_tataka", "turn") or not StoryState.has_entry("tataka"):
		fails.append("choice log or Grantha not restored")

	# A save from before the story (version 3, no story block) loads with the defaults.
	var old: Dictionary = GameState.to_dict()
	old.erase("story")
	old["version"] = 3
	GameState.reset()
	GameState.from_dict(old)
	if StoryState.virtue("karuna") != 50 or StoryState.bond("hanuman") != 40 or not StoryState.choice_log().is_empty():
		fails.append("a version 3 save did not migrate to the starting virtues")

	# A damaged quiver size is refused whole, before from_dict indexes into it.
	for bad in [null, [1, 2], "forty", -3, 5.0e12]:
		var damaged: Dictionary = GameState.to_dict()
		damaged["max_arrows"] = bad
		if SaveCheck.problem_with(damaged) == "":
			fails.append("a save with max_arrows %s was accepted" % str(bad))
		var kept := GameState.max_arrows
		if GameState.from_dict(damaged) or GameState.max_arrows != kept:
			fails.append("a damaged max_arrows %s reached from_dict" % str(bad))

	var summ := GameState.slot_summary(3)
	print("slot summary: %s" % summ)
	if summ.is_empty():
		fails.append("slot_summary returned nothing for a written slot")

	# A missing slot must fail cleanly, not crash.
	# Use a slot no other test touches, and make sure it is genuinely absent first —
	# a concurrently-running test had written slot 2 and made this assertion lie.
	var empty_slot := 7
	if GameState.has_slot(empty_slot):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(GameState.slot_path(empty_slot)))
	print("slot %d exists on disk: %s" % [empty_slot, GameState.has_slot(empty_slot)])
	if game.load_game(empty_slot):
		fails.append("loading an empty slot reported success")

	# The pause menu's Save and Load go through the running game, so they capture and
	# restore the live world and not only what GameState last held.
	# The menu only has the player's own three slots, so it works in a scratch folder.
	var real_dir: String = GameState.save_dir
	var scratch := "user://save_test_menu"
	GameState.save_dir = scratch
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(scratch))
	var menu := SaveMenu.new()
	add_child(menu)
	menu.game = game
	var there := Vector3(-120.0, 0.0, 60.0)
	there.y = game.world.map.height_at(there.x, there.z) + 0.2
	p.global_position = there
	menu.open_as("save")
	if not menu.use_slot(2):
		fails.append("the pause menu could not save")
	p.global_position = here
	menu.open_as("load")
	if not menu.use_slot(2):
		fails.append("the pause menu could not load")
	var back := Vector2(p.global_position.x, p.global_position.z)
	if back.distance_to(Vector2(there.x, there.z)) > 1.0:
		fails.append("the pause menu's save did not capture where the player stood (came back at %s)" % back)
	# A fallen Rama cannot be saved: the slot would hold no health.
	DirAccess.remove_absolute(ProjectSettings.globalize_path(GameState.slot_path(2)))
	p.take_damage(100000.0)
	if not p.is_dead():
		fails.append("the test could not bring Rama down")
	menu.open_as("save")
	if game.save_game(2) or menu.use_slot(2) or GameState.has_slot(2):
		fails.append("a save was written while Rama was down")
	if not menu.notice.contains("fallen"):
		fails.append("the pause menu did not say why it would not save")
	menu.queue_free()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(scratch))
	GameState.save_dir = real_dir

	print("RESULT: " + ("PASS" if fails.is_empty() else "FAIL"))
	for f in fails:
		print("  ! " + f)
	get_tree().quit(0 if fails.is_empty() else 1)
