class_name StoryAyodhyaScenes
extends RefCounted
## The scenes at Chitrakuta: Bharata's coming, Jabali's argument, and Atri's ashrama.

const D = preload("res://scripts/story/story_dsl.gd")
const HEARTH := Vector2(-120.0, 44.0)


static func scenes() -> Dictionary:
	return {
		"sc_ayo_bharata": _sc_ayo_bharata(),
		"sc_ayo_jabali": _sc_ayo_jabali(),
		"sc_ayo_atri": _sc_ayo_atri(),
	}


static func _sc_ayo_bharata() -> Dictionary:
	return {
		"speaker": "Bharata",
		"place": "Chitrakuta",
		"entries": ["b1"],
		"nodes": {
			"b1": D.line(
				"Chitrakuta. Rama has made a small hut by the Mandakini. One morning birds rise from the trees, and dust climbs the "
					+ "southern road.",
				"b2",
				"Valmiki",
			),
			"b2": D.line(
				"Lakshmana: An army! It is Bharata. He has come to be rid of us, brother. Let me deal with him.", "b3", "Lakshmana"
			),
			"b3": D.line("Rama: Lakshmana, enough. Bharata has not come to fight. Look again.", "b4", "Rama"),
			"b4": D.line(
				"Bharata walks up the hill alone, barefoot, with bark cloth on his shoulders, and falls at Rama's feet. He tells him "
					+ "that Dasharatha is dead, and that Kaikeyi's wish has cost the king his life.",
				"b5",
				"Valmiki",
			),
			"b5": D.line(
				"Rama performs the funeral water offering for his father at the bank of the Mandakini, with his brothers beside him.",
				"", "Valmiki", ["quest_advance:q_ayodhya_kanda:bharata_comes", "grantha:chitrakuta"]
			),
		},
	}


static func _sc_ayo_jabali() -> Dictionary:
	return {
		"speaker": "Jabali",
		"place": "Chitrakuta",
		"entries": ["j1"],
		"nodes": _sc_ayo_jabali_nodes(),
	}


static func _sc_ayo_jabali_nodes() -> Dictionary:
	return _sc_ayo_jabali_nodes_1().merged(_sc_ayo_jabali_nodes_2())


static func _sc_ayo_jabali_nodes_1() -> Dictionary:
	return {
		"j1": D.line(
			"Bharata begs Rama to come home. Rama refuses, because his father's word stands. Then Jabali, a priest of the court, "
				+ "steps forward.",
			"j2",
			"Valmiki",
		),
		"j2": D.line(
			"Rama, why this pain? A man is born alone and dies alone. Fathers and sons are travellers who share an inn. There is "
				+ "no other world. Take the kingdom and be happy.",
			"j3",
			"Jabali",
		),
		"j3": D.ask(
			"Everyone waits for Rama's reply. Jabali has said the thing that would let him go home with a clear conscience.",
			[
				D.pick(
					"ayo_jabali",
					"rebuke",
					"I cannot accept this. A king who breaks his word teaches his people to break theirs. Truth is the root of "
						+ "dharma.",
					"j_rebuke",
					["virtue:satya:+6", "virtue:dharma:+3"],
					D.canon(
						"Jabali's argument",
						"Jabali argued that Rama should take the throne because there is nothing beyond this life. Rama answered "
							+ "him sharply: a king's word is dharma's root.",
						"Ayodhya Kanda",
					),
				),
				D.pick(
					"ayo_jabali",
					"reason",
					"Let me answer you by argument, Jabali. If there is no other world, who guards the ones we love? If no truth "
						+ "binds us, what binds a king?",
					"j_reason",
					["virtue:satya:+2", "virtue:karuna:+3"],
				),
				D.pick(
					"ayo_jabali",
					"oath",
					"I have sworn in front of my father's body. Truth does not depend on my comfort. I would give up the throne "
						+ "a hundred times.",
					"j_oath",
					["virtue:satya:+5", "virtue:shaurya:+3"],
					D.gated("virtue:satya>=65"),
				),
			],
			"Rama",
		),
		"j_rebuke": D.line(
			"Jabali bows his head. Vasishtha speaks, quietly: Jabali knows the truth of this world. He spoke to test whether you "
				+ "can be moved.",
			"j_end",
			"Valmiki",
		),
		"j_reason": D.line(
			"Jabali falls silent, and Vasishtha nods. Jabali knows the truth of this world. He spoke to test you.", "j_end",
			"Valmiki"
		),
	}


static func _sc_ayo_jabali_nodes_2() -> Dictionary:
	return {
		"j_oath": D.line(
			"The assembly is quiet. Vasishtha gives a long look at his pupil's face, and does not argue. Jabali speaks gently: "
				+ "he spoke only to test you.",
			"j_end",
			"Valmiki",
		),
		"j_end": D.line(
			"Vasishtha: The kingdom is yours by birth, Rama. But a son's word to his father is also yours, and you have chosen "
				+ "it. That is a king's choice too.",
			"",
			"Vasishtha",
			["quest_advance:q_ayodhya_kanda:jabali", "grantha:jabali", "grantha:duty_of_king"],
		),
	}


static func _sc_ayo_atri() -> Dictionary:
	return {
		"speaker": "Anasuya",
		"place": "The ashrama of Atri",
		"entries": ["at1"],
		"nodes": {
			"at1": D.line(
				"Atri's ashrama lies at the edge of the forest. Anasuya, the old sage's wife, takes Sita by the hand and speaks to "
					+ "her of a wife's duty, and of staying firm when a husband is in sorrow.",
				"at2",
				"Valmiki",
			),
			"at2": D.line(
				"She gives Sita a garland, garments, ornaments and an ointment that will never fade. It is a gift for the forest.",
				"at3", "Valmiki"
			),
			"at3": D.line(
				"Rama and Lakshmana receive Atri's blessing. Atri tells them which paths are safe, and where the rakshasas have made "
					+ "the forest theirs.",
				"",
				"Valmiki",
				["quest_advance:q_ayodhya_kanda:atri", "grantha:atri"],
			),
		},
	}
