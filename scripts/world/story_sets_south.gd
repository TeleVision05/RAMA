class_name StorySetsSouth
extends RefCounted
## Aranya to Yuddha: Shabari's hut, the vanara hill at Rishyamukha, the shore with Nala's
## causeway and the army's camp, and Lanka's ashoka garden and golden pavilion.
## Offsets are in each set's own frame: u toward the open front, v across it.

const LANKA := Vector2(214.0, 178.0)  # the badlands, where the siege is played

var ss: StorySets


func _init(sets: StorySets) -> void:
	ss = sets


func build() -> void:
	_shabari()
	_rishyamukha()
	StorySetsSetu.new(ss).build()
	_lanka()


## Shabari's ashram: one round hut on a swept yard, a basket of the berries she tasted for
## him, a water pot. Nothing else; she lives alone.
func _shabari() -> void:
	var nm := "Shabari's ashram"
	var grove: Vector2 = WorldMap.P_HIDDEN_GROVE
	var c: Vector2 = ss.planned("shabari").centre
	if c == Vector2.INF:
		ss.missing(
			nm,
			"Aranya Kanda: Shabari",
			"the hidden grove",
			"no flat ground within 34 m of her post"
		)
		return
	ss.begin(nm, "Aranya Kanda: Shabari's berries", "the hidden grove, beside her post", c, 7.0)
	var y: float = Settlement._yaw_to(c, grove + Vector2(5.0, 5.0))
	(
		ss
		. lay(
			c,
			y,
			[
				[
					"swept_yard",
					3.6,
					0.0,
					0,
					{
						"hx": 3.6,
						"hz": 3.6,
						"sink": 0.0,
						"max_rise": 1.0,
						"rad": 2.0,
						"loose": true,
						"tilt": 0.9
					}
				],
				["hut_round", 0.0, 0.0, 0, {"hx": 2.7, "hz": 2.7, "rad": 3.0, "sink": 0.1}],
				["gather_fruit", 3.8, 1.6, 0, {"loose": true, "rad": 0.5}],
				["basket", 3.0, -1.8, 0, {"loose": true, "rad": 0.3}],
				["pot_water", 1.8, -3.2, 0, {"loose": true, "rad": 0.4}],
			]
		)
	)


## Rishyamukha: a rock shelter with its ledge for the vanara court, timber posts hung with
## garlands marking the approach. No built hall: Sugriva is in hiding.
func _rishyamukha() -> void:
	var nm := "Rishyamukha (the vanara shelter)"
	var c: Vector2 = ss.planned("rishyamukha").centre
	if c == Vector2.INF:
		ss.missing(
			nm,
			"Kishkindha Kanda: Sugriva's hill",
			"Rishyamukha",
			"no ground for a shelter within 44 m"
		)
		return
	ss.begin(nm, "Kishkindha Kanda: Sugriva at Rishyamukha", "the hill at Rishyamukha", c, 9.0)
	var y: float = Settlement._yaw_to(c, StoryPlan.RISHYA)
	(
		ss
		. lay(
			c,
			y,
			[
				[
					"rock_shelter",
					3.0,
					0.0,
					0,
					{
						"hx": 4.5,
						"hz": 6.0,
						"rad": 6.5,
						"sink": 0.35,
						"max_rise": 2.2,
						"keep": true,
						"vis": 460.0
					}
				],
				[
					"garland_post",
					7.4,
					-4.2,
					0,
					{"hx": 0.4, "hz": 0.4, "rad": 0.5, "sink": 0.1, "max_rise": 1.2}
				],
				[
					"garland_post",
					7.4,
					4.2,
					180,
					{"hx": 0.4, "hz": 0.4, "rad": 0.5, "sink": 0.1, "max_rise": 1.2}
				],
				[
					"garland_post",
					11.0,
					-2.6,
					0,
					{"hx": 0.4, "hz": 0.4, "rad": 0.5, "sink": 0.1, "max_rise": 1.2}
				],
				[
					"garland_post",
					11.0,
					2.6,
					180,
					{"hx": 0.4, "hz": 0.4, "rad": 0.5, "sink": 0.1, "max_rise": 1.2}
				],
			]
		)
	)


## Lanka: the Ashoka garden and, apart from it, the golden three-tier pavilion.
func _lanka() -> void:
	StorySetsGarden.new(ss).build()
	_pavilion()


func _pavilion() -> void:
	var nm := "Lanka: the golden pavilion"
	var c: Vector2 = ss.planned("lanka_pavilion").centre
	if c == Vector2.INF:
		ss.missing(
			nm,
			"Sundara and Yuddha Kanda: Ravana's court",
			"Lanka",
			"no flat ground within 130 m of Lanka's post"
		)
		return
	ss.begin(nm, "Sundara and Yuddha Kanda: Ravana's court", "the badlands (Lanka's post)", c, 10.0)
	var y: float = Settlement._yaw_to(c, LANKA)
	ss.put(
		"lanka_pavilion",
		c,
		y,
		{"hx": 6.5, "hz": 6.9, "rad": 8.0, "sink": 0.1, "max_rise": 2.8, "vis": 520.0}
	)
	ss.lay(
		c,
		y,
		[
			["oil_lamp", 8.5, -4.0, 0, {"loose": true, "rad": 0.3}],
			["oil_lamp", 8.5, 4.0, 0, {"loose": true, "rad": 0.3}],
			[
				"garland_post",
				10.5,
				-2.4,
				0,
				{"hx": 0.4, "hz": 0.4, "rad": 0.5, "sink": 0.1, "max_rise": 1.2}
			],
			[
				"garland_post",
				10.5,
				2.4,
				180,
				{"hx": 0.4, "hz": 0.4, "rad": 0.5, "sink": 0.1, "max_rise": 1.2}
			]
		]
	)
