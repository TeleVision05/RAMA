class_name CastEnemy
extends RefCounted
## What a humanoid enemy is once it is a cast member: which model, how big, what it
## holds. The gameplay body (capsule, reach, hit points) is EnemyTypes.def's and is not
## changed here; the model is scaled to stand exactly as tall as that capsule.

## Boss group ids (set by EnemyDirector) -> model.
const BOSSES := {
	"boss_tataka": "tataka",
	"boss_khara": "khara",
	"boss_kumbhakarna": "kumbhakarna",
	"boss_ravana": "ravana",
}


## Cast id for an enemy of `kind` (EnemyTypes.Kind), seeded so a crowd is not clones.
static func cast_for(kind: int, group_id: String, seed_v: int) -> String:
	if BOSSES.has(group_id):
		return BOSSES[group_id]
	match kind:
		EnemyTypes.Kind.ARCHER:
			return "rakshasa_archer"
		EnemyTypes.Kind.ELITE:
			return "rakshasa_b"
	return "rakshasa" if absi(seed_v) % 2 == 0 else "rakshasa_b"


## Build a model-mode ProcRig for the enemy. `height` is the capsule height in metres
## (EnemyTypes.def.body_height); the model is scaled to match it.
## Returns {"rig", "beast", "weapon", "string", "cast", "height"}.
static func build(kind: int, owner_node: Node3D, seed_v: int, group_id: String, height: float) -> Dictionary:
	var id := cast_for(kind, group_id, seed_v)
	var cscale: float = height / CastRig.body_height(id)
	var rig := ProcRig.new()
	rig.name = "Rig"
	rig.configure({"model": id, "cast_scale": cscale, "seed": seed_v})
	owner_node.add_child(rig)
	rig.build()
	var out := {"rig": rig, "beast": null, "weapon": null, "string": null, "cast": id, "height": CastRig.body_height(id) * cscale}
	match kind:
		EnemyTypes.Kind.ARCHER:
			out["weapon"] = CastGear.arm_archer(rig, 0.92)
		EnemyTypes.Kind.ELITE:
			var cleaver := CreatureKit.cleaver(1.30)
			CastGear.arm_blade(rig, cleaver)
			out["weapon"] = cleaver
		_:
			var blade := Weapons.crude_blade()
			blade.scale = Vector3.ONE * 1.30
			CastGear.arm_blade(rig, blade)
			out["weapon"] = blade
	return out
