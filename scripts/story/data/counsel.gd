class_name StoryCounsel
extends RefCounted
## The sages who can be asked for counsel (Vasishtha, Anasuya, Agastya, Shabari,
## Sutikshna), and the short scenes that close the older village quests and the pilgrim
## errands with a choice of their own.

const D = preload("res://scripts/story/story_dsl.gd")


static func trees() -> Dictionary:
	var out: Dictionary = {
		"vasishtha": _vasishtha(),
		"anasuya": _anasuya(),
		"shabari": _shabari(),
		"sutikshna": _sutikshna(),
		"agastya": _agastya(),
	}
	out.merge(_errand_scenes())
	out.merge(_village_scenes())
	return out


static func _vasishtha() -> Dictionary:
	return {
		"speaker": "Sage Vasishtha",
		"entries": [{"node": "va_low", "condition": ["virtue:dharma<35", "!flag:done_q_guard_rite"]}, {"node": "va_hub"}],
		"nodes": {
			"va_low": D.line(
				"I am the priest of the house of Ikshvaku, and I do not give counsel on duty to a man who is careless of his own. Guard "
					+ "a rite for the sages of Dandaka, and come back.",
				"",
			),
			"va_hub": D.ask(
				["Ask what you wish, Rama.", "A king's counsellor has more questions than answers. Sit."],
				[
					D.opt("What is a king's duty?", "va_king"),
					D.opt("Teach me what you taught my fathers.", "va_boon", null, "!flag:va_boon_given", "virtue:dharma>=65"),
					D.opt("Peace to you, Maharshi.", ""),
				],
			),
			"va_king": D.line(
				"A king keeps his word, and protects those who cannot protect themselves, and judges without favour. All the rest is "
					+ "ornament. If he cannot do those three, the crown is only a hat.",
				"va_hub",
				"",
				["grantha:duty_of_king"],
			),
			"va_boon": D.line(
				"There are only three things. Say what is true. Hold to what you have said. Be gentle with what you cannot change. Carry "
					+ "them as you would carry a bow, and you will not tire so easily.",
				"va_hub",
				"",
				["boon:max_health:10", "flag:va_boon_given=true"],
			),
		},
	}


static func _anasuya() -> Dictionary:
	return {
		"speaker": "Anasuya",
		"entries": [{"node": "an_low", "condition": ["virtue:karuna<35", "!flag:done_q_forest_day"]}, {"node": "an_hub"}],
		"nodes": {
			"an_low": D.line(
				"I give what I have to those who have fed others. Go and live off the forest for a day, and bring the food home to those "
					+ "who wait for you. Then come back.",
				"",
				"",
				["quest_start:q_forest_day"],
			),
			"an_hub": D.ask(
				["Come in out of the sun, child.", "Sita has told me of you. Sit."],
				[
					D.opt("How does one stay steady in hardship?", "an_steady"),
					D.opt("Tell me about the gift you gave Sita.", "an_gift"),
					D.opt("Teach me to care for the sick.", "an_salve", null, "!flag:an_salve_given", "virtue:karuna>=65"),
					D.opt("Peace to you, mother.", ""),
				],
			),
			"an_steady": D.line(
				"By doing the next small thing well. Nobody keeps a vow through a whole life. People keep it through this hour, and then "
					+ "the next.",
				"an_hub",
				"",
				["grantha:constancy"],
			),
			"an_gift": D.line(
				"A garland, garments and an ointment that will not fade, for the forest. I gave them to her because she had given up "
					+ "everything else.",
				"an_hub",
				"",
				["grantha:anasuya"],
			),
			"an_salve": D.line(
				"Turmeric, neem, and patience. The patience is the part that is hard to carry. Take these two.", "an_hub", "",
				["give:healing_salve:2", "flag:an_salve_given=true"]
			),
		},
	}


static func _shabari() -> Dictionary:
	return {
		"speaker": "Shabari",
		"entries": [{"node": "sh_hub"}],
		"nodes": {
			"sh_hub": D.ask(
				["I have been waiting for you for so long, I forget that you are really here.", "Come and sit. I have fruit."],
				[
					D.opt("Why do you serve without asking for anything in return?", "sh_service"),
					D.opt("Tell me about Matanga, your teacher.", "sh_matanga"),
					D.opt("What did the waiting teach you?", "sh_wait", null, "!flag:sh_wait_given", "virtue:satya>=65"),
					D.opt("Peace to you, mother.", ""),
				],
			),
			"sh_service": D.line(
				"When the work is for its own sake, nothing can be taken from it. The one who works for a reward is always afraid of "
					+ "losing it.",
				"sh_hub",
				"",
				["grantha:non_attachment"],
			),
			"sh_matanga": D.line(
				"He was a sage who lived and died in this forest. His disciples have all gone to him. I stayed behind, because he told "
					+ "me you would come.",
				"sh_hub",
				"",
				["grantha:matanga"],
			),
			"sh_wait": D.line(
				"That the waiting was never wasted. Take some fruit, from the last of what I have gathered.", "sh_hub", "",
				["give:shabari_berries:1", "flag:sh_wait_given=true"]
			),
		},
	}


