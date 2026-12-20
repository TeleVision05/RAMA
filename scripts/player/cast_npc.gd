class_name CastNpc
extends RefCounted
## What a villager looks like and does once it is a cast member: which model it is, what
## it carries and where, and which clip its routine asks for.

## Everyone who is not named, drawn from by seed.
const TOWNSFOLK := ["villager_m", "villager_m_b", "farmer", "villager_f", "villager_f_b", "brahmachari", "rishi", "tapasvini", "soldier"]

## Named characters (matched on the NPC's id, then on words in its display name).
const NAMED := {
	"sita": "sita",
	"lakshmana": "lakshmana",
	"vishvamitra": "vishvamitra",
	"viswamitra": "vishvamitra",
	"vasishtha": "vasishtha",
	"bharata": "bharata",
	"shatrughna": "shatrughna",
	"hanuman": "hanuman",
	"agastya": "agastya",
	"rama": "rama_prince",
	"dasharatha": "dasharatha",
	"kausalya": "kausalya",
	"kaikeyi": "kaikeyi",
	"sumitra": "sumitra",
	"manthara": "manthara",
	"janaka": "janaka",
	"sumantra": "sumantra",
	"guha": "guha",
	"sugriva": "sugriva",
	"vali": "vali",
	"angada": "angada",
	"vibhishana": "vibhishana",
	"anasuya": "tapasvini",
	"shabari": "tapasvini",
	"sutikshna": "rishi",
	"vamadeva": "rishi",
	"jatayu": "vanara_b",
	"vanara": "vanara",
	"ila": "villager_f_b",
	"puru": "villager_m_b",
}

## Roles (NPC.Role names, lower case) -> the models that suit them; the seed picks one.
const BY_ROLE := {
	"elder": ["sumantra", "janaka"],
	"potter": ["villager_m", "villager_m_b"],
	"weaver": ["villager_f", "villager_f_b"],
	"farmer": ["farmer", "villager_m"],
	"herder": ["villager_m_b", "farmer"],
	"fisherman": ["villager_m_b", "villager_m"],
	"mother": ["villager_f", "villager_f_b"],
	"child": ["villager_m_b", "villager_f_b"],
	"guard": ["soldier"],
	"traveller": ["brahmachari", "villager_m_b"],
	"hermit": ["rishi", "tapasvini"],
}

## The cast id for a villager. `given` (the roster's own choice) wins; then the NPC's id
## and name; then its role; then the townsfolk list, all deterministic in `seed_v`.
static func cast_for(given: String, npc_id: String, display_name: String, role: String, seed_v: int) -> String:
	if given != "" and HumanoidModel.exists(given):
		return given
	# Whole words only: "vali" must not match inside "Ratnavali".
	var words: Array = [npc_id.to_lower()]
	for w in display_name.to_lower().replace("(", " ").replace(")", " ").split(" ", false):
		words.append(w)
	for w: String in words:
		if NAMED.has(w) and HumanoidModel.exists(NAMED[w]):
			return NAMED[w]
	var pool: Array = BY_ROLE.get(role, TOWNSFOLK)
	var pick: String = pool[absi(seed_v) % pool.size()]
	return pick if HumanoidModel.exists(pick) else TOWNSFOLK[absi(seed_v) % TOWNSFOLK.size()]


## A model-size multiplier. Named characters keep the stature they were made with; a
## child is a scaled-down villager; everyone else varies a few percent around theirs.
static func scale_for(cast_id: String, named: bool, child: bool, height: float, seed_v: int) -> float:
	var body := CastRig.body_height(cast_id)
	if child:
		return clampf(height / body, 0.5, 0.9)
	if named:
		return 1.0
	return clampf(height / body, 0.94, 1.06) + float(absi(seed_v) % 5 - 2) * 0.006


## The clip an NPC loops while it stands still, and the walking clip it uses, from what
## it is doing. `work` is NPC.Work, `state` the NPC.St name, `role` the NPC.Role name.
static func action_for(work: int, state: String, role: String, talking: bool, seated: bool, seed_v: int) -> Dictionary:
	var gait := "walk"
	if role == "elder" or role == "hermit":
		gait = "walk_formal"
	if work == NPC.Work.CARRY:
		gait = "walk_carry"
	var action := ""
	if talking or state == "talk":
		action = "sit_talk" if seated else "talk"
	elif seated:
		action = "sit"
	else:
		match state:
			"work":
				action = _work_action(work, seed_v)
			"social":
				action = "talk" if seed_v % 2 == 0 else "idle_arms_folded"
	return {"action": action, "gait": gait, "stance": ""}


