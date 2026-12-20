class_name StoryYuddhaEnd
extends RefCounted
## Yuddha Kanda, second half: the serpent arrows and Kumbhakarna, Nikumbhila and the herbs,
## the Aditya Hridaya, and the coronation with its closing passages.

const D = preload("res://scripts/story/story_dsl.gd")


static func trees() -> Dictionary:
	var out: Dictionary = {}
	out.merge(_war())
	out.merge(_coronation())
	return out


static func _war() -> Dictionary:
	return {
		"sc_yud_serpent": _sc_yud_serpent(),
		"sc_yud_nikumbhila": _sc_yud_nikumbhila(),
		"sc_yud_aditya": _sc_yud_aditya(),
	}


static func _sc_yud_serpent() -> Dictionary:
	return {
		"speaker": "Valmiki",
		"place": "Lanka",
		"entries": ["s1"],
		"nodes": {
			"s1": D.line(
				"The first night of battle. Indrajit, Ravana's son, fights from the sky where nobody can see him. His arrows are "
					+ "serpents. They bind Rama and Lakshmana, and they fall to the ground.",
				"s2",
				"Valmiki",
				["grantha:indrajit_war"],
			),
			"s2": D.line(
				"The vanaras think they are dead. Then a wind rises, and Garuda, king of birds and enemy of serpents, comes down out "
					+ "of the sky. The serpents flee. The wounds close, and the brothers stand up.",
				"s3",
				"Valmiki",
				["grantha:garuda"],
			),
			"s3": D.line(
				"Days pass. Ravana's brother Kumbhakarna is woken from his sleep. He tells Ravana plainly that the war is wrong and "
					+ "that Sita should be returned. Ravana is angry, and Kumbhakarna says: I am your brother. I will go and fight.",
				"s4",
				"Valmiki",
				["grantha:kumbhakarna"],
			),
			"s4": D.ask(
				"Kumbhakarna is the size of a hill. The vanaras are running from him. Rama stands in his way.",
				[
					D.pick(
						"yud_kumbhakarna",
						"field",
						"I will meet you here, and I will not run from you. Do your duty, and I will do mine.",
						"s_field",
						["virtue:shaurya:+3", "virtue:dharma:+2"],
						D.canon(
							"Kumbhakarna",
							"Kumbhakarna advised Ravana to return Sita, but fought for his brother anyway. He fell to Rama's arrows.",
							"Yuddha Kanda"
						),
					),
					D.pick(
						"yud_kumbhakarna", "offer", "You have spoken the truth to your brother. Stand aside, and I will not fight you.",
						"s_offer", ["virtue:karuna:+3", "virtue:shaurya:-2"]
					),
					D.pick(
						"yud_kumbhakarna", "alone", "Sugriva, take the vanaras back. I will meet him alone.", "s_alone",
						["virtue:dharma:+2", "virtue:karuna:+2", "bond:sugriva:+2"]
					),
				],
				"Rama",
			),
			"s_field": D.line("Kumbhakarna laughs. He knows he cannot be turned.", "s_end", "Valmiki"),
			"s_offer": D.line(
				"Kumbhakarna: I cannot stand aside. My brother is on the other side. Strike me, Rama, and be done.", "s_end",
				"Kumbhakarna"
			),
			"s_alone": D.line("Kumbhakarna bows his head to Rama's courage, and comes on.", "s_end", "Valmiki"),
			"s_end": D.line(
				"Rama's arrows cut Kumbhakarna down. The hill-sized body falls across the field, and the ground shakes.", "", "Valmiki",
				["quest_advance:q_yuddha_kanda:serpent"]
			),
		},
	}


static func _sc_yud_nikumbhila() -> Dictionary:
	return {
		"speaker": "Rama",
		"place": "Lanka",
		"entries": ["n1"],
		"nodes": _sc_yud_nikumbhila_nodes(),
	}


static func _sc_yud_nikumbhila_nodes() -> Dictionary:
	return _sc_yud_nikumbhila_nodes_1().merged(_sc_yud_nikumbhila_nodes_2()).merged(_sc_yud_nikumbhila_nodes_3())


