class_name StoryState
extends RefCounted
## What the story remembers: four virtues, the bonds with Rama's companions, every
## choice made, and which Grantha (codex) entries are open.
##
## The data lives in `GameState.story` so it saves and loads with everything else;
## this class is only the rules for reading and changing it. Nothing here is an
## instance: every function is static and works on the live state.
##
##   virtues   dharma (duty), satya (truthfulness), karuna (compassion), shaurya (valour),
##             each 0..100, starting at 50
##   bonds     one number per companion, 0..100, starting at 40
##   choices   [{id, option}] in the order they were made; the first answer to a choice stands
##   grantha   ids of unlocked codex entries
##   marks     quest id -> the virtues when that chapter opened, for the interludes

const VIRTUES: Array = ["dharma", "satya", "karuna", "shaurya"]
const COMPANIONS: Array = ["lakshmana", "sita", "hanuman", "sugriva", "vibhishana", "guha"]
const START_VIRTUE := 50
const START_BOND := 40
## Two thresholds per virtue; under LOW something is withheld or someone doubts.
const HIGH := 65
const HIGHEST := 80
const LOW := 35

const VIRTUE_LABEL := {"dharma": "Dharma", "satya": "Satya", "karuna": "Karuna", "shaurya": "Shaurya"}


static func fresh() -> Dictionary:
	var v: Dictionary = {}
	for n in VIRTUES:
		v[n] = START_VIRTUE
	var b: Dictionary = {}
	for c in COMPANIONS:
		b[c] = START_BOND
	return {"virtues": v, "bonds": b, "choices": [], "grantha": [], "marks": {}}


## Turn whatever a save held (nothing, an older shape, junk) into a valid block.
## Anything missing gets its starting value; anything unusable is dropped.
static func migrated(raw: Variant) -> Dictionary:
	var out := fresh()
	if typeof(raw) != TYPE_DICTIONARY:
		return out
	var d: Dictionary = raw
	for n in VIRTUES:
		out["virtues"][n] = _clamp(_num(d.get("virtues", {}), n, START_VIRTUE))
	for c in COMPANIONS:
		out["bonds"][c] = _clamp(_num(d.get("bonds", {}), c, START_BOND))
	if typeof(d.get("choices", null)) == TYPE_ARRAY:
		for e in d["choices"]:
			if typeof(e) == TYPE_DICTIONARY and (e as Dictionary).has("id") and (e as Dictionary).has("option"):
				out["choices"].append({"id": str(e["id"]), "option": str(e["option"])})
	if typeof(d.get("grantha", null)) == TYPE_ARRAY:
		for g in d["grantha"]:
			if not out["grantha"].has(str(g)):
				out["grantha"].append(str(g))
	if typeof(d.get("marks", null)) == TYPE_DICTIONARY:
		for k in d["marks"]:
			if typeof(d["marks"][k]) == TYPE_DICTIONARY:
				out["marks"][String(k)] = (d["marks"][k] as Dictionary).duplicate()
	return out


static func _num(from: Variant, key: String, default_v: int) -> int:
	if typeof(from) != TYPE_DICTIONARY:
		return default_v
	var v: Variant = (from as Dictionary).get(key, default_v)
	if typeof(v) == TYPE_INT or typeof(v) == TYPE_FLOAT:
		return int(v)
	return default_v


static func _clamp(v: int) -> int:
	return clampi(v, 0, 100)


## The live block, repaired if it has never been filled in (a fresh GameState).
static func _s() -> Dictionary:
	var s: Dictionary = GameState.story
	if not s.has("virtues") or not s.has("bonds") or not s.has("choices") or not s.has("grantha") or not s.has("marks"):
		GameState.story = migrated(s)
	return GameState.story


static func is_virtue(n: String) -> bool:
	return VIRTUES.has(n)


static func is_companion(n: String) -> bool:
	return COMPANIONS.has(n)


# --- virtues and bonds -----------------------------------------------------
static func virtue(n: String) -> int:
	return int(_s()["virtues"].get(n, START_VIRTUE))


static func bond(who: String) -> int:
	return int(_s()["bonds"].get(who, START_BOND))


## Move a virtue by `delta`, clamped to 0..100. Returns the change actually applied.
static func add_virtue(n: String, delta: int) -> int:
	if not is_virtue(n):
		push_error("[story] unknown virtue: " + n)
		return 0
	var old := virtue(n)
	var now := _clamp(old + delta)
	_s()["virtues"][n] = now
	if now != old:
		EventBus.virtue_changed.emit(n, now, now - old)
	return now - old


static func add_bond(who: String, delta: int) -> int:
	if not is_companion(who):
		push_error("[story] unknown companion: " + who)
		return 0
	var old := bond(who)
	var now := _clamp(old + delta)
	_s()["bonds"][who] = now
	if now != old:
		EventBus.bond_changed.emit(who, now, now - old)
	return now - old


## 0 = below 65, 1 = 65 or more, 2 = 80 or more.
static func tier(n: String) -> int:
	var v := virtue(n)
	return 2 if v >= HIGHEST else (1 if v >= HIGH else 0)


## The next threshold above the current value, or 0 when the top one is passed.
static func next_threshold(n: String) -> int:
	var v := virtue(n)
	if v < HIGH:
		return HIGH
	if v < HIGHEST:
		return HIGHEST
	return 0


# --- choices ---------------------------------------------------------------
## Remember a choice. The first answer stands: a scene played twice cannot rewrite it.
static func record_choice(choice_id: String, option_id: String) -> bool:
	if has_choice(choice_id):
		return false
	_s()["choices"].append({"id": choice_id, "option": option_id})
	EventBus.choice_made.emit(choice_id, option_id)
	return true


static func has_choice(choice_id: String) -> bool:
	return choice_of(choice_id) != ""


static func choice_of(choice_id: String) -> String:
	for e in _s()["choices"]:
		if String((e as Dictionary)["id"]) == choice_id:
			return String((e as Dictionary)["option"])
	return ""


static func chose(choice_id: String, option_id: String) -> bool:
	return choice_of(choice_id) == option_id


static func choice_log() -> Array:
	return _s()["choices"]


# --- grantha ---------------------------------------------------------------
static func unlock(entry_id: String) -> bool:
	var g: Array = _s()["grantha"]
	if g.has(entry_id):
		return false
	g.append(entry_id)
	EventBus.grantha_unlocked.emit(entry_id)
	return true


static func has_entry(entry_id: String) -> bool:
	return _s()["grantha"].has(entry_id)


# --- chapter marks -----------------------------------------------------------
static func mark_chapter(quest_id: String) -> void:
	var marks: Dictionary = _s()["marks"]
	if marks.has(quest_id):
		return
	marks[quest_id] = _s()["virtues"].duplicate()


## How far each virtue has moved since the chapter opened: {name: delta}.
static func chapter_delta(quest_id: String) -> Dictionary:
	var out: Dictionary = {}
	var base: Dictionary = _s()["marks"].get(quest_id, {})
	for n in VIRTUES:
		out[n] = virtue(n) - int(base.get(n, virtue(n)))
	return out


## The virtue that stands highest, ties broken in the order dharma, satya, karuna, shaurya.
static func leading_virtue() -> String:
	var best := String(VIRTUES[0])
	for n in VIRTUES:
		if virtue(String(n)) > virtue(best):
			best = String(n)
	return best
