extends Node
## The story's own suite: the rules of virtues and bonds, every dialogue form, a validator
## over all the authored data, the save, and two scripted playthroughs of all six kandas
## (choosing only what Valmiki records, and choosing none of it).
##
## Prints RESULT: PASS or RESULT: FAIL.

var fails: Array[String] = []
var signals: Array = []
var game: Game


func _ready() -> void:
	await get_tree().process_frame
	_run()


func ok(name: String, v: bool, detail: String = "") -> void:
	print("  [%s] %-58s %s" % ["PASS" if v else "FAIL", name, detail])
	if not v:
		fails.append(name + ((" - " + detail) if detail != "" else ""))


func _run() -> void:
	_section_state()
	_section_forms()
	_section_validator()
	_section_save()
	await _section_ui()
	await StoryChecks.run(self)
	var canon: Dictionary = await _playthrough("canon")
	var other: Dictionary = await _playthrough("other")
	_section_compare(canon, other)
	print("RESULT: %s" % ("FAIL" if not fails.is_empty() else "PASS"))
	for f in fails:
		print("  ! " + f)
	get_tree().quit(1 if not fails.is_empty() else 0)


# --- virtues, bonds, choices ------------------------------------------------
func _on_virtue(v: String, value: int, d: int) -> void:
	signals.append(["virtue", v, value, d])


func _on_choice(c: String, o: String) -> void:
	signals.append(["choice", c, o])


func _section_state() -> void:
	print("-- virtues and bonds")
	GameState.reset()
	EventBus.virtue_changed.connect(_on_virtue)
	EventBus.choice_made.connect(_on_choice)
	ok("every virtue starts at 50", StoryState.VIRTUES.all(func(v): return StoryState.virtue(v) == 50))
	ok("every companion starts at 40", StoryState.COMPANIONS.all(func(c): return StoryState.bond(c) == 40))
	ok("six companions, four virtues", StoryState.COMPANIONS.size() == 6 and StoryState.VIRTUES.size() == 4)
	ok("add moves the virtue and reports the change", StoryState.add_virtue("dharma", 7) == 7 and StoryState.virtue("dharma") == 57)
	ok("signal carries name, value, delta", signals.has(["virtue", "dharma", 57, 7]))
	StoryState.add_virtue("dharma", 500)
	ok("virtue clamps at 100", StoryState.virtue("dharma") == 100)
	ok("a clamped move reports only what it moved", signals.has(["virtue", "dharma", 100, 43]))
	StoryState.add_virtue("dharma", -500)
	ok("virtue clamps at 0", StoryState.virtue("dharma") == 0)
	var n := signals.size()
	StoryState.add_virtue("dharma", -5)
	ok("no signal when nothing moved", signals.size() == n)
	StoryState.add_bond("sita", 200)
	ok("bond clamps at 100", StoryState.bond("sita") == 100)
	ok(
		"first answer to a choice stands",
		StoryState.record_choice("t_a", "x") and not StoryState.record_choice("t_a", "y") and StoryState.chose("t_a", "x")
	)
	ok("choice_made fires once", signals.filter(func(s): return s[0] == "choice" and s[1] == "t_a").size() == 1)
	StoryState.add_virtue("satya", 20)
	ok("tiers: 70 is tier 1, next is 80", StoryState.tier("satya") == 1 and StoryState.next_threshold("satya") == 80)
	StoryState.add_virtue("satya", 20)
	ok("tiers: 90 is tier 2, nothing further", StoryState.tier("satya") == 2 and StoryState.next_threshold("satya") == 0)
	ok("a fresh virtue under 65 points at 65", StoryState.next_threshold("karuna") == 65)
	EventBus.virtue_changed.disconnect(_on_virtue)
	EventBus.choice_made.disconnect(_on_choice)


