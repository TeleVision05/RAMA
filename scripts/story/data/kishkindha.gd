class_name StoryKishkindha
extends RefCounted
## Kishkindha Kanda: Hanuman the mendicant, the pact before fire, the seven sala trees,
## Vali's death and his reproach, the rains, the search parties and Sampati.

const D = preload("res://scripts/story/story_dsl.gd")

const RISHYA := Vector2(-280.0, 90.0)
const GATE_AT := Vector2(-290.0, 96.0)


static func quest() -> Dictionary:
	return {
		"title": "Kishkindha Kanda: The Pact with Sugriva",
		"summary": "At Rishyamukha Rama meets Hanuman and Sugriva, swears a pact before fire, proves his strength on the seven sala "
			+ "trees, and faces Vali. After the rains the search for Sita begins.",
		"chapter": "kishkindha",
		"prerequisites": {"quests": ["q_aranya_kanda"]},
		"opens_on_talk": ["hanuman"],
		"objectives": [
			D.obj(
				"hanuman", "talk_to", "Speak with the stranger who meets you on the road to Rishyamukha", RISHYA,
				{"target": "hanuman", "radius": 26.0}
			),
			D.obj(
				"pact", "talk_to", "Meet Sugriva and swear the pact before fire", RISHYA,
				{"target": "scene_kish_pact", "after": ["hanuman"], "scene": "sc_kish_pact", "radius": 30.0}
			),
			D.obj(
				"doubt", "talk_to", "Answer Sugriva's doubt about your strength", RISHYA,
				{"target": "scene_kish_doubt", "after": ["pact"], "scene": "sc_kish_doubt", "radius": 30.0}
			),
			D.obj(
				"sapta_tala", "interact", "Pierce the seven sala trees with a single arrow", Vector2(-284.0, 92.0),
				{"target": "sapta_tala", "after": ["doubt"], "radius": 24.0}
			),
			D.obj(
				"vali_guard", "kill", "Break through the guard at the gate of Kishkindha", GATE_AT,
				{"count": 3, "after": ["sapta_tala"], "radius": 55.0, "spawn": {"kind": 2, "at": GATE_AT, "count": 3}}
			),
			D.obj(
				"vali", "talk_to", "Face Vali and hear what he says to you", GATE_AT,
				{"target": "scene_kish_vali", "after": ["vali_guard"], "scene": "sc_kish_vali", "radius": 34.0}
			),
			D.obj(
				"rains", "talk_to", "Wait out the rains on the mountain, and send Lakshmana to Sugriva", RISHYA,
				{"target": "scene_kish_rains", "after": ["vali"], "scene": "sc_kish_rains", "radius": 34.0}
			),
			D.obj(
				"search", "talk_to", "See the search parties leave for the four directions", RISHYA,
				{"target": "scene_kish_search", "after": ["rains"], "scene": "sc_kish_search", "radius": 34.0}
			),
			D.obj(
				"sampati", "talk_to", "Hear what the southern party learned on the shore", WorldMap.P_FORD,
				{"target": "scene_kish_sampati", "after": ["search"], "scene": "sc_kish_sampati", "radius": 30.0}
			),
		],
		"rewards": {
			"max_stamina": 25.0,
			"items": {"healing_salve": 2},
			"flag": {"kanda_kishkindha_done": true},
			"notify": "Kishkindha Kanda ends. Sita has been found in Lanka, and Hanuman is ready to cross the sea.",
		},
	}


static func trees() -> Dictionary:
	var out: Dictionary = {"hanuman": _hanuman(), "sugriva": _sugriva()}
	out.merge(_scenes_a())
	out.merge(StoryKishkindhaScenes.scenes())
	return out


static func _hanuman() -> Dictionary:
	return {
		"speaker": "Hanuman",
		"entries": [
			{"node": "hn_meet", "condition": "live:q_kishkindha_kanda:hanuman"},
			{"node": "hn_gift", "condition": ["bond:hanuman>=65", "!flag:hn_gift_given"]},
			{"node": "hn_idle"},
		],
		"nodes": _hanuman_nodes(),
	}