static func _work_action(work: int, seed_v: int) -> String:
	match work:
		NPC.Work.WHEEL:
			return "kneel_work"
		NPC.Work.LOOM:
			return "interact"
		NPC.Work.HOE:
			return "harvest" if seed_v % 2 == 0 else "sow"
		NPC.Work.CAST:
			return "throw"
		NPC.Work.LEAN:
			return "idle_arms_folded"
		NPC.Work.BLESS:
			return "cast"
		NPC.Work.PLAY:
			return "dance"
	return ""


# --- held things --------------------------------------------------------------------------
## Put the NPC's prop where a person carries it. Returns the prop and how to keep it
## right each frame: {"prop": Node3D, "upright": Node3D or null, "bow": bool}.
static func attach_prop(rig: Node3D, kind: String, scale_f: float) -> Dictionary:
	var out := {"prop": null, "upright": null, "bow": false}
	var prop: Node3D = null
	match kind:
		"staff", "staff_yoke":
			prop = _upright_in(rig, "R", Weapons.staff(), Vector3(0, 0.27 * scale_f, 0), out)
			prop.scale = Vector3.ONE * scale_f
		"kamandalu":
			prop = _upright_in(rig, "L", NPC.pot_mesh(0.52), Vector3(0, -0.15, 0), out)
		"sickle":
			prop = NPC.sickle_mesh()
			(rig.get("hand_attach")["R"] as Node3D).add_child(prop)
		"net":
			prop = _upright_in(rig, "R", NPC.net_mesh(), Vector3(0, 0.05, 0), out)
		"gada":
			prop = _upright_in(rig, "R", Weapons.gada(), Vector3(0, 0.05, 0), out)
		"bow":
			prop = Weapons.bow(0.94)
			(rig.get("hand_attach")["L"] as Node3D).add_child(prop)
			out["bow"] = true
		"pot_head":
			prop = NPC.pot_mesh(clampf(scale_f, 0.7, 1.1))
			_carry(rig, "Head", prop, Vector3(0, 0.21 * scale_f, 0), out)
		"basket":
			prop = NPC.basket_mesh()
			prop.scale = Vector3.ONE * 0.82
			_carry(rig, "Hips", prop, Vector3(0.0, -0.05, 0.0) + Vector3(0.24 * scale_f, 0, 0), out)
	out["prop"] = prop
	return out


## A prop in a hand that must stay upright however the wrist turns: it hangs off a holder
## node under the grip, and `keep_upright` straightens the holder every frame.
static func _upright_in(rig: Node3D, side: String, prop: Node3D, shift: Vector3, out: Dictionary) -> Node3D:
	var holder := Node3D.new()
	holder.name = "Upright"
	(rig.get("hand_attach")[side] as Node3D).add_child(holder)
	holder.add_child(prop)
	prop.position = shift
	out["upright"] = holder
	return prop


## A prop that rides on a body part without being held (a pot on the head, a basket on
## the hip). It follows the joint's position but keeps the rig's own upright orientation.
static func _carry(rig: Node3D, joint_name: String, prop: Node3D, shift: Vector3, out: Dictionary) -> void:
	var holder := Node3D.new()
	holder.name = "Carried"
	rig.add_child(holder)
	holder.add_child(prop)
	holder.set_meta("joint", joint_name)
	holder.set_meta("shift", shift)
	out["carried"] = holder


static func keep_upright(rig: Node3D, parts: Dictionary) -> void:
	var up: Node3D = parts.get("upright")
	if up != null:
		up.global_basis = rig.global_basis.orthonormalized()
	var carried: Node3D = parts.get("carried")
	if carried != null:
		var joint: Node3D = rig.get(String(carried.get_meta("joint")).to_lower())
		carried.global_position = joint.global_position + rig.global_basis.orthonormalized() * (carried.get_meta("shift") as Vector3)
		carried.global_basis = rig.global_basis.orthonormalized()