static func _sc_yud_nikumbhila_nodes_1() -> Dictionary:
	return {
		"n1": D.line(
			"Indrajit goes to Nikumbhila to perform a rite that would make him impossible to kill. Vibhishana knows. Lakshmana "
				+ "asks leave to go and stop him, with Vibhishana and Hanuman at his side.",
			"n2",
			"Valmiki",
		),
		"n2": D.ask(
			"Lakshmana kneels. Rama has to say what a brother says.",
			[
				D.pick(
					"yud_blessing",
					"bless",
					"Go, Lakshmana, and come back. Vibhishana, keep him beside you. I give you my blessing and my bow.",
					"n_bless",
					["virtue:karuna:+2", "bond:lakshmana:+6"],
					D.canon(
						"Nikumbhila",
						"Lakshmana, with Vibhishana and Hanuman, went to Nikumbhila and killed Indrajit before his rite was done.",
						"Yuddha Kanda"
					),
				),
				D.pick(
					"yud_blessing", "charge",
					"Go. Break the rite before the last offering. Do not let him finish it, whatever it costs.", "n_charge",
					["virtue:shaurya:+2", "virtue:dharma:+1", "bond:lakshmana:+3"]
				),
				D.pick(
					"yud_blessing", "warn", "Go, but remember that Indrajit has beaten both of us before. Fight with your head.",
					"n_warn", ["virtue:satya:+2", "bond:lakshmana:+4"]
				),
			],
			"Rama",
		),
		"n_bless": D.line("Lakshmana touches Rama's feet, and goes.", "n3", "Valmiki"),
		"n_charge": D.line("Lakshmana: It will be done, Arya.", "n3", "Lakshmana"),
		"n_warn": D.line("Lakshmana: I will be careful. I have learned that much.", "n3", "Lakshmana"),
		"n3": D.line(
			"At Nikumbhila Lakshmana kills Indrajit, with Vibhishana at his side. Ravana is wild with grief, and comes out of "
				+ "his city to fight Rama himself.",
			"n4",
			"Valmiki",
			["grantha:indrajit_fall"],
		),
		"n4": D.line(
			"In the fight Ravana throws a spear of power. Lakshmana steps in front of Rama, and the spear strikes him in the "
				+ "chest. He falls. He does not move.",
			"n5",
			"Valmiki",
		),
	}


static func _sc_yud_nikumbhila_nodes_2() -> Dictionary:
	return {
		"n5": D.ask(
			"Rama kneels beside his brother, and the whole army goes quiet.",
			[
				D.pick(
					"yud_grief",
					"lament",
					"Cry out: 'I would not care for the kingdom, or Sita, or my own life, if I had lost you.' Call for Sushena.",
					"n_lament",
					["virtue:karuna:+3", "bond:lakshmana:+6"],
					D.canon(
						"Lakshmana struck",
						"Ravana's spear struck Lakshmana. Rama lamented, and Sushena named the herbs of the Himalaya, which "
							+ "Hanuman brought by carrying the whole mountain.",
						"Yuddha Kanda",
					),
				),
				D.pick(
					"yud_grief", "vengeance", "Rise, and take your bow. Ravana will not leave this field alive.", "n_vengeance",
					["virtue:shaurya:+3", "virtue:karuna:-3"]
				),
				D.pick(
					"yud_grief", "calm",
					"Sit beside him and say nothing. Ask Sushena what can be done, and keep your face still for the army.",
					"n_calm", ["virtue:dharma:+2", "virtue:satya:+1"]
				),
			],
			"Rama",
		),
		"n_lament": D.line(
			"Sushena says there are herbs on a mountain in the Himalaya that can bring him back, and they must come before dawn.",
			"n6", "Valmiki"
		),
		"n_vengeance": D.line(
			"Sushena puts a hand on Rama's arm. Not yet. First there are herbs on a mountain in the Himalaya, and they must come "
				+ "before dawn.",
			"n6",
			"Valmiki",
		),
		"n_calm": D.line(
			"Sushena says there are herbs on a mountain in the Himalaya that can bring him back, and they must come before dawn.",
			"n6", "Valmiki"
		),
		"n6": D.line(
			"Hanuman leaps for the Himalaya. He cannot tell the herbs apart in the dark, so he lifts the whole mountain and "
				+ "carries it back.",
			"n7",
			"Valmiki",
		),
		"n7": D.route([[["bond:hanuman>=65"], "n7a"], [null, "n7b"]]),
		"n7a": D.line(
			"Hanuman is back before Sushena has finished naming the herbs. He sets down the mountain, and gives the whole army a "
				+ "look of quiet pride. He leaves three leaves in Rama's hand for the road.",
			"n_end",
			"Valmiki",
			["give:healing_herb:3"],
		),
		"n7b": D.line(
			"Hanuman is back before dawn. He sets down the mountain. Sushena crushes the herbs, and holds them under Lakshmana's "
				+ "nose.",
			"n_end",
			"Valmiki",
		),
	}


