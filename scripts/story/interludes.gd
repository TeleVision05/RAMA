class_name Interludes
extends RefCounted
## The card shown when a kanda opens and the one shown when it closes. The closing card
## also carries which virtues moved during the chapter (the director adds that line).

const OPEN := {
	"q_bala_kanda":
	{
		"eyebrow": "KANDA I",
		"title": "Bala Kanda",
		"lines": ["Rama is a young prince of Ayodhya. A sage comes to his father's court with a request that cannot be refused."]
	},
	"q_ayodhya_kanda":
	{
		"eyebrow": "KANDA II",
		"title": "Ayodhya Kanda",
		"lines": ["Rama is to be crowned tomorrow. Before dawn, a promise made long ago comes due."]
	},
	"q_aranya_kanda":
	{
		"eyebrow": "KANDA III",
		"title": "Aranya Kanda",
		"lines": ["The brothers and Sita go deeper into the forest of Dandaka, where the sages wait for a protector."]
	},
	"q_kishkindha_kanda":
	{
		"eyebrow": "KANDA IV",
		"title": "Kishkindha Kanda",
		"lines": ["Alone and grieving, Rama comes to a hill where a hunted king is hiding."]
	},
	"q_sundara_kanda":
	{
		"eyebrow": "KANDA V",
		"title": "Sundara Kanda",
		"lines": ["Hanuman stands on the southern shore with the whole sea before him. This is his telling, as he gave it to Rama."]
	},
	"q_yuddha_kanda":
	{"eyebrow": "KANDA VI", "title": "Yuddha Kanda", "lines": ["Sita is found. Between Rama and Lanka there is only the sea."]},
}

const CLOSE := {
	"q_bala_kanda":
	{
		"title": "Bala Kanda ends",
		"lines": ["Rama has strung the bow of Shiva and won Sita. The road home to Ayodhya is open, and so is what waits at the end of it."]
	},
	"q_ayodhya_kanda":
	{
		"title": "Ayodhya Kanda ends",
		"lines": ["Rama has given up a kingdom for his father's word. His sandals rule in his place, and the forest is open ahead of him."]
	},
	"q_aranya_kanda":
	{
		"title": "Aranya Kanda ends",
		"lines":
		["Sita is gone, and Jatayu is gone with her. At the end of the road an old woman has waited her whole life for Rama to come."]
	},
	"q_kishkindha_kanda":
	{
		"title": "Kishkindha Kanda ends",
		"lines": ["Sugriva is king again, and the vanaras are searching in every direction. In the south, at last, there is news."]
	},
	"q_sundara_kanda":
	{"title": "Sundara Kanda ends", "lines": ["Hanuman has told what he saw. Sita lives, and she is waiting. Now there is only the sea."]},
	"q_yuddha_kanda":
	{
		"title": "The telling ends",
		"lines": ["Ravana has fallen. Sita is restored. Rama is crowned in Ayodhya, and the long exile is over."]
	},
}


static func open_card(qid: String) -> Dictionary:
	return OPEN.get(qid, {})


static func close_card(qid: String) -> Dictionary:
	return CLOSE.get(qid, {})


## "Dharma +6   Karuna -2" from a chapter delta; empty when nothing moved.
static func delta_line(delta: Dictionary) -> String:
	var parts: Array = []
	for n in StoryState.VIRTUES:
		var d: int = int(delta.get(n, 0))
		if d != 0:
			parts.append("%s %s%d" % [StoryState.VIRTUE_LABEL[n], "+" if d > 0 else "-", absi(d)])
	return "   ".join(parts)
