class_name StoryRules
extends RefCounted
## The story's share of the dialogue language. DialogueSystem hands any condition or
## action it does not know to this class, so the grammar of the older forms stays where
## it was and nothing is duplicated.
##
## CONDITIONS
##     virtue:<name><op><n>       op is >=, <=, > or <; name is dharma/satya/karuna/shaurya
##     bond:<who><op><n>          who is a companion (lakshmana, sita, hanuman, sugriva,
##                                vibhishana, guha)
##     chose:<choice_id>:<option_id>
##     live:<quest>:<objective>   the step can take progress right now (quest active, steps
##                                before it done, itself not done)
##     done:<quest>:<objective>   the step is finished
##     count:<flag><op><n>        a numeric flag (done_<quest> counts finished runs)
##     newday:<key>               true unless `markday:<key>` has run on this in-game day
##
## ACTIONS
##     virtue:<name>:<+n|-n>      bond:<who>:<+n|-n>
##     choice:<choice_id>:<option_id>      record a choice (the first answer stands)
##     grantha:<entry_id>         open a codex entry
##     boon:<stat>:<n>            stat is max_health, max_stamina or max_arrows
##     markday:<key>              remember that today's <key> has happened (see newday)
##
## Every form has a `problem_with_*` twin that names what is wrong and returns "" when
## the string is fine. The story test walks all dialogue data through those, so a
## misspelt virtue is a failing test rather than a silent no-op in someone's playthrough.

const CONDITION_HEADS: Array = ["virtue", "bond", "chose", "live", "done", "count", "newday"]
const ACTION_HEADS: Array = ["virtue", "bond", "choice", "grantha", "boon", "markday"]
const BOON_STATS: Array = ["max_health", "max_stamina", "max_arrows"]
const OPS: Array = [">=", "<=", ">", "<"]


static func owns_condition(head: String) -> bool:
	return CONDITION_HEADS.has(head)


static func owns_action(head: String) -> bool:
	return ACTION_HEADS.has(head)


## Split "dharma>=65" into ["dharma", ">=", "65"]; empty when there is no operator.
static func _split_compare(body: String) -> Array:
	for op in OPS:
		var i := body.find(String(op))
		if i > 0:
			return [body.substr(0, i), String(op), body.substr(i + String(op).length())]
	return []


static func _compare(have: int, op: String, want: int) -> bool:
	match op:
		">=":
			return have >= want
		"<=":
			return have <= want
		">":
			return have > want
		"<":
			return have < want
	return false


# ===========================================================================
#  conditions
# ===========================================================================
static func check(s: String) -> bool:
	var p := s.split(":")
	match p[0]:
		"virtue", "bond":
			if p.size() < 2:
				return false
			var c := _split_compare(p[1])
			if c.size() != 3 or not String(c[2]).is_valid_int():
				return false
			var have: int = StoryState.virtue(c[0]) if p[0] == "virtue" else StoryState.bond(c[0])
			return _compare(have, c[1], int(c[2]))
		"chose":
			return p.size() > 2 and StoryState.chose(p[1], p[2])
		"live":
			return p.size() > 2 and objective_live(p[1], p[2])
		"done":
			return p.size() > 2 and objective_done(p[1], p[2])
		"count":
			var k := _split_compare(p[1]) if p.size() > 1 else []
			return k.size() == 3 and String(k[2]).is_valid_int() and _compare(int(GameState.get_flag(k[0], 0)), k[1], int(k[2]))
		"newday":
			return p.size() > 1 and int(GameState.get_flag("day_" + p[1], 0)) != GameState.day
	return false


static func quest_state(qid: String) -> String:
	var q: Variant = GameState.quests.get(qid, null)
	if typeof(q) != TYPE_DICTIONARY:
		return "none"
	return String((q as Dictionary).get("state", "active"))


static func objective_done(qid: String, oid: String) -> bool:
	var o := QuestData.objective_def(qid, oid)
	if o == null:
		return false
	if quest_state(qid) == "complete":
		return true
	var q: Variant = GameState.quests.get(qid, null)
	if typeof(q) != TYPE_DICTIONARY:
		return false
	var objs: Variant = (q as Dictionary).get("objectives", {})
	return typeof(objs) == TYPE_DICTIONARY and int((objs as Dictionary).get(oid, 0)) >= maxi(1, o.count)


static func objective_live(qid: String, oid: String) -> bool:
	var o := QuestData.objective_def(qid, oid)
	if o == null or quest_state(qid) != "active" or objective_done(qid, oid):
		return false
	for g in o.gates():
		if not objective_done(qid, String(g)):
			return false
	return true


