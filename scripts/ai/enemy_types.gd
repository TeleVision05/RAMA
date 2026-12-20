class_name EnemyTypes
extends RefCounted
## The hostile inhabitants of the Vale: what they are, what they look like, and how
## hard they hit.
##
## Everything an archetype IS lives in `def()` — one dictionary per kind, so tuning a
## fight means editing numbers in one place rather than hunting through the state
## machine. Everything an archetype LOOKS like lives in `build_body()`, which drives
## the cast models (CastEnemy; BeastRig for the tiger), sized to stand as tall as the
## capsule `def()` gives them, so the four read apart at fifty metres.
##
## Damage budget this is tuned against: Rama's melee does 20/20/34 and a full-draw
## arrow 48 (14 uncharged). So a warrior is four light swings or two arrows, an elite
## is a real engagement, and a beast dies fast but hits first.

enum Kind { WARRIOR, ARCHER, ELITE, BEAST }

const NAMES := ["warrior", "archer", "elite", "beast"]


static func kind_from_name(n: String) -> int:
	var i: int = NAMES.find(n.to_lower())
	return i if i >= 0 else Kind.WARRIOR


static func display_name(kind: int) -> String:
	match kind:
		Kind.WARRIOR:
			return "Rakshasa Warrior"
		Kind.ARCHER:
			return "Rakshasa Archer"
		Kind.ELITE:
			return "Rakshasa Champion"
		Kind.BEAST:
			return "Vyaghra"
	return "Rakshasa"


# ===========================================================================
#  STATS
# ===========================================================================
## Every number the AI reads. Distances in metres, times in seconds, speeds in m/s.
static func def(kind: int) -> Dictionary:
	match kind:
		Kind.ARCHER:
			return {
				"kind": Kind.ARCHER,
				"health": 60.0,
				"body_radius": 0.34,
				"body_height": 2.02,
				"eye_h": 1.86,
				"walk": 1.55,
				"run": 5.35,
				"accel": 17.0,
				"turn": 7.0,
				"vision": 34.0,
				"fov_deg": 118.0,
				"hearing": 34.0,
				"aggro": 30.0,
				"attack_range": 26.0,  # bow reach
				"attack_min": 7.0,  # closer than this and it backs off
				"attack_cd": 1.6,
				"strafe_dist": 15.0,
				"retreats": true,
				"retreat_health": 0.34,
				"retreat_dist": 18.0,
				"poise": 6.0,  # damage that shrugs off a flinch
				"knockback": 3.6,
				"quadruped": false,
				"hurt_sfx": ["enemy_hurt_1", "enemy_hurt_2", "enemy_hurt_3"],
				"alert_sfx": ["enemy_alert_1", "enemy_alert_2"],
				"idle_sfx": ["enemy_growl_2", "enemy_growl_3"],
				"death_sfx": ["enemy_death_1", "enemy_death_2"],
				"loot": [["arrow", 4, 8, 1.0], ["rakshasa_fang", 1, 1, 0.35]],
			}
		Kind.ELITE:
			return {
				"kind": Kind.ELITE,
				"health": 190.0,
				"body_radius": 0.56,
				"body_height": 2.48,
				"eye_h": 2.14,
				"walk": 1.45,
				"run": 5.10,
				"accel": 15.0,
				"turn": 4.6,
				"vision": 32.0,
				"fov_deg": 132.0,
				"hearing": 32.0,
				"aggro": 26.0,
				"attack_range": 3.3,
				"attack_min": 0.0,
				"attack_cd": 1.5,
				"strafe_dist": 3.9,
				"leap_range": Vector2(6.0, 13.0),
				"leap_cd": 7.0,
				"retreats": false,
				"retreat_health": 0.0,
				"retreat_dist": 0.0,
				"poise": 26.0,
				"knockback": 1.6,
				"quadruped": false,
				"hurt_sfx": ["enemy_hurt_2", "enemy_hurt_3"],
				"alert_sfx": ["enemy_alert_1", "enemy_alert_2"],
				"idle_sfx": ["enemy_growl_1", "enemy_growl_3"],
				"death_sfx": ["enemy_death_1", "enemy_death_2"],
				"loot": [["rakshasa_horn", 1, 1, 1.0], ["arrow", 5, 10, 1.0], ["iron_scrap", 1, 2, 0.7]],
			}
		Kind.BEAST:
			return {
				"kind": Kind.BEAST,
				"health": 70.0,
				"body_radius": 0.42,
				"body_height": 1.05,
				"eye_h": 0.92,
				"walk": 2.20,
				"run": 8.20,
				"accel": 26.0,
				"turn": 8.5,
				"vision": 30.0,
				"fov_deg": 150.0,
				"hearing": 40.0,
				"aggro": 26.0,
				"attack_range": 2.6,
				"attack_min": 0.0,
				"attack_cd": 1.9,
				"strafe_dist": 5.2,
				"retreats": true,
				"retreat_health": 0.42,
				"retreat_dist": 13.0,
				"poise": 4.0,
				"knockback": 4.2,
				"quadruped": true,
				"hurt_sfx": ["beast_snarl_1", "beast_snarl_2"],
				"alert_sfx": ["beast_snarl_1", "beast_snarl_2"],
				"idle_sfx": ["beast_snarl_2", "enemy_growl_2"],
				"death_sfx": ["enemy_death_2"],
				"loot": [["beast_pelt", 1, 1, 1.0], ["beast_claw", 1, 3, 0.8]],
			}
		_:
			return {
				"kind": Kind.WARRIOR,
				"health": 90.0,
				"body_radius": 0.46,
				"body_height": 2.10,
				"eye_h": 1.82,
				"walk": 1.50,
				"run": 5.05,
				"accel": 16.0,
				"turn": 5.4,
				"vision": 30.0,
				"fov_deg": 124.0,
				"hearing": 30.0,
				"aggro": 24.0,
				"attack_range": 2.9,
				"attack_min": 0.0,
				"attack_cd": 1.7,
				"strafe_dist": 3.4,
				"retreats": false,
				"retreat_health": 0.0,
				"retreat_dist": 0.0,
				"poise": 14.0,
				"knockback": 2.6,
				"quadruped": false,
				"hurt_sfx": ["enemy_hurt_1", "enemy_hurt_2", "enemy_hurt_3"],
				"alert_sfx": ["enemy_alert_1", "enemy_alert_2"],
				"idle_sfx": ["enemy_growl_1", "enemy_growl_2", "enemy_growl_3"],
				"death_sfx": ["enemy_death_1", "enemy_death_2"],
				"loot": [["rakshasa_fang", 1, 2, 0.6], ["arrow", 2, 4, 0.8]],
			}


