class_name StoryChecks
extends RefCounted
## The checks that came out of the second review of the story: the chain of kandas after a
## load, a conversation that is open while the game saves or loads, the quiver size, the
## repeatable quests, scene captions, and a directed scene that must not count as a talk.
## `t` is the story test (it owns `ok`, the tree and the running `game`).

const SCRATCH := "user://story_checks_saves"

static var host: Node


static func run(t: Node) -> void:
	print("-- review fixes")
	host = t
	_arrows()
	_prepare_saves()
	t.game = Game.new()
	t.add_child(t.game)
	await _frames(t, 2)
	t.game.player.lock_input(true)
	await _chain(t)
	await _title_screen(t)
	await _clock(t)
	await _death_screen_load(t)
	await _conversation_and_saves(t)
	await _repeatables(t)
	await _scenes(t)
	t.game.free()
	await _frames(t, 1)


static func _frames(t: Node, n: int) -> void:
	for i in range(n):
		await t.get_tree().process_frame


static func _prepare_saves() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(SCRATCH))
	GameState.save_dir = SCRATCH


# --- max_arrows --------------------------------------------------------------------
static func _arrows() -> void:
	GameState.reset()
	GameState.max_arrows = 65
	var snap: Dictionary = JSON.parse_string(JSON.stringify(GameState.to_dict()))
	_ok("the quiver size is saved", int(snap.get("max_arrows", 0)) == 65)
	GameState.reset()
	_ok("a new game resets the quiver to 40", GameState.max_arrows == 40)
	GameState.from_dict(snap)
	_ok("a load restores the quiver", GameState.max_arrows == 65)
	var v3: Dictionary = snap.duplicate(true)
	v3.erase("max_arrows")
	v3.erase("story")
	v3["version"] = 3
	v3["flags"] = {"akshaya_tunira": true}
	GameState.from_dict(v3)
	_ok("a version 3 save, which never had boons, gets 40", GameState.max_arrows == 40)
	var v4: Dictionary = snap.duplicate(true)
	v4.erase("max_arrows")
	v4["flags"] = {"akshaya_tunira": true}
	v4["story"] = {"grantha": ["astras"]}
	v4["quests"] = {"q_trial_agastya": {"state": "complete", "objectives": {}}}
	GameState.from_dict(v4)
	_ok("a version 4 save without the field is rebuilt from its boons", GameState.max_arrows == 70, str(GameState.max_arrows))
	v4.erase("flags")
	v4["story"] = {}
	v4["quests"] = {}
	GameState.from_dict(v4)
	_ok("and with none of them it is 40", GameState.max_arrows == 40)
	GameState.reset()


# --- the chain of kandas -------------------------------------------------------------
static func _done_quests(ids: Array) -> Dictionary:
	var out: Dictionary = {}
	for q in ids:
		out[q] = {"state": "complete", "objectives": {}}
	return out


static func _load(t: Node, quests: Dictionary, version: int) -> void:
	GameState.reset()
	var d: Dictionary = JSON.parse_string(JSON.stringify(GameState.to_dict()))
	d["version"] = version
	d["quests"] = quests
	if version < 4:
		d.erase("story")
		d.erase("max_arrows")
	_ok("the hand-built save is accepted (version %d)" % version, GameState.from_dict(d))
	t.game.apply_state()


static func _chain(t: Node) -> void:
	var qs: Node = t.game.quests
	_load(t, {}, 4)
	_ok("a new game starts no kanda by itself", qs.active_quests().is_empty(), str(qs.active_quests()))
	_load(t, _done_quests(["q_bala_kanda", "q_ayodhya_kanda", "q_aranya_kanda", "q_kishkindha_kanda"]), 3)
	_ok("a v3 save with Kishkindha done opens Sundara", qs.is_active("q_sundara_kanda"), qs.state_of("q_sundara_kanda"))
	_ok("and not Yuddha yet", qs.state_of("q_yuddha_kanda") == "not_started", qs.state_of("q_yuddha_kanda"))
	_load(t, _done_quests(["q_bala_kanda", "q_ayodhya_kanda"]), 3)
	_ok("a v3 save with Ayodhya done and Aranya untouched opens Aranya", qs.is_active("q_aranya_kanda"), qs.state_of("q_aranya_kanda"))
	_ok("and only Aranya", qs.active_quests().size() == 1, str(qs.active_quests()))
	_load(t, _done_quests(["q_bala_kanda", "q_ayodhya_kanda", "q_aranya_kanda", "q_kishkindha_kanda", "q_sundara_kanda"]), 4)
	_ok("a v4 save with Sundara done opens Yuddha", qs.is_active("q_yuddha_kanda"), qs.state_of("q_yuddha_kanda"))
	var before: Array = qs.active_quests().duplicate()
	t.game.apply_state()
	_ok("loading again changes nothing", qs.active_quests() == before)
	_load(t, _done_quests(["q_bala_kanda", "q_ayodhya_kanda", "q_aranya_kanda", "q_kishkindha_kanda", "q_sundara_kanda", "q_yuddha_kanda"]), 4)
	_ok("a finished telling opens nothing", qs.active_quests().is_empty(), str(qs.active_quests()))


