class_name StoryDirector
extends Node3D
## Runs the parts of the telling that no single NPC owns:
##  - plays a scene (a conversation with nobody in it) when the player reaches its place
##  - opens and closes each kanda with a card, and starts the next kanda when one ends
##  - tells the player which virtues a choice moved, once per conversation
##  - plays the short scene that follows a finished village errand
##  - puts the forest's gathering spots in the world for the Forest Day quest
##
## Every rule about choices, virtues and conditions lives in StoryState / StoryRules;
## this node only reacts to the signals and to where the player is standing.

const POLL := 0.3
const GATHER_AT := Vector2(-120.0, 44.0)
## (item, offset from the hearth) for each patch of the forest.
const SPOTS: Array = [
	["forest_fruit", Vector2(16, -12)],
	["forest_fruit", Vector2(22, -4)],
	["forest_fruit", Vector2(18, 8)],
	["forest_roots", Vector2(-14, -16)],
	["forest_roots", Vector2(-20, -8)],
	["firewood", Vector2(18, 24)],
	["firewood", Vector2(-4, 26)],
	["firewood", Vector2(-12, 20)],
	["water_jar", Vector2(-24, 10)],
	["water_jar", Vector2(-26, 18)],
]

var map: WorldMap
var card: ChapterCard
var _t: float = 0.0
var _pending: Dictionary = {}  # virtue -> summed delta, waiting to be told
var _toast_in: float = 0.0
var _played: Dictionary = {}  # "quest/objective" -> true while that scene has been shown
var _after: Array = []  # [quest, scene, when] queued for when no one is talking


func setup(world_map: WorldMap) -> void:
	map = world_map
	add_to_group("story_director")
	card = ChapterCard.new()
	add_child(card)
	EventBus.virtue_changed.connect(_on_virtue_changed)
	EventBus.quest_started.connect(_on_quest_started)
	EventBus.quest_completed.connect(_on_quest_completed)
	EventBus.dialogue_ended.connect(_on_dialogue_ended)
	_build_spots()
	get_tree().create_timer(9.0).timeout.connect(_nudge)


## A new game should say where the telling begins.
func _nudge() -> void:
	if GameState.quests.has("q_bala_kanda") or bool(GameState.get_flag("story_nudged", false)):
		return
	GameState.set_flag("story_nudged", true)
	EventBus.notify.emit("The telling begins", "Sage Vishvamitra waits in the west of the village. Speak with him.", "info")


## The world under the director was replaced (a load, a new game): forget what it had
## queued or was about to tell, so the new one starts clean and scenes can play again.
func state_replaced() -> void:
	_pending = {}
	_after = []
	_played = {}
	_toast_in = 0.0


func _build_spots() -> void:
	for i in range(SPOTS.size()):
		var at: Vector2 = GATHER_AT + (SPOTS[i][1] as Vector2)
		var s := GatherSpot.new()
		s.name = "GatherSpot%d" % i
		s.setup(String(SPOTS[i][0]), "spot%d" % i)
		add_child(s)
		s.global_position = Vector3(at.x, map.height_at(at.x, at.y), at.y)


# --- scenes ------------------------------------------------------------------
func _process(delta: float) -> void:
	_t += delta
	if _toast_in > 0.0:
		_toast_in -= delta
		if _toast_in <= 0.0:
			_flush_toast()
	if _t < POLL:
		return
	_t = 0.0
	var dlg := DialogueSystem.get_instance()
	if dlg == null or dlg.is_active():
		return
	if not _after.is_empty():
		var due: Array = _after.pop_front()
		# Only if that errand is still finished, and its scene has not been told before.
		var fresh: bool = Time.get_ticks_msec() - int(due[2]) < 6000 and (String(due[0]) != "q_wild" or _told_here("q_wild"))
		if fresh and StoryRules.quest_state(String(due[0])) == "complete" and not bool(GameState.get_flag("told_" + String(due[1]), false)):
			GameState.set_flag("told_" + String(due[1]), true)
			_play(String(due[1]), dlg)
		return
	_poll_scenes(dlg)


func _poll_scenes(dlg: DialogueSystem) -> void:
	var player := get_tree().get_first_node_in_group("player") as Node3D
	var qs := get_tree().get_first_node_in_group("quest_system")
	if player == null or qs == null or card.is_showing():
		return
	for qid in qs.active_quests():
		for o in qs.live_objectives(qid):
			var oo: Quest.Objective = o
			if oo.scene == "" or not oo.has_where:
				continue
			var key := "%s/%s" % [qid, oo.id]
			var near: bool = oo.distance_to(player.global_position) <= oo.radius
			if not near:
				_played.erase(key)
			elif not _played.has(key):
				_played[key] = true
				_play(oo.scene, dlg)
				return


func _play(scene: String, dlg: DialogueSystem) -> void:
	var tree: Dictionary = DialogueData.tree(scene)
	if tree.is_empty():
		push_warning("[story] no scene called %s" % scene)
		return
	var place := String(tree.get("place", ""))
	if place != "":
		card.show_caption(place)
	dlg.start(scene)


# --- chapters ----------------------------------------------------------------
func _on_quest_started(qid: String) -> void:
	if not StoryData.CHAPTERS.has(qid):
		return
	StoryState.mark_chapter(qid)
	var c := Interludes.open_card(qid)
	if not c.is_empty():
		card.show_card(String(c["eyebrow"]), String(c["title"]), c["lines"])
	EventBus.chapter_changed.emit(qid, "open")


func _on_quest_completed(qid: String) -> void:
	if StoryData.AFTERMATH.has(qid):
		if _told_here(qid):
			_after.append([qid, StoryData.AFTERMATH[qid], Time.get_ticks_msec()])
		return
	if not StoryData.CHAPTERS.has(qid):
		return
	var c := Interludes.close_card(qid)
	if not c.is_empty():
		card.show_card("THE TELLING CONTINUES", String(c["title"]), c["lines"], Interludes.delta_line(StoryState.chapter_delta(qid)))
	EventBus.chapter_changed.emit(qid, "close")
	_start_next_after(qid)


## An errand's closing scene is for the moment it was finished in: right after the
## conversation that closed it, or on the spot where it ended. A quest closed any other
## way (a save loaded, a script) does not spring a scene on the player later.
func _told_here(qid: String) -> bool:
	var dlg := DialogueSystem.get_instance()
	if qid != "q_wild":
		return dlg != null and dlg.is_active()
	var player := get_tree().get_first_node_in_group("player") as Node3D
	if player == null:
		return false
	var at: Vector2 = WorldMap.P_HIDDEN_GROVE
	return Vector2(player.global_position.x - at.x, player.global_position.z - at.y).length() < 40.0


func _start_next_after(qid: String) -> void:
	var i: int = StoryData.CHAPTERS.find(qid)
	if i < 0 or i + 1 >= StoryData.CHAPTERS.size():
		return
	var qs := get_tree().get_first_node_in_group("quest_system")
	if qs != null:
		# The next kanda opens on its own: the telling has no gaps to fall through.
		qs.start_quest(String(StoryData.CHAPTERS[i + 1]))


# --- what the choices moved ----------------------------------------------------
func _on_virtue_changed(virtue: String, _value: int, delta: int) -> void:
	_pending[virtue] = int(_pending.get(virtue, 0)) + delta
	_toast_in = 0.4


func _on_dialogue_ended() -> void:
	if not _pending.is_empty():
		_flush_toast()


func _flush_toast() -> void:
	_toast_in = 0.0
	var line := Interludes.delta_line(_pending)
	_pending = {}
	if line != "":
		EventBus.notify.emit("Rama's character", line, "info")
