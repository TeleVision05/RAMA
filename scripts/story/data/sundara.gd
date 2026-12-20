class_name StorySundara
extends RefCounted
## Sundara Kanda, told as the text tells it: Hanuman returns and recounts his journey to
## Rama. The player makes Hanuman's choices inside that recounting, as scenes at the
## lookout (Mahendra) and the shore.

const D = preload("res://scripts/story/story_dsl.gd")

const MAHENDRA := Vector2(96.0, -150.0)
const SHORE := Vector2(-34.0, 8.0)
const RISHYA := Vector2(-280.0, 90.0)


static func quest() -> Dictionary:
	return {
		"title": "Sundara Kanda: Hanuman's Journey",
		"summary": "Hanuman comes back to Rama and tells how he crossed the sea, found Sita in the Ashoka grove, set Lanka alight with "
			+ "his burning tail, and returned with her crest-jewel. You make his choices as he tells them.",
		"chapter": "sundara",
		"prerequisites": {"quests": ["q_kishkindha_kanda"]},
		"objectives": [
			D.obj(
				"return", "talk_to", "Wait at Mahendra for Hanuman's return", MAHENDRA,
				{"target": "scene_sund_return", "scene": "sc_sund_return", "radius": 30.0}
			),
			D.obj(
				"leap", "talk_to", "Hear how Hanuman crossed the sea", MAHENDRA,
				{"target": "scene_sund_leap", "after": ["return"], "scene": "sc_sund_leap", "radius": 30.0}
			),
			D.obj(
				"lanka", "talk_to", "Hear how Hanuman entered Lanka", SHORE,
				{"target": "scene_sund_lanka", "after": ["leap"], "scene": "sc_sund_lanka", "radius": 26.0}
			),
			D.obj(
				"ashoka", "talk_to", "Hear how Hanuman found Sita in the Ashoka grove", SHORE,
				{"target": "scene_sund_ashoka", "after": ["lanka"], "scene": "sc_sund_ashoka", "radius": 26.0}
			),
			D.obj(
				"sita", "talk_to", "Hear what Sita said, and what she gave", SHORE,
				{"target": "scene_sund_sita", "after": ["ashoka"], "scene": "sc_sund_sita", "radius": 26.0}
			),
			D.obj(
				"grove", "talk_to", "Hear how the grove was broken", SHORE,
				{"target": "scene_sund_grove", "after": ["sita"], "scene": "sc_sund_grove", "radius": 26.0}
			),
			D.obj(
				"court", "talk_to", "Hear what Hanuman said in Ravana's court", SHORE,
				{"target": "scene_sund_court", "after": ["grove"], "scene": "sc_sund_court", "radius": 26.0}
			),
			D.obj(
				"fire", "talk_to", "Hear how Lanka burned, and how Hanuman came back", MAHENDRA,
				{"target": "scene_sund_fire", "after": ["court"], "scene": "sc_sund_fire", "radius": 30.0}
			),
			D.obj(
				"thanks", "talk_to", "Thank Hanuman for the crest-jewel", RISHYA, {"target": "hanuman", "after": ["fire"], "radius": 26.0}
			),
		],
		"rewards": {
			"max_health": 20.0,
			"flag": {"kanda_sundara_done": true},
			"notify": "Sundara Kanda ends. Sita is alive, and Rama now has her jewel and her word.",
		},
	}


static func trees() -> Dictionary:
	var out: Dictionary = {"hanuman": _hanuman()}
	out.merge(_scenes_a())
	out.merge(_scenes_b())
	out.merge(StorySundaraScenes.scenes())
	return out