static func _sc_yud_nikumbhila_nodes_3() -> Dictionary:
	return {
		"n_end": D.line(
			"Lakshmana opens his eyes, and sits up. Rama does not let go of his hand for a long time.", "", "Valmiki",
			["quest_advance:q_yuddha_kanda:nikumbhila"]
		),
	}


static func _sc_yud_aditya() -> Dictionary:
	return {
		"speaker": "Maharshi Agastya",
		"place": "Lanka",
		"entries": ["a1"],
		"nodes": {
			"a1": D.line(
				"Rama and Ravana have been fighting all day. Rama is tired, and stands thinking, with his arrows ready. Agastya "
					+ "comes out of a cloud of gods who have come to watch.",
				"a2",
				"Valmiki",
			),
			"a2": D.line(
				"Rama, mighty-armed. Hear the eternal secret by which you will defeat every enemy. It is the Aditya Hridaya, the "
					+ "heart of the sun.",
				"a3",
			),
			"a3": D.ask(
				"Agastya speaks, and the light on the field changes.",
				[
					D.pick(
						"yud_hymn",
						"full",
						"Sip water three times, face the sun, and listen with my whole mind. Then recite the hymn, line by line.",
						"a_full",
						["virtue:dharma:+2", "virtue:satya:+2"],
						D.canon(
							"The Aditya Hridaya",
							"Agastya taught Rama the Aditya Hridaya on the battlefield. Rama sipped water three times, recited it, "
								+ "and went on to fight Ravana.",
							"Yuddha Kanda",
						),
					),
					D.pick(
						"yud_hymn", "quick", "There is no time, Maharshi. Tell me quickly, and I will say it as I fight.", "a_quick",
						["virtue:shaurya:+2", "virtue:dharma:-2"]
					),
					D.pick(
						"yud_hymn", "ask", "Maharshi, say it again, slowly. I will say it back.", "a_ask",
						["virtue:satya:+2", "virtue:karuna:+1"]
					),
				],
				"Rama",
			),
			"a_full": D.line("The hymn runs through him like a river. He is not tired.", "a_end", "Valmiki"),
			"a_quick": D.line("Agastya says it once, fast. Rama catches most of it, and it is enough.", "a_end", "Valmiki"),
			"a_ask": D.line(
				"Agastya says it again, slowly. Rama repeats every line, and the sun sits high in his chest.", "a_end", "Valmiki"
			),
			"a_end": D.line(
				"Surya, from the sky, says: Hurry. Rama turns to the field, and takes up his bow.", "", "Valmiki",
				["quest_advance:q_yuddha_kanda:aditya", "flag:aditya_hridayam_taught=true", "grantha:aditya_hridaya"]
			),
		},
	}


static func _coronation() -> Dictionary:
	return {
		"sc_yud_coronation": _sc_yud_coronation(),
	}


static func _sc_yud_coronation() -> Dictionary:
	return {
		"speaker": "Valmiki",
		"place": "Lanka and Ayodhya",
		"entries": ["c1"],
		"nodes": _sc_yud_coronation_nodes(),
	}


static func _sc_yud_coronation_nodes() -> Dictionary:
	return _sc_yud_coronation_nodes_1().merged(_sc_yud_coronation_nodes_2()).merged(_sc_yud_coronation_nodes_3())


