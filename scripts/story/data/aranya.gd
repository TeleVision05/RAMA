class_name StoryAranya
extends RefCounted
## Aranya Kanda: the sages of Dandaka, Agastya's gifts, Panchavati, Shurpanakha, Khara,
## the golden deer, the theft of Sita, Jatayu, Kabandha and Shabari.

const D = preload("res://scripts/story/story_dsl.gd")

const HEARTH := Vector2(-120.0, 44.0)
const SAGES_AT := Vector2(-176.0, 20.0)
## Janasthana, as far as the map allows: the spot where enemies placed by a quest are known to
## spawn and be counted, 11 m from the named place. The marker and the fight are both here.
const JANASTHANA := Vector2(-189.0, -23.0)
const DEER_AT := Vector2(-208.0, 18.0)


static func quest() -> Dictionary:
	return {
		"title": "Aranya Kanda: The Golden Deer",
		"summary": "The sages of Dandaka ask Rama for protection. He settles at Panchavati, faces Khara, and follows a golden deer that "
			+ "is Maricha in disguise. When he returns, Sita is gone, and Jatayu lies dying.",
		"chapter": "aranya",
		"prerequisites": {"quests": ["q_ayodhya_kanda"]},
		"objectives": [
			D.obj(
				"sages", "talk_to", "Hear the sages of Dandaka at Sharabhanga's ashrama", SAGES_AT,
				{"target": "scene_aran_sages", "scene": "sc_aran_sages", "radius": 30.0}
			),
			D.obj(
				"agastya", "talk_to", "Seek Agastya at the Lookout for his gifts", Vector2(94.0, -146.0),
				{"target": "agastya", "after": ["sages"], "radius": 26.0}
			),
			D.obj(
				"panchavati", "talk_to", "Build a home at Panchavati beside the Godavari", HEARTH,
				{"target": "scene_aran_panchavati", "after": ["agastya"], "scene": "sc_aran_panchavati", "radius": 30.0}
			),
			D.obj(
				"khara", "kill", "Meet Khara's rakshasas at Janasthana", JANASTHANA,
				{"count": 4, "after": ["panchavati"], "radius": 60.0, "spawn": {"kind": 0, "at": JANASTHANA, "count": 4}}
			),
			D.obj(
				"deer", "talk_to", "Hear Sita ask for the golden deer", HEARTH,
				{"target": "scene_aran_deer", "after": ["khara"], "scene": "sc_aran_deer", "radius": 30.0}
			),
			D.obj(
				"mayamrig", "interact", "Follow the deer into the forest and loose an arrow", DEER_AT,
				{"target": "golden_deer", "after": ["deer"], "radius": 24.0}
			),
			D.obj(
				"return", "talk_to", "Meet Lakshmana on the path back", HEARTH,
				{"target": "scene_aran_return", "after": ["mayamrig"], "scene": "sc_aran_return", "radius": 40.0}
			),
			D.obj(
				"jatayu", "interact", "Find Jatayu and hear his last words", Vector2(42.0, -182.0),
				{"target": "jatayu_memorial", "after": ["return"], "scene": "sc_aran_jatayu", "radius": 28.0}
			),
			D.obj(
				"shabari", "talk_to", "Go south to Pampa and Shabari's ashrama", WorldMap.P_HIDDEN_GROVE,
				{"target": "scene_aran_shabari", "after": ["jatayu"], "scene": "sc_aran_shabari", "radius": 34.0}
			),
		],
		"rewards": {
			"arrows": 40,
			"flag": {"kanda_aranya_done": true},
			"notify": "Aranya Kanda ends. Sita is taken, Jatayu is mourned, and the road leads south to Pampa.",
		},
	}


static func trees() -> Dictionary:
	var out: Dictionary = {"agastya": _agastya(), "lakshmana": _lakshmana(), "sita": _sita()}
	out.merge(_scenes_a())
	out.merge(StoryAranyaScenes.scenes())
	return out