static func _hanuman() -> Dictionary:
	return {
		"speaker": "Hanuman",
		"entries": [{"node": "hn_thanks", "condition": "live:q_sundara_kanda:thanks"}],
		"nodes": {
			"hn_thanks": D.ask(
				"Hanuman lays the crest-jewel in your hands. It is warm, as if she had only just taken it off.",
				[
					D.pick(
						"sund_thanks",
						"embrace",
						"Hanuman, I have nothing to give you that is equal to this. Take my embrace.",
						"hn_embrace",
						["virtue:karuna:+5", "virtue:dharma:+3", "bond:hanuman:+8"],
						D.canon(
							"Hanuman's reward", "Rama had nothing to give Hanuman equal to his deed, and gave him an embrace.",
							"Yuddha Kanda"
						),
					),
					D.pick(
						"sund_thanks", "court", "Before the whole court of Kishkindha I name you the first of my friends.", "hn_court",
						["virtue:dharma:+4", "bond:hanuman:+5", "bond:sugriva:+2"]
					),
					D.pick(
						"sund_thanks", "ask",
						"Tell me again how she looked, and what she ate, and how she slept. I have not been able to stop thinking of it.",
						"hn_s_ask", ["virtue:karuna:+4", "bond:hanuman:+5", "bond:sita:+3"]
					),
				],
				"Rama",
			),
			"hn_embrace": D.line("Hanuman: My lord, there is nothing else I wanted.", "hn_s_end", "Hanuman"),
			"hn_court": D.line("Hanuman bows his head and does not speak. Sugriva smiles.", "hn_s_end", "Valmiki"),
			"hn_s_ask": D.line(
				"Hanuman: She is as the moon in cloud, my lord, and as lit. She will live to see you.", "hn_s_end", "Hanuman"
			),
			"hn_s_end": D.line(
				"Rama holds the jewel in both hands and does not let go of it. The march south is decided.", "", "Valmiki",
				["quest_advance:q_sundara_kanda:thanks"]
			),
		},
	}


# ===========================================================================
static func _scenes_a() -> Dictionary:
	return {
		"sc_sund_return": _sc_sund_return(),
		"sc_sund_leap": _sc_sund_leap(),
		"sc_sund_lanka": _sc_sund_lanka(),
	}


static func _sc_sund_return() -> Dictionary:
	return {
		"speaker": "Hanuman",
		"place": "Mahendra",
		"entries": ["r1"],
		"nodes": {
			"r1": D.line(
				"Weeks have gone. The southern party has not come back, and Rama has begun to count the days on the mountain. Then a "
					+ "shape crosses the sky from the south.",
				"r2",
				"Valmiki",
			),
			"r2": D.line("Hanuman lands on the peak, and falls at Rama's feet. He says: I have seen Sita.", "r3", "Valmiki"),
			"r3": D.line(
				"My lord, sit, and I will tell it from the beginning. It began on this mountain.", "", "Hanuman",
				["quest_advance:q_sundara_kanda:return"]
			),
		},
	}


static func _sc_sund_leap() -> Dictionary:
	return {
		"speaker": "Hanuman",
		"place": "Mahendra",
		"entries": ["l1"],
		"nodes": _sc_sund_leap_nodes(),
	}


static func _sc_sund_leap_nodes() -> Dictionary:
	return _sc_sund_leap_nodes_1().merged(_sc_sund_leap_nodes_2())