static func _sc_yud_coronation_nodes_1() -> Dictionary:
	return {
		"c1": D.line(
			"Rama fits the weapon of Brahma to the string, and looses it. It strikes Ravana in the chest, and he falls. The sky "
				+ "is quiet. Vibhishana weeps, and performs his brother's rites.",
			"c2",
			"Valmiki",
			["grantha:ravana_fall"],
		),
		"c2": D.line(
			"Hanuman goes to the Ashoka grove, and brings Sita. She comes, veiled, to where Rama stands before the whole army. "
				+ "He speaks to her in front of everyone.",
			"c3",
			"Valmiki",
		),
		"c3": D.ask(
			"Rama's voice is cold. This is the hardest moment of the war. The army waits.",
			[
				D.pick(
					"yud_ordeal",
					"stern",
					"I fought for my family's honour, not for my own joy. I do not know what was done to you in Ravana's house. "
						+ "You are free to go where you wish.",
					"c_stern",
					["virtue:dharma:+2", "virtue:karuna:-4", "bond:sita:-6"],
					D.canon(
						"The ordeal",
						"Rama spoke harshly to Sita before the army. She entered the fire. Agni gave her back unburned, and the "
							+ "gods vouched for her.",
						"Yuddha Kanda 116",
					),
				),
				D.pick(
					"yud_ordeal",
					"open",
					"I have never doubted your heart, Sita. But the army must see what I already know. Forgive me for what I am "
						+ "about to ask.",
					"c_open",
					["virtue:satya:+2", "virtue:karuna:+2", "bond:sita:+2"],
				),
				D.pick(
					"yud_ordeal", "choose", "I will not command you. Whatever you decide, I will accept.", "c_choose",
					["virtue:karuna:+2", "virtue:dharma:+1", "bond:sita:+3"]
				),
			],
			"Rama",
		),
		"c_stern": D.line("Sita is silent. Then she asks Lakshmana to build a pyre.", "c_fire", "Valmiki"),
		"c_open": D.line("Sita is silent. Then she asks Lakshmana to build a pyre.", "c_fire", "Valmiki"),
		"c_choose": D.line("Sita is silent. Then she asks Lakshmana to build a pyre.", "c_fire", "Valmiki"),
		"c_fire": D.line(
			"She walks into the flames, and the army cries out. Agni rises from the fire with Sita in his arms, unburned, and "
				+ "says: She is pure. Take her back. The gods and the spirit of Dasharatha say the same.",
			"c4",
			"Valmiki",
		),
		"c4": D.line(
			"They return in the Pushpaka chariot, which Vibhishana gives them. They stop at Bharadvaja's ashrama. At Nandigrama, "
				+ "Bharata meets them with the sandals on his head.",
			"c5",
			"Valmiki",
		),
		"c5": D.route([[["chose:ayo_paduka:regent"], "c5a"], [null, "c5b"]]),
	}