static func _agastya() -> Dictionary:
	return {
		"speaker": "Maharshi Agastya",
		"entries": [{"node": "ag_gift", "condition": "live:q_aranya_kanda:agastya"}, {"node": "ag_idle"}],
		"nodes": {
			"ag_gift": D.line(
				"I have been waiting for you, Rama. Here is the bow of Vishnu, an arrow given by Brahma, two quivers that do not empty, "
					+ "and a sword in a golden sheath. Keep them for the sages of Dandaka.",
				"ag_gift2",
				"",
				["flag:akshaya_tunira=true", "boon:max_arrows:15", "grantha:agastya"],
			),
			"ag_gift2": D.ask(
				"Agastya looks at you for a long time.",
				[
					D.opt("I will use them only where dharma asks.", "ag_boon", null, "!flag:agastya_blessed"),
					D.opt("Where should we make our home?", "ag_home")
				],
				"Maharshi Agastya"
			),
			"ag_boon": D.ask(
				"He studies your face, as if reading a long page. A hand that has never wavered from its word can be given more than "
					+ "weapons.",
				[
					D.opt(
						"Bless my arm, Maharshi.", "ag_home", ["boon:max_health:15", "flag:agastya_blessed=true"], "!virtue:dharma>=80",
						"virtue:dharma>=65"
					),
					D.opt(
						"Teach me to hold what I am given.", "ag_home_high",
						["boon:max_health:15", "boon:max_stamina:20", "flag:agastya_blessing=true", "flag:agastya_blessed=true"], null, "virtue:dharma>=80"
					),
					D.opt("I am grateful, Maharshi.", "ag_home", null, "!virtue:dharma>=65"),
				],
				"Maharshi Agastya",
			),
			"ag_home_high": D.line(
				"Few have walked this path so cleanly. Your breath will not fail you where others tire. Now, Panchavati.", "ag_home"
			),
			"ag_home": D.line(
				"Go to Panchavati, on the Godavari, where five banyans stand together. It is a good place for a hermitage, and the sages "
					+ "will find you there.",
				"",
				"Maharshi Agastya",
				["quest_advance:q_aranya_kanda:agastya"],
			),
			"ag_idle": D.line(
				[
					"The sun looks down on everything, and everything answers.",
					"The Akshaya quivers do not empty. Remember who they were given for."
				],
				"",
			),
		},
	}


static func _lakshmana() -> Dictionary:
	return {
		"speaker": "Lakshmana",
		"entries": [
			{"node": "lk_return", "condition": ["chose:aran_return:rebuke", "!seen:lk_return"]},
			{"node": "lk_doubt", "condition": ["quest:q_aranya_kanda:active", "virtue:shaurya<35", "!seen:lk_doubt"]},
			{"node": "lk_forest", "condition": ["chose:ayo_lakshmana:forest", "!seen:lk_forest"]},
		],
		"nodes": {
			"lk_doubt": D.line(
				"Brother, I will say this once. You hold back where you should strike. The sages are counting on a hand that does not "
					+ "hesitate.",
				"",
				"Lakshmana",
				["virtue:shaurya:+1"],
			),
			"lk_forest": D.line(
				"You told me to keep my anger for those who deserve it. I have been saving it. I think we are close.", "", "Lakshmana"
			),
			"lk_return": D.line(
				"I have not forgotten what you said on the path. I will not leave her again, whatever she says.", "", "Lakshmana",
				["bond:lakshmana:+2"]
			),
		},
	}


static func _sita() -> Dictionary:
	return {
		"speaker": "Sita",
		"entries": [
			{"node": "si_doubt", "condition": ["quest:q_aranya_kanda:active", "virtue:satya<35", "!seen:si_doubt"]},
			{"node": "si_walked", "condition": ["chose:ayo_sita:relent", "quest:q_aranya_kanda:active", "!seen:si_walked"]},
		],
		"nodes": {
			"si_doubt": D.line(
				"Sometimes I wonder if you tell me what is easy, and not what is true. Tell me the whole of it, always. I can bear any "
					+ "truth but one I was kept from.",
				"",
				"Sita",
				["bond:sita:+1"],
			),
			"si_walked": D.line(
				"I said I would walk before you through thorns. There are thorns, and I am glad of them. Do not forget why I came.", "",
				"Sita", ["bond:sita:+2"]
			),
		},
	}