# ===========================================================================
#  ATTACK SCRIPTS
# ===========================================================================
## An attack is a list of timed phases. "wind" telegraphs, "hit" opens a damage
## sphere, "rec" is the punishable recovery. The player's dodge i-frames run
## 0.06-0.32 s, so every hit window is preceded by a wind-up longer than a dodge —
## which is what makes these fights readable rather than a coin toss.
static func attack_seq(kind: int) -> Array:
	match kind:
		Kind.ARCHER:
			return [
				{"p": "wind", "d": 1.05, "sfx": "bow_draw", "sfx_db": -8.0},
				{"p": "shoot", "d": 0.12, "dmg": 10.0},
				{"p": "rec", "d": 0.72},
			]
		Kind.ELITE:
			# A two-hit combo: a heavy overhand, then a faster follow-through with a
			# wider arc, so stepping in after the first swing is punished.
			return [
				{"p": "wind", "d": 0.46, "sfx": "enemy_attack_2", "sfx_db": -3.0},
				{"p": "hit", "d": 0.15, "dmg": 22.0, "rng": 3.4, "arc": 1.5},
				{"p": "rec", "d": 0.24},
				{"p": "wind", "d": 0.30},
				{"p": "hit", "d": 0.15, "dmg": 22.0, "rng": 3.6, "arc": 2.1},
				{"p": "rec", "d": 0.66},
			]
		Kind.BEAST:
			return [
				{"p": "wind", "d": 0.32, "sfx": "beast_snarl_1", "sfx_db": -2.0},
				{"p": "leap", "d": 0.44, "dmg": 16.0, "rng": 2.3, "arc": 2.0, "speed": 13.5, "up": 3.6},
				{"p": "rec", "d": 0.48},
			]
		_:
			return [
				{"p": "wind", "d": 0.54, "sfx": "enemy_attack_1", "sfx_db": -4.0},
				{"p": "hit", "d": 0.16, "dmg": 14.0, "rng": 3.0, "arc": 1.5},
				{"p": "rec", "d": 0.60},
			]


## The champion's gap-closer. Slow enough to see coming, fast enough to punish
## backing away from a fight instead of committing to it.
static func leap_seq() -> Array:
	return [
		{"p": "wind", "d": 0.48, "sfx": "enemy_alert_1", "sfx_db": -2.0},
		{"p": "leap", "d": 0.72, "dmg": 26.0, "rng": 3.4, "arc": 2.6, "speed": 15.0, "up": 7.0},
		{"p": "rec", "d": 0.62},
	]


# ===========================================================================
#  BODIES
# ===========================================================================
## Build the visual for a kind and parent it to `owner_node`. Returns a dictionary
## of the parts the AI needs to drive: {rig|beast, weapon, string}.
static func build_body(kind: int, owner_node: Node3D, seed_v: int) -> Dictionary:
	if kind == Kind.BEAST:
		return _build_beast(owner_node, seed_v)
	return _build_rakshasa(kind, owner_node, seed_v)


static func _build_beast(owner_node: Node3D, seed_v: int) -> Dictionary:
	var b := BeastRig.new()
	b.name = "BeastRig"
	# Slightly different coats per animal, all within a plausible tiger range.
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_v
	var tint := Color(1.0, 1.0, 1.0).lerp(Color(0.86, 0.78, 0.72), rng.randf() * 0.5)
	b.configure({"tint": tint, "seed": seed_v})
	owner_node.add_child(b)
	b.build()
	return {"beast": b, "rig": null, "weapon": null}


static func _build_rakshasa(kind: int, owner_node: Node3D, seed_v: int) -> Dictionary:
	var gid: String = String(owner_node.get("group_id")) if owner_node != null else ""
	return CastEnemy.build(kind, owner_node, seed_v, gid, float(def(kind).body_height))


# ===========================================================================
#  LOOT
# ===========================================================================
## Roll this kind's drop table. Returns [[id, count], ...].
static func roll_loot(kind: int, rng: RandomNumberGenerator) -> Array:
	var out: Array = []
	for entry in def(kind).get("loot", []):
		var id: String = entry[0]
		var lo: int = int(entry[1])
		var hi: int = int(entry[2])
		var chance: float = float(entry[3])
		if rng.randf() > chance:
			continue
		out.append([id, rng.randi_range(lo, hi)])
	return out


static func item_label(id: String) -> String:
	match id:
		"arrow":
			return "Arrows"
		"rakshasa_fang":
			return "Rakshasa Fang"
		"rakshasa_horn":
			return "Rakshasa Horn"
		"iron_scrap":
			return "Scrap Iron"
		"beast_pelt":
			return "Striped Pelt"
		"beast_claw":
			return "Tiger Claw"
	return id.capitalize()
