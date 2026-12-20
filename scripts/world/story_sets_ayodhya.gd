class_name StorySetsAyodhya
extends RefCounted
## Ayodhya Kanda: the city gate and the sabha with Dasharatha's throne, Guha's landing on
## the Godavari bank, and Rama's hermitage (the yard round the village's Panchavati hut).
## Every offset below is in the set's own frame: u runs toward the hearth (the open front of
## the hall), v across it.

const HALL_U := -7.0  # the hall, behind the middle of the set
const COURT_U := 6.2  # the middle of the brick court between hall and gate
const GATE_U := 15.0  # the city gate, on the hall's axis
const HALL_FLOOR := 0.68  # top of the sabha's brick plinth, above its origin
const SEAT_TOP := 1.36  # top of the throne's cushion, above the throne's origin

var ss: StorySets
var _hall_y: float = 0.0
var _throne: Vector2 = Vector2.INF
var _throne_yaw: float = 0.0
var _paduka: Node3D


func _init(sets: StorySets) -> void:
	ss = sets


func build() -> void:
	_court()
	_landing()
	_hermitage()


# ---------------------------------------------------------------------------
## The court of Ayodhya: a pillared sabha on its brick plinth with the lion throne under the
## parasol at the back, and the great gate of the city standing across the approach.
func _court() -> void:
	var nm := "Ayodhya (the sabha and the city gate)"
	var r := 24.0
	var hearth := WorldMap.P_VILLAGE
	var c: Vector2 = ss.planned("ayodhya").centre
	if c == Vector2.INF:
		ss.missing(
			nm,
			"Ayodhya Kanda: the court",
			"the village hearth",
			"no flat ground within 110 m of the hearth"
		)
		return
	ss.begin(
		nm,
		"Ayodhya Kanda: the court and the sandals",
		"outside the village, facing the hearth",
		c,
		r
	)
	var y: float = Settlement._yaw_to(c, hearth)
	var hp: Vector2 = StorySets.at(c, y, HALL_U, 0.0)
	var hall := ss.put(
		"sabha_pillared_hall",
		hp,
		y,
		{"hx": 6.9, "hz": 8.4, "rad": 8.0, "sink": 0.1, "max_rise": 1.0, "vis": 460.0}
	)
	if hall != null:
		_hall_y = hall.position.y
		_seat(hp, y)
		_approach(c, y)


## The way in: the city gate stands on the hall's own axis, a brick court runs from the
## gate's rear face to the hall's front, so one walks through the gate to reach the hall.
func _approach(c: Vector2, y: float) -> void:
	var spots: Array = []
	for du in [0.0, 1.0, -1.0, 2.0]:
		for v in [0.0, 1.5, -1.5]:
			spots.append(Vector2(GATE_U + du, v))
	var gate := ss.put_first(
		"city_gate_ayodhya",
		c,
		y,
		spots,
		{"hx": 3.6, "hz": 14.6, "rad": 8.0, "sink": 0.3, "max_rise": 2.2, "vis": 520.0, "sep": 2.0}
	)
	if gate == null:
		return
	ss.put(
		"brick_forecourt",
		StorySets.at(c, y, COURT_U, 0.0),
		y,
		{"hx": 6.0, "hz": 3.6, "rad": 5.0, "sink": 0.0, "max_rise": 1.6, "keep": true, "bias": 0.7, "skirt": 1.4}
	)
	for k in [[3.0, -4.6], [3.0, 4.6], [10.0, -4.6], [10.0, 4.6]]:
		ss.put("oil_lamp", StorySets.at(c, y, k[0], k[1]), 0.0, {"loose": true, "rad": 0.3})


## The throne goes inside the hall, at its back and facing its open front. Once Rama's
## sandals have been consecrated at Chitrakuta (kanda_ayodhya_done / ayo_paduka_set, read
## only) they are set on the throne, and they appear the moment the quest finishes.
func _seat(c: Vector2, y: float) -> void:
	_throne = StorySets.at(c, y, -3.6, 0.0)
	_throne_yaw = y
	var t := ss.put(
		"simhasana",
		_throne,
		y,
		{
			"hx": 1.5,
			"hz": 2.0,
			"rad": 1.6,
			"sink": 0.0,
			"max_rise": 3.0,
			"keep": true,
			"y_abs": _hall_y + HALL_FLOOR
		}
	)
	if t == null:
		return
	_sync_paduka()
	if not EventBus.quest_completed.is_connected(_on_quest_completed):
		EventBus.quest_completed.connect(_on_quest_completed)


func _on_quest_completed(_id: String) -> void:
	_sync_paduka()


func _sync_paduka() -> void:
	if _paduka != null or _throne == Vector2.INF:
		return
	if not (
		bool(GameState.get_flag("ayo_paduka_set", false))
		or bool(GameState.get_flag("kanda_ayodhya_done", false))
	):
		return
	var n: Node3D = Arch.model("paduka")
	if n == null or n.get_child_count() == 0:
		return
	(n.get_child(0) as Node3D).scale = Vector3.ONE * 0.5
	n.transform = Transform3D(
		Basis(Vector3.UP, _throne_yaw),
		Vector3(_throne.x, _hall_y + HALL_FLOOR + SEAT_TOP, _throne.y)
	)
	ss.s.add_child(n)
	_paduka = n


