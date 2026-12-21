class_name MapPanel
extends Control
## The full map, opened with M: the whole vale, the places found so far, the current
## objective and where Rama stands and faces. North is up.

const MARGIN := 96.0

var origin: Vector2 = Vector2.ZERO
var facing: Vector2 = Vector2.UP  # map direction Rama faces
var objective: Vector2 = Vector2.INF
var places: Array = []  # [{pos: Vector2, name: String}]
var art: Texture2D


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	focus_mode = Control.FOCUS_ALL


func _process(_delta: float) -> void:
	if visible:
		queue_redraw()


func map_rect() -> Rect2:
	var side := maxf(64.0, minf(size.x, size.y) - MARGIN * 1.5)
	return Rect2((size - Vector2(side, side)) * 0.5, Vector2(side, side))


func to_screen(w: Vector2) -> Vector2:
	var r := map_rect()
	return r.position + MapArt.uv(w) * r.size


func _draw() -> void:
	var r := map_rect()
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.03, 0.02, 0.02, 0.88))
	if art != null:
		draw_texture_rect(art, r, false)
	draw_rect(r.grow(2.0), UITheme.BRASS, false, 2.0)
	_text("THE VALE", Vector2(size.x * 0.5, r.position.y - 20.0), UITheme.FS_HEAD, UITheme.PARCHMENT)
	_text("N", Vector2(size.x * 0.5, r.position.y + 18.0), UITheme.FS_HEAD, UITheme.SAFFRON_PALE)
	_draw_marks()
	MapArt.arrow(self, to_screen(origin), facing, 12.0, Color.WHITE)
	var hint := "White arrow: you     Orange: objective     Blue: water     Tan: road     M or Esc: close"
	_text(hint, Vector2(size.x * 0.5, r.end.y + 30.0), UITheme.FS_TINY, UITheme.PARCHMENT_DIM)


## The objective first, then each place, with every name moved clear of the ones before.
func _draw_marks() -> void:
	var taken: Array[Rect2] = []
	if objective != Vector2.INF:
		var goal := to_screen(objective)
		var text := "Objective  %d m" % int(round(origin.distance_to(objective)))
		MapArt.diamond(self, goal, 10.0, UITheme.SAFFRON)
		draw_arc(goal, 16.0, 0.0, TAU, 32, UITheme.SAFFRON, 2.0, true)
		taken.append(Rect2(goal - Vector2(16, 16), Vector2(32, 32)))
		_label(text, goal, 28.0, UITheme.SAFFRON_PALE, taken)
	for p in places:
		var at := to_screen(p.pos)
		MapArt.diamond(self, at, 6.0, UITheme.PARCHMENT)
		_label(str(p.name), at, 15.0, UITheme.PARCHMENT, taken)


## Put a name below or above its mark, at the first distance where it covers nothing.
func _label(txt: String, at: Vector2, gap: float, col: Color, taken: Array[Rect2]) -> void:
	var box := Vector2(UITheme.text_width(UITheme.font(1, 0.02), txt, UITheme.FS_SMALL), UITheme.FS_SMALL + 2.0)
	var centre := at
	for step in [-gap, gap, -gap - 18.0, gap + 18.0, -gap - 36.0, gap + 36.0]:
		centre = at + Vector2(0, step)
		var area := Rect2(centre - box * 0.5, box)
		if not taken.any(func(r: Rect2): return r.intersects(area)):
			break
	taken.append(Rect2(centre - box * 0.5, box))
	_text(txt, centre, UITheme.FS_SMALL, col)


func _text(txt: String, centre: Vector2, fs: int, col: Color) -> void:
	var f := UITheme.font(1, 0.02)
	UITheme.draw_text(self, f, centre + Vector2(-UITheme.text_width(f, txt, fs) * 0.5, fs * 0.36), txt, fs, col)
