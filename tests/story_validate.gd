class_name StoryValidate
extends RefCounted
## Walks every piece of story data and reports what is wrong with it, as plain strings.
## An empty array means the data is sound. Nothing here touches the running game.

const KNOWN_ACTIONS: Array = ["flag", "give", "take", "quest_start", "quest_complete", "quest_advance", "heal", "sound", "event", "notify"]
const KNOWN_CONDS: Array = ["flag", "seen", "item", "quest", "met", "night", "day"]
const QUEST_STATES: Array = ["none", "active", "complete", "failed"]
const BANNED: Array = ["temple", "rupee", "rekha", "mandap", "dollar", "okay"]
const FOUR_CHAPTERS: Array = ["bala", "ayo", "aran", "kish", "sund", "yud"]


static func all_problems() -> Array:
	var out: Array = []
	var trees: Dictionary = StoryData.trees()
	for tid in trees:
		out.append_array(_tree(String(tid), trees[tid]))
	out.append_array(_choices())
	out.append_array(_quests())
	out.append_array(_chapter_rules(trees))
	return out


## Every string a tree speaks or tests, for scanning.
static func _tree(tid: String, t: Dictionary) -> Array:
	var out: Array = []
	var nodes: Dictionary = t.get("nodes", {})
	for e in t.get("entries", []):
		if e is Dictionary:
			out.append_array(_conds(tid, e.get("condition", null)))
			if not nodes.has(String(e.get("node", ""))):
				out.append("%s: entry points at missing node %s" % [tid, e.get("node", "")])
		elif not nodes.has(String(e)):
			out.append("%s: entry points at missing node %s" % [tid, e])
	for nid in nodes:
		out.append_array(_node(tid, String(nid), nodes[nid], nodes))
	out.append_array(_unreachable(tid, t))
	return out


static func _node(tid: String, nid: String, n: Dictionary, nodes: Dictionary) -> Array:
	var out: Array = []
	var where := "%s/%s" % [tid, nid]
	for text in _texts(n.get("text", "")):
		out.append_array(_text_problems(where, String(text), String(n.get("speaker", ""))))
	out.append_array(_acts(where, n.get("action", null)))
	var nxt := String(n.get("next", ""))
	if nxt != "" and not nodes.has(nxt):
		out.append("%s: next '%s' is not a node" % [where, nxt])
	for r in n.get("route", []):
		out.append_array(_conds(where, r.get("condition", null)))
		var rn := String(r.get("next", ""))
		if rn != "" and not nodes.has(rn):
			out.append("%s: route to missing node '%s'" % [where, rn])
	for c in n.get("choices", []):
		out.append_array(_choice(where, c, nodes))
	return out


static func _choice(where: String, c: Dictionary, nodes: Dictionary) -> Array:
	var out: Array = []
	out.append_array(_text_problems(where, String(c.get("text", "")), ""))
	out.append_array(_conds(where, c.get("condition", null)))
	out.append_array(_conds(where, c.get("requires", null)))
	out.append_array(_acts(where, c.get("action", null)))
	var nxt := String(c.get("next", ""))
	if nxt != "" and not nodes.has(nxt):
		out.append("%s: option goes to missing node '%s'" % [where, nxt])
	return out


static func _texts(t: Variant) -> Array:
	return t if t is Array else [t]


static func _text_problems(where: String, text: String, speaker: String) -> Array:
	var out: Array = []
	var low := " " + text.to_lower() + " "
	for b in BANNED:
		if low.contains(String(b)):
			out.append("%s: word '%s' does not belong in the telling: %s" % [where, String(b).strip_edges(), text.left(50)])
	if RegEx.create_from_string("\\b(thee|thou|thy|thine|hath|doth)\\b").search(text.to_lower()) != null:
		out.append("%s: old-fashioned English in: %s" % [where, text.left(50)])
	var m := RegEx.create_from_string("^[A-Z][a-z]+: ")
	if speaker != "" and m.search(text) != null:
		out.append("%s: text starts with its own speaker label: %s" % [where, text.left(40)])
	return out


