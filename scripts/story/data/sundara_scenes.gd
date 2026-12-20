class_name StorySundaraScenes
extends RefCounted
## The last scenes of the Sundara Kanda: the court of Ravana, the fire, and Hanuman's return.

const D = preload("res://scripts/story/story_dsl.gd")
const MAHENDRA := Vector2(96.0, -150.0)
const SHORE := Vector2(-34.0, 8.0)
const RISHYA := Vector2(-280.0, 90.0)


static func scenes() -> Dictionary:
	return {
		"sc_sund_grove": _sc_sund_grove(),
		"sc_sund_court": _sc_sund_court(),
		"sc_sund_fire": _sc_sund_fire(),
	}


static func _sc_sund_grove() -> Dictionary:
	return {
		"speaker": "Hanuman",
		"place": "Lanka",
		"entries": ["g1"],
		"nodes": {
			"g1": D.line(
				"I had what I came for. But I wanted to see Ravana's strength, and I wanted him to see mine.", "g2", "Hanuman"
			),
			"g2": D.ask(
				"The grove is quiet. The rakshasis sleep.",
				[
					D.pick(
						"sund_grove",
						"break",
						"Break the grove, trees and gate and all, until Ravana sends someone to stop me. Then I will see what he has.",
						"g_break",
						["virtue:shaurya:+5", "virtue:satya:+2"],
						D.canon(
							"The grove",
							"Hanuman broke the Ashoka grove on purpose, to draw Ravana's attention and learn his strength. "
								+ "Akshakumara was killed, and Indrajit bound Hanuman with the Brahmastra.",
							"Sundara Kanda",
						),
					),
					D.pick(
						"sund_grove", "posts", "Break only the guard posts and the gate. The trees did nothing wrong.", "g_posts",
						["virtue:karuna:+4", "virtue:shaurya:+2"]
					),
					D.pick(
						"sund_grove", "leave", "Leave quietly. I have what I came for. Why take any more risk?", "g_leave",
						["virtue:dharma:+2", "virtue:shaurya:-3"]
					),
				],
				"Hanuman",
			),
			"g_break": D.line(
				"I broke it. Guards came, and I killed them. Ravana sent his son Akshakumara, and I killed him too.", "g_end", "Hanuman"
			),
			"g_posts": D.line(
				"I broke the posts, and the gate. The guards came, and I killed them. Ravana sent his son Akshakumara, and I killed "
					+ "him too.",
				"g_end",
				"Hanuman",
			),
			"g_leave": D.line(
				"I turned to go. The guards had seen me by then. They came, and I killed them. Ravana sent his son Akshakumara, and "
					+ "I killed him too.",
				"g_end",
				"Hanuman",
			),
			"g_end": D.line(
				"Then Indrajit came, and shot me with the weapon of Brahma. I knew it, and I let it bind me, because I owed it "
					+ "respect. They dragged me to Ravana's court.",
				"",
				"Hanuman",
				["quest_advance:q_sundara_kanda:grove", "grantha:indrajit"],
			),
		},
	}


static func _sc_sund_court() -> Dictionary:
	return {
		"speaker": "Hanuman",
		"place": "Ravana's court",
		"entries": ["c1"],
		"nodes": {
			"c1": D.line(
				"Ravana sat on a throne of gold with ten heads. He asked who I was. I said: I am Rama's messenger.", "c2", "Hanuman"
			),
			"c2": D.ask(
				"The court is silent. You can say whatever you like, and he will not forget it.",
				[
					D.pick(
						"sund_counsel",
						"counsel",
						"Give back Sita, and make peace with Rama. He is not a man you can defeat, and I am telling you for your own "
							+ "sake.",
						"c_counsel",
						["virtue:dharma:+5", "virtue:satya:+3"],
						D.canon(
							"Ravana's court",
							"Hanuman told Ravana to return Sita and make peace with Rama. Ravana ordered his death, and Vibhishana "
								+ "reminded him that an envoy cannot be killed.",
							"Sundara Kanda",
						),
					),
					D.pick(
						"sund_counsel", "threat",
						"Rama will come with an army and burn your city to the ground. Give her back while you have a city.",
						"c_threat", ["virtue:shaurya:+5", "virtue:dharma:-2"]
					),
					D.pick(
						"sund_counsel", "silent", "Say nothing more. He has heard what I came to say. Let him decide.", "c_silent",
						["virtue:satya:+2", "virtue:karuna:+2"]
					),
				],
				"Hanuman",
			),
			"c_counsel": D.line(
				"Ravana laughed, and ordered my death. Vibhishana, his younger brother, rose and said: you cannot kill a messenger.",
				"c_end", "Hanuman"
			),
			"c_threat": D.line(
				"Ravana's face darkened, and he ordered my death. Vibhishana, his younger brother, rose and said: you cannot kill a "
					+ "messenger.",
				"c_end",
				"Hanuman",
			),
			"c_silent": D.line(
				"Ravana was angry that I would not answer, and ordered my death. Vibhishana, his younger brother, rose and said: you "
					+ "cannot kill a messenger.",
				"c_end",
				"Hanuman",
			),
			"c_end": D.line(
				"Ravana said: then burn his tail. They wrapped it in cloth and oil, and set it alight.", "", "Hanuman",
				["quest_advance:q_sundara_kanda:court", "grantha:vibhishana"]
			),
		},
	}


static func _sc_sund_fire() -> Dictionary:
	return {
		"speaker": "Hanuman",
		"place": "Mahendra",
		"entries": ["f1"],
		"nodes": {
			"f1": D.line(
				"I made myself small, and slipped from the ropes. Then I jumped from roof to roof with my tail aflame, and lit the "
					+ "whole city. The only house I did not touch was Vibhishana's.",
				"f2",
				"Hanuman",
			),
			"f2": D.line(
				"When the fire died, I thought: what if Sita was in the grove, and the fire reached her? I almost fell from the "
					+ "roof. Then I went to see, and she was safe, under the tree, unburned. I bowed to her, and leapt back across the sea.",
				"f3",
				"Hanuman",
			),
			"f3": D.line(
				"The vanaras shouted when I landed. Jambavan embraced me. I have told you all of it, my lord. Here is her jewel.", "",
				"Hanuman", ["quest_advance:q_sundara_kanda:fire"]
			),
		},
	}