# --- Continue and Load from the title screen -----------------------------------------------------
## The title screen builds a fresh Game and hands it the loaded state. It must get the whole
## restore a load during play does, so the chain of kandas is reconciled there too.
static func _title_screen(t: Node) -> void:
	GameState.reset()
	var d: Dictionary = JSON.parse_string(JSON.stringify(GameState.to_dict()))
	d["version"] = 3
	d.erase("story")
	d.erase("max_arrows")
	d["quests"] = _done_quests(["q_bala_kanda", "q_ayodhya_kanda"])
	_ok("the title screen's save is accepted", GameState.from_dict(d))
	var fresh := Game.new()
	t.add_child(fresh)
	await _frames(t, 2)
	MainMenu.restore_into(fresh)
	var aranya: String = fresh.quests.state_of("q_aranya_kanda")
	_ok("Continue opens Aranya for a save that stalled before it", fresh.quests.is_active("q_aranya_kanda"), aranya)
	fresh.free()
	await _frames(t, 1)


# --- the in-game day --------------------------------------------------------------------------
static func _run_clock(t: Node, sky: Node, from_hour: float, frames: int) -> void:
	sky.set_time(from_hour)
	sky.time_scale = 600.0
	await _frames(t, frames)
	# Frame length is the machine's, not the test's: on very short frames the clock may not
	# have reached midnight yet. Wait for the wrap itself (bounded), then one frame more so
	# the game has seen it.
	var waited := 0
	while float(sky.get("time_of_day")) > from_hour - 12.0 and waited < 4000:
		await _frames(t, 1)
		waited += 1
	await _frames(t, 1)
	sky.time_scale = 1.0


static func _clock(t: Node) -> void:
	var game: Game = t.game
	var sky: Node = game.world.sky
	GameState.reset()
	game.apply_state()
	_ok("a new game is day 1", GameState.day == 1)
	await _frames(t, 3)
	_ok("the day does not move without midnight", GameState.day == 1)
	await _run_clock(t, sky, 23.9, 12)
	_ok("the real clock passing midnight adds one day", GameState.day == 2, str(GameState.day))
	await _frames(t, 20)
	_ok("and only one", GameState.day == 2, str(GameState.day))
	sky.set_time(22.0)
	await _frames(t, 2)
	sky.set_time(fposmod(22.0 + 3.0, 24.0))
	await _frames(t, 2)
	_ok("skipping across midnight with the time key counts it", GameState.day == 3, str(GameState.day))
	sky.set_time(10.0)
	await _frames(t, 2)
	_ok("a jump forward that stays in the day does not", GameState.day == 3, str(GameState.day))
	var save: Dictionary = JSON.parse_string(JSON.stringify(GameState.to_dict()))
	save["time_of_day"] = 2.0
	save["day"] = 5
	sky.set_time(23.0)
	await _frames(t, 2)
	GameState.from_dict(save)
	game.apply_state()
	await _frames(t, 3)
	_ok("a load from 23:00 into a save made at 02:00 is not a midnight", GameState.day == 5, str(GameState.day))
	await _sita_after_midnight(t, sky)
	await _second_forest_day(t, sky)