static func _sc_sund_leap_nodes_1() -> Dictionary:
	return {
		"l1": D.line(
			"Hanuman: I grew until the mountain groaned, and leapt. The sea was a floor under me, and the wind in my ears was my "
				+ "father's voice.",
			"l2",
			"Hanuman",
			["grantha:mahendra"],
		),
		"l2": D.line(
			"Out of the water rose a mountain of gold, with trees on it. It was Mainaka, who offered me a place to rest. The "
				+ "wind, my father, had once sheltered him.",
			"l3",
			"Hanuman",
		),
		"l3": D.ask(
			"You are Hanuman now. You promised not to stop for anything.",
			[
				D.pick(
					"sund_mainaka",
					"touch",
					"Thank him, and touch his peak with my hand. I will not stop, but I will not slight him.",
					"l_touch",
					["virtue:dharma:+4", "virtue:karuna:+3"],
					D.canon(
						"Mainaka", "Hanuman touched the golden mountain Mainaka in thanks, and went on without resting.",
						"Sundara Kanda"
					),
				),
				D.pick(
					"sund_mainaka", "rest", "A moment's rest on the golden peak would cost nothing.", "l_rest",
					["virtue:karuna:+2", "virtue:shaurya:-3"]
				),
				D.pick(
					"sund_mainaka", "pass", "Fly past without a word. There is no time for courtesy.", "l_pass",
					["virtue:shaurya:+3", "virtue:karuna:-2"]
				),
			],
			"Hanuman",
		),
		"l_touch": D.line("Mainaka was glad, and let him go.", "l4", "Valmiki"),
		"l_rest": D.line("The mountain sighs. Hanuman remembers his vow and rises again.", "l4", "Valmiki"),
		"l_pass": D.line("The mountain watches him go.", "l4", "Valmiki"),
		"l4": D.line(
			"Then a great mouth opened in the water. Surasa, mother of the nagas, sent by the gods to test me. She said: You "
				+ "must pass through my mouth.",
			"l5",
			"Hanuman",
		),
	}


static func _sc_sund_leap_nodes_2() -> Dictionary:
	return {
		"l5": D.ask(
			"You will not let her swallow you. You will not harm her either.",
			[
				D.pick(
					"sund_surasa",
					"shrink",
					"Let her open her mouth as wide as she likes. I will grow, then become small, enter her mouth, and leave "
						+ "before she can close it.",
					"l_shrink",
					["virtue:satya:+4", "virtue:dharma:+3"],
					D.canon(
						"Surasa",
						"Surasa, sent to test Hanuman, opened her mouth wide. He shrank, passed through it and out, and she "
							+ "blessed him.",
						"Sundara Kanda",
					),
				),
				D.pick(
					"sund_surasa", "fight", "I will not be stopped. I will fight her.", "l_fight",
					["virtue:shaurya:+4", "virtue:karuna:-3"]
				),
				D.pick(
					"sund_surasa", "ask", "Mother, I am on Rama's errand. Let me pass, and I will return and tell you everything.",
					"l_ask", ["virtue:karuna:+4", "virtue:satya:+2"]
				),
			],
			"Hanuman",
		),
		"l_shrink": D.line("She praised my cleverness and blessed me, and was gone.", "l6", "Hanuman"),
		"l_fight": D.line("She laughed, and showed me her true shape. She blessed me, and let me through.", "l6", "Hanuman"),
		"l_ask": D.line("She laughed and said I could pass if I could pass through her mouth. So I did.", "l6", "Hanuman"),
		"l6": D.line(
			"Later a rakshasi called Simhika caught my shadow, and dragged me down. I went into her mouth, and tore out her "
				+ "heart. The sea was quiet again. Then I saw the shore of Lanka.",
			"",
			"Hanuman",
			["quest_advance:q_sundara_kanda:leap", "grantha:hanuman_leap"],
		),
	}


static func _sc_sund_lanka() -> Dictionary:
	return {
		"speaker": "Hanuman",
		"place": "Lanka",
		"entries": ["a1"],
		"nodes": {
			"a1": D.line(
				"Lanka stood on a mountain with golden walls, and I made myself small as a cat to enter by night. A woman stood in "
					+ "the gate. She was Lankini, the guardian of the city. She asked who I was.",
				"a2",
				"Hanuman",
				["grantha:lanka"],
			),
			"a2": D.line(
				"I did not answer her. I struck her once with my left hand. She fell, and rose again, and said: Brahma once told me "
					+ "that when a vanara conquers me, the rakshasas will fall. Go in, Hanuman.",
				"a3",
				"Hanuman",
			),
			"a3": D.line(
				"I searched every house and palace. I saw Ravana asleep, with women around him, and none of them was Sita. My mind "
					+ "stayed clear. I said to myself: I looked at them only to find her, and my heart did not stir.",
				"a4",
				"Hanuman",
			),
			"a4": D.line(
				"By dawn I had not found her. I thought of going back and saying I had failed. Then I thought of her, and went on. I "
					+ "came to a grove of ashoka trees, in a corner of the palace.",
				"",
				"Hanuman",
				["quest_advance:q_sundara_kanda:lanka"],
			),
		},
	}


