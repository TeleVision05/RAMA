class_name NavCompass
extends Compass
## The compass strip, plus the two maps fed from the same state: the corner minimap and
## the full map on M. The HUD drives this exactly as it drives a plain Compass (view,
## objective), so it needs to know nothing about either map.

const MINIMAP_AT := Vector2(46, 140)

var minimap: Minimap
var map_panel: MapPanel

var _hud: CanvasLayer


func _ready() -> void:
	super()
	_attach.call_deferred()


## Deferred: the HUD creates its menu layer after it creates the compass.
func _attach() -> void:
	var root := get_parent()
	_hud = root.get_parent() as CanvasLayer if root != null else null
	if _hud == null:
		return
	minimap = Minimap.new()
	minimap.position = MINIMAP_AT
	root.add_child(minimap)
	map_panel = MapPanel.new()
	map_panel.hide()
	_hud.get("_menus").add_child(map_panel)


func _unhandled_input(e: InputEvent) -> void:
	if map_panel == null or not e.is_action_pressed("map"):
		return
	if _hud.call("top_panel") == map_panel:
		_hud.call("close_top")
	elif not _hud.call("is_menu_open") and not _hud.get("_dialogue") and not _hud.get("_dead"):
		_refresh_maps()
		_hud.call("open_panel", map_panel)
	get_viewport().set_input_as_handled()


func set_view(yaw_radians: float, world_xz: Vector2) -> void:
	super(yaw_radians, world_xz)
	_refresh_maps()


func objective_xz() -> Vector2:
	return _objective.get("pos", Vector2.INF)


## Every place the player has found, with its name and position.
static func known_places() -> Array:
	var out: Array = []
	for id in GameState.discovered:
		if QuestData.PLACES.has(id):
			var d: Dictionary = QuestData.PLACES[id]
			out.append({"pos": d["at"], "name": d["name"]})
	return out


func _refresh_maps() -> void:
	if minimap == null:
		return
	if minimap.art == null:
		var game: Variant = _hud.get("game")
		if game == null or not is_instance_valid(game) or game.world == null:
			return
		minimap.art = MapArt.texture(game.world.map)
		map_panel.art = minimap.art
	var known := known_places()
	minimap.show_state(origin, deg_to_rad(heading_deg), objective_xz(), known)
	map_panel.origin = origin
	map_panel.objective = objective_xz()
	map_panel.places = known
	var player: Variant = _hud.get("player")
	if player != null and is_instance_valid(player):
		var yaw: float = player.facing_yaw
		map_panel.facing = Vector2(-sin(yaw), -cos(yaw))
