class_name DialogueRows
extends RefCounted
## The small pieces of the dialogue language that the story added, kept out of
## DialogueSystem so that file stays under its size limit. Each takes the system's own
## `check` as a Callable.


## What the panel is given for each option: its words, whether it is locked, the tag.
static func rows(vis: Array, check: Callable) -> Array:
	var out: Array = []
	for c in vis:
		var locked := is_locked(c, check)
		var tag: String = StoryRules.tag_for(c.get("requires", [])) if locked else ""
		out.append({"text": String(c.get("text", "...")), "disabled": locked, "tag": tag})
	return out


## An option whose `requires` does not hold yet: shown, but it cannot be taken.
static func is_locked(c: Dictionary, check: Callable) -> bool:
	return c.has("requires") and not check.call(c["requires"])


## The `next` of the first route entry whose condition holds ("" when none does).
static func route_target(route: Array, check: Callable) -> String:
	for r in route:
		if check.call((r as Dictionary).get("condition", null)):
			return String((r as Dictionary).get("next", ""))
	return ""


## What a picked option does. A pick that records a choice (`choice:<id>:<option>`) does
## its effects once, whatever route brings the player back to it: when that choice is
## already in the log, only the steps that are safe to repeat still run (quest progress and
## flags), so a loaded save, a replayed scene or a hub cannot pay a reward twice.
const REPEATABLE: Array = ["quest_advance", "quest_start", "quest_complete", "flag"]


static func pick_action(action: Variant) -> Variant:
	var items: Array = action if action is Array else [action]
	var cid := ""
	for a in items:
		var p := String(a).split(":")
		if p[0] == "choice" and p.size() > 2:
			cid = p[1]
	if cid == "" or not StoryState.has_choice(cid):
		return action
	return items.filter(func(a): return REPEATABLE.has(String(a).split(":")[0]))


## Does a stored flag value count as "set"? (false, 0, "" and "false" do not.)
static func truthy(v: Variant) -> bool:
	match typeof(v):
		TYPE_NIL:
			return false
		TYPE_BOOL:
			return v
		TYPE_INT, TYPE_FLOAT:
			return absf(float(v)) > 0.0001
		TYPE_STRING:
			return String(v) != "" and String(v) != "false"
	return v != null