static func problem_with_condition(s: String) -> String:
	var t := s.strip_edges()
	if t.begins_with("!"):
		t = t.substr(1)
	var p := t.split(":")
	if p.size() < 2 or not owns_condition(p[0]):
		return "not a story condition: " + s
	if p[0] == "chose":
		return "" if p.size() == 3 and p[1] != "" and p[2] != "" else "chose needs <choice>:<option>: " + s
	if p[0] == "newday":
		return "" if p.size() == 2 and p[1] != "" else "newday needs <key>: " + s
	if p[0] == "count":
		var k := _split_compare(p[1])
		return "" if p.size() == 2 and k.size() == 3 and String(k[2]).is_valid_int() else "count needs <flag><op><n>: " + s
	if p[0] == "live" or p[0] == "done":
		if p.size() != 3 or not QuestData.has(p[1]) or QuestData.objective_def(p[1], p[2]) == null:
			return "%s needs an existing <quest>:<objective>: %s" % [p[0], s]
		return ""
	var c := _split_compare(p[1])
	if c.size() != 3 or not String(c[2]).is_valid_int():
		return "needs name, comparison and number: " + s
	var known: bool = StoryState.is_virtue(c[0]) if p[0] == "virtue" else StoryState.is_companion(c[0])
	return "" if known else "unknown %s name '%s' in: %s" % [p[0], c[0], s]


## The little label on a locked option, e.g. "[Karuna 65]" or "[Bond: Sita 60]".
static func tag_for(requires: Variant) -> String:
	var parts: Array = []
	var list: Array = requires if requires is Array else [requires]
	for r in list:
		var t := String(r).strip_edges()
		var p := t.split(":")
		if p.size() < 2 or (p[0] != "virtue" and p[0] != "bond"):
			continue
		var c := _split_compare(p[1])
		if c.size() != 3:
			continue
		var name := String(c[0]).capitalize()
		var low: bool = String(c[1]).begins_with("<")
		if p[0] == "virtue":
			parts.append("[%s %s%s]" % [name, "under " if low else "", c[2]])
		else:
			parts.append("[Bond: %s %s%s]" % [name, "under " if low else "", c[2]])
	return " ".join(parts)


# ===========================================================================
#  actions
# ===========================================================================
static func act(s: String) -> void:
	var p := s.split(":")
	match p[0]:
		"virtue":
			if p.size() > 2:
				StoryState.add_virtue(p[1], int(p[2]))
		"bond":
			if p.size() > 2:
				StoryState.add_bond(p[1], int(p[2]))
		"choice":
			if p.size() > 2:
				StoryState.record_choice(p[1], p[2])
		"grantha":
			if p.size() > 1:
				StoryState.unlock(p[1])
		"boon":
			if p.size() > 2:
				_boon(p[1], int(p[2]))
		"markday":
			if p.size() > 1:
				GameState.set_flag("day_" + p[1], GameState.day)


static func _boon(stat: String, n: int) -> void:
	match stat:
		"max_health":
			GameState.max_health += float(n)
			GameState.health = GameState.max_health
		"max_stamina":
			GameState.max_stamina += float(n)
			GameState.stamina = GameState.max_stamina
		"max_arrows":
			GameState.max_arrows += n
			GameState.arrows = mini(GameState.max_arrows, GameState.arrows + n)
		_:
			push_error("[story] unknown boon stat: " + stat)
			return
	EventBus.player_stat_changed.emit(GameState.health, GameState.max_health, GameState.stamina, GameState.max_stamina)


## The quiver's size for a save that predates `max_arrows`. A save older than the story
## (version 3 or earlier) never had a boon, so it is the base 40. A version 4 save made
## before the field was kept says which boons it was given: the weapons Vishvamitra
## recalls (Grantha "astras"), the quivers of Agastya (flag), and Agastya's trial.
const BASE_ARROWS := 40


static func recovered_max_arrows(d: Dictionary) -> int:
	if int(d.get("version", 0)) < 4:
		return BASE_ARROWS
	var n := BASE_ARROWS
	var story_block: Variant = d.get("story", {})
	var entries: Variant = story_block.get("grantha", []) if story_block is Dictionary else []
	if entries is Array and (entries as Array).has("astras"):
		n += 10
	var flags: Variant = d.get("flags", {})
	if flags is Dictionary and bool((flags as Dictionary).get("akshaya_tunira", false)):
		n += 15
	var quests: Variant = d.get("quests", {})
	if quests is Dictionary and (quests as Dictionary).has("q_trial_agastya"):
		var q: Variant = (quests as Dictionary)["q_trial_agastya"]
		if q is Dictionary and String((q as Dictionary).get("state", "")) == "complete":
			n += 5
	return n


static func problem_with_action(s: String) -> String:
	var p := s.strip_edges().split(":")
	if p.is_empty() or not owns_action(p[0]):
		return "not a story action: " + s
	match p[0]:
		"virtue":
			if p.size() != 3 or not StoryState.is_virtue(p[1]) or not p[2].is_valid_int():
				return "virtue needs <name>:<+n|-n> with a known name: " + s
		"bond":
			if p.size() != 3 or not StoryState.is_companion(p[1]) or not p[2].is_valid_int():
				return "bond needs <who>:<+n|-n> with a known companion: " + s
		"choice":
			if p.size() != 3 or p[1] == "" or p[2] == "":
				return "choice needs <choice_id>:<option_id>: " + s
		"grantha":
			if p.size() != 2 or p[1] == "":
				return "grantha needs <entry_id>: " + s
		"markday":
			if p.size() != 2 or p[1] == "":
				return "markday needs <key>: " + s
		"boon":
			if p.size() != 3 or not BOON_STATS.has(p[1]) or not p[2].is_valid_int():
				return "boon needs <max_health|max_stamina|max_arrows>:<n>: " + s
	return ""
