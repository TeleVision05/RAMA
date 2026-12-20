class_name StoryKishkindhaScenes
extends RefCounted
## The later scenes of the Kishkindha Kanda.

const D = preload("res://scripts/story/story_dsl.gd")
const RISHYA := Vector2(-280.0, 90.0)
const GATE_AT := Vector2(-290.0, 96.0)


static func scenes() -> Dictionary:
	return {
		"sc_kish_vali": _sc_kish_vali(),
		"sc_kish_rains": _sc_kish_rains(),
		"sc_kish_search": _sc_kish_search(),
		"sc_kish_sampati": _sc_kish_sampati(),
	}


static func _sc_kish_vali() -> Dictionary:
	return {
		"speaker": "Vali",
		"place": "Kishkindha",
		"entries": ["v1"],
		"nodes": _sc_kish_vali_nodes(),
	}


static func _sc_kish_vali_nodes() -> Dictionary:
	return _sc_kish_vali_nodes_1().merged(_sc_kish_vali_nodes_2())


static func _sc_kish_vali_nodes_1() -> Dictionary:
	return {
		"v1": D.line(
			"Sugriva challenges Vali at the gate of Kishkindha. The brothers look the same. Rama cannot tell them apart, and "
				+ "Sugriva is beaten and flees. Next day Sugriva wears a garland to mark him. Rama waits among the trees, bow drawn.",
			"v2",
			"Valmiki",
			["grantha:vali"],
		),
		"v2": D.line(
			"Rama's arrow strikes Vali in the chest. He falls, and lifts his head and sees who has shot him.", "v3", "Valmiki"
		),
		"v3": D.line(
			"You struck me from hiding, Rama. I was fighting your friend, not you. I did you no wrong. If you had asked, I would "
				+ "have found Sita in a day and brought her back, and Ravana with her. How is this dharma?",
			"v4",
		),
		"v4": D.ask(
			"Vali is dying. He asks a question that Rama will be asked long after.",
			[
				D.pick(
					"kish_vali",
					"dharma",
					"You took your brother's wife, and drove him out. That is a crime, and as the king of Ikshvaku's line I "
						+ "punish it. And a hunter may shoot an animal from hiding.",
					"v_dharma",
					["virtue:dharma:+3", "virtue:satya:+1"],
					D.canon(
						"Vali's reproach",
						"Vali said Rama had killed him unjustly, from hiding. Rama answered that Vali had taken his brother's "
							+ "wife, and that a king must punish that.",
						"Kishkindha Kanda",
					),
				),
				D.pick(
					"kish_vali",
					"own",
					"You are right that I struck from hiding. I carry that, and I will not hide from it. But what you did to "
						+ "Sugriva was a wrong too.",
					"v_own",
					["virtue:satya:+3", "virtue:karuna:+2"],
				),
				D.pick(
					"kish_vali", "angada", "I will not argue with a dying man. I will keep your son Angada as my own.", "v_angada",
					["virtue:karuna:+3", "virtue:dharma:+1"]
				),
				D.pick(
					"kish_vali", "full",
					"I will not call my act just in every part. I carry it, and I carry your son. Judge me as you must.", "v_full",
					["virtue:satya:+4", "virtue:karuna:+2", "bond:sugriva:-2"], D.gated("virtue:satya>=65")
				),
			],
			"Rama",
		),
		"v_dharma": D.line(
			"Vali is silent for a time. Then he says: I accept it. I only ask that you look after my son.", "v_end", "Valmiki"
		),
		"v_own": D.line(
			"Vali: That is more than most would say. I forgive you, and I ask you to look after my son.", "v_end", "Vali"
		),
		"v_angada": D.line("Vali takes his hand, and lets go of the argument.", "v_end", "Valmiki"),
	}


static func _sc_kish_vali_nodes_2() -> Dictionary:
	return {
		"v_full": D.line(
			"Vali looks at him for a long moment. Then he says: Few have ever said that to me. Look after my son.", "v_end",
			"Valmiki"
		),
		"v_end": D.line(
			"Tara cries over her husband. Vali tells Sugriva to rule well and to be kind to Angada. He dies. Sugriva is crowned, "
				+ "and Angada is named heir.",
			"",
			"Valmiki",
			["quest_advance:q_kishkindha_kanda:vali", "grantha:tara_angada"],
		),
	}


