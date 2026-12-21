class_name StorySetsGarden
extends RefCounted
## Lanka: the Ashoka Vatika where Ravana keeps Sita. A grove of the forest's own ashoka trees
## (grown by FloraScatter from StoryPlanGarden), the great tree over a low brick plinth with a
## kusha seat at its foot, a lotus tank and beds of marigold and jasmine, a low vedika railing
## round it all with a gap at the front, and a rakshasi's stool and lamp on each side of it.

const PLINTH_TOP := 0.52  # the plinth's floor above its origin
const RAIL_STEP := 2.04  # one railing segment at 0.6 scale

var ss: StorySets


func _init(sets: StorySets) -> void:
	ss = sets


func build() -> void:
	var nm := "Lanka: the Ashoka garden"
	var beat := "Sundara Kanda: Hanuman finds Sita under the simsapa in the Ashoka grove"
	var f: Dictionary = StoryPlanGarden.frame(ss.s.map)
	if not f.ok:
		ss.missing(nm, beat, "Lanka", "no flat ground within 130 m of Lanka's post")
		return
	var c: Vector2 = f.centre
	var y: float = f.yaw
	ss.begin(nm, beat, "the badlands (Lanka's post)", c, 12.0, "", c)
	var plinth: Node3D = ss.put(
		"brick_plinth",
		c,
		y,
		{"hx": 2.5, "hz": 2.5, "rad": 3.2, "sink": 0.0, "max_rise": 1.8, "keep": true, "bias": 0.8, "skirt": 2.25}
	)
	if plinth != null:
		var top: float = plinth.position.y + PLINTH_TOP
		var seat: Vector2 = StoryPlanGarden.at(f, -1.5, 0.0)
		ss.put("kusha_seat", seat, y, {"loose": true, "rad": 0.5, "y_abs": top, "keep": true})
	_tank(f)
	_beds(f)
	_railing(f)
	_guards(f)


func _tank(f: Dictionary) -> void:
	var p: Vector2 = StoryPlanGarden.at(f, StoryPlanGarden.TANK.x, StoryPlanGarden.TANK.y)
	var o := {"hx": 2.1, "hz": 2.9, "rad": 3.0, "sink": 0.0, "max_rise": 1.6, "keep": true, "bias": 1.0, "skirt": 2.2}
	ss.put("lotus_tank", p, f.yaw, o)


func _beds(f: Dictionary) -> void:
	for b in StoryPlanGarden.BEDS:
		var p: Vector2 = StoryPlanGarden.at(f, b.x, b.y)
		ss.put("flower_bed", p, f.yaw + PI * 0.5, {"loose": true, "rad": 1.3, "tilt": 0.6})


## A low vedika railing (the model at 0.6 scale) in a rectangle, open at the front.
func _railing(f: Dictionary) -> void:
	var hu: float = StoryPlanGarden.RAIL_HALF_U
	var hv: float = StoryPlanGarden.RAIL_HALF_V
	var o := {"loose": true, "rad": 0.9, "tilt": 0.3, "scale": 0.6, "keep": true, "vis": 300.0}
	var nv: int = int(2.0 * hv / RAIL_STEP)
	for k in range(nv):
		var v: float = -hv + RAIL_STEP * (float(k) + 0.5)
		ss.put("vedika_segment", StoryPlanGarden.at(f, -hu, v), f.yaw + PI * 0.5, o)
		if absf(v) > 2.6:  # the gap in front, between the guards
			ss.put("vedika_segment", StoryPlanGarden.at(f, hu, v), f.yaw + PI * 0.5, o)
	var nu: int = int(2.0 * hu / RAIL_STEP)
	for k in range(nu):
		var u: float = -hu + RAIL_STEP * (float(k) + 0.5)
		ss.put("vedika_segment", StoryPlanGarden.at(f, u, -hv), f.yaw, o)
		ss.put("vedika_segment", StoryPlanGarden.at(f, u, hv), f.yaw, o)


## The rakshasis' post at the gap: a stool each side, a lamp beyond.
func _guards(f: Dictionary) -> void:
	for sgn in [-1.0, 1.0]:
		var o := {"loose": true, "rad": 0.5, "tilt": 0.4, "keep": true}
		ss.put("guard_stool", StoryPlanGarden.at(f, 10.0, sgn * 2.2), f.yaw + sgn * 0.5, o)
		ss.put("oil_lamp", StoryPlanGarden.at(f, 10.6, sgn * 3.6), 0.0, {"loose": true, "rad": 0.3, "keep": true})
