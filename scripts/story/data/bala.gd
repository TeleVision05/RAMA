class_name StoryBala
extends RefCounted
## Bala Kanda: the boyhood journey with Vishvamitra, from the summons to the bow of
## Shiva and the meeting with Parashurama. Quest, then conversations and scenes.

const D = preload("res://scripts/story/story_dsl.gd")

const V_AT := Vector2(-136.0, 32.0)
const VIGIL_AT := Vector2(-150.0, 22.0)
const CLEARING := Vector2(-172.0, 12.0)
const BOW_AT := Vector2(-108.0, 38.0)


static func quest() -> Dictionary:
	return quest_1().merged(quest_2())


static func quest_1() -> Dictionary:
	return {
		"title": "Bala Kanda: The Bow of Shiva",
		"summary": "Vishvamitra asks for Rama to guard his yajna. Along the way: Tataka, the vigil at Siddhashrama, Ahalya, the bow of "
			+ "Shiva in Janaka's hall, and Parashurama on the road home.",
		"chapter": "bala",
		"opens_on_talk": ["vishvamitra"],
		"objectives": [
			D.obj("counsel", "talk_to", "Hear Vishvamitra's request", V_AT, {"target": "vishvamitra", "radius": 24.0}),
			D.obj(
				"mantras", "talk_to", "Learn Bala and Atibala on the riverbank", V_AT,
				{"target": "scene_bala_mantras", "after": ["counsel"], "scene": "sc_bala_mantras", "radius": 30.0}
			),
			D.obj(
				"tataka_vow", "talk_to", "Enter Tataka's forest with Vishvamitra", CLEARING,
				{"target": "scene_bala_tataka", "after": ["mantras"], "scene": "sc_bala_tataka", "radius": 26.0}
			),
			D.obj(
				"tataka",
				"kill",
				"Face Tataka and her raiders in the western clearing",
				CLEARING,
				{
					"count": 3,
					"after": ["tataka_vow"],
					"radius": 55.0,
					"spawn": {"kind": 2, "at": CLEARING, "count": 3},
					"reward": {"flag": {"bala_tataka_slain": true}},
				},
			),
			D.obj(
				"vigil", "talk_to", "Keep the six-night vigil at Siddhashrama", VIGIL_AT,
				{"target": "scene_bala_vigil", "after": ["tataka"], "scene": "sc_bala_vigil", "radius": 24.0}
			),
			D.obj(
				"raiders",
				"kill",
				"Drive off the raiders who follow Subahu",
				CLEARING,
				{
					"count": 3,
					"after": ["vigil"],
					"radius": 55.0,
					"spawn": {"kind": 2, "at": CLEARING, "count": 3},
					"reward": {"flag": {"bala_yajna_guarded": true}},
				},
			),
			D.obj(
				"ahalya", "talk_to", "Reach the ashrama of Gautama, left empty for years", WorldMap.P_RUINS,
				{"target": "scene_bala_ahalya", "after": ["raiders"], "scene": "sc_bala_ahalya", "radius": 34.0}
			),
			D.obj(
				"janaka", "talk_to", "Stand in Janaka's yajna-shala before the bow", BOW_AT,
				{"target": "scene_bala_janaka", "after": ["ahalya"], "scene": "sc_bala_janaka", "radius": 22.0}
			),
			D.obj(
				"pinaka", "interact", "Lift and string Pinaka, the bow of Shiva", BOW_AT,
				{"target": "shiva_dhanush", "after": ["janaka"], "radius": 18.0}
			),
			D.obj(
				"parashurama", "talk_to", "Meet the road home to Ayodhya", WorldMap.P_FIELDS,
				{"target": "scene_bala_parashurama", "after": ["pinaka"], "scene": "sc_bala_parashurama", "radius": 30.0}
			),
		],
	}


static func quest_2() -> Dictionary:
	return {
		"rewards": {
			"arrows": 12,
			"items": {"soma_tulsi": 2},
			"flag": {"kanda_bala_done": true},
			"notify": "Bala Kanda ends. Sita's hand is won, and the road to Ayodhya lies open.",
		},
	}


