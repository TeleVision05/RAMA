class_name GatherSpot
extends Node3D
## A patch of the forest that gives one thing for the day's work: fruit, roots, firewood
## or water. It can be used once per in-game day, and only while the Forest Day quest is
## asking for that thing, so it never hands out stray items.

const QUEST := "q_forest_day"
const KINDS := {
	"forest_fruit": {"objective": "fruit", "prompt": "Pick forest fruit", "colour": Color(0.85, 0.45, 0.16)},
	"forest_roots": {"objective": "roots", "prompt": "Dig edible roots", "colour": Color(0.55, 0.40, 0.24)},
	"firewood": {"objective": "wood", "prompt": "Gather dry firewood", "colour": Color(0.40, 0.30, 0.20)},
	"water_jar": {"objective": "water", "prompt": "Fill a jar with river water", "colour": Color(0.30, 0.52, 0.70)},
}

var interact_range: float = 3.4
var item_id: String = "forest_fruit"
var spot_id: String = ""


func setup(item: String, id: String) -> void:
	item_id = item
	spot_id = id


func _ready() -> void:
	add_to_group("interactable")
	var m := MeshInstance3D.new()
	var mesh := SphereMesh.new()
	mesh.radius = 0.32
	mesh.height = 0.5
	m.mesh = mesh
	var mat := StandardMaterial3D.new()
	mat.albedo_color = KINDS[item_id]["colour"]
	mat.roughness = 0.9
	m.material_override = mat
	m.position.y = 0.25
	add_child(m)


func _flag() -> String:
	return "gathered_" + spot_id


func used_today() -> bool:
	return int(GameState.get_flag(_flag(), 0)) == GameState.day


func can_interact(_p) -> bool:
	return not used_today() and StoryRules.objective_live(QUEST, String(KINDS[item_id]["objective"]))


func interact_prompt() -> String:
	return String(KINDS[item_id]["prompt"])


func interact(_player) -> void:
	if not can_interact(_player):
		return
	GameState.set_flag(_flag(), GameState.day)
	GameState.add_item(item_id, 1)
	AudioDirector.play_2d("pickup_item", -7.0)