static func _scenes_b() -> Dictionary:
	return {
		"sc_sund_ashoka": _sc_sund_ashoka(),
		"sc_sund_sita": _sc_sund_sita(),
	}


static func _sc_sund_ashoka() -> Dictionary:
	return {
		"speaker": "Hanuman",
		"place": "The Ashoka grove",
		"entries": ["s1"],
		"nodes": {
			"s1": D.line(
				"Under a shimshupa tree sat a thin woman in a dirty yellow cloth, guarded by rakshasis. She did not look at "
					+ "anything. I knew who she was.",
				"s2",
				"Hanuman",
				["grantha:ashoka_grove"],
			),
			"s2": D.line(
				"Ravana came, and spoke to her with soft words and threats. She would not look at him. He gave her two months to "
					+ "yield, and left. The rakshasis said they would eat her if she did not. One of them, Trijata, said she had dreamed "
					+ "of Lanka burning, and that they should be kind.",
				"s3",
				"Hanuman",
			),
			"s3": D.ask(
				"You are in the tree above her. If you speak too suddenly she will think you are Ravana in a new shape.",
				[
					D.pick(
						"sund_approach",
						"story",
						"Sing Rama's story softly from the tree: his birth, the exile, her abduction. Then show the ring.",
						"s_story",
						["virtue:satya:+4", "virtue:karuna:+4", "bond:sita:+5"],
						D.canon(
							"Hanuman and Sita",
							"Hanuman hid in the tree and told Rama's story in a low voice until Sita raised her eyes. Then he showed "
								+ "her the ring.",
							"Sundara Kanda",
						),
					),
					D.pick(
						"sund_approach", "reveal",
						"Come down at once, in a small shape, and say who you are before the guards come back.", "s_reveal",
						["virtue:shaurya:+4", "virtue:satya:+2"]
					),
					D.pick(
						"sund_approach", "wait", "Wait until the guards have slept and she is alone, then speak.", "s_wait",
						["virtue:dharma:+3", "virtue:karuna:+2"]
					),
				],
				"Hanuman",
			),
			"s_story": D.line(
				"She looked up. She was afraid, and then she was not. I came down, and gave her the ring. She held it to her face "
					+ "and wept.",
				"s_end",
				"Hanuman",
			),
			"s_reveal": D.line(
				"She cried out. I gave her the ring before the guards could wake, and her cry became tears.", "s_end", "Hanuman"
			),
			"s_wait": D.line(
				"At the third watch, I spoke, and gave her the ring. She held it to her face and wept.", "s_end", "Hanuman"
			),
			"s_end": D.line(
				"It was Rama's ring. She knew it before I had finished my sentence.", "", "Hanuman",
				["quest_advance:q_sundara_kanda:ashoka", "grantha:sita"]
			),
		},
	}


static func _sc_sund_sita() -> Dictionary:
	return {
		"speaker": "Sita",
		"place": "The Ashoka grove",
		"entries": ["t1"],
		"nodes": _sc_sund_sita_nodes(),
	}


static func _sc_sund_sita_nodes() -> Dictionary:
	return _sc_sund_sita_nodes_1().merged(_sc_sund_sita_nodes_2())