static func trees() -> Dictionary:
	var out: Dictionary = {"vishvamitra": _vishvamitra()}
	out.merge(_scenes_one())
	out.merge(_scenes_two())
	return out


# ===========================================================================
static func _vishvamitra() -> Dictionary:
	return {
		"speaker": "Sage Vishvamitra",
		"entries": [
			{
				"node": "vm_weapons_low",
				"condition": ["flag:bala_tataka_slain", "!flag:vm_weapons_given", "virtue:dharma<35", "!flag:bala_yajna_guarded"],
			},
			{"node": "vm_weapons", "condition": ["flag:bala_tataka_slain", "!flag:vm_weapons_given"]},
			{"node": "vm_done", "condition": "quest:q_bala_kanda:complete"},
			{"node": "vm_active", "condition": "quest:q_bala_kanda:active"},
			{"node": "vm_call", "condition": "!seen:vm_call"},
			{"node": "vm_idle"},
		],
		"nodes": _vishvamitra_nodes(),
	}


static func _vishvamitra_nodes() -> Dictionary:
	return _vishvamitra_nodes_1().merged(_vishvamitra_nodes_2())


static func _vishvamitra_nodes_1() -> Dictionary:
	return {
		"vm_call": D.ask(
			"You are Rama, Dasharatha's son. I am Vishvamitra. Rakshasas foul my yajna at Siddhashrama. I have not come for your "
				+ "father's army. I have come for you.",
			[
				D.pick(
					"bala_summons",
					"obey",
					"My father's word and your command are one to me. I will come.",
					"vm_go",
					["virtue:dharma:+3"],
					D.canon(
						"The summons",
						"Vishvamitra asked King Dasharatha for Rama. After Vasishtha spoke, the king let Rama and Lakshmana go with "
							+ "the sage.",
						"Bala Kanda",
					),
				),
				D.pick(
					"bala_summons", "learn", "Tell me what we will face, and I will be ready.", "vm_go",
					["virtue:shaurya:+2", "virtue:satya:+1"]
				),
				D.pick(
					"bala_summons", "brother", "Lakshmana walks where I walk. We go together.", "vm_go",
					["bond:lakshmana:+6", "virtue:karuna:+2"]
				),
			],
		),
		"vm_go": D.line(
			"Then walk with me. The first lesson is not a weapon. It is how to go without hunger and without weariness.", "", "",
			["quest_start:q_bala_kanda", "grantha:vishvamitra"]
		),
		"vm_active": D.ask(
			[
				"The rite will not wait for us, Rama.",
				"Keep your mind steady. Rakshasas feed on fear before they feed on anything else."
			],
			[D.opt("Remind me of the road.", "vm_road"), D.opt("I am ready.", "")],
		),
		"vm_road": D.line(
			"Tataka's forest, the vigil at Siddhashrama, Gautama's empty ashrama, then Mithila and Janaka's hall. In that order.",
			"vm_active"
		),
		"vm_weapons": D.ask(
			"Tataka is dead. Take these weapons from me, Rama, as a teacher gives what he has kept for a worthy hand.",
			[
				D.opt("I receive them with thanks, Maharshi.", "vm_weapons_ok", ["flag:vm_weapons_given=true", "give:arrow_bundle:1"]),
				D.opt(
					"Teach me how to recall every weapon I send out.", "vm_weapons_high",
					["flag:vm_weapons_given=true", "give:arrow_bundle:1", "boon:max_arrows:10", "grantha:astras"], null,
					"virtue:dharma>=65"
				),
			],
		),
		"vm_weapons_ok": D.line("They are yours. Use them only where dharma asks.", ""),
		"vm_weapons_high": D.line(
			"A hand that can recall a weapon can be trusted with one. Your quiver will hold more than it did.", ""
		),
		"vm_weapons_low": D.line(
			"Not yet. A man who is careless of duty should not carry my weapons. Guard the rite at Siddhashrama first, and come back "
				+ "to me.",
			"",
		),
	}


