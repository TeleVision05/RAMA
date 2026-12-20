class_name StoryYuddha
extends RefCounted
## Yuddha Kanda, first half: Vibhishana's refuge, the vigil at the sea, the bridge, Angada's
## embassy. The second half (the serpent arrows to the coronation) is in StoryYuddhaEnd.
## The telling stops at the coronation: the Uttara Kanda is not part of this game.

const D = preload("res://scripts/story/story_dsl.gd")

const SHORE := Vector2(-34.0, 8.0)
const LANKA := Vector2(214.0, 178.0)
const MAHENDRA := Vector2(96.0, -150.0)


static func quest() -> Dictionary:
	return {
		"title": "Yuddha Kanda: The Fall of Ravana",
		"summary": "Vibhishana seeks refuge, the sea is crossed by Nala's bridge, and the war for Lanka is fought through the serpent "
			+ "arrows, Kumbhakarna, Indrajit and Ravana. It ends with Sita's ordeal and Rama's coronation.",
		"chapter": "yuddha",
		"prerequisites": {"quests": ["q_sundara_kanda"]},
		"opens_on_talk": ["vibhishana"],
		"objectives": [
			D.obj(
				"refuge", "talk_to", "Receive Vibhishana, who has left Ravana's side", SHORE,
				{"target": "scene_yud_refuge", "scene": "sc_yud_refuge", "radius": 30.0}
			),
			D.obj(
				"vigil", "talk_to", "Keep the three-day vigil at the edge of the sea", SHORE,
				{"target": "scene_yud_vigil", "after": ["refuge"], "scene": "sc_yud_vigil", "radius": 30.0}
			),
			D.obj(
				"setu", "interact", "Help set the stones of Nala's bridge", Vector2(-32.0, 12.0),
				{"target": "rama_setu_stone", "after": ["vigil"], "radius": 24.0}
			),
			D.obj(
				"embassy", "talk_to", "Send Angada to Ravana with a last offer of peace", LANKA,
				{"target": "scene_yud_embassy", "after": ["setu"], "scene": "sc_yud_embassy", "radius": 40.0}
			),
			D.obj(
				"siege", "kill", "Hold the line against Ravana's sortie", LANKA,
				{"count": 4, "after": ["embassy"], "radius": 65.0, "spawn": {"kind": 2, "at": LANKA, "count": 4}}
			),
			D.obj(
				"serpent", "talk_to", "Survive the serpent arrows, and meet Kumbhakarna", LANKA,
				{"target": "scene_yud_serpent", "after": ["siege"], "scene": "sc_yud_serpent", "radius": 40.0}
			),
			D.obj(
				"nikumbhila", "talk_to", "Send Lakshmana to Nikumbhila, and bear what follows", LANKA,
				{"target": "scene_yud_nikumbhila", "after": ["serpent"], "scene": "sc_yud_nikumbhila", "radius": 40.0}
			),
			D.obj(
				"aditya", "interact", "Learn the Aditya Hridaya from Agastya, and chant it at the altar", MAHENDRA,
				{"target": "surya_altar", "after": ["nikumbhila"], "scene": "sc_yud_aditya", "radius": 24.0}
			),
			D.obj(
				"ravana",
				"kill",
				"Face Ravana and his last guard",
				LANKA,
				{
					"count": 4,
					"after": ["aditya"],
					"radius": 65.0,
					"spawn": {"kind": 2, "at": LANKA, "count": 4},
					"reward": {"flag": {"yud_ravana_fallen": true}},
				},
			),
			D.obj(
				"coronation", "talk_to", "Go home to Ayodhya, and be crowned", Vector2(-120.0, 44.0),
				{"target": "scene_yud_coronation", "after": ["ravana"], "scene": "sc_yud_coronation", "radius": 34.0}
			),
		],
		"rewards": {
			"max_health": 40.0,
			"max_stamina": 30.0,
			"heal": 999.0,
			"flag": {"kanda_yuddha_done": true, "rama_rajya": true},
			"welcome": "Victory to Rama! The long exile is over.",
			"notify": "Yuddha Kanda ends. Ravana is fallen, Sita is restored, and Rama is crowned in Ayodhya.",
		},
	}


static func trees() -> Dictionary:
	var out: Dictionary = {"vibhishana": _vibhishana(), "agastya": _agastya(), "guha": _guha()}
	out.merge(_scenes())
	out.merge(StoryYuddhaEnd.trees())
	return out


static func _vibhishana() -> Dictionary:
	return {
		"speaker": "Vibhishana",
		"entries": [
			{"node": "vi_kind", "condition": ["chose:sund_counsel:counsel", "!seen:vi_kind", "quest:q_yuddha_kanda:active"]},
			{"node": "vi_idle"},
		],
		"nodes": {
			"vi_kind": D.line(
				"Your messenger told my brother to give Sita back. I said the same, and he turned his face from me. I think you will "
					+ "understand why I am here.",
				"",
				"Vibhishana",
				["bond:vibhishana:+4"],
			),
			"vi_idle": D.line(["I have left a house I cannot go back to. I do not regret it.", "Dharma has no country, Rama."], ""),
		},
	}