# --- the dialogue forms --------------------------------------------------------
func _section_forms() -> void:
	print("-- actions and conditions")
	GameState.reset()
	var d := DialogueSystem.new()
	add_child(d)
	d.act("virtue:karuna:+12")
	d.act(["virtue:satya:-8", "bond:hanuman:+30", "choice:t_b:one", "grantha:vishvamitra"])
	ok("action virtue +", StoryState.virtue("karuna") == 62)
	ok("action virtue -", StoryState.virtue("satya") == 42)
	ok("action bond", StoryState.bond("hanuman") == 70)
	ok("action choice", StoryState.chose("t_b", "one"))
	ok("action grantha", StoryState.has_entry("vishvamitra"))
	var arrows := GameState.max_arrows
	d.act("boon:max_arrows:10")
	ok("action boon", GameState.max_arrows == arrows + 10)
	ok("cond virtue >=", d.check("virtue:karuna>=60") and not d.check("virtue:karuna>=63"))
	ok("cond virtue <", d.check("virtue:satya<50") and not d.check("virtue:satya<42"))
	ok("cond virtue > and <=", d.check("virtue:karuna>61") and d.check("virtue:karuna<=62"))
	ok("cond bond", d.check("bond:hanuman>=65") and not d.check("bond:sita>=65"))
	ok("cond chose", d.check("chose:t_b:one") and not d.check("chose:t_b:two"))
	ok("cond negation", d.check("!chose:t_b:two") and not d.check("!chose:t_b:one"))
	ok("cond list means all", d.check(["virtue:karuna>=60", "chose:t_b:one"]) and not d.check(["virtue:karuna>=60", "chose:t_b:two"]))
	ok("an unknown condition is false, not true", not d.check("nonsense:1"))
	ok("validator rejects a misspelt virtue", StoryRules.problem_with_condition("virtue:dharmma>=65") != "")
	ok("validator rejects a misspelt companion", StoryRules.problem_with_action("bond:lakshman:+3") != "")
	ok("validator rejects a bad boon", StoryRules.problem_with_action("boon:speed:5") != "")
	ok(
		"validator accepts a good one",
		StoryRules.problem_with_action("virtue:dharma:+5") == "" and StoryRules.problem_with_condition("chose:a:b") == ""
	)
	ok("tag text for a locked option", StoryRules.tag_for("virtue:karuna>=65") == "[Karuna 65]", StoryRules.tag_for("virtue:karuna>=65"))
	ok("tag text for a bond", StoryRules.tag_for("bond:sita>=60") == "[Bond: Sita 60]")
	d.free()


# --- the data ---------------------------------------------------------------------
func _section_validator() -> void:
	print("-- authored data")
	var problems := StoryValidate.all_problems()
	for p in problems:
		print("      " + String(p))
	ok("no problems found in the story data", problems.is_empty(), "%d problems" % problems.size())
	var trees := StoryData.trees()
	var total := 0
	for ch in StoryValidate.FOUR_CHAPTERS:
		var c := StoryIndex.ids_for_chapter(ch).size()
		total += c
		ok("chapter %s has 4+ choices" % ch, c >= 4, str(c))
	ok("24+ choices overall", total >= 24, str(total))
	ok("12+ gated branches", StoryValidate.gated_count(trees) >= 12, str(StoryValidate.gated_count(trees)))
	ok("six chapter quests exist", StoryData.CHAPTERS.size() == 6 and StoryData.CHAPTERS.all(func(q): return QuestData.has(q)))
	ok("old chapter ids are the new ones", QuestData.has("q_sundara_kanda") and QuestData.has("q_yuddha_kanda"))
	ok("every Grantha kind is known", GranthaData.ENTRIES.values().all(func(e): return GranthaData.KIND_ORDER.has(e["kind"])))


# --- save ----------------------------------------------------------------------------
func _section_save() -> void:
	print("-- save")
	GameState.reset()
	StoryState.add_virtue("dharma", 21)
	StoryState.add_bond("guha", 9)
	StoryState.record_choice("t_c", "z")
	StoryState.unlock("jatayu")
	var snap: Dictionary = GameState.to_dict()
	ok("save version is 4", int(snap["version"]) == 4 and GameState.SAVE_VERSION == 4)
	GameState.reset()
	ok("reset gives fresh virtues", StoryState.virtue("dharma") == 50)
	GameState.from_dict(JSON.parse_string(JSON.stringify(snap)))
	ok("virtue survives a save", StoryState.virtue("dharma") == 71)
	ok("bond, choice and entry survive", StoryState.bond("guha") == 49 and StoryState.chose("t_c", "z") and StoryState.has_entry("jatayu"))
	var old: Dictionary = snap.duplicate(true)
	old.erase("story")
	old["version"] = 3
	GameState.reset()
	StoryState.add_virtue("satya", 30)
	GameState.from_dict(old)
	ok("a version 3 save loads with starting virtues", StoryState.virtue("satya") == 50 and StoryState.bond("sita") == 40)
	ok("and an empty choice log", StoryState.choice_log().is_empty())
	var odd: Dictionary = snap.duplicate(true)
	odd["story"] = {"virtues": {"dharma": 900, "bogus": 5}, "choices": "no", "grantha": [3]}
	GameState.from_dict(odd)
	ok("a damaged story block is repaired, not trusted", StoryState.virtue("dharma") == 100 and StoryState.virtue("karuna") == 50)