static func _vishvamitra_nodes_2() -> Dictionary:
	return {
		"vm_done": D.line(
			[
				"Pinaka is broken and Mithila has a son-in-law. Go home, Rama. Your father waits.",
				"Remember Tataka's forest. Mercy and duty do not always point the same way."
			],
			"",
		),
		"vm_idle": D.ask(
			"A king's bow exists so that the smoke of the hermitage may rise straight. Ask what you wish.",
			[D.opt("Tell me about the yajna at Siddhashrama.", "vm_yajna"), D.opt("Peace to your meditation.", "")]
		),
		"vm_yajna": D.line("Six days of fire, and a guard who does not sleep. Rama and Lakshmana, I will need both.", "vm_idle"),
	}


static func _scenes_one() -> Dictionary:
	return {
		"sc_bala_mantras": _sc_bala_mantras(),
		"sc_bala_tataka": _sc_bala_tataka(),
		"sc_bala_vigil": _sc_bala_vigil(),
	}


static func _sc_bala_mantras() -> Dictionary:
	return {
		"speaker": "Vishvamitra",
		"entries": ["m1"],
		"nodes": {
			"m1": D.line(
				"Sip the water of the Sarayu, Rama, and face the east. I give you two learnings, Bala and Atibala. While you keep "
					+ "them, hunger and fatigue will not find you.",
				"m2",
			),
			"m2": D.line(
				"I take them as a gift and as a duty, Maharshi. Lakshmana, stand beside me and learn them too.", "", "Rama",
				["boon:max_stamina:15", "grantha:bala_atibala", "quest_advance:q_bala_kanda:mantras"]
			),
		},
	}


static func _sc_bala_tataka() -> Dictionary:
	return {
		"speaker": "Vishvamitra",
		"entries": ["t1"],
		"nodes": {
			"t1": D.line(
				"This is Tataka's forest. She was a yakshini once. Now she kills every traveller she hears. Kill her, Rama, and give "
					+ "the road back to those who need it.",
				"t2",
			),
			"t2": D.ask(
				"She is a woman. Everything in me says do not strike her.",
				[
					D.pick(
						"bala_tataka",
						"obey",
						"A woman... But my father bade me obey you without question. I will do it.",
						"t_obey",
						["virtue:dharma:+4", "virtue:karuna:-2"],
						D.canon(
							"Tataka's forest",
							"Rama hesitated to strike a woman. Vishvamitra answered that duty to the helpless outweighs it, and Rama "
								+ "obeyed his father's command and the sage's.",
							"Bala Kanda 25-26",
						),
					),
					D.pick(
						"bala_tataka", "turn", "Let me try to turn her from this first. Perhaps she can be driven off.", "t_turn",
						["virtue:karuna:+4", "virtue:shaurya:-2"]
					),
					D.pick(
						"bala_tataka", "swift", "Then let it be quick, before she takes another life.", "t_swift",
						["virtue:shaurya:+3", "virtue:karuna:-2"]
					),
				],
				"Rama",
			),
			"t_obey": D.line("Good. The ground shakes. She has heard us.", "t_end", "Vishvamitra"),
			"t_turn": D.line("Try. She will not be turned, but it is well that you tried.", "t_end", "Vishvamitra"),
			"t_swift": D.line("Then be ready. She is already coming.", "t_end", "Vishvamitra"),
			"t_end": D.line(
				"Dust and a roar from the trees. The raiders of her forest come with her.", "", "Valmiki",
				["quest_advance:q_bala_kanda:tataka_vow", "grantha:tataka"]
			),
		},
	}