static func _sita_after_midnight(t: Node, sky: Node) -> void:
	var d := DialogueSystem.instance(t.game)
	GameState.reset()
	t.game.apply_state()
	GameState.quests["q_aranya_kanda"] = {"state": "active", "objectives": {}}
	d.start("sita")
	_ok("Sita offers a forest day", d.current_node_id == "fp_day_offer", d.current_node_id)
	d.cancel()
	d.start("sita")
	_ok("not twice on one day", d.current_node_id != "fp_day_offer", d.current_node_id)
	d.cancel()
	await _run_clock(t, sky, 23.9, 12)
	d.start("sita")
	_ok("but again after a real midnight", d.current_node_id == "fp_day_offer", "%s, day %d" % [d.current_node_id, GameState.day])
	d.cancel()


## There are exactly as many gathering spots as one forest day asks for, each usable once a
## day, so a second run can only be done after a midnight, and then it can.
static func _second_forest_day(t: Node, sky: Node) -> void:
	var qs: Node = t.game.quests
	GameState.reset()
	t.game.apply_state()
	_ok("the first forest day starts", qs.start_quest("q_forest_day"))
	var spots := t.get_tree().get_nodes_in_group("interactable").filter(func(n): return n is GatherSpot)
	_ok("there are ten gathering spots", spots.size() == 10, str(spots.size()))
	_gather_all(spots)
	for o in QuestData.quest("q_forest_day").objectives:
		if o.kind_name() == "collect":
			_ok("run 1 gathers %s" % o.id, qs.objective_done("q_forest_day", o.id))
	qs.advance_quest("q_forest_day", "report")
	_ok("the first run completes", qs.is_complete("q_forest_day"))
	for item in ["forest_fruit", "forest_roots", "firewood", "water_jar"]:
		GameState.remove_item(item, GameState.item_count(item))
	_ok("the second run can start", qs.start_quest("q_forest_day"))
	_gather_all(spots)
	_ok("the same day offers nothing more", not qs.objective_done("q_forest_day", "fruit"))
	await _run_clock(t, sky, 23.9, 12)
	_gather_all(spots)
	var all_done := true
	for o in QuestData.quest("q_forest_day").objectives:
		if o.kind_name() == "collect" and not qs.objective_done("q_forest_day", o.id):
			all_done = false
	_ok("after midnight a second run can be completed", all_done)


static func _gather_all(spots: Array) -> void:
	for spot in spots:
		if spot.can_interact(null):
			spot.interact(null)


# --- loading from the death screen ------------------------------------------------------------
static func _death_screen_load(t: Node) -> void:
	var game: Game = t.game
	GameState.reset()
	game.apply_state()
	var here: Vector3 = game.spawn_point() + Vector3(6.0, 0.0, 6.0)
	here.y = game.world.map.height_at(here.x, here.z) + 0.2
	game.player.global_position = here
	GameState.set_flag("respawn_point", [game.spawn_point().x + 60.0, game.spawn_point().y, game.spawn_point().z])
	_ok("a clean slot saves", game.save_game(1))
	var awoken: Array = []
	var on_note := func(title: String, _b: String, _k: String): awoken.append(title)
	EventBus.notify.connect(on_note)
	game.player.take_damage(100000.0)
	_ok("the player dies", game.player.is_dead())
	await t.get_tree().create_timer(1.0).timeout
	_ok("a load from the death screen revives them", game.load_game(1) and not game.player.is_dead())
	await t.get_tree().create_timer(3.0).timeout
	_ok("the old respawn timer does not move them", game.player.global_position.distance_to(here) < 3.0)
	_ok("nor wake them at the shrine", not awoken.has("You awaken"), str(awoken))
	_ok("nor cut their health to 60%", GameState.health > GameState.max_health * 0.7, str(GameState.health))
	# A second death inside the window is still the current one, and is still handled.
	game.player.take_damage(100000.0)
	await t.get_tree().create_timer(1.0).timeout
	game.load_game(1)
	await t.get_tree().create_timer(0.7).timeout
	game.player.take_damage(100000.0)
	_ok("the second death took", game.player.is_dead(), str(game.player._invuln))
	await t.get_tree().create_timer(3.6).timeout
	_ok("a death after a load still ends at the shrine", not game.player.is_dead() and awoken.has("You awaken"), str(awoken))
	EventBus.notify.disconnect(on_note)