# ---------------------------------------------------------------------------
## Guha's landing: the dug-out boat drawn up on the bank with its bow to the water, his
## lean-to above the waterline, racks of nets and baskets of fish.
func _landing() -> void:
	var nm := "Guha's landing"
	var b: Dictionary = ss.planned("guha")
	if not b.ok:
		ss.missing(
			nm,
			"Ayodhya Kanda: Guha ferries Rama",
			"the ford of the Godavari",
			"no dry bank near the ford"
		)
		return
	var c: Vector2 = b["centre"]
	var w: Vector2 = b["water_dir"]
	var y: float = atan2(-w.y, w.x)
	ss.begin(
		nm, "Ayodhya Kanda: Guha ferries Rama across", "the Godavari bank near the ford", c, 9.0
	)
	(
		ss
		. lay(
			c,
			y,
			[
				[
					"boat_nishada",
					0.2,
					0.0,
					90,
					{
						"hx": 0.9,
						"hz": 3.5,
						"rad": 3.2,
						"sink": 0.25,
						"max_rise": 1.6,
						"wet": true,
						"keep": true
					}
				],
				["lean_to", -6.0, -5.0, 0, {"hx": 2.1, "hz": 2.0, "rad": 2.6, "max_rise": 2.2}],
				[
					"drying_rack",
					-4.5,
					4.6,
					90,
					{"hx": 0.6, "hz": 1.7, "rad": 1.8, "sink": 0.0, "max_rise": 2.0}
				],
				[
					"drying_rack",
					-4.5,
					7.6,
					90,
					{"hx": 0.6, "hz": 1.7, "rad": 1.8, "sink": 0.0, "max_rise": 2.0}
				],
				["basket", -2.6, -2.4, 0, {"loose": true, "rad": 0.3}],
				["basket", -3.2, -2.9, 0, {"loose": true, "rad": 0.3}],
				["basket", -4.0, 2.2, 0, {"loose": true, "rad": 0.3}],
				["pot_water", -6.5, -2.2, 0, {"loose": true, "rad": 0.4}],
			]
		)
	)


# ---------------------------------------------------------------------------
## Rama's hermitage at Chitrakuta and Panchavati. The village's own parnashala is the hut; the
## set adds a small fenced yard in front of it, a fire pit and the water pots.
func _hermitage() -> void:
	var nm := "Rama's hermitage (Chitrakuta / Panchavati)"
	var beat := "Ayodhya and Aranya Kanda: Rama's parnashala"
	var h: Dictionary = ss.village.hermitage
	if h.is_empty():
		ss.missing(nm, beat, "the village's parnashala", "the village built no parnashala")
		return
	var c: Vector2 = h["p"]
	var y: float = h["yaw"]
	ss.begin(
		nm,
		beat,
		"the parnashala at the edge of the village",
		c,
		8.0,
		"yard added to the village's own hut"
	)
	var yard := {
		"hx": 3.6, "hz": 3.6, "sink": 0.0, "max_rise": 1.0, "rad": 2.0, "loose": true, "tilt": 0.9
	}
	ss.lay(c, y, [["swept_yard", 7.2, 0.0, 0, yard]])
	_fence(c, y)
	var pit: Vector2 = StorySets.at(c, y, 8.4, -1.0)
	var fire: Node3D = Arch.firepit(3)
	if fire != null and ss.s.map.path_dist(pit) > 3.0:
		ss.s._place_prop(fire, pit, 0.0, 0.5)
	var pot := {"loose": true, "rad": 0.4}
	var seat := {"loose": true, "tilt": 0.4, "rad": 0.6}
	var rows := [
		["pot_water", 4.4, 2.8, 0, pot],
		["pot_water", 4.9, 3.4, 0, pot],
		["kusha_seat", 5.6, -2.8, 200, seat]
	]
	ss.lay(c, y, rows)


## A low wattle fence round three sides of the yard; the hut closes the fourth.
func _fence(c: Vector2, y: float) -> void:
	var fence: Array = []
	for i in range(7):
		fence.append([11.4, -4.8 + 1.6 * float(i), 90.0])
	for i in range(5):
		fence.append([5.2 + 1.6 * float(i), -5.4, 0.0])
		fence.append([5.2 + 1.6 * float(i), 5.4, 0.0])
	var o := {
		"hx": 1.2, "hz": 0.2, "rad": 0.9, "sink": 0.05, "loose": true, "tilt": 0.3, "max_rise": 2.0
	}
	for f in fence:
		ss.put("wattle_fence", StorySets.at(c, y, f[0], f[1]), y + deg_to_rad(float(f[2])), o)