# ===========================================================================
static func _scenes_a() -> Dictionary:
	return {
		"sc_aran_sages": _sc_aran_sages(),
		"sc_aran_panchavati": _sc_aran_panchavati(),
	}


static func _sc_aran_sages() -> Dictionary:
	return {
		"speaker": "Sutikshna",
		"place": "Dandaka forest",
		"entries": ["s1"],
		"nodes": {
			"s1": D.line(
				"The forest of Dandaka. Sharabhanga has entered the fire and gone to Brahma's world. Hermits come out of the trees "
					+ "to meet Rama, with their bones showing through their robes.",
				"s2",
				"Valmiki",
				["grantha:dandaka"],
			),
			"s2": D.line(
				"Rakshasas have made the forest theirs. They eat the hermits, and break their rites, and nobody comes. You are the "
					+ "king in exile. Protect us.",
				"s3",
				"The sages",
			),
			"s3": D.line("Sita touches Rama's arm. She has heard it all. When the sages go, she will speak.", "s4", "Valmiki"),
			"s4": D.line(
				"A hermit's life has no weapons, Rama. Be as you are: an ascetic. Leave the bow behind, or the forest will make you "
					+ "hate. I only ask you to think before you promise.",
				"s5",
				"Sita",
			),
			"s5": D.ask(
				"Sita is right that a promise made to the sages is a promise to fight. She is asking you to be careful.",
				[
					D.pick(
						"aran_promise",
						"word",
						"I have given my word to the sages. I may give up my life, or you, or Lakshmana. I will not give up a "
							+ "promise made to them.",
						"s_word",
						["virtue:satya:+4", "virtue:dharma:+2"],
						D.canon(
							"The promise",
							"Rama promised the sages of Dandaka his protection. When Sita warned him against bearing arms, he "
								+ "answered that he might give up his life, Sita and Lakshmana, but not a promise to brahmanas.",
							"Aranya Kanda",
						),
					),
					D.pick(
						"aran_promise", "hear",
						"Your counsel is right. I will keep the bow for those who call on me, and for no other reason.", "s_hear",
						["virtue:dharma:+2", "bond:sita:+4"]
					),
					D.pick(
						"aran_promise", "both",
						"Sita, I take your warning as a vow of my own: I will never strike first, and never strike in anger.", "s_both",
						["virtue:karuna:+2", "virtue:satya:+1"]
					),
				],
				"Rama",
			),
			"s_word": D.line("Sita is quiet. She does not argue. She puts her hand over his.", "s_end", "Valmiki"),
			"s_hear": D.line("Sita: Then I am content. Keep the bow in your hand, and keep me in your counsel.", "s_end", "Sita"),
			"s_both": D.line("Sita: That is a harder promise than the one you gave the sages. I will hold you to it.", "s_end", "Sita"),
			"s_end": D.line(
				"They go to Sutikshna's ashrama, and then south through Dandaka for ten years of hermitages. At the end of it, "
					+ "Sutikshna sends them to Agastya.",
				"",
				"Valmiki",
				["quest_advance:q_aranya_kanda:sages", "grantha:sutikshna"],
			),
		},
	}


static func _sc_aran_panchavati() -> Dictionary:
	return {
		"speaker": "Jatayu",
		"place": "Panchavati",
		"entries": ["p1"],
		"nodes": _sc_aran_panchavati_nodes(),
	}


static func _sc_aran_panchavati_nodes() -> Dictionary:
	return _sc_aran_panchavati_nodes_1().merged(_sc_aran_panchavati_nodes_2())


