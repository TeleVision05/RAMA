class_name StoryAyodhya
extends RefCounted
## Ayodhya Kanda: the two boons, the exile, Guha and the river, Chitrakuta, Bharata and
## the sandals, and the ashrama of Atri and Anasuya.

const D = preload("res://scripts/story/story_dsl.gd")

const HEARTH := Vector2(-120.0, 44.0)


static func quest() -> Dictionary:
	return {
		"title": "Ayodhya Kanda: The Sandals of Dharma",
		"summary": "Kaikeyi claims her two boons. Rama accepts the exile, crosses the river with Guha, and at Chitrakuta Bharata comes "
			+ "to bring him home. Rama will not return, and Bharata takes his sandals instead.",
		"chapter": "ayodhya",
		"prerequisites": {"quests": ["q_bala_kanda"]},
		"opens_on_talk": ["bharata", "guha"],
		"objectives": [
			D.obj(
				"court", "talk_to", "Hear Kaikeyi's two boons in Dasharatha's palace", HEARTH,
				{"target": "scene_ayo_court", "scene": "sc_ayo_court", "radius": 30.0}
			),
			D.obj(
				"anger", "talk_to", "Calm Lakshmana, who will not accept the exile", HEARTH,
				{"target": "scene_ayo_anger", "after": ["court"], "scene": "sc_ayo_anger", "radius": 30.0}
			),
			D.obj(
				"sita_insists", "talk_to", "Tell Sita, and hear what she says", HEARTH,
				{"target": "scene_ayo_sita", "after": ["anger"], "scene": "sc_ayo_sita", "radius": 30.0}
			),
			D.obj(
				"guha", "talk_to", "Meet Guha, chief of the Nishadas, at the river", WorldMap.P_FORD,
				{"target": "guha", "after": ["sita_insists"], "radius": 28.0}
			),
			D.obj(
				"chitrakuta", "discover", "Climb the hill of Chitrakuta", WorldMap.P_SHRINE,
				{"target": "shrine", "after": ["guha"], "radius": 26.0}
			),
			D.obj(
				"bharata_comes", "talk_to", "See the dust of an army on the road below", WorldMap.P_SHRINE,
				{"target": "scene_ayo_bharata", "after": ["chitrakuta"], "scene": "sc_ayo_bharata", "radius": 30.0}
			),
			D.obj(
				"jabali", "talk_to", "Hear Jabali's argument and Vasishtha's counsel", WorldMap.P_SHRINE,
				{"target": "scene_ayo_jabali", "after": ["bharata_comes"], "scene": "sc_ayo_jabali", "radius": 30.0}
			),
			D.obj(
				"paduka", "interact", "Set Rama's sandals upon the pedestal at Chitrakuta", Vector2(154.0, -64.0),
				{"target": "chitrakoot_paduka", "after": ["jabali"], "radius": 20.0, "reward": {"flag": {"ayo_paduka_set": true}}}
			),
			D.obj(
				"farewell", "talk_to", "Give the sandals to Bharata", WorldMap.P_SHRINE,
				{"target": "bharata", "after": ["paduka"], "radius": 24.0}
			),
			D.obj(
				"atri", "talk_to", "Go on to the ashrama of Atri and Anasuya", WorldMap.P_FIELDS,
				{"target": "scene_ayo_atri", "after": ["farewell"], "scene": "sc_ayo_atri", "radius": 30.0}
			),
		],
		"rewards": {
			"max_health": 20.0,
			"items": {"healing_salve": 1},
			"flag": {"kanda_ayodhya_done": true},
			"notify": "Ayodhya Kanda ends. Bharata carries the sandals home, and the forest lies ahead.",
		},
	}


static func trees() -> Dictionary:
	var out: Dictionary = {"guha": _guha(), "bharata": _bharata(), "lakshmana": _lakshmana(), "sita": _sita()}
	out.merge(_palace())
	out.merge(StoryAyodhyaScenes.scenes())
	return out