static func _sc_sund_sita_nodes_1() -> Dictionary:
	return {
		"t1": D.route(
			[
				[["chose:kish_message:token"], "t1a"],
				[["chose:kish_message:love"], "t1b"],
				[["chose:kish_message:courage"], "t1c"],
				[null, "t1d"],
			],
		),
		"t1a": D.line(
			"Sita asks: Did he send any word? I told her: 'Rama is well, and is coming for you.' She held the ring to her heart.",
			"t2", "Hanuman"
		),
		"t1b": D.line(
			"Sita asks: Did he send any word? I told her: 'He has not slept since the day you were taken.' She closed her eyes, "
				+ "and for a moment she was not in Lanka.",
			"t2",
			"Hanuman",
		),
		"t1c": D.line(
			"Sita asks: Did he send any word? I told her: 'Keep your courage. He will burn the sea if he must.' She almost "
				+ "laughed, for the first time in months.",
			"t2",
			"Hanuman",
		),
		"t1d": D.line(
			"Sita asks: Did he send any word? I told her all that he had told me, and that he was well.", "t2", "Hanuman"
		),
		"t2": D.line(
			"Sita: Tell him this. Ravana has given me a deadline, and I cannot hold it for long. Tell him of Jayanta, the crow "
				+ "who struck me once in Chitrakuta, and how Rama blinded it with a blade of grass. He will know it is from me.",
			"t3",
			"Sita",
			["grantha:jayanta"],
		),
		"t3": D.route([[["chose:aran_return:rebuke"], "t3a"], [["chose:aran_return:gentle"], "t3b"], [null, "t3c"]]),
		"t3a": D.line(
			"Tell Lakshmana I was wrong to say what I said to him. And ask Rama not to be hard on him. I am the one who sent him "
				+ "away.",
			"t4",
			"Sita",
		),
		"t3b": D.line(
			"Tell Lakshmana I know Rama did not blame him, and that I thank them both. I was afraid, and I was wrong to say what "
				+ "I said.",
			"t4",
			"Sita",
		),
		"t3c": D.line("Tell Lakshmana I do not hold what I said to him against him. I was afraid, and I was wrong.", "t4", "Sita"),
	}


static func _sc_sund_sita_nodes_2() -> Dictionary:
	return {
		"t4": D.ask(
			"I offered to carry her out on my back, over the sea, that very night.",
			[
				D.pick(
					"sund_carry",
					"accept",
					"Accept her refusal. She wants Rama to come and win her back honourably, and that is her right.",
					"t_accept",
					["virtue:dharma:+4", "virtue:karuna:+3", "bond:sita:+5"],
					D.canon(
						"Sita's refusal",
						"Hanuman offered to carry Sita away. She refused: she would not touch another man of her own will, and "
							+ "Rama must come and win her back.",
						"Sundara Kanda",
					),
				),
				D.pick(
					"sund_carry", "press", "Press her. Every day she stays is a day she may be killed.", "t_press",
					["virtue:shaurya:+3", "virtue:dharma:-3", "bond:sita:-2"]
				),
				D.pick(
					"sund_carry", "comfort", "Do not argue. Sit with her until she has stopped shaking, and speak of Rama.",
					"t_comfort", ["virtue:karuna:+6", "bond:sita:+6"], D.gated("virtue:karuna>=65")
				),
			],
			"Hanuman",
		),
		"t_accept": D.line("Sita: Take this instead.", "t_end", "Sita"),
		"t_press": D.line("Sita: No. Rama must come, and Rama must do it. Take this instead.", "t_end", "Sita"),
		"t_comfort": D.line(
			"She is quiet for a long time. Then she takes a hand from her hair, and gives me what she has hidden there.", "t_end",
			"Valmiki"
		),
		"t_end": D.line(
			"She gave me her chudamani, the jewel she had worn in her hair since Mithila. I put it in my cloth, and left her "
				+ "under the tree.",
			"",
			"Hanuman",
			["quest_advance:q_sundara_kanda:sita", "give:chudamani:1"],
		),
	}