static func _sc_aran_panchavati_nodes_1() -> Dictionary:
	return {
		"p1": D.line(
			"Panchavati. Five banyans stand together above the Godavari. Lakshmana builds a leaf hut, strong enough for rain. "
				+ "Rama lights the first fire.",
			"p2",
			"Valmiki",
			["grantha:panchavati"],
		),
		"p2": D.line(
			"A great vulture settles on a branch. He says: I am Jatayu, son of Aruna. I was your father's friend. Let me guard "
				+ "Sita when you are away.",
			"p3",
		),
		"p3": D.ask(
			"The old bird waits, and does not move.",
			[
				D.pick(
					"aran_jatayu",
					"honour",
					"Honoured one, your friendship with my father is mine too. I accept, and I am glad of it.",
					"p_honour",
					["virtue:dharma:+2", "virtue:karuna:+2"],
					D.canon(
						"Jatayu",
						"At Panchavati the vulture king Jatayu, a friend of Dasharatha, offered to guard Sita while Rama and "
							+ "Lakshmana were away.",
						"Aranya Kanda",
					),
				),
				D.pick(
					"aran_jatayu", "news", "I accept. Tell me what you know of the forest, so we do not walk into it blind.",
					"p_news", ["virtue:satya:+2", "virtue:shaurya:+1"]
				),
				D.pick(
					"aran_jatayu", "sita", "Sita, you hear him. Keep him close when we are not here.", "p_sita", ["bond:sita:+4"]
				),
			],
			"Rama",
		),
		"p_honour": D.line("Jatayu: Then the five banyans are mine to watch over, as well.", "p_shur", "Jatayu"),
		"p_news": D.line(
			"Jatayu: Rakshasas to the south, at Janasthana. Khara is their lord. Keep an eye on the east wind.", "p_shur", "Jatayu"
		),
		"p_sita": D.line("Jatayu: She will not be alone while I am alive.", "p_shur", "Jatayu"),
		"p_shur": D.line(
			"Winter passes. One morning a woman comes up the river path, beautiful and alone. She is Shurpanakha, sister of "
				+ "Ravana, lord of Lanka.",
			"p4",
			"Valmiki",
			["grantha:shurpanakha"],
		),
		"p4": D.line("Who are you, ascetic with a bow? I have never seen a man like you. Be my husband.", "p5", "Shurpanakha"),
	}


static func _sc_aran_panchavati_nodes_2() -> Dictionary:
	return {
		"p5": D.ask(
			"Sita stands behind you. Shurpanakha watches you, and waits.",
			[
				D.pick(
					"aran_shurpanakha",
					"jest",
					"I am married. My brother Lakshmana is alone here. Ask him.",
					"p_jest",
					["virtue:satya:+1", "virtue:shaurya:+1"],
					D.canon(
						"Shurpanakha",
						"Shurpanakha asked Rama to marry her. He answered that he was married and sent her to Lakshmana. When "
							+ "she attacked Sita, Lakshmana cut off her nose and ears.",
						"Aranya Kanda",
					),
				),
				D.pick(
					"aran_shurpanakha", "plain", "I am married to Sita, and I will be as long as I live. Go home.", "p_plain",
					["virtue:satya:+3", "virtue:dharma:+1"]
				),
				D.pick(
					"aran_shurpanakha", "call", "Lakshmana! Come and see this lady safely out of the grove.", "p_call",
					["virtue:karuna:+1", "bond:lakshmana:+2"]
				),
			],
			"Rama",
		),
		"p_jest": D.line("She turns on Lakshmana. He sends her back to Rama. She sees Sita and lunges.", "p_end", "Valmiki"),
		"p_plain": D.line(
			"She will not hear it. She sees Sita, and thinks Sita is what stands between them. She lunges.", "p_end", "Valmiki"
		),
		"p_call": D.line("Lakshmana speaks to her sharply. She curses them, and turns on Sita.", "p_end", "Valmiki"),
		"p_end": D.line(
			"Rama calls to Lakshmana to stop her. Lakshmana draws his sword, and cuts off her nose and ears. She runs screaming "
				+ "to Khara.",
			"",
			"Valmiki",
			["quest_advance:q_aranya_kanda:panchavati"],
		),
	}
