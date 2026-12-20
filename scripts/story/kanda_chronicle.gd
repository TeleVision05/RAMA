class_name KandaChronicle
extends RefCounted
## The six kandas the game tells, as the journal's Kandas tab lists them. The wording
## follows Valmiki. `epigraph` is a one-line summary of the kanda; `astra` is what Rama
## carries out of it. The telling stops at the coronation: there is no Uttara Kanda.

const ENTRIES: Array = [
	{
		"quest_id": "q_bala_kanda",
		"short": "I. Bala Kanda",
		"title": "I. Bala Kanda: The Bow of Shiva",
		"epigraph": "The young prince leaves home with a sage, and returns with a wife.",
		"astra": "Carried out: the divine weapons of Vishvamitra, and the mantras Bala and Atibala.",
		"lore":
		(
			"Vishvamitra asks Dasharatha for Rama to guard his sacrifice. Rama and Lakshmana go with him, put an end to "
			+ "Tataka, and keep the vigil at Siddhashrama. On the way to Mithila they come to Gautama's empty ashrama, where "
			+ "Ahalya waits, unseen, for Rama. In Janaka's hall Rama strings the bow of Shiva, which is brought in on an "
			+ "eight-wheeled cart, and wins the hand of Sita. On the road home Parashurama meets him."
		),
	},
	{
		"quest_id": "q_ayodhya_kanda",
		"short": "II. Ayodhya Kanda",
		"title": "II. Ayodhya Kanda: The Exile",
		"epigraph": "A promise made long ago comes due, and a kingdom is given up for it.",
		"astra": "Carried out: Bharata's love, and a word that was kept.",
		"lore":
		(
			"On the eve of his coronation, Rama learns that Kaikeyi has asked Dasharatha for the two boons he once gave "
			+ "her: exile for Rama, and the throne for Bharata. Rama goes to the forest, with Sita and Lakshmana beside him. "
			+ "Guha takes them across the Ganga. At Chitrakuta Bharata finds them and begs Rama to return. Rama refuses, "
			+ "and gives Bharata his sandals to keep on the throne."
		),
	},
	{
		"quest_id": "q_aranya_kanda",
		"short": "III. Aranya Kanda",
		"title": "III. Aranya Kanda: The Forest",
		"epigraph": "The sages ask for protection, and Sita is taken.",
		"astra": "Carried out: Agastya's bow and his inexhaustible quiver.",
		"lore":
		(
			"In Dandaka Rama promises the sages his protection. At Panchavati Shurpanakha comes, and Khara's army after "
			+ "her. Maricha takes the shape of a golden deer, and Ravana carries off Sita. Jatayu fights him and tells Rama "
			+ "what he saw. Kabandha points the way to Shabari, who offers Rama the fruit she has gathered."
		),
	},
	{
		"quest_id": "q_kishkindha_kanda",
		"short": "IV. Kishkindha Kanda",
		"title": "IV. Kishkindha Kanda: The Vanaras",
		"epigraph": "Rama finds a friend who has lost a kingdom, and promises to help him.",
		"astra": "Carried out: Sugriva's friendship, and Hanuman's service.",
		"lore":
		(
			"At Rishyamukha Hanuman brings Rama and Lakshmana to Sugriva. They swear friendship before a fire. Rama "
			+ "shoots Vali, and answers Vali's reproach as he dies. Through the rains Rama waits, and when they end the vanaras "
			+ "are sent out in the four directions. Hanuman takes Rama's ring. In the south Sampati tells them where Sita is."
		),
	},
	{
		"quest_id": "q_sundara_kanda",
		"short": "V. Sundara Kanda",
		"title": "V. Sundara Kanda: Hanuman's Leap",
		"epigraph": "One messenger crosses the sea, and finds her.",
		"astra": "Carried out: Sita's crest-jewel, and the knowledge that she lives.",
		"lore":
		(
			"Hanuman leaps from Mahendra across the sea, past Mainaka and Surasa, and enters Lanka. He finds Sita in the "
			+ "ashoka grove, shows her Rama's ring, and takes back her jewel. Caught by Indrajit and brought before Ravana, "
			+ "he gives Ravana the counsel to return her. Lanka burns, and Hanuman returns to tell Rama what he has seen."
		),
	},
	{
		"quest_id": "q_yuddha_kanda",
		"short": "VI. Yuddha Kanda",
		"title": "VI. Yuddha Kanda: The Fall of Ravana",
		"epigraph": "A bridge across the sea, a war, and a homecoming.",
		"astra": "Carried out: the Aditya Hridaya, taught by Agastya on the field of battle.",
		"lore":
		(
			"Vibhishana comes to Rama for refuge. After three days of waiting, the sea shows the way, and Nala builds the "
			+ "bridge. Angada carries a last offer of peace and is refused. In the war Indrajit binds the brothers with serpent "
			+ "arrows and Garuda frees them, Kumbhakarna falls, and Lakshmana kills Indrajit. Agastya teaches Rama the Aditya "
			+ "Hridaya, and Rama brings down Ravana. Sita enters the fire and is vouched for. Rama is crowned in Ayodhya."
		),
	},
]