# --- the dialogue panel -----------------------------------------------------------------
func _section_ui() -> void:
	print("-- dialogue panel")
	GameState.reset()
	game = Game.new()
	add_child(game)
	await get_tree().process_frame
	await get_tree().process_frame
	var d := DialogueSystem.instance(game)
	ok("scene tree exists", DialogueData.has("sc_bala_ahalya"))
	d.start("sc_bala_ahalya")
	var guard := 0
	while d.is_active() and d.current_choices.is_empty() and guard < 40:
		d.advance()
		await get_tree().process_frame
		guard += 1
	var rows := DialogueRows.rows(d.current_choices, d.check)
	ok("the scene reaches its choice", rows.size() >= 3, str(rows.size()))
	var locked := rows.filter(func(r): return r["disabled"])
	ok("a virtue-gated option is shown, but locked", locked.size() == 1, str(locked.size()))
	ok("and it carries a tag", locked.size() == 1 and String(locked[0]["tag"]) == "[Karuna 65]")
	var idx: int = rows.find(locked[0]) if locked.size() == 1 else -1
	ok("the panel knows it is locked", idx >= 0 and d.box.choice_locked(idx))
	d.choose(idx)
	await get_tree().process_frame
	ok("choosing a locked option does nothing", d.is_active() and not StoryState.has_choice("bala_ahalya"))
	StoryState.add_virtue("karuna", 20)
	rows = DialogueRows.rows(d.current_choices, d.check)
	ok("raising the virtue unlocks it", rows.all(func(r): return not r["disabled"]))
	d.cancel()
	game.free()
	await get_tree().process_frame


# --- the playthrough ------------------------------------------------------------------------
func _playthrough(mode: String) -> Dictionary:
	print("-- playthrough: %s" % mode)
	GameState.reset()
	game = Game.new()
	add_child(game)
	await get_tree().process_frame
	await get_tree().process_frame
	game.player.lock_input(true)
	var qs: Node = game.quests
	var npc_ids: Array = get_tree().get_nodes_in_group("npc").map(func(n): return String(n.get("id")))
	var talk_problems := StoryValidate.talk_target_problems(npc_ids)
	for t in talk_problems:
		print("      " + String(t))
	ok("every talk step names an NPC that exists (%s)" % mode, talk_problems.is_empty() and npc_ids.size() >= 12, str(npc_ids.size()))
	# The telling opens the way a player opens it: by speaking to Vishvamitra.
	await _converse("vishvamitra", mode)
	qs.notify_talk("vishvamitra")
	for qid in StoryData.CHAPTERS:
		if not qs.is_active(qid):
			ok("%s is open when its turn comes (%s)" % [qid, mode], false, qs.state_of(qid))
			break
		var q := QuestData.quest(qid)
		for o in q.objectives:
			await _do(qs, String(qid), o, mode)
		ok("%s completes (%s)" % [qid, mode], qs.is_complete(qid), qs.state_of(qid))
	await _free_play(qs, mode)
	var out := {
		"virtues": GameState.story["virtues"].duplicate(),
		"log": StoryState.choice_log().duplicate(true),
		"ending": GameState.get_flag("ending", ""),
		"grantha": (GameState.story["grantha"] as Array).size(),
	}
	game.free()
	await get_tree().process_frame
	return out


const FREE: Array = [
	"q_guard_rite",
	"q_forest_day",
	"q_trial_vishvamitra",
	"q_trial_agastya",
	"q_errand_jars",
	"q_errand_nets",
	"q_errand_boundary",
]


## The optional quests between the beats: each completes, and the repeatable one can be
## taken again. The forest day is walked through the real gathering spots.
func _free_play(qs: Node, mode: String) -> void:
	var sita_before := StoryState.bond("sita")
	for qid in FREE:
		ok("%s can be started (%s)" % [qid, mode], qs.start_quest(qid))
		for o in QuestData.quest(qid).objectives:
			if o.kind_name() == "collect":
				await _gather(qs, qid, o)
			else:
				await _do(qs, qid, o, mode)
		ok("%s completes (%s)" % [qid, mode], qs.is_complete(qid), qs.state_of(qid))
	ok("a forest day raises the bond with Sita (%s)" % mode, StoryState.bond("sita") > sita_before or sita_before >= 96)
	ok("the rite can be guarded a second time (%s)" % mode, qs.start_quest("q_guard_rite"))
	for o in QuestData.quest("q_guard_rite").objectives:
		await _do(qs, "q_guard_rite", o, mode)
	ok("and the count is kept (%s)" % mode, int(GameState.get_flag("done_q_guard_rite", 0)) == 2)


