class_name StoryData
extends RefCounted
## One front door to everything the story authors: the chapter quests, the free-play
## quests and every conversation. QuestData and DialogueData ask it; the story test walks it.
##
## Each chapter has a fragment of conversations. Several chapters speak through the same
## NPC (Lakshmana, Sita, Agastya, ...), so fragments are merged per tree: the latest
## chapter's greeting is tried first, and the earliest fragment must hold the NPC's
## unconditional idle entry.

const BALA = preload("res://scripts/story/data/bala.gd")
const AYODHYA = preload("res://scripts/story/data/ayodhya.gd")
const ARANYA = preload("res://scripts/story/data/aranya.gd")
const KISHKINDHA = preload("res://scripts/story/data/kishkindha.gd")
const SUNDARA = preload("res://scripts/story/data/sundara.gd")
const YUDDHA = preload("res://scripts/story/data/yuddha.gd")
const FREEPLAY = preload("res://scripts/story/data/freeplay.gd")

## The six chapter quests, in telling order.
const CHAPTERS: Array = ["q_bala_kanda", "q_ayodhya_kanda", "q_aranya_kanda", "q_kishkindha_kanda", "q_sundara_kanda", "q_yuddha_kanda"]

## Village quests that close with a short scene of their own once they are finished.
const AFTERMATH := {"q_lost_goat": "sc_free_goat", "q_shrine": "sc_free_shrine", "q_wild": "sc_free_wild"}

static var _frags: Array = []


## [{chapter: String, quest: String, trees: Dictionary}] in telling order; free play last
## under the chapter name "free".
static func fragments() -> Array:
	if _frags.is_empty():
		_frags = [
			{"chapter": "bala", "quest": "q_bala_kanda", "trees": BALA.trees()},
			{"chapter": "ayo", "quest": "q_ayodhya_kanda", "trees": AYODHYA.trees()},
			{"chapter": "aran", "quest": "q_aranya_kanda", "trees": ARANYA.trees()},
			{"chapter": "kish", "quest": "q_kishkindha_kanda", "trees": KISHKINDHA.trees()},
			{"chapter": "sund", "quest": "q_sundara_kanda", "trees": SUNDARA.trees()},
			{"chapter": "yud", "quest": "q_yuddha_kanda", "trees": YUDDHA.trees()},
			{"chapter": "free", "quest": "", "trees": FREEPLAY.trees()},
		]
	return _frags


static func quests() -> Dictionary:
	var out: Dictionary = {
		"q_bala_kanda": BALA.quest(),
		"q_ayodhya_kanda": AYODHYA.quest(),
		"q_aranya_kanda": ARANYA.quest(),
		"q_kishkindha_kanda": KISHKINDHA.quest(),
		"q_sundara_kanda": SUNDARA.quest(),
		"q_yuddha_kanda": YUDDHA.quest(),
	}
	out.merge(FREEPLAY.quests())
	return out


## Every story conversation, merged tree by tree.
static func trees() -> Dictionary:
	var parts: Array = []
	for f in fragments():
		parts.append(f["trees"])
	return StoryDsl.merge_trees(parts)


## The village's own trees with the story's laid over them: story entries come first, the
## village's own greeting stays as the fallback, and nodes are added alongside.
static func overlay(base: Dictionary) -> Dictionary:
	var out: Dictionary = base
	var story: Dictionary = trees()
	for id in story:
		var s: Dictionary = story[id]
		if not out.has(id):
			out[id] = s
			continue
		var b: Dictionary = out[id]
		b["entries"] = (s.get("entries", []) as Array) + (b.get("entries", []) as Array)
		for nid in s.get("nodes", {}):
			(b["nodes"] as Dictionary)[nid] = s["nodes"][nid]
	return out


## The chapter prefix of a choice id ("aran_deer" -> "aran").
static func chapter_of(choice_id: String) -> String:
	var i := choice_id.find("_")
	return choice_id if i < 0 else choice_id.substr(0, i)