static func _sc_yud_coronation_nodes_2() -> Dictionary:
	return {
		"c5a": D.line(
			"Bharata: Fourteen years to the day, as you said. I have kept your word, Arya. Here is the kingdom.", "c6", "Bharata"
		),
		"c5b": D.line("Bharata: The sandals have ruled for you. I have only kept the house. Here is the kingdom.", "c6", "Bharata"),
		"c6": D.line(
			"Vasishtha anoints Rama as king. Sugriva and Guha stand beside the throne. Hanuman receives a necklace from Sita, "
				+ "and holds it in both hands.",
			"c6v",
			"Valmiki",
			["grantha:coronation"],
		),
		"c6v": D.route([[["chose:yud_refuge:accept"], "c6va"], [null, "c6vb"]]),
		"c6va": D.line("Vibhishana, king of Lanka, stands among them. Nobody looks at him as a stranger now.", "c6s", "Valmiki"),
		"c6vb": D.line(
			"Vibhishana, king of Lanka, stands at the edge of the court, as a guest who is still learning where to stand.", "c6s",
			"Valmiki"
		),
		"c6s": D.route([[["chose:yud_ordeal:stern"], "c6sa"], [null, "c7"]]),
		"c6sa": D.line(
			"Sita stands beside Rama, and says very little. What was said in the field of battle is not forgotten, though it is "
				+ "not spoken of.",
			"c7",
			"Valmiki",
		),
		"c7": D.ask(
			"Rama is king. The court waits for his first words.",
			[
				D.pick(
					"yud_rule",
					"honour",
					"I name those who stood with me: Sugriva, Vibhishana, Angada, Hanuman, Lakshmana. Without them, I would be "
						+ "nothing.",
					"c_honour",
					["virtue:karuna:+2", "virtue:dharma:+2", "bond:sugriva:+3", "bond:hanuman:+3"],
					D.canon(
						"The coronation",
						"Rama was crowned in Ayodhya, and gave gifts to those who had fought beside him. Sita gave Hanuman a "
							+ "necklace.",
						"Yuddha Kanda 128",
					),
				),
				D.pick(
					"yud_rule",
					"people",
					"I speak first to the people of Ayodhya, who waited fourteen years. I owe them a king who will not break his "
						+ "word.",
					"c_people",
					["virtue:dharma:+3", "virtue:satya:+1"],
				),
				D.pick(
					"yud_rule", "few", "I will say little. A king's reign is his speech.", "c_few",
					["virtue:satya:+2", "virtue:shaurya:+1"]
				),
			],
			"Rama",
		),
		"c_honour": D.line("The court is quiet, and then cheers. Hanuman looks at his feet.", "close", "Valmiki"),
		"c_people": D.line("The people of Ayodhya, who have waited since the day Rama left, are crying.", "close", "Valmiki"),
		"c_few": D.line("The court is quiet. Nobody will forget how short it was.", "close", "Valmiki"),
	}


static func _sc_yud_coronation_nodes_3() -> Dictionary:
	return {
		"close": D.route(
			[
				[["virtue:dharma>=80"], "end_dharma"],
				[["virtue:satya>=80"], "end_satya"],
				[["virtue:karuna>=80"], "end_karuna"],
				[["virtue:shaurya>=80"], "end_shaurya"],
				[["virtue:dharma<35"], "end_low"],
				[["virtue:satya<35"], "end_low"],
				[["virtue:karuna<35"], "end_low"],
				[["virtue:shaurya<35"], "end_low"],
				[null, "end_plain"],
			],
		),
		"end_dharma": D.line(
			"In the years of his rule nobody will speak of Rama without speaking of duty. When the Ramarajya is told, it is told "
				+ "as the age of a king who never once chose himself.",
			"",
			"Valmiki",
			["flag:ending=dharma", "quest_advance:q_yuddha_kanda:coronation", "grantha:ending"],
		),
		"end_satya": D.line(
			"Rama's word becomes the thing the whole kingdom relies on. A promise made in Ayodhya is believed in Lanka. That is "
				+ "how the age is remembered.",
			"",
			"Valmiki",
			["flag:ending=satya", "quest_advance:q_yuddha_kanda:coronation", "grantha:ending"],
		),
		"end_karuna": D.line(
			"It is said that in Rama's reign nobody went hungry and nobody was turned away from the gate. They remember him not "
				+ "for the war, but for who he sat down with after it.",
			"",
			"Valmiki",
			["flag:ending=karuna", "quest_advance:q_yuddha_kanda:coronation", "grantha:ending"],
		),
		"end_shaurya": D.line(
			"The rakshasas do not return. The borders hold. Rama's bow hangs in the hall, and nobody tests it.", "", "Valmiki",
			["flag:ending=shaurya", "quest_advance:q_yuddha_kanda:coronation", "grantha:ending"]
		),
		"end_low": D.line(
			"Rama rules well, and the people are glad of him. But some nights he sits alone with what he left undone, and the "
				+ "lamps burn late in the palace of Ayodhya.",
			"",
			"Valmiki",
			["flag:ending=shadow", "quest_advance:q_yuddha_kanda:coronation", "grantha:ending"],
		),
		"end_plain": D.line(
			"Rama rules for many years. The people say the kingdom is well, and they mean it. The exile is over, and the road "
				+ "behind him has become a story.",
			"",
			"Valmiki",
			["flag:ending=plain", "quest_advance:q_yuddha_kanda:coronation", "grantha:ending"],
		),
	}