static func _conds(where: String, cond: Variant) -> Array:
	var out: Array = []
	if cond == null:
		return out
	if cond is Array:
		for c in cond:
			out.append_array(_conds(where, c))
		return out
	var s := String(cond).strip_edges()
	var head := s.trim_prefix("!").split(":")[0]
	if StoryRules.owns_condition(head):
		var p := StoryRules.problem_with_condition(s)
		if p != "":
			out.append("%s: %s" % [where, p])
	elif head == "quest":
		var parts := s.trim_prefix("!").split(":")
		if parts.size() != 3 or not QuestData.has(parts[1]) or not QUEST_STATES.has(parts[2]):
			out.append("%s: bad quest condition: %s" % [where, s])
	elif not KNOWN_CONDS.has(head):
		out.append("%s: unknown condition '%s'" % [where, s])
	return out


static func _acts(where: String, act: Variant) -> Array:
	var out: Array = []
	if act == null:
		return out
	if act is Array:
		for a in act:
			out.append_array(_acts(where, a))
		return out
	var s := String(act).strip_edges()
	var p := s.split(":")
	if StoryRules.owns_action(p[0]):
		var prob := StoryRules.problem_with_action(s)
		if prob != "":
			out.append("%s: %s" % [where, prob])
		elif p[0] == "grantha" and not GranthaData.has(p[1]):
			out.append("%s: grantha entry '%s' does not exist" % [where, p[1]])
	elif p[0].begins_with("quest_"):
		if p.size() < 2 or not QuestData.has(p[1]):
			out.append("%s: action names unknown quest: %s" % [where, s])
		elif p[0] == "quest_advance" and (p.size() < 3 or QuestData.objective_def(p[1], p[2]) == null):
			out.append("%s: action names unknown objective: %s" % [where, s])
	elif not KNOWN_ACTIONS.has(p[0]):
		out.append("%s: unknown action '%s'" % [where, s])
	return out


## Nodes nothing can ever reach (not an entry, not a next, not an option, not a route).
static func _unreachable(tid: String, t: Dictionary) -> Array:
	var nodes: Dictionary = t.get("nodes", {})
	var seen: Dictionary = {}
	var stack: Array = []
	for e in t.get("entries", []):
		stack.append(String(e["node"]) if e is Dictionary else String(e))
	if t.get("entries", []).is_empty() and not nodes.is_empty():
		stack.append(String(nodes.keys()[0]))
	while not stack.is_empty():
		var id: String = stack.pop_back()
		if id == "" or seen.has(id) or not nodes.has(id):
			continue
		seen[id] = true
		var n: Dictionary = nodes[id]
		stack.append(String(n.get("next", "")))
		for r in n.get("route", []):
			stack.append(String(r.get("next", "")))
		for c in n.get("choices", []):
			stack.append(String(c.get("next", "")))
	var out: Array = []
	for id in nodes:
		if not seen.has(id):
			out.append("%s/%s: no way to reach this node" % [tid, id])
	return out


# --- choices ---------------------------------------------------------------
static func _choices() -> Array:
	var out: Array = []
	var idx := StoryIndex.all()
	for cid in idx:
		var opts: Array = idx[cid]["options"]
		var canon := 0
		var ids: Dictionary = {}
		for o in opts:
			canon += 1 if bool(o["canon"]) else 0
			if ids.has(o["id"]):
				out.append("choice %s: option %s appears twice" % [cid, o["id"]])
			ids[o["id"]] = true
			if bool(o["canon"]) and String(o["note"]) == "":
				out.append("choice %s: canon option has no note" % cid)
		if canon != 1:
			out.append("choice %s: has %d canon options, wants exactly 1" % [cid, canon])
		if opts.size() < 2:
			out.append("choice %s: fewer than two options" % cid)
	return out