static func _sc_bala_vigil() -> Dictionary:
	return {
		"speaker": "Vishvamitra",
		"entries": ["v1"],
		"nodes": {
			"v1": D.line(
				"Tataka is dead, and the sun still rises. Here is Siddhashrama. I begin the yajna tonight. For six days and nights "
					+ "it must not be broken. Guard it.",
				"v2",
			),
			"v2": D.ask(
				"Six nights without sleep. How do we divide the watch?",
				[
					D.pick(
						"bala_vigil",
						"together",
						"We keep it together, Lakshmana, awake, every night of the six.",
						"v_tog",
						["bond:lakshmana:+6", "virtue:dharma:+2"],
						D.canon(
							"The vigil", "Rama and Lakshmana guarded the yajna for six days and nights without sleep.", "Bala Kanda"
						),
					),
					D.pick(
						"bala_vigil", "shifts",
						"Lakshmana takes the first watch and I the second. We will both be rested for the sixth night.", "v_shift",
						["virtue:satya:+1", "bond:lakshmana:+2"]
					),
					D.pick(
						"bala_vigil", "alone", "I will keep the vigil alone, brother. You rest.", "v_alone",
						["virtue:shaurya:+2", "bond:lakshmana:-3"]
					),
				],
				"Rama",
			),
			"v_tog": D.line("Then I will not blink before you do, Arya.", "v_end", "Lakshmana"),
			"v_shift": D.line("Wise. Neither of us will fail the sixth night.", "v_end", "Lakshmana"),
			"v_alone": D.line("I will not sleep while you stand there. I stay, whatever you say.", "v_end", "Lakshmana"),
			"v_end": D.line(
				"On the sixth night the sky roars. Subahu falls to Rama's fire weapon, and Maricha is flung by the Manava weapon "
					+ "into the far sea. The rite is not broken, but the raiders are still in the trees.",
				"",
				"Valmiki",
				["quest_advance:q_bala_kanda:vigil", "grantha:siddhashrama", "grantha:maricha"],
			),
		},
	}


static func _scenes_two() -> Dictionary:
	return {
		"sc_bala_ahalya": _sc_bala_ahalya(),
		"sc_bala_janaka": _sc_bala_janaka(),
		"sc_bala_parashurama": _sc_bala_parashurama(),
	}


static func _sc_bala_ahalya() -> Dictionary:
	return {
		"speaker": "Vishvamitra",
		"entries": ["a1"],
		"nodes": {
			"a1": D.line(
				"This was Gautama's ashrama. Gautama cursed his wife Ahalya after Indra deceived her. She lives here unseen, "
					+ "fasting, lying in ashes, until Rama comes. She cannot be seen until you do.",
				"a2",
			),
			"a2": D.line(
				"A shape appears in the empty courtyard, as if from smoke. Her face is clear, and her eyes are on Rama.", "a3",
				"Valmiki"
			),
			"a3": D.ask(
				"Ahalya stands before you at last. How do you greet her?",
				[
					D.pick(
						"bala_ahalya",
						"feet",
						"Rama and Lakshmana bow and touch her feet.",
						"a_feet",
						["virtue:dharma:+2", "virtue:karuna:+2"],
						D.canon(
							"Ahalya",
							"Ahalya was not turned to stone. She lived unseen in ashes, fasting, until Rama came. Rama and Lakshmana "
								+ "touched her feet.",
							"Bala Kanda",
						),
					),
					D.pick(
						"bala_ahalya", "distance", "Stand back, Lakshmana. Her penance is her own. We greet her from here.", "a_far",
						["virtue:satya:+2"]
					),
					D.pick(
						"bala_ahalya", "comfort", "I am sorry for the long years. You carry nothing that was your own wrong to bear.",
						"a_comfort", ["virtue:karuna:+4", "bond:lakshmana:+2"], D.gated("virtue:karuna>=65")
					),
				],
				"Rama",
			),
			"a_feet": D.line(
				"She is quiet for a moment. Then she offers water and fruit, as a hermitage does for guests.", "a_end", "Valmiki"
			),
			"a_far": D.line(
				"She bows her head and does not come closer. Gautama's ashrama is filled, again, with the sound of her prayer.",
				"a_end", "Valmiki"
			),
			"a_comfort": D.line(
				"She weeps, and for the first time in many years it is not from sorrow. Gautama returns to find the ashrama alive.",
				"a_end", "Valmiki"
			),
			"a_end": D.line(
				"Gautama comes back from the Himalaya with peace in his face. The curse has ended.", "", "Valmiki",
				["quest_advance:q_bala_kanda:ahalya", "grantha:ahalya"]
			),
		},
	}