static func _hanuman_nodes() -> Dictionary:
	return {
		"hn_meet": D.line(
			"A thin mendicant in saffron rags stands in the road, hands joined. He says: Who are you, lords with bows and the look "
				+ "of kings, walking in this forest? I am a messenger of Sugriva, who lives on this mountain. Speak, and I will tell him.",
			"hn_ask",
			"Mendicant",
		),
		"hn_ask": D.ask(
			"His words are plain and exact. Lakshmana whispers that a man who speaks like this has been trained in the Vedas.",
			[
				D.pick(
					"kish_hanuman",
					"open",
					"Lakshmana, mark him: not one word wrong, and no hurry in him. Friend, I am Rama, son of Dasharatha. Tell us of "
						+ "Sugriva.",
					"hn_open",
					["virtue:satya:+4", "bond:hanuman:+8"],
					D.canon(
						"Hanuman",
						"Hanuman came to Rama and Lakshmana disguised as a mendicant. Rama praised his speech to Lakshmana, and "
							+ "Hanuman then showed himself and carried them to Sugriva.",
						"Kishkindha Kanda",
					),
				),
				D.pick(
					"kish_hanuman", "wary", "Tell us who you are first. We have been followed before.", "hn_wary",
					["virtue:shaurya:+3", "bond:hanuman:+3"]
				),
				D.pick(
					"kish_hanuman", "bow", "Lakshmana, keep your bow ready. Friend, we are only two travellers. Who sent you?",
					"hn_bow", ["virtue:shaurya:+2", "virtue:satya:+2", "bond:hanuman:+4"]
				),
			],
			"Rama",
		),
		"hn_open": D.line(
			"He bows, and the rags fall away. He is Hanuman, son of Vayu, minister of Sugriva. He lifts both of them onto his "
				+ "shoulders and climbs.",
			"hn_end",
			"Valmiki",
		),
		"hn_wary": D.line(
			"Hanuman: I am Hanuman, son of Vayu. I came in this shape so as not to frighten you. Let me carry you to Sugriva.",
			"hn_end", "Hanuman"
		),
		"hn_bow": D.line(
			"Hanuman: I am Hanuman, son of Vayu, and I came in this shape to speak safely. Let me carry you to Sugriva.", "hn_end",
			"Hanuman"
		),
		"hn_end": D.line(
			"He climbs the slope of Rishyamukha with a brother on each shoulder.", "", "Valmiki",
			["quest_advance:q_kishkindha_kanda:hanuman", "grantha:hanuman"]
		),
		"hn_gift": D.line(
			"My lord, you have been kind to me from the start. I have kept two salves for the road. Take them. They are the best I "
				+ "can offer.",
			"",
			"Hanuman",
			["give:healing_salve:2", "flag:hn_gift_given=true"],
		),
		"hn_idle": D.line(["I am at your side, my lord.", "The sea is wide. I am wider."], ""),
	}


static func _sugriva() -> Dictionary:
	return {
		"speaker": "Sugriva",
		"entries": [
			{"node": "sg_low", "condition": ["virtue:shaurya<35", "quest:q_kishkindha_kanda:active", "!seen:sg_low"]},
			{"node": "sg_vali", "condition": ["chose:kish_vali:own", "!seen:sg_vali"]},
			{"node": "sg_idle"},
		],
		"nodes": {
			"sg_low": D.line(
				"Forgive me. You say you will win this war, but I have seen how you hesitate. I want to believe you. Show me again.", "",
				"Sugriva", ["virtue:shaurya:+1"]
			),
			"sg_vali": D.line(
				"You said you carry what you did to Vali. I have not forgotten it. I will not forget, and nor will I forget why you did "
					+ "it.",
				"",
				"Sugriva",
				["bond:sugriva:+3"],
			),
			"sg_idle": D.line(["I am king because you made me one. I remember.", "The vanaras are yours, Rama."], ""),
		},
	}


# ===========================================================================
static func _scenes_a() -> Dictionary:
	return {
		"sc_kish_pact": _sc_kish_pact(),
		"sc_kish_doubt": _sc_kish_doubt(),
	}


