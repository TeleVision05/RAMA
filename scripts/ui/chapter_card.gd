class_name ChapterCard
extends CanvasLayer
## A title card for the start and end of a kanda, and a small place caption for a scene.
## Cards queue: a second one waits for the first to finish. Nothing here blocks the
## player; the card is drawn over the world and fades on its own.

const HOLD_CARD := 6.5
const HOLD_CAPTION := 3.2

var _view: CardView
var _queue: Array = []
var _busy: bool = false


func _ready() -> void:
	layer = 16
	process_mode = Node.PROCESS_MODE_ALWAYS
	_view = CardView.new()
	add_child(_view)


## `lines` are short paragraphs; `footer` is the virtues line of an ending card.
func show_card(eyebrow: String, title: String, lines: Array, footer: String = "") -> void:
	_queue.append({"kind": "card", "eyebrow": eyebrow, "title": title, "lines": lines, "footer": footer})
	_next()


func show_caption(text: String) -> void:
	_queue.append({"kind": "caption", "title": text, "lines": [], "eyebrow": "", "footer": ""})
	_next()


func is_showing() -> bool:
	return _busy


func _next() -> void:
	if _busy or _queue.is_empty():
		return
	_busy = true
	var c: Dictionary = _queue.pop_front()
	_view.set_content(c)
	var hold: float = HOLD_CARD if c["kind"] == "card" else HOLD_CAPTION
	var tw := create_tween()
	tw.tween_property(_view, "fade", 1.0, 0.9)
	tw.tween_interval(hold)
	tw.tween_property(_view, "fade", 0.0, 1.1)
	tw.tween_callback(_done)


func _done() -> void:
	_busy = false
	_next()


# ---------------------------------------------------------------------------
class CardView:
	extends Control
	var fade: float = 0.0:
		set(v):
			fade = v
			queue_redraw()
	var _c: Dictionary = {}

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	func set_content(c: Dictionary) -> void:
		_c = c
		queue_redraw()

	func _draw() -> void:
		if _c.is_empty() or fade <= 0.004:
			return
		if _c["kind"] == "caption":
			_draw_caption()
		else:
			_draw_card()

	func _draw_caption() -> void:
		var f := UITheme.title_font()
		var tw := UITheme.text_width(f, String(_c["title"]), UITheme.FS_TITLE)
		var col := Color(UITheme.PARCHMENT.r, UITheme.PARCHMENT.g, UITheme.PARCHMENT.b, fade)
		UITheme.draw_text(self, f, Vector2((size.x - tw) * 0.5, size.y * 0.2), String(_c["title"]), UITheme.FS_TITLE, col)
		UITheme.carved_rule(self, Vector2(size.x * 0.5 - 140.0, size.y * 0.2 + 18.0), 280.0, UITheme.BRASS, fade)

	func _draw_card() -> void:
		draw_rect(Rect2(Vector2.ZERO, size), Color(0.02, 0.016, 0.012, 0.72 * fade), true)
		var cx := size.x * 0.5
		var y := size.y * 0.30
		var f_eye := UITheme.eyebrow_font()
		var f_title := UITheme.title_font()
		var f_body := UITheme.body_font()
		var a := fade
		var eye := String(_c["eyebrow"])
		UITheme.draw_text(
			self,
			f_eye,
			Vector2(cx - UITheme.text_width(f_eye, eye, UITheme.FS_TINY) * 0.5, y),
			eye,
			UITheme.FS_TINY,
			Color(UITheme.BRASS.r, UITheme.BRASS.g, UITheme.BRASS.b, a)
		)
		y += 46.0
		var title := String(_c["title"])
		UITheme.draw_text(
			self,
			f_title,
			Vector2(cx - UITheme.text_width(f_title, title, UITheme.FS_TITLE) * 0.5, y),
			title,
			UITheme.FS_TITLE,
			Color(UITheme.PARCHMENT.r, UITheme.PARCHMENT.g, UITheme.PARCHMENT.b, a)
		)
		UITheme.carved_rule(self, Vector2(cx - 160.0, y + 20.0), 320.0, UITheme.BRASS, a)
		y += 62.0
		var w: float = minf(size.x - 160.0, 640.0)
		for line in _c["lines"]:
			draw_multiline_string(
				f_body,
				Vector2(cx - w * 0.5, y),
				String(line),
				HORIZONTAL_ALIGNMENT_CENTER,
				w,
				UITheme.FS_BODY,
				4,
				Color(UITheme.PARCHMENT_DIM.r, UITheme.PARCHMENT_DIM.g, UITheme.PARCHMENT_DIM.b, a)
			)
			y += 24.0 * ceilf(UITheme.text_width(f_body, String(line), UITheme.FS_BODY) / w) + 12.0
		var foot := String(_c["footer"])
		if foot != "":
			UITheme.draw_text(
				self,
				f_eye,
				Vector2(cx - UITheme.text_width(f_eye, foot, UITheme.FS_TINY) * 0.5, y + 20.0),
				foot,
				UITheme.FS_TINY,
				Color(UITheme.SAFFRON_PALE.r, UITheme.SAFFRON_PALE.g, UITheme.SAFFRON_PALE.b, a)
			)