# ===========================================================================
static func _guha() -> Dictionary:
	return {
		"speaker": "Guha",
		"entries": [{"node": "gu_meet", "condition": "live:q_ayodhya_kanda:guha"}, {"node": "gu_idle"}],
		"nodes": {
			"gu_meet": D.line(
				"I am Guha, chief of the Nishadas. This bank is my land, and you are welcome on it, Rama. I have a bed, food, and fodder "
					+ "for your horses.",
				"gu_ask",
			),
			"gu_ask": D.ask(
				"Guha spreads his hands toward the boats and the feast his people have brought.",
				[
					D.pick(
						"ayo_guha",
						"boat",
						"I thank you, friend, but I live now as an ascetic. I will take water and a boat, nothing more.",
						"gu_boat",
						["virtue:dharma:+5", "bond:guha:+8"],
						D.canon(
							"Guha",
							"Guha the Nishada chief welcomed Rama with food and rest. Rama accepted only what an ascetic may take, "
								+ "embraced Guha, and crossed the Ganga in his boat.",
							"Ayodhya Kanda",
						),
					),
					D.pick(
						"ayo_guha", "feast", "We have walked far. We will eat with you tonight and cross at first light.", "gu_feast",
						["virtue:karuna:+3", "bond:guha:+4", "virtue:dharma:-2"]
					),
					D.pick(
						"ayo_guha", "watch",
						"I take your boat, and I ask something else: keep this crossing, in case Ayodhya sends for us.", "gu_watch",
						["virtue:satya:+3", "bond:guha:+5"]
					),
				],
				"Rama",
			),
			"gu_boat": D.line("Then take the boat, and take my arms as well. You have honoured a man who owns nothing.", "gu_end", "Guha"),
			"gu_feast": D.line("Then my whole village eats tonight. A guest who accepts is a guest who stays.", "gu_end", "Guha"),
			"gu_watch": D.line("The ford is mine, and so is the watch. Nobody crosses it unseen.", "gu_end", "Guha"),
			"gu_end": D.line(
				"Guha takes Rama by both hands and does not let go until the boat is loosed.", "", "Valmiki",
				["quest_advance:q_ayodhya_kanda:guha", "grantha:guha"]
			),
			"gu_idle": D.line(["The river is high and slow. I am glad of it.", "I have not forgotten who sat on my bank."], ""),
		},
	}


static func _bharata() -> Dictionary:
	return {
		"speaker": "Prince Bharata",
		"entries": [
			{"node": "bh_hand", "condition": "live:q_ayodhya_kanda:farewell"},
			{"node": "bh_wait", "condition": "quest:q_ayodhya_kanda:active"},
			{"node": "bh_done", "condition": "quest:q_ayodhya_kanda:complete"},
			{"node": "bh_idle"},
		],
		"nodes": {
			"bh_wait": D.line("Arya, I will not leave while you will not come back with me. Let me hear you one more time.", ""),
			"bh_hand": D.ask(
				"I have no right to the throne, and I cannot take it while you live. Give me something to rule in your name.",
				[
					D.pick(
						"ayo_paduka",
						"regent",
						"Take my sandals. Rule as my regent for fourteen years, and I will come home at the end of them.",
						"bh_end",
						["virtue:satya:+5", "virtue:dharma:+3"],
						D.canon(
							"The sandals",
							"Bharata asked Rama to return. Rama refused, and gave him his sandals. Bharata placed them on the throne and "
								+ "ruled from Nandigrama in Rama's name.",
							"Ayodhya Kanda",
						),
					),
					D.pick(
						"ayo_paduka", "own", "Rule in your own right, Bharata. You are the king our father named, and you are fit.",
						"bh_end", ["virtue:dharma:+4", "virtue:karuna:+2"]
					),
					D.pick(
						"ayo_paduka", "embrace", "Say nothing more. Take the sandals, and take me as your brother.", "bh_end",
						["virtue:karuna:+5"]
					),
				],
				"Rama",
			),
			"bh_end": D.line(
				"Bharata takes the sandals, lifts them to his head, and weeps. He will not sit on the throne of Ayodhya. He will sit at "
					+ "Nandigrama, and the sandals will sit on the throne.",
				"",
				"Valmiki",
				["quest_advance:q_ayodhya_kanda:farewell", "grantha:bharata"],
			),
			"bh_done": D.line(["The sandals sit on the throne, and I sit below them.", "Fourteen years. I will count every day."], ""),
			"bh_idle": D.line(["Arya! Ayodhya waits for you.", "Dharma alone is king."], ""),
		},
	}