static func _sc_kish_pact() -> Dictionary:
	return {
		"speaker": "Sugriva",
		"place": "Rishyamukha",
		"entries": ["p1"],
		"nodes": {
			"p1": D.line(
				"Sugriva takes Rama's hand. My brother Vali drove me out of Kishkindha and took my wife. I live on this mountain "
					+ "because Vali cannot enter it. I have heard of you. Be my friend, and I will be yours.",
				"p2",
				"",
				["grantha:sugriva", "grantha:rishyamukha"],
			),
			"p2": D.line(
				"Hanuman lights a fire between them. Sugriva shows a bundle of ornaments that fell from a woman carried through the "
					+ "sky. Rama holds them against his chest. Lakshmana says he knows only the anklets, because he never looked above her "
					+ "feet.",
				"p3",
				"Valmiki",
			),
			"p3": D.ask(
				"The fire is lit. Sugriva waits for Rama to speak first.",
				[
					D.pick(
						"kish_pact",
						"fire",
						"By this fire, I swear: your enemy is mine, and your friend is mine. I will help you take back your kingdom, "
							+ "Sugriva.",
						"p_fire",
						["virtue:dharma:+4", "bond:sugriva:+8"],
						D.canon(
							"The pact",
							"Rama and Sugriva swore friendship before a lit fire, and Rama promised to kill Vali. Sugriva promised "
								+ "to search for Sita.",
							"Kishkindha Kanda",
						),
					),
					D.pick(
						"kish_pact",
						"hear",
						"Before I swear, tell me the whole quarrel between you and Vali. I will not take your word as law before I "
							+ "understand it.",
						"p_hear",
						["virtue:satya:+5", "bond:sugriva:+3"],
					),
					D.pick(
						"kish_pact", "first",
						"I swear by this fire, and I ask the same oath from you: search every corner of the world for Sita.", "p_first",
						["virtue:shaurya:+2", "bond:sugriva:+5", "virtue:satya:+2"]
					),
				],
				"Rama",
			),
			"p_fire": D.line("Sugriva grips his hand. Hanuman and Lakshmana watch the flames.", "p_end", "Valmiki"),
			"p_hear": D.line(
				"Sugriva tells it all: the cave, the demon Mayavi, the stone rolled across the mouth, and how Vali believed he had "
					+ "been betrayed.",
				"p_end",
				"Valmiki",
			),
			"p_first": D.line("Sugriva: I swear it by fire and by the sun.", "p_end", "Sugriva"),
			"p_end": D.line("The fire burns up. The pact is made.", "", "Valmiki", ["quest_advance:q_kishkindha_kanda:pact"]),
		},
	}


static func _sc_kish_doubt() -> Dictionary:
	return {
		"speaker": "Sugriva",
		"place": "Rishyamukha",
		"entries": ["d1"],
		"nodes": {
			"d1": D.line(
				"Rama, forgive me. Vali is stronger than any of us. He once threw the demon Dundubhi's body a great distance. I need "
					+ "to know your arrow is stronger than that. Show me.",
				"d2",
			),
			"d2": D.ask(
				"Lakshmana's jaw sets. Sugriva's eyes do not leave your face.",
				[
					D.pick(
						"kish_doubt",
						"show",
						"You are right to ask. Watch.",
						"d_show",
						["virtue:satya:+3", "virtue:shaurya:+3"],
						D.canon(
							"The sala trees",
							"Sugriva doubted Rama's strength. Rama kicked Dundubhi's skeleton far away and sent one arrow through "
								+ "seven sala trees.",
							"Kishkindha Kanda",
						),
					),
					D.pick(
						"kish_doubt", "hurt", "I came here for a friend, not an examiner. But I will do it, so that you can sleep.",
						"d_hurt", ["virtue:shaurya:+4", "virtue:karuna:-2", "bond:sugriva:-2"]
					),
					D.pick(
						"kish_doubt", "ease", "Of course you want proof. Any king would. Lakshmana, bring my bow.", "d_ease",
						["virtue:karuna:+4", "bond:sugriva:+4"]
					),
					D.pick(
						"kish_doubt", "quick", "I will pierce the trees before you finish asking. Stand back.", "d_quick",
						["virtue:shaurya:+6", "bond:sugriva:+3"], D.gated("virtue:shaurya>=65")
					),
				],
				"Rama",
			),
			"d_show": D.line("Sugriva: Forgive me. I only wanted to see.", "d_end", "Sugriva"),
			"d_hurt": D.line("Sugriva: I am sorry. I did not mean it as an insult.", "d_end", "Sugriva"),
			"d_ease": D.line("Sugriva lowers his eyes. He says nothing. He is grateful.", "d_end", "Valmiki"),
			"d_quick": D.line("Sugriva laughs, for the first time since the fire. He says there is no need.", "d_end", "Valmiki"),
			"d_end": D.line(
				"The trial is at the stone to the east. The seven sala trees stand in a line.", "", "Valmiki",
				["quest_advance:q_kishkindha_kanda:doubt"]
			),
		},
	}
