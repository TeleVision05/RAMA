class_name StorySetsSouth
extends RefCounted
## Aranya to Yuddha: Shabari's hut, the vanara hill at Rishyamukha, the shore with Nala's
## causeway and the army's camp, and Lanka's ashoka garden and golden pavilion.
## Offsets are in each set's own frame: u toward the open front, v across it.

const LANKA := Vector2(214.0, 178.0)  # the badlands, where the siege is played
const SEG_LEN := 6.4  # a setu_segment's length along the causeway

var ss: StorySets


func _init(sets: StorySets) -> void:
	ss = sets


func build() -> void:
	_shabari()
	_rishyamukha()
	_shore()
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


## The shore: the setu run out from the bank into the Godavari beside the bridge, a camp of
## lean-tos for the vanara host and Rama's ratha drawn up behind it. The causeway stops where
## the water gets too deep to stand in, since the building is unfinished while the story is.
func _shore() -> void:
	var nm := "The shore of Nala's setu"
	var plan: Dictionary = ss.planned("shore")
	if not plan.ok:
		ss.missing(
			nm,
			"Sundara and Yuddha Kanda: the setu",
			"the ford",
			"no dry bank within 28 m of the bridge"
		)
		return
	var best: Vector2 = plan.centre
	var dir: Vector2 = plan.dir
	ss.begin(
		nm,
		"Sundara and Yuddha Kanda: the setu",
		"the Godavari bank beside the ford (the map has no sea)",
		best,
		14.0,
		"the river stands in for the sea",
		best + dir * 14.0
	)
	_causeway(best, dir)
	_camp(best, dir)


func _causeway(start: Vector2, dir: Vector2) -> void:
	var y: float = atan2(-dir.y, dir.x) + PI * 0.5  # the segment's long side runs out along `dir`
	var m: WorldMap = ss.s.map
	var p: Vector2 = start + dir * 3.0
	for i in range(8):
		var depth: float = m.water_depth_at(p.x, p.y)
		if depth > 2.8:
			break
		var top: float = m.water_y_at(p.x, p.y) + 0.35
		ss.put(
			"setu_segment",
			p,
			y,
			{
				"hx": 3.0,
				"hz": 3.6,
				"rad": 3.0,
				"sink": 0.0,
				"wet": true,
				"keep": true,
				"max_rise": 12.0,
				"y_abs": top - 1.0,
				"on_path": true
			}
		)
		p += dir * (SEG_LEN - 0.2)


func _camp(c: Vector2, dir: Vector2) -> void:
	var back: Vector2 = Vector2(-dir.y, dir.x)
	var y: float = atan2(-back.y, back.x)
	var up: Vector2 = c - dir * 9.0
	for i in range(3):
		var p: Vector2 = up + back * (float(i) * 5.0 - 5.0)
		ss.put("lean_to", p, y, {"hx": 2.1, "hz": 2.0, "rad": 2.4, "max_rise": 2.0})
	var cart: Array = [Vector2(0, 11), Vector2(0, 14), Vector2(-3, 12), Vector2(3, 12)]
	for i in range(cart.size()):
		cart[i] = up + back * cart[i].y + dir * cart[i].x
	for q in cart:
		if (
			ss.put("ratha", q, y, {"hx": 1.1, "hz": 2.8, "rad": 2.6, "sink": 0.05, "max_rise": 1.8})
			!= null
		):
			break
	ss.put("drying_rack", up + back * -9.0, y, {"hx": 0.6, "hz": 1.7, "rad": 1.8, "sink": 0.0})
	ss.put("basket", up + back * -2.0 + dir * 3.0, y, {"loose": true, "rad": 0.3})


## Lanka: the ashoka garden (the platform under its trees inside a vedika railing, open on
## the side the player comes from) and, apart from it, the golden three-tier pavilion.
func _lanka() -> void:
	_garden()
	_pavilion()


func _garden() -> void:
	var nm := "Lanka: the Ashoka garden"
	var beat := "Sundara and Yuddha Kanda: Sita in the Ashoka grove"
	var c: Vector2 = ss.planned("lanka_garden").centre
	if c == Vector2.INF:
		ss.missing(nm, beat, "Lanka", "no flat ground within 130 m of Lanka's post")
		return
	ss.begin(nm, beat, "the badlands (Lanka's post)", c, 11.0)
	var y: float = Settlement._yaw_to(c, LANKA)
	var plat := {"hx": 2.1, "hz": 2.1, "rad": 2.6, "sink": 0.1, "max_rise": 1.8, "keep": true}
	ss.put("ashoka_platform", c, y, plat)
	for k in [[-5.0, -4.6], [-6.0, 0.0], [-5.0, 4.6], [4.4, -5.4], [4.4, 5.4]]:
		var t: Vector2 = StorySets.at(c, y, k[0], k[1])
		var tree := {"hx": 0.6, "hz": 0.6, "rad": 1.4, "sink": 0.1, "max_rise": 1.8, "vis": 420.0}
		ss.put("ashoka_tree", t, y + k[1], tree)
	_railing(c, y)


## A square vedika railing round the garden, open at the front where the player comes in.
func _railing(c: Vector2, y: float) -> void:
	var rail := {
		"hx": 0.3, "hz": 1.7, "rad": 1.4, "sink": 0.05, "loose": true, "tilt": 0.2, "max_rise": 2.0
	}
	var side := {
		"hx": 1.7, "hz": 0.3, "rad": 1.4, "sink": 0.05, "loose": true, "tilt": 0.2, "max_rise": 2.0
	}
	for k in range(4):
		var v: float = -7.5 + 3.4 * float(k) + 1.7
		ss.put("vedika_segment", StorySets.at(c, y, -8.0, v), y + PI * 0.5, rail)
		if k != 1 and k != 2:
			ss.put("vedika_segment", StorySets.at(c, y, 8.0, v), y + PI * 0.5, rail)
		var u: float = -6.4 + 3.4 * float(k) + 1.7
		ss.put("vedika_segment", StorySets.at(c, y, u, -7.5), y, side)
		ss.put("vedika_segment", StorySets.at(c, y, u, 7.5), y, side)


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