static func _sutikshna() -> Dictionary:
	return {
		"speaker": "Sutikshna",
		"entries": [
			{"node": "su_report", "condition": ["live:q_guard_rite:report", "count:done_q_guard_rite<%d" % StoryFreeplay.PAID_RUNS]},
			{"node": "su_report_plain", "condition": "live:q_guard_rite:report"},
			{"node": "su_hub"},
		],
		"nodes": {
			"su_hub": D.ask(
				["The rite goes on only while nobody interrupts it.", "You are the one Sharabhanga's disciples told us of."],
				[
					D.opt("Let me guard the next rite.", "su_offer", null, "!quest:q_guard_rite:active"),
					D.opt("I have not yet finished what you asked.", "", null, "quest:q_guard_rite:active"),
					D.opt("Peace to you, Maharshi.", ""),
				],
			),
			"su_offer": D.line(
				"Rakshasas have made a camp at Janasthana again, and the smoke of their fires reaches us. Drive them out, and the rite "
					+ "can be held.",
				"",
				"",
				["quest_start:q_guard_rite", "grantha:rite_guard"],
			),
			"su_report": D.line(
				"The smoke is rising straight. You promised the sages of Dandaka your protection, and you have kept it. Thank you.", "", "",
				["virtue:dharma:+2", "virtue:shaurya:+1", "quest_advance:q_guard_rite:report"]
			),
			"su_report_plain": D.line(
				"The smoke is rising straight again. The sages are safe for another season. Thank you.", "", "",
				["quest_advance:q_guard_rite:report"]
			),
		},
	}


static func _agastya() -> Dictionary:
	return {
		"entries": [{"node": "ag_ends", "condition": ["quest:q_aranya_kanda:complete", "!seen:ag_ends"]}],
		"nodes": {
			"ag_ends": D.line(
				"A life has four ends: dharma, which is duty. Artha, which is what a household needs to live. Kama, which is delight. "
					+ "And moksha, which is release. Pursue the first and the others will fall into order.",
				"",
				"Maharshi Agastya",
				["grantha:four_ends"],
			),
		},
	}


# ===========================================================================
static func _errand_scenes() -> Dictionary:
	return {
		"sc_free_water": _sc_free_water(),
		"sc_free_fish": _sc_free_fish(),
		"sc_free_boundary": _sc_free_boundary(),
	}


static func _sc_free_water() -> Dictionary:
	return {
		"speaker": "Traveller",
		"place": "The paddy road",
		"entries": ["w1"],
		"nodes": {
			"w1": D.line(
				"A traveller sits by the paddy road, grey with dust, with a staff across his knees. His waterskin is empty. He looks "
					+ "at the jar in your hands, and then at the ground.",
				"w2",
				"Valmiki",
			),
			"w2": D.ask(
				"He says he has nothing to give you in return, only his thanks.",
				[
					D.pick(
						"free_water",
						"give",
						"Give him the whole jar, and tell him it is from the village. Ask for no thanks.",
						"w_give",
						["virtue:karuna:+3", "virtue:dharma:+1"],
						D.spirit(
							"A guest at the roadside",
							"Valmiki tells no such errand. The answer closest to his Rama's conduct is to give freely and ask nothing."
						),
					),
					D.pick(
						"free_water", "news",
						"Give him the jar, and ask what he has seen on the road. He may know something worth knowing.", "w_news",
						["virtue:satya:+2", "virtue:dharma:+1"]
					),
					D.pick(
						"free_water", "half", "Pour him half, and keep half for the next traveller who comes by. The jar has to last.",
						"w_half", ["virtue:dharma:+2", "virtue:karuna:+1"]
					),
				],
				"Rama",
			),
			"w_give": D.line(
				"He drinks, and his shoulders drop. He tells you there will be rain by evening.", "", "Valmiki",
				["quest_advance:q_errand_jars:go"]
			),
			"w_news": D.line(
				"He drinks, and tells you the road to the south is quiet, and that rakshasa tracks were seen near the ruins.", "",
				"Valmiki", ["quest_advance:q_errand_jars:go"]
			),
			"w_half": D.line(
				"He drinks, and thanks you, and leaves the second half where it is.", "", "Valmiki", ["quest_advance:q_errand_jars:go"]
			),
		},
	}


