class_name Minimap
extends Control
## The round map in the corner. It turns with the camera, so "up" is always "ahead":
## walk towards the orange mark and the distance under the map counts down.

const RADIUS := 92.0
const RANGE := 110.0  # metres from the centre to the rim
const STEPS := 48

var origin: Vector2 = Vector2.ZERO  # player XZ
var heading: float = 0.0  # radians, clockwise from north
var objective: Vector2 = Vector2.INF  # XZ, INF when there is none
var places: Array = []  # [{pos: Vector2, name: String}]
var art: Texture2D


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	size = Vector2(RADIUS * 2.0, RADIUS * 2.0 + 44.0)


func show_state(at: Vector2, heading_rad: float, goal: Vector2, known: Array) -> void:
	origin = at
	heading = heading_rad
	objective = goal
	places = known
	queue_redraw()


## Where a world point falls, relative to the centre of the map.
func to_map(w: Vector2) -> Vector2:
	return (w - origin).rotated(-heading) * (RADIUS / RANGE)


func distance_text() -> String:
	if objective == Vector2.INF:
		return ""
	return "Objective  %d m" % int(round(origin.distance_to(objective)))


func _draw() -> void:
	var c := Vector2(RADIUS, RADIUS)
	_draw_ground(c)
	for p in places:
		var at := to_map(p.pos)
		if at.length() < RADIUS - 6.0:
			MapArt.diamond(self, c + at, 4.0, UITheme.PARCHMENT)
	_draw_objective(c)
	MapArt.arrow(self, c, Vector2.UP, 9.0, Color.WHITE)
	draw_arc(c, RADIUS, 0.0, TAU, STEPS * 2, Color(0, 0, 0, 0.8), 4.0, true)
	draw_arc(c, RADIUS, 0.0, TAU, STEPS * 2, UITheme.BRASS, 1.5, true)
	_text("N", c + Vector2.UP.rotated(-heading) * (RADIUS - 11.0), UITheme.FS_SMALL, UITheme.SAFFRON_PALE)
	_text(distance_text(), Vector2(RADIUS, RADIUS * 2.0 + 16.0), UITheme.FS_SMALL, UITheme.SAFFRON_PALE)
	_text("[M]  Map", Vector2(RADIUS, RADIUS * 2.0 + 36.0), UITheme.FS_TINY, UITheme.PARCHMENT_DIM)


func _draw_ground(c: Vector2) -> void:
	draw_circle(c, RADIUS, Color(0.08, 0.07, 0.06, 0.9))
	if art == null:
		return
	var pts := PackedVector2Array()
	var uvs := PackedVector2Array()
	for i in range(STEPS):
		var d := Vector2.RIGHT.rotated(TAU * float(i) / float(STEPS)) * RADIUS
		pts.append(c + d)
		uvs.append(MapArt.uv(origin + d.rotated(heading) * (RANGE / RADIUS)))
	draw_colored_polygon(pts, Color(1, 1, 1, 0.92), uvs, art)


## On the map when it is close, pinned to the rim and pointing outwards when it is not.
func _draw_objective(c: Vector2) -> void:
	if objective == Vector2.INF:
		return
	var at := to_map(objective)
	if at.length() < RADIUS - 8.0:
		MapArt.diamond(self, c + at, 8.0, UITheme.SAFFRON)
	else:
		MapArt.arrow(self, c + at.normalized() * (RADIUS - 2.0), at, 11.0, UITheme.SAFFRON)


func _text(txt: String, centre: Vector2, fs: int, col: Color) -> void:
	if txt == "":
		return
	var f := UITheme.font(1, 0.02)
	UITheme.draw_text(self, f, centre + Vector2(-UITheme.text_width(f, txt, fs) * 0.5, fs * 0.36), txt, fs, col)