static func _quests() -> Array:
	var out: Array = []
	var story: Dictionary = StoryData.quests()
	for qid in story:
		var q := QuestData.quest(String(qid))
		if q == null:
			out.append("quest %s did not build" % qid)
			continue
		for o in q.objectives:
			var oo: Quest.Objective = o
			if oo.scene != "" and not _scene_advances(oo.scene, String(qid), oo.id):
				out.append("quest %s/%s: scene %s never advances this step" % [qid, oo.id, oo.scene])
			if oo.has_where and oo.where.length() > 600.0:
				out.append("quest %s/%s: place is off the map" % [qid, oo.id])
			if oo.has_where and oo.spawn.has("at") and oo.where.distance_to(oo.spawn["at"]) > 8.0:
				out.append("quest %s/%s: the marker and the fight are in different places" % [qid, oo.id])
	for qid in StoryData.CHAPTERS:
		var n: int = QuestData.quest(String(qid)).objectives.size()
		if n < 6 or n > 10:
			out.append("chapter %s has %d objectives, wants 6 to 10" % [qid, n])
	return out


## Every talk step in every quest names an NPC that is really in the world. `npc_ids` is
## what the running world spawned: quest_system matches notify_talk() against NPC ids, so a
## conversation id in its place can never fire. Directed scenes use pseudo targets and are
## skipped; they never count as talking to anyone.
static func talk_target_problems(npc_ids: Array) -> Array:
	var out: Array = []
	for qid in QuestData.quest_ids():
		var q := QuestData.quest(String(qid))
		for o in q.objectives:
			var oo: Quest.Objective = o
			if oo.kind_name() != "talk_to" or oo.scene != "":
				continue
			if not npc_ids.has(oo.target):
				out.append("quest %s/%s: no NPC with id %s exists to talk to" % [qid, oo.id, oo.target])
	return out


static func _scene_advances(scene: String, qid: String, oid: String) -> bool:
	var nodes: Dictionary = DialogueData.tree(scene).get("nodes", {})
	var want := "quest_advance:%s:%s" % [qid, oid]
	for nid in nodes:
		var a: Variant = nodes[nid].get("action", [])
		if (a is Array and (a as Array).has(want)) or (a is String and a == want):
			return true
	return false


# --- the rules the brief sets ----------------------------------------------
static func _chapter_rules(trees: Dictionary) -> Array:
	var out: Array = []
	for ch in FOUR_CHAPTERS:
		var n := StoryIndex.ids_for_chapter(ch).size()
		if n < 4:
			out.append("chapter %s has %d choices, wants at least 4" % [ch, n])
		if not _has_consequence(ch, trees):
			out.append("chapter %s: none of its choices is ever asked about later" % ch)
	if gated_count(trees) < 12:
		out.append("only %d gated branches, wants at least 12" % gated_count(trees))
	out.append_array(_virtue_tiers(trees))
	return out


## A later conversation tests a choice from this chapter with `chose:`.
static func _has_consequence(chapter: String, trees: Dictionary) -> bool:
	for cid in StoryIndex.ids_for_chapter(chapter):
		for tid in trees:
			if JSON.stringify(trees[tid]).contains("chose:%s:" % cid):
				return true
	return false


## Branches that exist only because of a virtue, a bond or an earlier choice.
static func gated_count(trees: Dictionary) -> int:
	var n := 0
	for tid in trees:
		for e in trees[tid].get("entries", []):
			if e is Dictionary and _gates(e.get("condition", null)):
				n += 1
		for nid in trees[tid]["nodes"]:
			var nd: Dictionary = trees[tid]["nodes"][nid]
			for r in nd.get("route", []):
				if _gates(r.get("condition", null)):
					n += 1
			for c in nd.get("choices", []):
				if _gates(c.get("requires", null)) or _gates(c.get("condition", null)):
					n += 1
	return n


static func _gates(cond: Variant) -> bool:
	var s := JSON.stringify(cond)
	return s.contains("virtue:") or s.contains("bond:") or s.contains("chose:")


## Each virtue must open something at 65 and at 80 and must bite under 35.
static func _virtue_tiers(trees: Dictionary) -> Array:
	var out: Array = []
	var all := JSON.stringify(trees)
	for v in StoryState.VIRTUES:
		for need in ["virtue:%s>=65", "virtue:%s>=80", "virtue:%s<35"]:
			if not all.contains(need % v):
				out.append("virtue %s: nothing is gated on %s" % [v, need % v])
	return out