static func _lakshmana() -> Dictionary:
	return {
		"speaker": "Lakshmana",
		"entries": [
			{"node": "lk_brother", "condition": ["chose:bala_summons:brother", "!seen:lk_brother", "quest:q_ayodhya_kanda:active"]},
			{"node": "lk_idle"},
		],
		"nodes": {
			"lk_brother": D.line(
				"I remember you asked for me when Vishvamitra came. I have not forgotten that. Wherever the road goes, I walk it with you.",
				"", "Lakshmana", ["bond:lakshmana:+3"]
			),
			"lk_idle": D.line(["The perimeter is clear, brother.", "My bow is strung."], ""),
		},
	}


static func _sita() -> Dictionary:
	return {
		"speaker": "Sita",
		"entries": [{"node": "si_idle"}],
		"nodes": {"si_idle": D.line(["Peace to this hearth.", "The tulsi is fresh with dew."], "")},
	}


# ===========================================================================
static func _palace() -> Dictionary:
	return {
		"sc_ayo_court": _sc_ayo_court(),
		"sc_ayo_anger": _sc_ayo_anger(),
		"sc_ayo_sita": _sc_ayo_sita(),
	}


static func _sc_ayo_court() -> Dictionary:
	return {
		"speaker": "Kaikeyi",
		"place": "Ayodhya",
		"entries": ["c1"],
		"nodes": {
			"c1": D.line(
				"Ayodhya. The palace of Dasharatha. The king lies on the floor of Kaikeyi's chamber, and cannot speak. Kaikeyi has "
					+ "spoken for him.",
				"c2",
				"Valmiki",
			),
			"c2": D.line(
				"Two boons were promised to me. I ask them now. Bharata is to be consecrated, and you, Rama, are to live fourteen "
					+ "years in the forest, in the dress of an ascetic.",
				"c3",
			),
			"c3": D.line(
				"Dasharatha lifts his head. He cannot say the words, but his eyes ask Rama to take the throne and put him in chains.",
				"c4", "Valmiki"
			),
			"c4": D.ask(
				"The king has made a promise, and he will break himself to keep it. The room waits for Rama.",
				[
					D.pick(
						"ayo_exile",
						"calm",
						"I will go to the forest today, Mother. I need no persuasion. Bharata will be king.",
						"c_calm",
						["virtue:dharma:+6", "virtue:satya:+3"],
						D.canon(
							"The exile",
							"Rama showed no anger. He accepted the exile at once, because his father's word had been given, and "
								+ "Bharata was made heir.",
							"Ayodhya Kanda",
						),
					),
					D.pick(
						"ayo_exile", "tender",
						"Father, look at me. I will go, and I will not blame you. Do not break yourself over a promise.", "c_tender",
						["virtue:karuna:+5", "virtue:dharma:+2"]
					),
					D.pick(
						"ayo_exile", "ask", "Mother, you could have told me this yourself. I would have gone without a word.", "c_ask",
						["virtue:satya:+3", "virtue:karuna:-2"]
					),
				],
				"Rama",
			),
			"c_calm": D.line("Kaikeyi says nothing. Dasharatha closes his eyes. Rama's face has not changed.", "c_end", "Valmiki"),
			"c_tender": D.line("Dasharatha reaches for his son's hand, and cannot hold it.", "c_end", "Valmiki"),
			"c_ask": D.line("Kaikeyi turns her face aside. She has no answer to give.", "c_end", "Valmiki"),
			"c_end": D.line(
				"Rama bows to his father and to Kaikeyi, and leaves to tell his mother.", "", "Valmiki",
				["quest_advance:q_ayodhya_kanda:court", "grantha:dasharatha", "grantha:kaikeyi"]
			),
		},
	}


