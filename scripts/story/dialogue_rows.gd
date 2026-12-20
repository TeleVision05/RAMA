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