static func _sc_free_fish() -> Dictionary:
	return {
		"speaker": "The boy",
		"place": "The crossing",
		"entries": ["f1"],
		"nodes": {
			"f1": D.line(
				"A thin boy waits at the crossing with his mother's cooking pot. When you give him Kevat's fish, he looks at his "
					+ "feet, and tells you he took one from a net yesterday.",
				"f2",
				"Valmiki",
			),
			"f2": D.ask(
				"He is not sorry, and he is ashamed of not being sorry.",
				[
					D.pick(
						"free_fish",
						"pay",
						"Tell him the fish were meant for him, and that I will answer for the one he took. Ask him to ask next time.",
						"f_pay",
						["virtue:karuna:+2", "virtue:satya:+2"],
						D.spirit(
							"The boy at the crossing",
							"Valmiki tells no such errand. The answer closest to his Rama's conduct is to make the wrong right "
								+ "without shaming the child.",
						),
					),
					D.pick(
						"free_fish", "scold",
						"Tell him that taking what is not yours is wrong, even when you are hungry, and make him return it.", "f_scold",
						["virtue:dharma:+2", "virtue:karuna:-2"]
					),
					D.pick(
						"free_fish", "silent", "Say nothing about it. Give him the fish, and let him carry it on his own.", "f_silent",
						["virtue:karuna:+2", "virtue:satya:-2"]
					),
				],
				"Rama",
			),
			"f_pay": D.line(
				"He nods once, quickly. His mother, behind the reeds, is crying.", "", "Valmiki", ["quest_advance:q_errand_nets:go"]
			),
			"f_scold": D.line(
				"He takes the fish back to the boatman, and returns an hour later with empty hands and a straight back.", "", "Valmiki",
				["quest_advance:q_errand_nets:go"]
			),
			"f_silent": D.line(
				"He carries the pot away. You do not know whether it was the right thing.", "", "Valmiki",
				["quest_advance:q_errand_nets:go"]
			),
		},
	}


static func _sc_free_boundary() -> Dictionary:
	return {
		"speaker": "Halin",
		"place": "The paddy fields",
		"entries": ["b1"],
		"nodes": {
			"b1": D.line(
				"Two farmers stand on either side of a stone, shouting. One says the stone was moved in the dry season. The other "
					+ "says it has always stood here. Both are tired, and both have a wife at home.",
				"b2",
				"Valmiki",
			),
			"b2": D.ask(
				"They look at you. Neither will give way, and both will accept your word.",
				[
					D.pick(
						"free_boundary",
						"marks",
						"Ask each to show where his father sowed. Judge by the old marks of the field, and not by who shouts louder.",
						"b_marks",
						["virtue:dharma:+2", "virtue:satya:+2"],
						D.spirit(
							"The boundary stone",
							"Valmiki tells no such errand. The answer closest to his Rama's conduct is to judge without favour, by "
								+ "what is true.",
						),
					),
					D.pick(
						"free_boundary", "split",
						"Divide the strip evenly between them, and have them set the stone in the middle together.", "b_split",
						["virtue:karuna:+2", "virtue:satya:-1"]
					),
					D.pick(
						"free_boundary", "poor", "Rule for the poorer man. He has less to lose elsewhere.", "b_poor",
						["virtue:karuna:+3", "virtue:dharma:-3"]
					),
				],
				"Rama",
			),
			"b_marks": D.line(
				"The marks are older than either of them. One man's furrows run past the stone. He goes red, and apologises.", "",
				"Valmiki", ["quest_advance:q_errand_boundary:go"]
			),
			"b_split": D.line(
				"They both grumble. They set the stone together, and by evening are sharing a pipe.", "", "Valmiki",
				["quest_advance:q_errand_boundary:go"]
			),
			"b_poor": D.line(
				"The richer man says nothing. The poorer man looks at you as if you had given him a gift, and he will carry it as a "
					+ "debt.",
				"",
				"Valmiki",
				["quest_advance:q_errand_boundary:go"],
			),
		},
	}


static func _village_scenes() -> Dictionary:
	return {
		"sc_free_goat": _sc_free_goat(),
		"sc_free_shrine": _sc_free_shrine(),
		"sc_free_wild": _sc_free_wild(),
	}


