class_name StoryRoster
extends RefCounted
## The people the telling adds to the world. NpcDirector appends these to its roster and
## spawns them like everyone else; their conversations are in scripts/story/data/.
## Every id here also has a conversation tree with the same name.
##
## Needs from the character workstream: each has a `look` using only the options the
## existing roster already uses, so none needs a new model. Vibhishana and Sugriva could
## later take a taller vanara/rakshasa body.

const SKIN_B := Color(0.90, 0.86, 0.83)
const SKIN_C := Color(0.80, 0.75, 0.71)
const HAIR_BLACK := Color(0.062, 0.050, 0.046)
const HAIR_SILVER := Color(0.50, 0.485, 0.47)


## `settle` is NpcDirector._settle: it snaps a wished-for point onto walkable ground.
static func entries(settle: Callable) -> Array:
	var out: Array = []
	out.append(_one("guha", "Guha", NPC.Role.FISHERMAN, "staff", WorldMap.P_FORD + Vector2(10.0, 6.0), 1.78, 1.05, "cloth_indigo", false))
	out.append(
		_one(
			"vasishtha",
			"Sage Vasishtha",
			NPC.Role.HERMIT,
			"staff",
			WorldMap.P_VILLAGE + Vector2(34.0, -24.0),
			1.72,
			0.92,
			"cloth_white",
			true
		)
	)
	out.append(_one("anasuya", "Anasuya", NPC.Role.HERMIT, "none", WorldMap.P_SHRINE + Vector2(12.0, 8.0), 1.58, 0.9, "cloth_white", true))
	out.append(
		_one("shabari", "Shabari", NPC.Role.HERMIT, "staff", WorldMap.P_HIDDEN_GROVE + Vector2(5.0, 5.0), 1.56, 0.9, "cloth_saffron", true)
	)
	out.append(_one("sugriva", "Sugriva", NPC.Role.ELDER, "none", Vector2(-266.0, 98.0), 1.8, 1.12, "cloth_indigo", false, true))
	out.append(
		_one("vibhishana", "Vibhishana", NPC.Role.GUARD, "none", WorldMap.P_FORD + Vector2(-8.0, 10.0), 1.9, 1.02, "cloth_white", false)
	)
	out.append(_one("sutikshna", "Sage Sutikshna", NPC.Role.HERMIT, "staff", Vector2(-176.0, 20.0), 1.7, 0.9, "cloth_saffron", true))
	for r in out:
		r["home"] = settle.call(r["home"], 16.0)
		r["work"] = settle.call(r["work"], 16.0)
	return out


static func _one(
	id: String,
	name: String,
	role: int,
	prop: String,
	at: Vector2,
	height: float,
	build: float,
	cloth: String,
	beard: bool,
	vanara: bool = false
) -> Dictionary:
	var look: Dictionary = {
		"height": height,
		"build": build,
		"cloth": cloth,
		"cloth2": "cloth_saffron",
		"beard": beard,
		"topknot": true,
		"jewellery": not beard,
		"hair_color": HAIR_SILVER if beard else HAIR_BLACK,
		"skin_tint": SKIN_C if beard else SKIN_B,
	}
	if vanara:
		look["vanara"] = true
		look["hair_color"] = Color(0.58, 0.34, 0.14)
		look["skin_tint"] = Color(0.92, 0.68, 0.36)
	return {
		"id": id,
		"display_name": name,
		"role": role,
		"work_kind": NPC.Work.BLESS if role == NPC.Role.HERMIT else NPC.Work.WATCH,
		"dialogue_id": id,
		"prop_kind": prop,
		"home": at,
		"work": at,
		"wander_radius": 3.0,
		"nocturnal": true,
		"look": look,
		"greetings": ["Peace, Rama.", "You are expected."],
		"greetings_met": ["Peace to you again.", "Sit a while."],
	}