# --- a conversation open while the game saves or loads --------------------------------------
static func _to_choice(t: Node, d: DialogueSystem) -> void:
	var guard := 0
	while d.is_active() and d.current_choices.is_empty() and guard < 80:
		guard += 1
		d.advance()
		await _frames(t, 1)


static func _pick_option(t: Node, d: DialogueSystem, option_id: String) -> void:
	await _to_choice(t, d)
	for i in range(d.current_choices.size()):
		if String((d.current_choices[i] as Dictionary).get("option_id", "")) == option_id:
			d.choose(i)
			await _frames(t, 1)
			return
	_ok("the scene offers option %s" % option_id, false)


static func _finish(t: Node, d: DialogueSystem) -> void:
	var guard := 0
	while d.is_active() and guard < 80:
		guard += 1
		if d.current_choices.is_empty():
			d.advance()
		else:
			d.choose(d.current_choices.size() - 1)
		await _frames(t, 1)


static func _conversation_and_saves(t: Node) -> void:
	var game: Game = t.game
	var d := DialogueSystem.instance(game)
	GameState.reset()
	game.apply_state()
	_ok("a clean slot saves", game.save_game(0))
	var empty: Dictionary = JSON.parse_string(JSON.stringify(GameState.to_dict()))
	d.start("sc_bala_tataka")
	await _pick_option(t, d, "obey")
	var after_pick := int(StoryState.virtue("dharma"))
	_ok("a pick applies its effects at once", StoryState.chose("bala_tataka", "obey") and after_pick != 50, str(after_pick))
	_ok("the game knows a conversation is open", game.conversation_open())
	_ok("saving is refused mid-conversation", not game.save_game(0))
	_ok("loading is refused mid-conversation", not game.load_game(0) and d.is_active())
	_ok("and the refused load changed nothing", StoryState.virtue("dharma") == after_pick)
	await _finish(t, d)
	_ok("the scene ends", not d.is_active())
	_ok("a save after it works", game.save_game(0))
	_ok("and the load restores the choice and the virtue", game.load_game(0) and StoryState.virtue("dharma") == after_pick)
	d.start("sc_bala_tataka")
	await _pick_option(t, d, "obey")
	_ok("the same pick again pays nothing a second time", StoryState.virtue("dharma") == after_pick, str(StoryState.virtue("dharma")))
	await _finish(t, d)
	d.start("sc_bala_tataka")
	await _pick_option(t, d, "turn")
	_ok("a different pick later keeps the first answer and its effects", StoryState.virtue("dharma") == after_pick)
	_ok("the log still says the first answer", StoryState.choice_of("bala_tataka") == "obey")
	await _finish(t, d)
	await _load_while_open(t, d, empty)


## A load that arrives while a scene is open closes the scene without crediting it, and the
## rest of the scene never writes into the loaded game.
static func _load_while_open(t: Node, d: DialogueSystem, empty: Dictionary) -> void:
	var game: Game = t.game
	GameState.from_dict(empty)
	game.apply_state()
	var qs: Node = game.quests
	qs.start_quest("q_bala_kanda")
	d.start("sc_bala_tataka")
	await _pick_option(t, d, "obey")
	var picked := StoryState.chose("bala_tataka", "obey")
	GameState.from_dict(empty)
	game.apply_state()
	await _frames(t, 3)
	_ok("applying a state closes the open scene", picked and not d.is_active())
	_ok("and the scene's remaining actions do not reach the loaded game", not StoryState.has_choice("bala_tataka"))
	_ok("nor its quest step", not qs.objective_done("q_bala_kanda", "tataka"))
	_ok("and its effects are gone with the old state", StoryState.virtue("dharma") == 50)


# --- repeatable quests -----------------------------------------------------------------------
static func _talk_to_end(t: Node, tree: String) -> void:
	var d := DialogueSystem.instance(t.game)
	d.start(tree)
	await _finish(t, d)


