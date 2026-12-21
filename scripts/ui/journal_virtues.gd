class_name JournalVirtues
extends RefCounted
## The journal's Virtues view: four bars with their value and the next threshold, and
## the companions' bonds underneath. Read straight from StoryState; draws onto the
## journal panel it is given.

const BLURB := {
	"dharma": "Duty: what a son, a brother and a king owes.",
	"satya": "Truth: keeping to the word that was given.",
	"karuna": "Compassion: seeing the one who is hurt.",
	"shaurya": "Valour: standing where the danger is.",
}
const OPENS := {
	"dharma":
	[
		"Sages teach more, and give a boon at 65 and a greater one at 80.",
		"Under 35, the sages withhold their teaching until a deed is done."
	],
	"satya": ["Honest answers open new words at 65, and a closing of trusted word at 80.", "Under 35, Sita doubts what she is told."],
	"karuna": ["Healers share their craft at 65, and a gentler ending opens at 80.", "Under 35, Anasuya asks for a deed of care first."],
	"shaurya": ["Allies follow your lead at 65, and a stronger closing opens at 80.", "Under 35, Lakshmana and Sugriva voice their doubt."],
}
const COLOURS := {"dharma": UITheme.BRASS, "satya": UITheme.INDIGO_LIGHT, "karuna": UITheme.JADE, "shaurya": UITheme.CRIMSON_PALE}


static func draw(ci: CanvasItem, pr: Rect2, f_eyebrow: Font, f_head: Font, f_body: Font) -> void:
	var x: float = pr.position.x + 40.0
	var w: float = pr.size.x - 80.0
	var y: float = pr.position.y + 96.0
	for v in StoryState.VIRTUES:
		_draw_virtue(ci, String(v), Vector2(x, y), w, f_head, f_body)
		y += 72.0
	_draw_bonds(ci, Vector2(x, y - 2.0), w, f_eyebrow, f_body)


static func _draw_virtue(ci: CanvasItem, v: String, at: Vector2, w: float, f_head: Font, f_body: Font) -> void:
	var value: int = StoryState.virtue(v)
	var next: int = StoryState.next_threshold(v)
	UITheme.draw_text(ci, f_head, at + Vector2(0, 16), String(StoryState.VIRTUE_LABEL[v]), UITheme.FS_LABEL, UITheme.PARCHMENT)
	UITheme.draw_text(ci, f_body, at + Vector2(110, 16), String(BLURB[v]), UITheme.FS_SMALL, UITheme.PARCHMENT_DIM)
	var bar := Rect2(at + Vector2(0, 28), Vector2(w - 70.0, 8.0))
	UITheme.draw_bar(ci, bar, float(value) / 100.0, COLOURS[v], Color(1, 1, 1, 0.10))
	for t in [StoryState.LOW, StoryState.HIGH, StoryState.HIGHEST]:
		var tx: float = bar.position.x + bar.size.x * float(t) / 100.0
		ci.draw_line(Vector2(tx, bar.position.y - 3.0), Vector2(tx, bar.end.y + 3.0), UITheme.BRASS_DIM, 1.0)
	UITheme.draw_text(ci, f_head, Vector2(bar.end.x + 16.0, bar.position.y + 10.0), str(value), UITheme.FS_LABEL, UITheme.SAFFRON_PALE)
	var note: String = "Next threshold: %d. %s" % [next, OPENS[v][0]] if next > 0 else "Every threshold reached. " + String(OPENS[v][0])
	if value < StoryState.LOW:
		note = String(OPENS[v][1])
	UITheme.draw_text(ci, f_body, at + Vector2(0, 58), note, UITheme.FS_SMALL, UITheme.PARCHMENT_FAINT, HORIZONTAL_ALIGNMENT_LEFT, w)


static func _draw_bonds(ci: CanvasItem, at: Vector2, w: float, f_eyebrow: Font, f_body: Font) -> void:
	UITheme.draw_text(ci, f_eyebrow, at + Vector2(0, 12), "BONDS", UITheme.FS_TINY, UITheme.BRASS)
	var cell: float = w / float(StoryState.COMPANIONS.size())
	for i in range(StoryState.COMPANIONS.size()):
		var who: String = StoryState.COMPANIONS[i]
		var p := at + Vector2(cell * i, 34.0)
		UITheme.draw_text(ci, f_body, p, who.capitalize(), UITheme.FS_SMALL, UITheme.PARCHMENT_DIM)
		UITheme.draw_bar(
			ci,
			Rect2(p + Vector2(0, 8), Vector2(cell - 18.0, 5.0)),
			float(StoryState.bond(who)) / 100.0,
			UITheme.SAFFRON,
			Color(1, 1, 1, 0.10)
		)
