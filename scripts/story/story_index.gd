class_name StoryIndex
extends RefCounted
## What every story choice is, read out of the dialogue data once: its options, which one
## Valmiki records, and what the Grantha says about it. The journal and the test both
## read this, so neither keeps a second copy of the choices.

static var _by_id: Dictionary = {}


## choice_id -> {id, chapter, topic, options: [{id, text, canon, spirit, note, ref, requires}]}
static func all() -> Dictionary:
	if _by_id.is_empty():
		_build(StoryData.trees())
	return _by_id


static func _build(trees: Dictionary) -> void:
	for tid in trees:
		var nodes: Dictionary = trees[tid].get("nodes", {})
		for nid in nodes:
			for c in (nodes[nid] as Dictionary).get("choices", []):
				if (c as Dictionary).has("choice_id"):
					_add(c)


static func _add(c: Dictionary) -> void:
	var cid := String(c["choice_id"])
	if not _by_id.has(cid):
		_by_id[cid] = {"id": cid, "chapter": StoryData.chapter_of(cid), "topic": "", "options": []}
	var entry: Dictionary = _by_id[cid]
	var opt: Dictionary = {
		"id": String(c["option_id"]),
		"text": String(c.get("text", "")),
		"canon": bool(c.get("canon", false)),
		"spirit": bool(c.get("spirit", false)),
		"note": String(c.get("note", "")),
		"ref": String(c.get("ref", "")),
		"requires": c.get("requires", null),
	}
	if opt["canon"]:
		entry["topic"] = String(c.get("topic", ""))
	(entry["options"] as Array).append(opt)


static func has(choice_id: String) -> bool:
	return all().has(choice_id)


static func choice(choice_id: String) -> Dictionary:
	return all().get(choice_id, {})


static func option(choice_id: String, option_id: String) -> Dictionary:
	for o in choice(choice_id).get("options", []):
		if String(o["id"]) == option_id:
			return o
	return {}


static func canon_option(choice_id: String) -> Dictionary:
	for o in choice(choice_id).get("options", []):
		if bool(o["canon"]):
			return o
	return {}


static func ids_for_chapter(prefix: String) -> Array:
	var out: Array = []
	for cid in all():
		if String(all()[cid]["chapter"]) == prefix:
			out.append(cid)
	return out


## The line the Grantha shows once a choice has been made: where Valmiki's telling stands.
## A kanda/sarga reference is shown only where the data has one.
static func canon_line(choice_id: String) -> String:
	var o := canon_option(choice_id)
	if o.is_empty():
		return ""
	var note := String(o["note"])
	if bool(o["spirit"]):
		return "Not in Valmiki. In the spirit of his telling: " + note.trim_prefix("Valmiki tells no such errand. ")
	var ref := String(o["ref"])
	return "As Valmiki tells it: %s%s" % [note, " (%s)" % ref if ref != "" else ""]