static func _agastya() -> Dictionary:
	return {
		"speaker": "Maharshi Agastya",
		"entries": [
			{"node": "ag_after", "condition": ["flag:yud_ravana_fallen", "!seen:ag_after"]},
			{"node": "ag_wait", "condition": ["quest:q_yuddha_kanda:active", "!live:q_yuddha_kanda:aditya"]},
		],
		"nodes": {
			"ag_after": D.line(
				"Ravana has fallen. Look out over the valley, Rama: every lamp lit below is an answer to darkness.", "", "Maharshi Agastya"
			),
			"ag_wait": D.line(
				"The sun waits for the hour. When the war has come to its last day, come to the altar, and I will teach you.", "",
				"Maharshi Agastya"
			),
		},
	}


static func _guha() -> Dictionary:
	return {
		"speaker": "Guha",
		"entries": [{"node": "gu_crown", "condition": ["chose:ayo_guha:boat", "flag:yud_ravana_fallen", "!seen:gu_crown"]}],
		"nodes": {
			"gu_crown": D.line(
				"You took only a boat from me, and gave me your arms around my neck. I will be at the gate when they crown you, and I "
					+ "will not ask for anything.",
				"",
				"Guha",
				["bond:guha:+3"],
			),
		},
	}


# ===========================================================================
static func _scenes() -> Dictionary:
	return {
		"sc_yud_refuge": _sc_yud_refuge(),
		"sc_yud_vigil": _sc_yud_vigil(),
		"sc_yud_embassy": _sc_yud_embassy(),
	}


static func _sc_yud_refuge() -> Dictionary:
	return {
		"speaker": "Vibhishana",
		"place": "The southern shore",
		"entries": ["f1"],
		"nodes": {
			"f1": D.line(
				"Rama's army stands on the northern shore of the sea. At dawn four rakshasas come over the water through the sky. In "
					+ "front is a tall man in white, with joined hands. He says: I am Vibhishana, brother of Ravana. I told him to return "
					+ "Sita, and he drove me out. I seek your refuge.",
				"f2",
				"Valmiki",
			),
			"f2": D.line(
				"Sugriva: A rakshasa from Lanka, an enemy's brother? He is a spy. Kill him. Others of the vanara council disagree. "
					+ "Hanuman says: I have seen Lanka. He is sincere.",
				"f3",
				"Valmiki",
			),
			"f3": D.ask(
				"Everyone watches Rama. The man in white does not move.",
				[
					D.pick(
						"yud_refuge",
						"accept",
						"I will not refuse anyone who comes to me with joined hands. Even if Ravana himself came, I would give him "
							+ "refuge. Bring him in.",
						"f_accept",
						["virtue:dharma:+4", "virtue:karuna:+2", "bond:vibhishana:+8"],
						D.canon(
							"Vibhishana's refuge",
							"Vibhishana came to Rama for refuge. Sugriva's council doubted him, and Rama answered that he would "
								+ "shelter anyone who sought refuge, even Ravana.",
							"Yuddha Kanda",
						),
					),
					D.pick(
						"yud_refuge", "test", "Hanuman, you have been to Lanka. Tell me again what you saw of him. Then I will answer.",
						"f_test", ["virtue:satya:+2", "bond:hanuman:+3", "bond:vibhishana:+4"]
					),
					D.pick(
						"yud_refuge", "vouch", "Sugriva, I take your doubt seriously. Will you vouch for him, if I do?", "f_vouch",
						["virtue:karuna:+2", "bond:sugriva:+4", "bond:vibhishana:+4"], D.gated("bond:sugriva>=65")
					),
				],
				"Rama",
			),
			"f_accept": D.line(
				"Vibhishana bows to the ground. Rama lifts him, and sprinkles him with sea water, and names him King of Lanka.",
				"f_end", "Valmiki"
			),
			"f_test": D.line(
				"Hanuman: He spoke with courage, my lord, and he put his own life in Ravana's way. Rama nods, and Vibhishana is let "
					+ "in.",
				"f_end",
				"Valmiki",
			),
			"f_vouch": D.line(
				"Sugriva: If you trust him, I trust you. Let him come. Rama nods, and Vibhishana is let in.", "f_end", "Valmiki"
			),
			"f_end": D.line(
				"Vibhishana tells Rama of Lanka's walls and gates, and of the sea in front of it.", "", "Valmiki",
				["quest_advance:q_yuddha_kanda:refuge", "grantha:vibhishana_refuge"]
			),
		},
	}


