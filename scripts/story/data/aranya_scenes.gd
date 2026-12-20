class_name StoryAranyaScenes
extends RefCounted
## The later scenes of the Aranya Kanda.

const D = preload("res://scripts/story/story_dsl.gd")
const HEARTH := Vector2(-120.0, 44.0)
const SAGES_AT := Vector2(-176.0, 20.0)
const JANASTHANA := Vector2(-196.0, -34.0)
const DEER_AT := Vector2(-208.0, 18.0)


static func scenes() -> Dictionary:
	return {
		"sc_aran_deer": _sc_aran_deer(),
		"sc_aran_return": _sc_aran_return(),
		"sc_aran_jatayu": _sc_aran_jatayu(),
		"sc_aran_shabari": _sc_aran_shabari(),
	}


static func _sc_aran_deer() -> Dictionary:
	return {
		"speaker": "Sita",
		"place": "Panchavati",
		"entries": ["d1"],
		"nodes": {
			"d1": D.line(
				"Khara's fourteen thousand are dead, and the forest is quiet. One morning a deer comes to the edge of the clearing, "
					+ "with silver spots and horns of gem. Its coat is gold.",
				"d2",
				"Valmiki",
			),
			"d2": D.line("Rama, look! Bring it to me, alive or dead. I will keep the skin when we go home.", "d3", "Sita"),
			"d3": D.line(
				"Brother, it is a trick. Such a deer does not walk in this forest. It must be Maricha, in a shape of his making. Do "
					+ "not go.",
				"d4",
				"Lakshmana",
			),
			"d4": D.ask(
				"Sita wants the deer. Lakshmana says it is a trap. Rama has to decide.",
				[
					D.pick(
						"aran_deer",
						"guard",
						"If it is a rakshasa, I will kill it. If it is a deer, we have the skin. Lakshmana, guard Sita. Do not leave "
							+ "her for any sound you hear.",
						"d_guard",
						["virtue:dharma:+2", "virtue:shaurya:+2", "bond:lakshmana:+2"],
						D.canon(
							"The golden deer",
							"Rama went after the deer despite Lakshmana's warning that it was a trick, and told Lakshmana to guard "
								+ "Sita and not leave her.",
							"Aranya Kanda",
						),
					),
					D.pick(
						"aran_deer", "signal",
						"I will go. If I am not back by dusk, take Sita to Jatayu and send word south. Lakshmana, watch the east path.",
						"d_signal", ["virtue:satya:+2", "bond:lakshmana:+3"]
					),
					D.pick(
						"aran_deer", "quick",
						"I will be back before it is dark. Sita, do not worry, and Lakshmana, you are right to doubt it.", "d_quick",
						["virtue:karuna:+2", "bond:sita:+3"]
					),
				],
				"Rama",
			),
			"d_guard": D.line("Lakshmana: I will not move from her side, Arya.", "d_end", "Lakshmana"),
			"d_signal": D.line("Lakshmana: Dusk. I will count the shadows.", "d_end", "Lakshmana"),
			"d_quick": D.line("Lakshmana: Be careful. I do not like it.", "d_end", "Lakshmana"),
			"d_end": D.line(
				"Rama takes his bow and goes after the deer, and the deer goes deeper into the forest.", "", "Valmiki",
				["quest_advance:q_aranya_kanda:deer", "grantha:maricha_deer"]
			),
		},
	}


static func _sc_aran_return() -> Dictionary:
	return {
		"speaker": "Lakshmana",
		"place": "Dandaka forest",
		"entries": ["r1"],
		"nodes": {
			"r1": D.line(
				"Maricha is dead, and his last cry came in Rama's own voice: 'Ha Sita! Ha Lakshmana!' Rama runs back through the "
					+ "trees. On the path he meets Lakshmana, alone.",
				"r2",
				"Valmiki",
			),
			"r2": D.line("Why have you left her? Where is Sita?", "r3", "Rama"),
			"r3": D.line(
				"She heard the cry and begged me to run to you. I told her it was Maricha. She called me names I cannot say. She "
					+ "said I wished you dead. I could not bear it. I blessed her and said that I feared we would not meet again, and "
					+ "left. Arya, forgive me.",
				"r4",
				"Lakshmana",
			),
			"r4": D.ask(
				"Rama can hear his brother's breath. The hut is a long way off.",
				[
					D.pick(
						"aran_return",
						"rebuke",
						"You were wrong to leave her, Lakshmana. Her anger gave you no right. Come. We must run.",
						"r_rebuke",
						["virtue:dharma:+2", "virtue:satya:+2", "bond:lakshmana:-3"],
						D.canon(
							"Lakshmana returns",
							"Rama met Lakshmana on the way back and rebuked him for leaving Sita, though he understood that her "
								+ "harsh words had driven him.",
							"Aranya Kanda",
						),
					),
					D.pick(
						"aran_return", "gentle", "It is my fault more than yours. I should not have gone. Come, we run.", "r_gentle",
						["virtue:karuna:+3", "bond:lakshmana:+5"]
					),
					D.pick("aran_return", "silent", "Say nothing more. Run.", "r_silent", ["virtue:shaurya:+2"]),
				],
				"Rama",
			),
			"r_rebuke": D.line("Lakshmana bows his head and runs behind him.", "r_end", "Valmiki"),
			"r_gentle": D.line("Lakshmana looks up, and for a moment cannot speak.", "r_end", "Valmiki"),
			"r_silent": D.line("They run. Neither of them speaks.", "r_end", "Valmiki"),
			"r_end": D.line(
				"The hut is empty. The ashes of the fire are cold, and the leaves are scattered. Sita is gone. Ravana, in a hermit's "
					+ "dress, has taken her.",
				"",
				"Valmiki",
				["quest_advance:q_aranya_kanda:return", "grantha:ravana"],
			),
		},
	}


