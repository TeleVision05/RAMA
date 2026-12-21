class_name StorySetsBala
extends RefCounted
## Bala Kanda: Vishvamitra's hermitage at Siddhashrama, and Janaka's bow hall at Mithila.

var ss: StorySets


func _init(sets: StorySets) -> void:
	ss = sets


func build() -> void:
	_siddhashrama()
	_mithila()


## Siddhashrama: two parnashalas and a lean-to round a swept yard, the fire altar in the
## middle of it, water pots, a kusha seat. The vigil spot lies in the open yard in front.
func _siddhashrama() -> void:
	var nm := "Siddhashrama"
	var r := 11.0
	var c: Vector2 = ss.planned("siddhashrama").centre
	if c == Vector2.INF:
		ss.missing(
			nm,
			"Bala Kanda: Vishvamitra's rite",
			"the vigil spot west of Panchavati",
			"no flat ground within 70 m"
		)
		return
	ss.begin(
		nm, "Bala Kanda: Vishvamitra's rite", "west of Panchavati, beside the vigil spot", c, r
	)
	var y: float = Settlement._yaw_to(c, StoryPlan.VIGIL_AT)
	(
		ss
		. lay(
			c,
			y,
			[
				[
					"swept_yard",
					3.5,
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
				["yajna_kunda", 3.5, 0.0, 0, {"hx": 2.9, "hz": 2.9, "rad": 2.9, "sink": 0.15}],
				[
					"parnashala",
					-2.5,
					-7.4,
					-28,
					{"hx": 3.4, "hz": 3.4, "rad": 4.4, "max_rise": 1.4}
				],
				["parnashala", -2.5, 7.4, 28, {"hx": 3.4, "hz": 3.4, "rad": 4.4, "max_rise": 1.4}],
				["lean_to", -8.5, 0.0, 0, {"hx": 2.0, "hz": 1.8, "rad": 2.4}],
				["kalasha", 3.5, 3.9, 0, {"loose": true, "tilt": 0.3, "rad": 0.3}],
				["pot_water", -1.0, -3.2, 0, {"loose": true, "rad": 0.4}],
				["pot_water", -1.4, 3.4, 0, {"loose": true, "rad": 0.4}],
				["pot_water", -6.0, -4.2, 0, {"loose": true, "rad": 0.4}],
				[
					"kusha_seat",
					6.9,
					-1.4,
					180,
					{"loose": true, "tilt": 0.4, "rad": 0.6, "keep": true}
				],
				["basket", -5.4, 4.0, 0, {"loose": true, "rad": 0.4}],
			]
		)
	)


## Mithila: Janaka's open timber hall with the great bow's cart standing in it, and a torana
## on the way in. The bow itself is an interactable at BOW_AT; the hall stands behind it so
## the player meets the cart across the open front.
func _mithila() -> void:
	var nm := "Mithila (Janaka's yajna-shala)"
	var r := 12.0
	var c: Vector2 = ss.planned("mithila").centre
	if c == Vector2.INF:
		ss.missing(
			nm,
			"Bala Kanda: Shiva's bow",
			"the bow hall east of Panchavati's green",
			"no flat ground within 44 m"
		)
		return
	ss.begin(
		nm, "Bala Kanda: Shiva's bow", "east of Panchavati's green, behind the bow's stand", c, r
	)
	var y: float = Settlement._yaw_to(c, StoryPlan.BOW_AT)
	(
		ss
		. lay(
			c,
			y,
			[
				[
					"open_pavilion",
					0.0,
					0.0,
					0,
					{"hx": 6.6, "hz": 5.2, "rad": 6.0, "sink": 0.15, "max_rise": 1.1, "vis": 420.0}
				],
				[
					"shiva_dhanush_cart",
					0.3,
					-1.3,
					0,
					{"hx": 1.3, "hz": 4.8, "rad": 3.0, "sink": 0.0, "max_rise": 1.4, "keep": true}
				],
				["oil_lamp", 8.4, -3.0, 0, {"loose": true, "rad": 0.3}],
				["oil_lamp", 8.4, 3.0, 0, {"loose": true, "rad": 0.3}],
				["kalasha", 7.6, -1.4, 0, {"loose": true, "rad": 0.3}],
				["kalasha", 7.6, 1.4, 0, {"loose": true, "rad": 0.3}],
			]
		)
	)
	var gate: Array = []
	for u in [10.5, 13.0, 8.5, 16.0]:
		for v in [0.0, 4.0, -4.0]:
			gate.append(Vector2(u, v))
	ss.put_first(
		"torana_gate", c, y, gate, {"hx": 0.6, "hz": 3.4, "rad": 3.4, "sink": 0.05, "max_rise": 1.0}
	)