static func _sc_bala_janaka() -> Dictionary:
	return {
		"speaker": "King Janaka",
		"entries": ["j1"],
		"nodes": {
			"j1": D.line(
				"This is the bow of Shiva. It came here on an eight-wheeled cart, drawn by five thousand men. Whoever strings it "
					+ "will take my daughter Sita as his wife. Many princes could not lift it.",
				"j2",
			),
			"j2": D.ask(
				"Janaka waits. Vishvamitra says nothing, but his eyes are on you.",
				[
					D.pick(
						"bala_bow",
						"leave",
						"I bow to Vishvamitra and ask his leave. Then I take the bow.",
						"j_leave",
						["virtue:dharma:+3"],
						D.canon(
							"The bow of Shiva",
							"At Janaka's yajna-shala Rama took up the bow at Vishvamitra's word, strung it, and it broke with a "
								+ "sound like thunder.",
							"Bala Kanda",
						),
					),
					D.pick(
						"bala_bow", "test",
						"Lakshmana, check the cart and the string with me. I will not break a thing I do not understand.", "j_test",
						["virtue:satya:+2", "bond:lakshmana:+3"]
					),
					D.pick(
						"bala_bow", "proud", "Stand back, kings. This bow is lighter than it looks.", "j_proud",
						["virtue:shaurya:+3", "virtue:dharma:-3"]
					),
				],
				"Rama",
			),
			"j_leave": D.line("Take it up, Rama.", "j_end", "Vishvamitra"),
			"j_test": D.line("A sensible prince. Take your time. The bow has waited this long.", "j_end", "Janaka"),
			"j_proud": D.line("A murmur goes round the court. Janaka lifts a hand. Vishvamitra: Let him.", "j_end", "Valmiki"),
			"j_end": D.line(
				"Rama steps to the cart. The hall is silent.", "", "Valmiki", ["quest_advance:q_bala_kanda:janaka", "grantha:janaka"]
			),
		},
	}


static func _sc_bala_parashurama() -> Dictionary:
	return {
		"speaker": "Parashurama",
		"entries": ["p1"],
		"nodes": {
			"p1": D.line(
				"A storm without rain has come over the road. In the road stands a man with an axe over his shoulder and a bow in "
					+ "his hand. Dasharatha's chariots stop.",
				"p2",
				"Valmiki",
			),
			"p2": D.line("You broke Shiva's bow, Rama. Here is Vishnu's. String it, if you can, and fight me.", "p3"),
			"p3": D.ask(
				"Dasharatha begs for mercy for his sons. Parashurama waits.",
				[
					D.pick(
						"bala_parashurama",
						"calm",
						"I honour you as a brahmana. I take the bow, and I will answer you.",
						"p_calm",
						["virtue:dharma:+2", "virtue:shaurya:+2"],
						D.canon(
							"Parashurama",
							"Rama took Vishnu's bow from Parashurama's hand, strung it and drew it. Parashurama's strength left him "
								+ "and he went away to Mahendra.",
							"Bala Kanda",
						),
					),
					D.pick(
						"bala_parashurama", "plead", "Father, step back. Honoured one, there is no need for this. I will bow and go.",
						"p_plead", ["virtue:karuna:+2", "virtue:shaurya:-3"]
					),
					D.pick(
						"bala_parashurama", "boast", "Your fame is old. Mine has barely begun. Hold your ground.", "p_boast",
						["virtue:shaurya:+3", "virtue:satya:-3"]
					),
				],
				"Rama",
			),
			"p_calm": D.line(
				"Rama takes the bow, strings it, and sets an arrow to it. Parashurama's strength leaves his arm.", "p_end", "Valmiki"
			),
			"p_plead": D.line("You do not bow to me. You answer me. Take the bow, Rama.", "p_calm", "Parashurama"),
			"p_boast": D.line("Then show me. Take the bow.", "p_calm", "Parashurama"),
			"p_end": D.line(
				"Parashurama withdraws to Mahendra, and the road to Ayodhya is quiet again.", "", "Valmiki",
				["quest_advance:q_bala_kanda:parashurama", "grantha:parashurama"]
			),
		},
	}