static func _sc_yud_vigil() -> Dictionary:
	return {
		"speaker": "Rama",
		"place": "The shore",
		"entries": ["v1"],
		"nodes": {
			"v1": D.line(
				"The army cannot cross. Rama lies on kusha grass on the shore with his hands joined, and asks Samudra, lord of the "
					+ "sea, for a path. One day passes. Then two.",
				"v2",
				"Valmiki",
				["grantha:nala_setu"],
			),
			"v2": D.line(
				"On the third day the sea has not answered. The vanaras watch Rama's face. Lakshmana hands him the bow without being "
					+ "asked.",
				"v3",
				"Valmiki",
			),
			"v3": D.ask(
				"The three days are over. Samudra is silent. Rama has not slept.",
				[
					D.pick(
						"yud_ocean",
						"bow",
						"Take up the bow, and fit the weapon of Brahma to the string. I will dry the sea if I must.",
						"v_bow",
						["virtue:shaurya:+3", "virtue:dharma:+1"],
						D.canon(
							"The sea",
							"After three days of silence from Samudra, Rama took up his bow in anger, and the sea-lord came and told "
								+ "him to have Nala build a bridge.",
							"Yuddha Kanda",
						),
					),
					D.pick(
						"yud_ocean", "wait", "One more dawn. The sea has not refused. It has only not yet answered.", "v_wait",
						["virtue:karuna:+2", "virtue:dharma:+1", "virtue:shaurya:-2"]
					),
					D.pick(
						"yud_ocean", "ask", "Vibhishana, you know Lanka's sea. Is there another way across?", "v_ask",
						["virtue:satya:+2", "bond:vibhishana:+3"]
					),
				],
				"Rama",
			),
			"v_bow": D.line(
				"The sea heaves. The air smells of fire. Out of the water rises Samudra with joined hands, and says he cannot dry "
					+ "up, but Nala son of Vishvakarma can build a bridge across him.",
				"v_end",
				"Valmiki",
			),
			"v_wait": D.line(
				"The fourth dawn is no different. Rama stands, and takes the bow. The sea heaves, and Samudra rises with joined "
					+ "hands, and says Nala can build a bridge across him.",
				"v_end",
				"Valmiki",
			),
			"v_ask": D.line(
				"Vibhishana: There is none. But the sea is a lord, and will answer to a firm hand. Rama stands, and takes the bow. "
					+ "Samudra rises with joined hands and says Nala can build a bridge.",
				"v_end",
				"Valmiki",
			),
			"v_end": D.line(
				"The vanaras fetch rocks and whole trees, and Nala sets them in a line. In five days the bridge is done.", "",
				"Valmiki", ["quest_advance:q_yuddha_kanda:vigil"]
			),
		},
	}


static func _sc_yud_embassy() -> Dictionary:
	return {
		"speaker": "Angada",
		"place": "Suvela",
		"entries": ["e1"],
		"nodes": _sc_yud_embassy_nodes(),
	}


static func _sc_yud_embassy_nodes() -> Dictionary:
	return {
		"e1": D.line(
			"The army camps on Suvela mountain, and Lanka is in sight. Rama decides to give Ravana one more chance. He sends "
				+ "Angada, Vali's son.",
			"e2",
			"Valmiki",
			["grantha:angada"],
		),
		"e2": D.route(
			[
				[["chose:kish_vali:dharma"], "e2a"],
				[["chose:kish_vali:own"], "e2b"],
				[["chose:kish_vali:full"], "e2b"],
				[null, "e2c"],
			],
		),
		"e2a": D.line(
			"Angada: My father said you had no right to strike him. You answered that he had broken dharma. I did not agree, and "
				+ "I have not changed my mind. But I will go.",
			"e3",
			"Angada",
		),
		"e2b": D.line(
			"Angada: You told my father to his face that you carried what you had done. I have thought of that many times. I "
				+ "will go for you, and gladly.",
			"e3",
			"Angada",
			["bond:sugriva:+2"],
		),
		"e2c": D.line("Angada: I will go, my lord. My father trusted you with me, and I do not forget it.", "e3", "Angada"),
		"e3": D.ask(
			"What does Rama tell Angada to say?",
			[
				D.pick(
					"yud_embassy",
					"last",
					"Tell him: return Sita, and live. If not, Lanka falls, and he with it.",
					"e_last",
					["virtue:dharma:+2", "virtue:shaurya:+2"],
					D.canon(
						"Angada's embassy", "Rama sent Angada to Ravana as a last offer of peace before the war. Ravana refused.",
						"Yuddha Kanda"
					),
				),
				D.pick(
					"yud_embassy", "kingdom", "Tell him he may keep his throne if he returns her. I want only Sita.", "e_kingdom",
					["virtue:karuna:+3", "virtue:shaurya:-2"]
				),
				D.pick(
					"yud_embassy", "short", "Tell him only that Rama is at his gate.", "e_short",
					["virtue:shaurya:+3", "virtue:karuna:-2"]
				),
			],
			"Rama",
		),
		"e_last": D.line(
			"Angada goes alone into Ravana's court, and plants his foot, and challenges anyone to move it. No one can. Ravana "
				+ "does not answer.",
			"e_end",
			"Valmiki",
		),
		"e_kingdom": D.line("Angada delivers it exactly. Ravana only laughs.", "e_end", "Valmiki"),
		"e_short": D.line("Angada says it exactly. Ravana's hands grip his throne.", "e_end", "Valmiki"),
		"e_end": D.line(
			"Angada returns. There will be no peace. The war begins at dawn.", "", "Valmiki",
			["quest_advance:q_yuddha_kanda:embassy"]
		),
	}
