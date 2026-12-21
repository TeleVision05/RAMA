class_name StoryDsl
extends RefCounted
## Small builders so a conversation reads as a script rather than as nested braces.
## Every one returns the plain dictionaries `DialogueData` already uses.
##
##     "meet": StoryDsl.ask("Will you come?", [
##         StoryDsl.pick("bala_summons", "obey", "My father's word is mine.", "go",
##             ["virtue:dharma:+5"], StoryDsl.canon("The summons", "...", "Bala Kanda 19")),
##         StoryDsl.opt("Tell me more first.", "more"),
##     ]),
##
## A `pick` is a story choice: it records itself with `choice:<id>:<option>`, carries the
## ids and the `canon` flag the validator and the Grantha read, and may be gated with
## `requires` (shown but locked, tagged) instead of hidden.


## A text written "Name: words" is spoken by Name: the label moves to `speaker`, so the
## script can be written as people talk and the panel never prints the label twice.
static func _split_speaker(text: Variant, speaker: String) -> Array:
	if text is String:
		var m := RegEx.create_from_string("^([A-Z][a-z]+): (.*)$").search(text)
		if m != null:
			return [m.get_string(2), m.get_string(1)]
	return [text, speaker]


## A line that simply continues to `next` ("" ends the conversation).
static func line(text: Variant, next: String = "", speaker: String = "", action: Variant = null) -> Dictionary:
	var sp := _split_speaker(text, speaker)
	text = sp[0]
	speaker = sp[1]
	var n: Dictionary = {"text": text, "next": next}
	if speaker != "":
		n["speaker"] = speaker
	if action != null:
		n["action"] = action
	return n


## A line that waits for the player to pick one of `options`.
static func ask(text: Variant, options: Array, speaker: String = "", action: Variant = null) -> Dictionary:
	var sp := _split_speaker(text, speaker)
	text = sp[0]
	speaker = sp[1]
	var n: Dictionary = {"text": text, "choices": options}
	if speaker != "":
		n["speaker"] = speaker
	if action != null:
		n["action"] = action
	return n


## A silent node that sends the conversation on by the world state: `[[condition, next], ...]`,
## the last pair usually with a null condition.
static func route(pairs: Array, action: Variant = null) -> Dictionary:
	var r: Array = []
	for p in pairs:
		r.append({"condition": p[0], "next": p[1]})
	var n: Dictionary = {"route": r}
	if action != null:
		n["action"] = action
	return n


## An ordinary option: it has no memory, it just leads on.
static func opt(text: String, next: String, action: Variant = null, condition: Variant = null, requires: Variant = null) -> Dictionary:
	var o: Dictionary = {"text": text, "next": next}
	if requires != null:
		o["requires"] = requires
	if action != null:
		o["action"] = action
	if condition != null:
		o["condition"] = condition
	return o


## A story choice. `fx` is the list of effect actions; `meta` may hold `canon`, `requires`,
## `topic`, `note` and `ref` (see `canon`).
static func pick(choice_id: String, option_id: String, text: String, next: String, fx: Array = [], meta: Dictionary = {}) -> Dictionary:
	var acts: Array = fx.duplicate()
	acts.append("choice:%s:%s" % [choice_id, option_id])
	var o: Dictionary = {
		"text": text, "next": next, "action": acts, "choice_id": choice_id, "option_id": option_id, "canon": bool(meta.get("canon", false))
	}
	for k in ["requires", "topic", "note", "ref", "spirit"]:
		if meta.has(k):
			o[k] = meta[k]
	return o


## Metadata for the one option Valmiki records. `note` is what the Grantha shows after
## "As Valmiki tells it:"; `ref` is the kanda (and sarga, only where it is certain).
static func canon(topic: String, note: String, ref: String) -> Dictionary:
	return {"canon": true, "topic": topic, "note": note, "ref": ref}


## For an invented errand Valmiki does not tell: the option closest to Rama's conduct as he
## tells it. The Grantha labels it plainly as the spirit of the telling, not as a record.
static func spirit(topic: String, note: String) -> Dictionary:
	return {"canon": true, "spirit": true, "topic": topic, "note": note, "ref": ""}


## The same, with an extra lock.
static func gated(requires: Variant) -> Dictionary:
	return {"requires": requires}


## A quest objective. `where` may be null for a step with no place in the world.
static func obj(id: String, kind: String, description: String, where: Variant = null, extra: Dictionary = {}) -> Dictionary:
	var o: Dictionary = {"id": id, "kind": kind, "description": description}
	if where != null:
		o["where"] = where
	for k in extra:
		o[k] = extra[k]
	return o


## A conversation tree made of several chapters' worth of fragments: entries are
## concatenated (later fragments first, so the latest chapter's greeting wins) and the
## nodes merged.
static func merge_trees(parts: Array) -> Dictionary:
	var out: Dictionary = {}
	for part in parts:
		for tid in part:
			var t: Dictionary = part[tid]
			if not out.has(tid):
				out[tid] = {"speaker": t.get("speaker", ""), "entries": [], "nodes": {}}
			var dst: Dictionary = out[tid]
			if String(dst["speaker"]) == "":
				dst["speaker"] = t.get("speaker", "")
			# A scene's place caption rides along with its tree.
			if t.has("place") and not dst.has("place"):
				dst["place"] = t["place"]
			dst["entries"] = (t.get("entries", []) as Array) + (dst["entries"] as Array)
			for nid in t.get("nodes", {}):
				if (dst["nodes"] as Dictionary).has(nid):
					push_error("[story] node '%s' of tree '%s' is defined twice" % [nid, tid])
				dst["nodes"][nid] = t["nodes"][nid]
	return out