func _gather(qs: Node, qid: String, o: Quest.Objective) -> void:
	for spot in get_tree().get_nodes_in_group("interactable"):
		if spot is GatherSpot and (spot as GatherSpot).item_id == o.target and spot.can_interact(null):
			spot.interact(null)
	ok("%s / %s gathered" % [qid, o.id], qs.objective_done(qid, o.id))


func _do(qs: Node, qid: String, o: Quest.Objective, mode: String) -> void:
	var k := o.kind_name()
	if qs.objective_done(qid, o.id):
		pass
	elif o.scene != "":
		await _converse(o.scene, mode)
	elif k == "talk_to":
		var who := _npc_node(o.target)
		ok("%s/%s: %s is in the world" % [qid, o.id, o.target], who != null)
		if who != null:
			await _converse(String(who.get("dialogue_id")), mode)
			qs.notify_talk(String(who.get("id")))
	elif k == "interact":
		qs.notify_interact(o.target)
	else:
		qs.advance_quest(qid, o.id, o.count)
	ok("%s/%s done (%s)" % [qid, o.id, mode], qs.objective_done(qid, o.id))


## The NPC the world really spawned under this id: a talk step is met by talking to it, in
## the conversation it really has.
func _npc_node(npc_id: String) -> Node:
	for n in get_tree().get_nodes_in_group("npc"):
		if String(n.get("id")) == npc_id:
			return n
	return null


func _converse(tree_id: String, mode: String) -> void:
	var d := DialogueSystem.instance(game)
	if not d.start(tree_id):
		ok("conversation %s starts" % tree_id, false)
		return
	var guard := 0
	while d.is_active() and guard < 200:
		guard += 1
		await get_tree().process_frame
		if d.current_choices.is_empty():
			d.advance()
			continue
		var pick := _pick(d, mode)
		if pick < 0:
			ok("conversation %s offers an open option" % tree_id, false)
			d.cancel()
			return
		d.choose(pick)
	await get_tree().process_frame
	if d.is_active():
		ok("conversation %s ends" % tree_id, false)
		d.cancel()


## canon: the option Valmiki records. other: any open option that he does not. A plain
## option (no choice behind it) is a way through a hub, so the last open one is taken: the
## way out.
func _pick(d: DialogueSystem, mode: String) -> int:
	var last_open := -1
	for i in range(d.current_choices.size()):
		var c: Dictionary = d.current_choices[i]
		if DialogueRows.is_locked(c, d.check):
			continue
		last_open = i
		if not c.has("choice_id"):
			continue
		if bool(c.get("canon", false)) == (mode == "canon"):
			return i
	return last_open


func _section_compare(canon: Dictionary, other: Dictionary) -> void:
	print("-- the two playthroughs")
	var cl: Array = canon["log"]
	var ol: Array = other["log"]
	ok("both runs made a choice for most of the game", cl.size() >= 24 and ol.size() >= 24, "%d / %d" % [cl.size(), ol.size()])
	var same := 0
	for e in cl:
		for f in ol:
			if f["id"] == e["id"] and f["option"] == e["option"]:
				same += 1
	ok("the canon run chose only canon options", cl.all(func(e): return bool(StoryIndex.option(e["id"], e["option"]).get("canon", false))))
	ok("the other run chose none of them", ol.all(func(e): return not bool(StoryIndex.option(e["id"], e["option"]).get("canon", false))))
	ok("the choice logs differ", same == 0 or cl != ol, "%d identical" % same)
	ok("the virtues end differently", canon["virtues"] != other["virtues"], "%s vs %s" % [canon["virtues"], other["virtues"]])
	ok(
		"the closing passage is recorded in both",
		String(canon["ending"]) != "" and String(other["ending"]) != "",
		"%s / %s" % [canon["ending"], other["ending"]]
	)
	ok("the closing passages differ", String(canon["ending"]) != String(other["ending"]), "%s / %s" % [canon["ending"], other["ending"]])
	if not cl.is_empty():
		var line := StoryIndex.canon_line(String(cl[0]["id"]))
		ok("the Grantha says what Valmiki tells", line.begins_with("As Valmiki tells it:"), line.left(60))
