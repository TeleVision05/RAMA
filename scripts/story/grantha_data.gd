class_name GranthaData
extends RefCounted
## The Grantha: short entries the player opens by meeting people, reaching places and
## hearing teachings. An entry is `{kind, name, text}`; kind is "person", "place" or "deed"
## (a deed is something done or taught). Plain language, as Valmiki tells it, no later
## retellings.

const KIND_ORDER: Array = ["person", "place", "deed"]
const KIND_LABEL := {"person": "People", "place": "Places", "deed": "Deeds and teachings"}


static func entry(id: String) -> Dictionary:
	return ENTRIES.get(id, {})


static func has(id: String) -> bool:
	return ENTRIES.has(id)


static func ids_of_kind(kind: String) -> Array:
	var out: Array = []
	for id in ENTRIES:
		if String(ENTRIES[id]["kind"]) == kind:
			out.append(id)
	return out


const ENTRIES := {
	"vishvamitra": {
		"kind": "person",
		"name": "Vishvamitra",
		"text": "Born a king, he became a sage by long austerity. He asks Dasharatha for Rama to guard his sacrifice, and teaches the "
			+ "princes the great weapons.",
	},
	"dasharatha": {
		"kind": "person",
		"name": "Dasharatha",
		"text": "King of Kosala, Rama's father. Bound by a promise he gave Kaikeyi, he cannot refuse her, and he dies of grief after the "
			+ "exile.",
	},
	"kaikeyi": {
		"kind": "person",
		"name": "Kaikeyi",
		"text": "Dasharatha's queen and Bharata's mother. Urged on by Manthara, she asks the king to keep two old boons: exile for Rama, "
			+ "and the throne for Bharata.",
	},
	"sita": {
		"kind": "person",
		"name": "Sita",
		"text": "Daughter of Janaka, found in a furrow of the ploughed earth. She chooses to follow Rama into the forest and is carried "
			+ "off to Lanka by Ravana.",
	},
	"bharata": {
		"kind": "person",
		"name": "Bharata",
		"text": "Rama's younger brother. He refuses the throne, follows Rama to Chitrakuta, and rules from Nandigrama in Rama's name, "
			+ "with Rama's sandals on the throne.",
	},
	"guha": {
		"kind": "person",
		"name": "Guha",
		"text": "Chief of the Nishadas at Shringaverapura on the Ganga. He welcomes Rama as a friend and has the boats ready to take him "
			+ "across.",
	},
	"jabali": {
		"kind": "person",
		"name": "Jabali",
		"text": "A brahmin counsellor in the court. At Chitrakuta he argues that duty and the afterlife are empty words and that Rama "
			+ "should take the throne. Rama rejects it.",
	},
	"janaka": {
		"kind": "person",
		"name": "Janaka",
		"text": "King of Mithila, Sita's father. His hall holds the great bow of Shiva, and he promises Sita to whoever can string it.",
	},
	"parashurama": {
		"kind": "person",
		"name": "Parashurama",
		"text": "The sage-warrior with the axe. On the road home from Mithila he challenges Rama to string the bow of Vishnu. Rama "
			+ "strings it, and Parashurama withdraws.",
	},
	"tataka": {
		"kind": "person",
		"name": "Tataka",
		"text": "A yaksha-woman who laid waste to the forest of Malada and Karusha. Vishvamitra asks Rama to put an end to her, and he "
			+ "does.",
	},
	"ahalya": {
		"kind": "person",
		"name": "Ahalya",
		"text": "Gautama's wife. Cursed by her husband to live unseen, with only ashes and air to feed on, until Rama comes. Rama's "
			+ "coming ends the curse.",
	},
	"agastya": {
		"kind": "person",
		"name": "Agastya",
		"text": "The sage of the south. He gives Rama a bow and an inexhaustible quiver, and on the last day of the war teaches him the "
			+ "Aditya Hridaya.",
	},
	"atri": {
		"kind": "person",
		"name": "Atri",
		"text": "A sage of Chitrakuta. His wife Anasuya received Sita and gave her gifts for the forest.",
	},
	"anasuya": {
		"kind": "person",
		"name": "Anasuya",
		"text": "Atri's wife, ancient in austerity. She welcomes Sita, teaches her, and gives her a garland, garments and an ointment "
			+ "that will not fade.",
	},
	"sutikshna": {
		"kind": "person",
		"name": "Sutikshna",
		"text": "A sage of Dandaka who welcomes Rama, and one of those who ask for his protection against the rakshasas.",
	},
	"jatayu": {
		"kind": "person",
		"name": "Jatayu",
		"text": "An aged king of vultures, a friend of Dasharatha. He fights Ravana to save Sita and tells Rama what he saw before he "
			+ "dies. Rama performs his funeral rites.",
	},
	"maricha": {
		"kind": "person",
		"name": "Maricha",
		"text": "A rakshasa who once fled from Rama's arrow. Ravana forces him to take the shape of a golden deer to lure Rama away.",
	},
	"shurpanakha": {
		"kind": "person",
		"name": "Shurpanakha",
		"text": "Ravana's sister. She comes to Panchavati and asks Rama to marry her. When she is refused she attacks Sita, and "
			+ "Lakshmana cuts off her nose and ears.",
	},
	"ravana": {
		"kind": "person",
		"name": "Ravana",
		"text": "King of the rakshasas in Lanka. He carries off Sita from Panchavati and refuses every counsel to return her.",
	},
	"kabandha": {
		"kind": "person",
		"name": "Kabandha",
		"text": "A headless giant who seizes the brothers in the forest. Freed by Rama, he tells them to seek Sugriva.",
	},
	"shabari": {
		"kind": "person",
		"name": "Shabari",
		"text": "A woman ascetic, disciple of Matanga, who has waited at Pampa for Rama. She offers him the fruit she has gathered and "
			+ "sends him to Sugriva.",
	},
	"matanga": {
		"kind": "person",
		"name": "Matanga",
		"text": "A sage whose ashrama stood near Rishyamukha. By his curse, Vali could not enter that region, and so Sugriva took refuge "
			+ "there.",
	},
	"hanuman": {
		"kind": "person",
		"name": "Hanuman",
		"text": "Son of the wind, minister of Sugriva. He meets Rama at Rishyamukha, finds Sita in Lanka, and is the bravest servant of "
			+ "the story.",
	},
	"sugriva": {
		"kind": "person",
		"name": "Sugriva",
		"text": "A vanara king driven out by his brother Vali. He makes a pact of friendship with Rama before fire, and sends the "
			+ "vanaras to search for Sita.",
	},
	"vali": {
		"kind": "person",
		"name": "Vali",
		"text": "Sugriva's elder brother and king of Kishkindha. Rama shoots him from cover. As he dies, Vali challenges the deed, and "
			+ "Rama answers him.",
	},
	"tara_angada": {
		"kind": "person",
		"name": "Tara and Angada",
		"text": "Vali's wife and son. Tara counsels Vali not to fight. Angada, the young prince, later leads the search party south and "
			+ "carries Rama's last message to Ravana.",
	},
	"angada": {
		"kind": "person",
		"name": "Angada",
		"text": "Vali's son, prince of the vanaras. He leads the southern search, and as Rama's envoy offers Ravana one more chance at "
			+ "peace.",
	},
	"sampati": {
		"kind": "person",
		"name": "Sampati",
		"text": "Jatayu's elder brother, wingless since youth. From the shore he sees Lanka, and tells the vanaras where Sita is held.",
	},
	"vibhishana": {
		"kind": "person",
		"name": "Vibhishana",
		"text": "Ravana's younger brother. He tells Ravana to give Sita back, is driven out, and comes to Rama for refuge. Rama makes "
			+ "him king of Lanka after the war.",
	},
	"kumbhakarna": {
		"kind": "person",
		"name": "Kumbhakarna",
		"text": "Ravana's brother, who sleeps for months at a time. He tells Ravana the war is wrong, but fights for him all the same, "
			+ "and falls to Rama.",
	},
	"indrajit": {
		"kind": "person",
		"name": "Indrajit",
		"text": "Ravana's son, who fights unseen from the sky. He binds the brothers with serpent arrows, and is killed by Lakshmana at "
			+ "Nikumbhila.",
	},
	"jayanta": {
		"kind": "person",
		"name": "Jayanta",
		"text": "Indra's son, who in the form of a crow harms Sita. Rama's arrow follows him until he begs forgiveness, and he loses an "
			+ "eye.",
	},
	"hanuman_leap": {
		"kind": "deed",
		"name": "Hanuman's leap",
		"text": "Hanuman crosses the hundred leagues of sea from Mahendra to Lanka. On the way he meets the mountain Mainaka and the "
			+ "nagas' mother Surasa, and passes both.",
	},
	"ayodhya_city": {
		"kind": "place",
		"name": "Ayodhya",
		"text": "The capital of Kosala, on the Sarayu. Rama is to be crowned here, and is sent into exile instead. He returns to it "
			+ "after fourteen years.",
	},
	"siddhashrama": {
		"kind": "place",
		"name": "Siddhashrama",
		"text": "The hermitage where Vishvamitra performs his sacrifice. Rama guards it for six nights against Maricha and Subahu.",
	},
	"chitrakuta": {
		"kind": "place",
		"name": "Chitrakuta",
		"text": "A hill beside the Mandakini where Rama, Sita and Lakshmana first dwell. Bharata finds them here.",
	},
	"dandaka": {
		"kind": "place",
		"name": "Dandaka",
		"text": "A great forest in the south where the sages' ashramas stand, and where the rakshasas trouble them.",
	},
	"panchavati": {
		"kind": "place",
		"name": "Panchavati",
		"text": "A pleasant place by the Godavari, where Lakshmana builds a leaf hut. Rama, Sita and Lakshmana live here until Sita is "
			+ "taken.",
	},
	"rishyamukha": {
		"kind": "place",
		"name": "Rishyamukha",
		"text": "The hill by Lake Pampa where Sugriva hides from Vali. Rama and Lakshmana meet Hanuman here.",
	},
	"ashoka_grove": {
		"kind": "place",
		"name": "The ashoka grove",
		"text": "A garden of Ravana's palace in Lanka where Sita is kept, under the guard of rakshasis.",
	},
	"lanka": {"kind": "place", "name": "Lanka", "text": "Ravana's island city beyond the southern sea, on the peak of Trikuta."},
	"mahendra": {"kind": "place", "name": "Mahendra", "text": "The mountain on the southern shore from which Hanuman leaps to Lanka."},
	"bala_atibala": {
		"kind": "deed",
		"name": "Bala and Atibala",
		"text": "Two knowledges Vishvamitra gives Rama on the bank of the Sarayu. With them, hunger, thirst and weariness do not touch "
			+ "him.",
	},
	"astras": {
		"kind": "deed",
		"name": "The divine weapons",
		"text": "Vishvamitra gives Rama a great number of divine weapons, and the knowledge of calling and withdrawing them.",
	},
	"maricha_deer": {
		"kind": "deed",
		"name": "The golden deer",
		"text": "Sita asks for the golden deer. Rama goes after it, and when it falls, it cries out in his voice. Lakshmana is made to "
			+ "leave Sita, and Ravana comes.",
	},
	"rains": {
		"kind": "deed",
		"name": "The rains at Kishkindha",
		"text": "Rama waits out the monsoon in a cave on Mount Prasravana while Sugriva settles into his kingdom. After the rains "
			+ "Lakshmana comes to remind Sugriva of his promise.",
	},
	"nala_setu": {
		"kind": "deed",
		"name": "The bridge",
		"text": "After three days of fasting on the shore, Rama takes up his bow, and Samudra tells him to have the vanara Nala build a "
			+ "bridge. In five days it is done.",
	},
	"indrajit_war": {
		"kind": "deed",
		"name": "The serpent arrows",
		"text": "Indrajit binds both brothers with arrows that are serpents. Garuda comes, and they are freed.",
	},
	"garuda": {
		"kind": "deed",
		"name": "Garuda",
		"text": "King of birds and enemy of serpents. His coming frees Rama and Lakshmana from Indrajit's serpent arrows.",
	},
	"indrajit_fall": {
		"kind": "deed",
		"name": "Nikumbhila",
		"text": "Lakshmana, with Vibhishana and Hanuman, finds Indrajit at his rite and kills him before he can finish it.",
	},
	"ravana_fall": {
		"kind": "deed",
		"name": "The fall of Ravana",
		"text": "After the Aditya Hridaya, Rama looses the weapon of Brahma. It strikes Ravana in the heart. Vibhishana performs his "
			+ "brother's rites.",
	},
	"aditya_hridaya": {
		"kind": "deed",
		"name": "The Aditya Hridaya",
		"text": "A hymn to the sun that Agastya teaches Rama on the field of battle, when he is weary. Rama recites it three times and "
			+ "takes up his bow.",
	},
	"vibhishana_refuge": {
		"kind": "deed",
		"name": "Vibhishana's refuge",
		"text": "The vanara council doubts him. Rama answers that he would give refuge to anyone who asks, even Ravana himself.",
	},
	"coronation": {
		"kind": "deed",
		"name": "The coronation",
		"text": "Rama returns in the Pushpaka chariot. Bharata gives back the kingdom, Vasishtha anoints Rama, and the exile is over.",
	},
	"ending": {
		"kind": "deed",
		"name": "How the reign is remembered",
		"text": "What the people say of Rama's rule depends on what he held to most firmly in the long road.",
	},
	"rite_guard": {
		"kind": "deed",
		"name": "Guarding the rite",
		"text": "Rama promises the sages of Dandaka that he will protect them from the rakshasas. A sacrifice must be left undisturbed "
			+ "to be complete.",
	},
	"duty_of_king": {
		"kind": "deed",
		"name": "A king's duty",
		"text": "Keep your word, protect those who cannot protect themselves, and judge without favour.",
	},
	"four_ends": {
		"kind": "deed",
		"name": "The four ends of life",
		"text": "Dharma, artha, kama and moksha: duty, livelihood, delight and release. The teachers say to follow the first, and the "
			+ "others fall into place.",
	},
	"constancy": {"kind": "deed", "name": "Constancy", "text": "A vow is kept one hour at a time. It is the next small thing, done well."},
	"non_attachment": {
		"kind": "deed",
		"name": "Work without grasping",
		"text": "To do the work for its own sake is to be free of the fear of losing its reward.",
	},
}