static func _repeatables(t: Node) -> void:
	var qs: Node = t.game.quests
	GameState.reset()
	t.game.apply_state()
	var d := DialogueSystem.instance(t.game)
	GameState.quests["q_aranya_kanda"] = {"state": "active", "objectives": {}}
	d.start("sita")
	_ok("Sita offers a forest day", d.current_node_id == "fp_day_offer", d.current_node_id)
	d.cancel()
	await _frames(t, 1)
	d.start("sita")
	_ok("but only once in a day", d.current_node_id != "fp_day_offer", d.current_node_id)
	d.cancel()
	GameState.day += 1
	d.start("sita")
	_ok("and again the next day", d.current_node_id == "fp_day_offer", d.current_node_id)
	d.choose(0)
	await _finish(t, d)
	_ok("accepting it starts the quest", qs.is_active("q_forest_day"))
	GameState.day += 1
	d.start("sita")
	_ok("a day already under way is not offered again", d.current_node_id != "fp_day_offer", d.current_node_id)
	d.cancel()
	await _anasuya(t)
	await _paid_runs(t)


static func _anasuya(t: Node) -> void:
	var qs: Node = t.game.quests
	var d := DialogueSystem.instance(t.game)
	GameState.reset()
	t.game.apply_state()
	StoryState.add_virtue("karuna", -30)
	d.start("anasuya")
	_ok("Anasuya turns away a hard heart", d.current_node_id == "an_low", d.current_node_id)
	await _finish(t, d)
	_ok("and sends it to the one thing that opens her door, which can be done now", qs.is_active("q_forest_day"))
	GameState.flags["done_q_forest_day"] = 1
	d.start("anasuya")
	_ok("after one forest day she speaks", d.current_node_id != "an_low", d.current_node_id)
	d.cancel()


## The virtue and bond rewards of a repeatable quest are paid for the first PAID_RUNS runs.
static func _paid_runs(t: Node) -> void:
	var specs: Array = [
		["sutikshna", "q_guard_rite", ["ask", "clear"], "dharma"],
		["sita", "q_forest_day", ["fruit", "roots", "wood", "water"], "karuna"],
	]
	for spec in specs:
		var tree: String = spec[0]
		var qid: String = spec[1]
		var runs: Array = []
		for n in range(StoryFreeplay.PAID_RUNS + 2):
			GameState.reset()
			t.game.apply_state()
			GameState.flags["done_" + qid] = n
			var objs: Dictionary = {}
			for o in spec[2]:
				objs[o] = QuestData.objective_def(qid, o).count
			GameState.quests[qid] = {"state": "active", "objectives": objs}
			var before := StoryState.virtue(spec[3])
			await _talk_to_end(t, tree)
			runs.append(StoryState.virtue(spec[3]) - before)
		var paid: Array = runs.slice(0, StoryFreeplay.PAID_RUNS)
		var later: Array = runs.slice(StoryFreeplay.PAID_RUNS)
		_ok("%s pays its virtue for the first %d runs" % [qid, StoryFreeplay.PAID_RUNS], paid.all(func(x): return x > 0), str(runs))
		_ok("and nothing after that", later.all(func(x): return x == 0), str(runs))


# --- scenes --------------------------------------------------------------------------------------
static func _scenes(t: Node) -> void:
	var game: Game = t.game
	GameState.reset()
	game.apply_state()
	var tree := DialogueData.tree("sc_sund_return")
	_ok("a scene keeps its place through the merge", String(tree.get("place", "")) != "", String(tree.get("place", "")))
	var d := DialogueSystem.instance(game)
	game.story._play("sc_sund_return", d)
	_ok("and playing it shows the place", game.story.card.is_showing() and d.is_active())
	d.abort()
	await _frames(t, 2)
	await _not_a_talk(t)


## sc_yud_aditya is spoken by "Maharshi Agastya", who stands in the world with his own
## trial's report waiting. Playing the scene must not be taken for speaking to him.
static func _not_a_talk(t: Node) -> void:
	var game: Game = t.game
	var qs: Node = game.quests
	GameState.reset()
	game.apply_state()
	GameState.quests["q_trial_agastya"] = {"state": "active", "objectives": {"ask": 1, "shot_a": 1}}
	var d := DialogueSystem.instance(game)
	d.start("sc_yud_aditya")
	_ok("a directed scene has no one in it", d.is_directed())
	await _finish(t, d)
	_ok("so it is never credited as a talk", not qs.objective_done("q_trial_agastya", "report"))
	_ok("Agastya really stands in the world", t.get_tree().get_nodes_in_group("npc").any(func(n): return String(n.get("id")) == "agastya"))


static func _ok(name: String, v: bool, detail: String = "") -> void:
	host.call("ok", name, v, detail)