static func _sc_aran_jatayu() -> Dictionary:
	return {
		"speaker": "Jatayu",
		"place": "Jatayu's rest",
		"entries": ["j1"],
		"nodes": {
			"j1": D.line(
				"In the forest, a great bird lies on the ground with his wings cut. It is Jatayu. He lifts his head to Rama.", "j2",
				"Valmiki"
			),
			"j2": D.line(
				"Ravana took her. I fought him as long as I could. He cut my wings. He took her south. Rama, go south. Do not mourn "
					+ "me.",
				"j3",
			),
			"j3": D.line(
				"Jatayu dies with his eyes on Rama. Rama and Lakshmana build the pyre and perform the rites for him as for a father.",
				"", "Valmiki", ["quest_advance:q_aranya_kanda:jatayu", "grantha:jatayu"]
			),
		},
	}


static func _sc_aran_shabari() -> Dictionary:
	return {
		"speaker": "Shabari",
		"place": "Pampa",
		"entries": ["k1"],
		"nodes": {
			"k1": D.line(
				"In the south a headless creature with long arms seizes both brothers. They cut off his arms, and he is Kabandha, a "
					+ "gandharva cursed to this shape. He asks to be burned. As the fire takes him, he tells them: go to Pampa and Sugriva "
					+ "at Rishyamukha.",
				"k2",
				"Valmiki",
				["grantha:kabandha"],
			),
			"k2": D.line(
				"At Pampa they find the ashrama of Matanga. An old woman has been waiting there all her life. Her name is Shabari. "
					+ "She bows to them and brings the fruit and roots she has gathered for them.",
				"k3",
				"Valmiki",
			),
			"k3": D.ask(
				"The fruit is plain forest fruit. She holds it out with both hands.",
				[
					D.pick(
						"aran_shabari",
						"accept",
						"Mother, I accept what you have gathered. It is the best meal we have been given.",
						"k_accept",
						["virtue:karuna:+3", "virtue:satya:+1"],
						D.canon(
							"Shabari",
							"Shabari, a disciple of Matanga, offered Rama fruit and roots she had gathered. She showed him Matanga's "
								+ "ashrama and then entered the fire.",
							"Aranya Kanda",
						),
					),
					D.pick(
						"aran_shabari", "ask", "Tell us first about your teachers, and about this place. We will eat after.", "k_ask",
						["virtue:dharma:+2", "virtue:satya:+2"]
					),
					D.pick(
						"aran_shabari", "rest",
						"Mother, you have carried too much for too long. Sit down. We will gather for ourselves tonight.", "k_rest",
						["virtue:karuna:+4", "virtue:dharma:-2"]
					),
				],
				"Rama",
			),
			"k_accept": D.line(
				"She watches Rama take the fruit, and smiles. Her whole life has been for this day.", "k_end", "Valmiki"
			),
			"k_ask": D.line(
				"She tells them of Matanga and his disciples, who lived and died in this forest. When she has finished, she gives "
					+ "them the fruit.",
				"k_end",
				"Valmiki",
			),
			"k_rest": D.line(
				"She will not sit. She says she has waited too long for the service. In the end Rama takes the fruit from her hands.",
				"k_end", "Valmiki"
			),
			"k_end": D.line(
				"When they have eaten, Shabari enters the fire and goes to the world of her teachers. Rama and Lakshmana go on to "
					+ "Pampa.",
				"",
				"Valmiki",
				["quest_advance:q_aranya_kanda:shabari", "grantha:shabari"],
			),
		},
	}