static func _sc_free_goat() -> Dictionary:
	return {
		"speaker": "Gopa",
		"place": "Panchavati",
		"entries": ["g1"],
		"nodes": {
			"g1": D.line(
				"Gopa the herder presses a bundle of arrows into your hands. It is most of what he has put aside, and he will hear "
					+ "no argument.",
				"g2",
				"Valmiki",
			),
			"g2": D.ask(
				"Two of his neighbours also lost goats this season. They have said nothing.",
				[
					D.pick(
						"free_goat",
						"share",
						"Take half, and ask Gopa to send the other half to the neighbours who lost goats too.",
						"g_share",
						["virtue:karuna:+2", "virtue:dharma:+1"],
						D.spirit(
							"Gopa's thanks",
							"Valmiki tells no such errand. The answer closest to his Rama's conduct is to take only what is needed "
								+ "and see that the loss is shared.",
						),
					),
					D.pick(
						"free_goat", "take", "Take it all. He means it, and it would insult him to refuse.", "g_take",
						["virtue:satya:+1", "virtue:dharma:+1"]
					),
					D.pick(
						"free_goat", "refuse", "Refuse it. A herder who has lost two goats cannot afford to give arrows away.",
						"g_refuse", ["virtue:karuna:+2", "virtue:shaurya:-1"]
					),
				],
				"Rama",
			),
			"g_share": D.line("Gopa is quiet, then nods. By evening the neighbours have their share.", "", "Valmiki"),
			"g_take": D.line(
				"Gopa beams. You hold a good bundle of arrows, and a debt you will think about.", "", "Valmiki", ["give:arrow_bundle:1"]
			),
			"g_refuse": D.line("Gopa tucks the bundle under his arm, and watches you walk away with a different look.", "", "Valmiki"),
		},
	}


static func _sc_free_shrine() -> Dictionary:
	return {
		"speaker": "Rishi Vamadeva",
		"place": "The shrine on the knoll",
		"entries": ["s1"],
		"nodes": {
			"s1": D.line(
				"The chaitya's bell is hung, and its three lamps burn. The old hermit stands in the forecourt, and asks who should "
					+ "keep them lit when he is gone.",
				"s2",
				"Valmiki",
			),
			"s2": D.ask(
				"It is a small question. It is also the only one that matters here.",
				[
					D.pick(
						"free_shrine",
						"children",
						"Teach the village children to light the lamps and ring the bell, a few at a time, so that it is never one "
							+ "person's duty.",
						"s_children",
						["virtue:dharma:+2", "virtue:karuna:+2"],
						D.spirit(
							"The chaitya's keeper",
							"Valmiki tells no such errand. The answer closest to his Rama's conduct is to make duty something the "
								+ "whole village carries.",
						),
					),
					D.pick(
						"free_shrine", "hermit", "Leave it to the hermit for now. He has kept it alone for years.", "s_hermit",
						["virtue:satya:+1"]
					),
					D.pick(
						"free_shrine", "bell",
						"Ring the bell yourself every evening for a month, and then ask the village to take it up.", "s_bell",
						["virtue:dharma:+2", "virtue:shaurya:+1"]
					),
				],
				"Rama",
			),
			"s_children": D.line("The old man smiles. The first lesson is next morning.", "", "Valmiki"),
			"s_hermit": D.line("The old man bows. He asks for nothing more.", "", "Valmiki"),
			"s_bell": D.line(
				"You ring the bell every evening. By the third week, the children have begun to wait for it.", "", "Valmiki"
			),
		},
	}


static func _sc_free_wild() -> Dictionary:
	return {
		"speaker": "The grove",
		"place": "The hidden grove",
		"entries": ["g1"],
		"nodes": {
			"g1": D.line(
				"Beside the water of the hidden grove lies a seed that has not dried in a hundred years. It is yours to take, and "
					+ "nobody will ever know if you do not.",
				"g2",
				"Valmiki",
			),
			"g2": D.ask(
				"The birds have gone quiet. It is a small decision, and it feels larger.",
				[
					D.pick(
						"free_grove",
						"plant",
						"Take it home and plant it in the village square, where everyone can sit under it.",
						"g_plant",
						["virtue:karuna:+2", "virtue:dharma:+1"],
						D.spirit(
							"The seed of the grove",
							"Valmiki tells no such errand. The answer closest to his Rama's conduct is to take what is freely given "
								+ "and make it common.",
						),
					),
					D.pick("free_grove", "keep", "Carry it with you, as a reminder of the way back.", "g_keep", ["virtue:satya:+1"]),
					D.pick(
						"free_grove", "leave", "Leave it where it is. Some places are better with nothing taken from them.", "g_leave",
						["virtue:dharma:+2", "virtue:karuna:+1"]
					),
				],
				"Rama",
			),
			"g_plant": D.line(
				"The seed goes into the ground in the square. Nobody remembers who planted it, which is how you wanted it.", "",
				"Valmiki"
			),
			"g_keep": D.line("The seed sits in your belt, warm and heavy.", "", "Valmiki"),
			"g_leave": D.line("The water settles. You turn back towards the village, and the grove closes behind you.", "", "Valmiki"),
		},
	}