static func _sc_ayo_anger() -> Dictionary:
	return {
		"speaker": "Lakshmana",
		"place": "Ayodhya",
		"entries": ["a1"],
		"nodes": {
			"a1": D.line(
				"This is an old man's weakness and a woman's scheming! Say the word, Arya, and I will break every guard in this "
					+ "city. You are the rightful king.",
				"a2",
			),
			"a2": D.ask(
				"Lakshmana's hand is on his sword. His eyes are wet.",
				[
					D.pick(
						"ayo_lakshmana",
						"calm",
						"Lakshmana, this is not our father's fault, nor fate's cruelty alone. His word is given. Put your sword down.",
						"a_calm",
						["virtue:dharma:+4", "bond:lakshmana:+4"],
						D.canon(
							"Lakshmana's anger",
							"Lakshmana was furious at the exile. Rama told him it was fate and their father's promise, and that he "
								+ "must not speak against the king.",
							"Ayodhya Kanda",
						),
					),
					D.pick(
						"ayo_lakshmana", "forest", "Keep that fire for the forest. There will be those who deserve it.", "a_forest",
						["virtue:shaurya:+4", "bond:lakshmana:+5"]
					),
					D.pick(
						"ayo_lakshmana", "oath", "Come with me, then. But swear that you will not raise your hand in Ayodhya.",
						"a_oath", ["virtue:satya:+3", "bond:lakshmana:+3"]
					),
				],
				"Rama",
			),
			"a_calm": D.line("Lakshmana: Then I will not say it again. But I will not stay behind.", "a_end", "Lakshmana"),
			"a_forest": D.line("Lakshmana: I will hold you to that.", "a_end", "Lakshmana"),
			"a_oath": D.line("Lakshmana: I swear. And I walk with you, whatever you say.", "a_end", "Lakshmana"),
			"a_end": D.line(
				"Rama lays a hand on his brother's shoulder. Lakshmana leaves to put on bark and prepare his bow.", "", "Valmiki",
				["quest_advance:q_ayodhya_kanda:anger"]
			),
		},
	}


static func _sc_ayo_sita() -> Dictionary:
	return {
		"speaker": "Sita",
		"place": "Ayodhya",
		"entries": ["s1"],
		"nodes": {
			"s1": D.line(
				"Sita: You will not leave me here. A wife's path is her husband's path. If you walk through thorns, I walk before you.",
				"s2", "Sita"
			),
			"s2": D.line(
				"Rama: The forest has beasts, and hunger, and no roof. Stay with my mother, Sita. Serve her. I will come back.", "s3",
				"Rama"
			),
			"s3": D.line("Sita: I have heard all of it. I am not afraid. Take me with you, or know that I will follow.", "s4", "Sita"),
			"s4": D.ask(
				"Sita has answered every warning. She is not asking.",
				[
					D.pick(
						"ayo_sita",
						"relent",
						"Come, then. Share the forest as you shared the palace.",
						"s_end",
						["virtue:karuna:+4", "bond:sita:+8"],
						D.canon(
							"Sita insists",
							"Rama first refused to take Sita into the forest. She insisted that a wife's place is with her husband, "
								+ "and he agreed.",
							"Ayodhya Kanda",
						),
					),
					D.pick(
						"ayo_sita", "warn",
						"One more warning, and then yes: the forest is not the garden, and I cannot always guard you.", "s_end",
						["virtue:satya:+4", "bond:sita:+4"]
					),
					D.pick(
						"ayo_sita", "charge", "Lakshmana, you hear her. You will guard her as you guard me.", "s_end",
						["virtue:dharma:+3", "bond:sita:+3", "bond:lakshmana:+3"]
					),
				],
				"Rama",
			),
			"s_end": D.line(
				"They give away what they own to the brahmanas of Ayodhya and leave in the dress of ascetics, Rama, Sita and "
					+ "Lakshmana.",
				"",
				"Valmiki",
				["quest_advance:q_ayodhya_kanda:sita_insists", "grantha:ayodhya_city"],
			),
		},
	}
