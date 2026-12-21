class_name JournalGrantha
extends RefCounted
## The journal's Grantha: the choices Rama has made and where Valmiki's telling stands on
## each, then the people, places and teachings he has come across. Entries open as the
## story reaches them. Nothing here shows an internal id.

const SECTIONS: Array = ["choices", "person", "place", "deed"]
const SECTION_LABEL := {"choices": "CHOICES", "person": "PEOPLE", "place": "PLACES", "deed": "DEEDS AND TEACHINGS"}

var sec: int = 0
var sel: int = 0
var _row_rects: Array = []
var _sec_rects: Array = []


## Everything opened so far (choices made plus entries unlocked).
func count() -> int:
	return _items("choices").size() + _items("person").size() + _items("place").size() + _items("deed").size()


## [{title, body}] for one section.
func _items(section: String) -> Array:
	var out: Array = []
	if section == "choices":
		for e in StoryState.choice_log():
			var cid := String((e as Dictionary).get("id", ""))
			var opt := StoryIndex.option(cid, String((e as Dictionary).get("option", "")))
			var info := StoryIndex.choice(cid)
			if opt.is_empty() or info.is_empty():
				continue
			var body := 'You said: "%s"\n\n%s' % [String(opt["text"]), StoryIndex.canon_line(cid)]
			out.append({"title": String(info["topic"]), "body": body})
		return out
	for id in GranthaData.ids_of_kind(section):
		if StoryState.has_entry(String(id)):
			var d: Dictionary = GranthaData.entry(String(id))
			out.append({"title": String(d["name"]), "body": String(d["text"])})
	return out


func section(delta: int) -> void:
	sec = posmod(sec + delta, SECTIONS.size())
	sel = 0


func move(delta: int) -> void:
	var n := _items(SECTIONS[sec]).size()
	sel = clampi(sel + delta, 0, maxi(0, n - 1))


## A click on a section label or a row. True when it was used.
func click(p: Vector2) -> bool:
	for i in range(_sec_rects.size()):
		if (_sec_rects[i] as Rect2).has_point(p):
			sec = i
			sel = 0
			return true
	for i in range(_row_rects.size()):
		if (_row_rects[i] as Rect2).has_point(p):
			sel = i
			return true
	return false


func draw(ci: CanvasItem, pr: Rect2, f_eyebrow: Font, f_head: Font, f_body: Font) -> void:
	_sec_rects.clear()
	_row_rects.clear()
	var x: float = pr.position.x + 40.0
	for i in range(SECTIONS.size()):
		var label: String = SECTION_LABEL[SECTIONS[i]]
		var tw := UITheme.text_width(f_eyebrow, label, UITheme.FS_TINY)
		_sec_rects.append(Rect2(Vector2(x - 6.0, pr.position.y + 74.0), Vector2(tw + 12.0, 22.0)))
		var col: Color = UITheme.SAFFRON_PALE if i == sec else UITheme.PARCHMENT_FAINT
		UITheme.draw_text(ci, f_eyebrow, Vector2(x, pr.position.y + 90.0), label, UITheme.FS_TINY, col)
		x += tw + 28.0
	var items := _items(SECTIONS[sec])
	var top: float = pr.position.y + 118.0
	if items.is_empty():
		UITheme.draw_text(
			ci,
			f_body,
			Vector2(pr.position.x + 40.0, top + 20.0),
			"Nothing here yet. It opens as the story reaches it.",
			UITheme.FS_BODY,
			UITheme.PARCHMENT_FAINT
		)
		return
	sel = clampi(sel, 0, items.size() - 1)
	var list_w: float = 270.0
	var visible_rows: int = int((pr.size.y - 170.0) / 30.0)
	var first: int = clampi(sel - visible_rows + 1, 0, maxi(0, items.size() - visible_rows))
	for i in range(first, mini(items.size(), first + visible_rows)):
		var r := Rect2(Vector2(pr.position.x + 34.0, top + 30.0 * (i - first)), Vector2(list_w, 28.0))
		_row_rects.append(r)
		if i == sel:
			ci.draw_rect(r, Color(UITheme.SAFFRON.r, UITheme.SAFFRON.g, UITheme.SAFFRON.b, 0.14), true)
		var col2: Color = UITheme.PARCHMENT if i == sel else UITheme.PARCHMENT_DIM
		UITheme.draw_text(
			ci,
			f_body,
			r.position + Vector2(8, 19),
			String(items[i]["title"]),
			UITheme.FS_BODY,
			col2,
			HORIZONTAL_ALIGNMENT_LEFT,
			list_w - 12.0
		)
	var dx: float = pr.position.x + 34.0 + list_w + 30.0
	var dw: float = pr.end.x - dx - 40.0
	var item: Dictionary = items[sel]
	UITheme.draw_text(
		ci, f_head, Vector2(dx, top + 18.0), String(item["title"]), UITheme.FS_LABEL, UITheme.PARCHMENT, HORIZONTAL_ALIGNMENT_LEFT, dw
	)
	ci.draw_multiline_string(
		f_body, Vector2(dx, top + 52.0), String(item["body"]), HORIZONTAL_ALIGNMENT_LEFT, dw, UITheme.FS_BODY, 14, UITheme.PARCHMENT_DIM
	)
