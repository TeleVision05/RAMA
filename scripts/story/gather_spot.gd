class_name GatherSpot
extends Node3D
## A patch of the forest that gives one thing for the day's work: fruit, roots, firewood
## or water. It can be used once per in-game day, and only while the Forest Day quest is
## asking for that thing, so it never hands out stray items.

const QUEST := "q_forest_day"
const KINDS := {
	"forest_fruit": {"prop": "gather_fruit", "objective": "fruit", "prompt": "Pick forest fruit", "colour": Color(0.85, 0.45, 0.16)},
	"forest_roots": {"prop": "gather_roots", "objective": "roots", "prompt": "Dig edible roots", "colour": Color(0.55, 0.40, 0.24)},
	"firewood": {"prop": "gather_firewood", "objective": "wood", "prompt": "Gather dry firewood", "colour": Color(0.40, 0.30, 0.20)},
	"water_jar": {"prop": "gather_water", "objective": "water", "prompt": "Fill a jar with river water", "colour": Color(0.30, 0.52, 0.70)},
}

var interact_range: float = 3.4
var item_id: String = "forest_fruit"
var spot_id: String = ""
var _glint: CPUParticles3D


func setup(item: String, id: String) -> void:
	item_id = item
	spot_id = id


func _ready() -> void:
	add_to_group("interactable")
	var model: Node3D = PropLibrary.make(String(KINDS[item_id]["prop"]))
	if model != null:
		# a little turn per spot so a row of them is not one object copied
		model.rotation.y = float(spot_id.hash() % 628) * 0.01
		add_child(model)
	_glint = _make_glint()
	add_child(_glint)
	_refresh_glint()
	var t := Timer.new()
	t.wait_time = 0.7
	t.autostart = true
	t.timeout.connect(_refresh_glint)
	add_child(t)


## A few pale motes rising from the pile. They show only while the spot can be gathered, so
## the cue is movement and light, not the colour of the thing.
func _make_glint() -> CPUParticles3D:
	var g := CPUParticles3D.new()
	g.amount = 6
	g.lifetime = 1.8
	g.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	g.emission_sphere_radius = 0.35
	g.direction = Vector3.UP
	g.spread = 12.0
	g.initial_velocity_min = 0.15
	g.initial_velocity_max = 0.35
	g.gravity = Vector3.ZERO
	g.scale_amount_min = 0.6
	g.scale_amount_max = 1.2
	g.position.y = 0.3
	var quad := QuadMesh.new()
	quad.size = Vector2(0.07, 0.07)
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_color = Color(1.0, 0.95, 0.75, 0.9)
	mat.disable_receive_shadows = true
	quad.material = mat
	g.mesh = quad
	g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return g


func _refresh_glint() -> void:
	if _glint != null:
		_glint.emitting = can_interact(null)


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
	_refresh_glint()
