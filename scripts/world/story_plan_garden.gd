class_name StoryPlanGarden
extends RefCounted
## Layout of Lanka's Ashoka garden, in the garden's own frame (u toward Lanka and the open
## front, v across it). Shared by the forest, which grows the trees (they are the forest's own
## ashoka, leaf cards and blossom, not a model of ours) and by the set, which builds the plinth,
## the tank, the beds and the railing round them. Map only: no autoloads.

const LANKA := Vector2(214.0, 178.0)
## The trees: [u, v, scale]. The first is the great tree over the plinth.
const TREES := [
	[-3.4, 0.0, 1.9],
	[-7.2, -5.6, 1.15],
	[-8.3, 0.0, 1.3],
	[-7.2, 5.8, 1.1],
	[-3.4, -8.2, 1.05],
	[-3.2, 8.3, 1.2],
	[1.2, 8.6, 1.0],
	[5.5, 8.0, 0.95],
	[5.8, -8.4, 1.1],
	[-0.5, -8.8, 1.0],
]
const PLINTH := Vector2(0.0, 0.0)
const TANK := Vector2(2.0, -5.4)
const BEDS := [Vector2(5.8, -2.8), Vector2(5.8, 2.8), Vector2(3.0, 4.8)]
const RAIL_HALF_U := 9.0
const RAIL_HALF_V := 9.5


## {ok, centre, yaw} for the garden, or ok false when the planner found no ground.
static func frame(map: WorldMap) -> Dictionary:
	var e: Dictionary = StoryPlan.sites(map).get("lanka_garden", {})
	if e.is_empty() or not e.ok:
		return {"ok": false, "centre": Vector2.INF, "yaw": 0.0}
	var c: Vector2 = e.centre
	var d: Vector2 = LANKA - c
	return {"ok": true, "centre": c, "yaw": atan2(-d.y, d.x)}


## World position of garden-frame (u, v).
static func at(f: Dictionary, u: float, v: float) -> Vector2:
	var y: float = f.yaw
	return f.centre + Vector2(cos(y), -sin(y)) * u + Vector2(sin(y), cos(y)) * v


## [{p: Vector2, scale: float}] for every tree, the great one first.
static func trees(map: WorldMap) -> Array:
	var f: Dictionary = frame(map)
	var out: Array = []
	if not f.ok:
		return out
	for t in TREES:
		out.append({"p": at(f, float(t[0]), float(t[1])), "scale": float(t[2])})
	return out