static func _sc_kish_rains() -> Dictionary:
	return {
		"speaker": "Rama",
		"place": "Prasravana mountain",
		"entries": ["r1"],
		"nodes": {
			"r1": D.line(
				"The rains come. Rama and Lakshmana live in a cave on the mountain for four months, and every night Rama thinks of "
					+ "Sita.",
				"r2",
				"Valmiki",
				["grantha:rains"],
			),
			"r2": D.line(
				"Sugriva is back in his palace and has forgotten his promise. The rains end. The sky is clear, and no army comes.",
				"r3", "Valmiki"
			),
			"r3": D.ask(
				"Lakshmana paces the cave mouth. His anger is rising, and it is not undeserved.",
				[
					D.pick(
						"kish_rains",
						"send",
						"Go to Sugriva, Lakshmana. Be firm, and be gentle. Remind him of his oath, and do not raise a hand.",
						"r_send",
						["virtue:dharma:+2", "virtue:satya:+1"],
						D.canon(
							"The rains",
							"After the rains Sugriva forgot his promise. Rama sent Lakshmana, angry, to remind him, and told him to "
								+ "speak gently.",
							"Kishkindha Kanda",
						),
					),
					D.pick(
						"kish_rains", "go", "I will go myself. A promise between friends should be asked for face to face.", "r_go",
						["virtue:karuna:+2", "bond:sugriva:+3", "bond:lakshmana:-2"]
					),
					D.pick(
						"kish_rains", "wait",
						"Wait a few days more. Sugriva is a king, and has a kingdom to put right. He will remember.", "r_wait",
						["virtue:karuna:+2", "virtue:shaurya:-3"]
					),
				],
				"Rama",
			),
			"r_send": D.line("Lakshmana: I will say it as you say it. Not a word more.", "r_end", "Lakshmana"),
			"r_go": D.line("Lakshmana: Then I will come behind you, and say nothing.", "r_end", "Lakshmana"),
			"r_wait": D.line("Lakshmana: Three days. Then I go, whatever you say.", "r_end", "Lakshmana"),
			"r_end": D.line(
				"Lakshmana storms into the gates of Kishkindha with his bow. Tara meets him with soft words, and Sugriva comes out, "
					+ "ashamed, and swears again.",
				"",
				"Valmiki",
				["quest_advance:q_kishkindha_kanda:rains"],
			),
		},
	}


static func _sc_kish_search() -> Dictionary:
	return {
		"speaker": "Sugriva",
		"place": "Rishyamukha",
		"entries": ["s1"],
		"nodes": {
			"s1": D.line(
				"Sugriva sends vanaras to the four quarters of the world, with one month to return. The south is led by Angada, with "
					+ "Jambavan and Hanuman beside him. Rama calls Hanuman aside.",
				"s2",
				"Valmiki",
			),
			"s2": D.ask(
				"Hanuman, I think you will be the one to find her. Take this ring. She will know it. What do you want me to tell her?",
				[
					D.pick(
						"kish_message",
						"token",
						"Tell her I am well, and that I am coming for her. Show her the ring, and she will know it is from me.",
						"s_token",
						["virtue:satya:+2", "bond:hanuman:+4"],
						D.canon(
							"The ring",
							"Rama gave Hanuman his signet ring as a token for Sita, and a message that he was well and would come "
								+ "for her.",
							"Kishkindha Kanda",
						),
					),
					D.pick(
						"kish_message", "love",
						"Tell her I have not slept since the day she was taken, and that every day I am closer.", "s_love",
						["virtue:karuna:+2", "bond:sita:+4"]
					),
					D.pick(
						"kish_message", "courage", "Tell her to keep her courage. Tell her that I will burn the sea if I have to.",
						"s_courage", ["virtue:shaurya:+2", "bond:hanuman:+3"]
					),
				],
				"Rama",
			),
			"s_token": D.line("Hanuman folds the ring into his cloth and bows.", "s_end", "Valmiki"),
			"s_love": D.line("Hanuman: I will say it as you have said it, in your own words.", "s_end", "Hanuman"),
			"s_courage": D.line("Hanuman: She will know it is you by the sentence alone.", "s_end", "Hanuman"),
			"s_end": D.line(
				"The parties leave Kishkindha in four directions, and the south party goes with Rama's ring.", "", "Valmiki",
				["quest_advance:q_kishkindha_kanda:search", "give:signet_ring:1"]
			),
		},
	}


static func _sc_kish_sampati() -> Dictionary:
	return {
		"speaker": "Sampati",
		"place": "The southern shore",
		"entries": ["a1"],
		"nodes": {
			"a1": D.line(
				"A month has gone. The southern party sits on the shore, starving. Angada says they will die here rather than return "
					+ "empty-handed to Sugriva. An old vulture with burnt wings comes down the cliff. He is Sampati, Jatayu's brother.",
				"a2",
				"Valmiki",
				["grantha:sampati"],
			),
			"a2": D.line(
				"My brother is dead? Then I have news. With my eyes I can see Ravana's city across a hundred leagues of sea, and a "
					+ "woman weeping in a grove of ashoka trees. She is alive.",
				"a3",
				"Sampati",
			),
			"a3": D.line(
				"The sea is a hundred leagues wide. The vanaras name their own leaps, one by one, each shorter than the one before. "
					+ "Jambavan turns to Hanuman, who has been silent. You have the strength of your father, the wind. Why do you sit?",
				"",
				"Valmiki",
				["quest_advance:q_kishkindha_kanda:sampati"],
			),
		},
	}
