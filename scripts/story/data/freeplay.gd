class_name StoryFreeplay
extends RefCounted
## What the player does between the beats of the story: guarding a rite, living off the
## forest for a day, archery trials, and small errands with a choice each. All of these
## are optional, and the repeatable ones can be taken again once they are done.

const D = preload("res://scripts/story/story_dsl.gd")

const SAGES_AT := Vector2(-176.0, 20.0)
const TRIAL_AT := Vector2(-284.0, 92.0)
const HEARTH := Vector2(-120.0, 44.0)
## A repeatable errand pays its virtue and bond rewards only for the first PAID_RUNS times
## it is finished (counted by the `done_<quest>` flag); after that it still pays its goods.
const PAID_RUNS := 3


static func quests() -> Dictionary:
	var out: Dictionary = {}
	out["q_guard_rite"] = _guard_rite()
	out["q_forest_day"] = _forest_day()
	out["q_trial_vishvamitra"] = _trial(
		"Vishvamitra's Trial", "Vishvamitra", "vishvamitra", "Hear Vishvamitra's trial of the bow", "shot_v"
	)
	out["q_trial_agastya"] = _trial("Agastya's Trial", "Agastya", "agastya", "Hear Agastya's trial of the bow", "shot_a")
	out["q_errand_jars"] = _errand(
		"A Jar for the Road", "Ghatikara the potter wants a water jar carried to a stranger on the paddy road.", "ghatikara",
		"Take the water jar to the roadside by the paddy fields", WorldMap.P_FIELDS, "sc_free_water", {"items": {"arrow_bundle": 1}}
	)
	out["q_errand_nets"] = _errand(
		"Kevat's Fish", "Kevat the fisherman has fish to send to the crossing, where a hungry family waits.", "kevat",
		"Carry Kevat's fish to the crossing", WorldMap.P_FORD, "sc_free_fish", {"items": {"healing_salve": 1}}
	)
	out["q_errand_boundary"] = _errand(
		"The Boundary Stone", "Two farmers quarrel over a boundary stone, and Halin asks Rama to settle it fairly.", "halin",
		"Judge the quarrel at the boundary stone", WorldMap.P_FIELDS + Vector2(24.0, 10.0), "sc_free_boundary", {"items": {"mango": 2}}
	)
	return out


static func _guard_rite() -> Dictionary:
	return {
		"title": "Guard the Rite",
		"category": "Ashrama protection",
		"summary": "The sages of Dandaka cannot keep their fire alive while rakshasas prowl. Rama has promised them his protection.",
		"repeatable": true,
		"objectives": [
			D.obj("ask", "talk_to", "Hear what the sage needs guarded", SAGES_AT, {"target": "sutikshna", "radius": 26.0}),
			D.obj(
				"clear", "kill", "Clear the rakshasas from their camp at Janasthana", Vector2(-189.0, -23.0),
				{"count": 3, "after": ["ask"], "radius": 60.0, "spawn": {"kind": 0, "at": Vector2(-189.0, -23.0), "count": 3}}
			),
			D.obj(
				"report", "talk_to", "Tell Sutikshna the rite is safe", SAGES_AT,
				{"target": "sutikshna", "after": ["clear"], "radius": 26.0}
			),
		],
		"rewards": {"arrows": 8, "notify": "The sages light their fire again. The smoke rises straight."},
	}


static func _forest_day() -> Dictionary:
	return {
		"title": "A Day in the Forest",
		"category": "Forest living",
		"summary": "Gather fruit, roots, firewood and water for the hermitage, and bring them home to Sita.",
		"repeatable": true,
		"objectives": [
			D.obj("fruit", "collect", "Gather forest fruit", HEARTH, {"target": "forest_fruit", "count": 3, "radius": 60.0}),
			D.obj("roots", "collect", "Dig edible roots", HEARTH, {"target": "forest_roots", "count": 2, "radius": 60.0}),
			D.obj("wood", "collect", "Gather dry firewood", HEARTH, {"target": "firewood", "count": 3, "radius": 60.0}),
			D.obj("water", "collect", "Fill the jars at the river", HEARTH, {"target": "water_jar", "count": 2, "radius": 60.0}),
			D.obj(
				"report", "talk_to", "Bring it all home to Sita", HEARTH,
				{"target": "sita", "after": ["fruit", "roots", "wood", "water"], "radius": 24.0}
			),
		],
		"rewards": {"notify": "The hermitage is fed for the day. Sita and Lakshmana are glad of it."},
	}


static func _trial(title: String, who: String, npc: String, ask_text: String, shot_id: String) -> Dictionary:
	return {
		"title": title,
		"category": "Archery trial",
		"summary": "%s has set a trial: send one arrow through the seven sala trees at the western trial stone." % who,
		"objectives": [
			D.obj("ask", "talk_to", ask_text, null, {"target": npc, "radius": 26.0}),
			D.obj(
				shot_id, "interact", "Loose an arrow through the seven sala trees at the trial stone", TRIAL_AT,
				{"target": "sapta_tala", "after": ["ask"], "radius": 24.0}
			),
			D.obj("report", "talk_to", "Tell %s how the arrow flew" % who, null, {"target": npc, "after": [shot_id], "radius": 26.0}),
		],
		"rewards": {"arrows": 10, "notify": "The trial is passed."},
	}


static func _errand(
	title: String, summary: String, giver: String, go_text: String, at: Vector2, scene: String, rewards: Dictionary
)-> Dictionary:
	return {
		"title": title,
		"category": "Pilgrim errand",
		"summary": summary,
		"objectives": [
			D.obj("ask", "talk_to", "Hear the errand", null, {"target": giver, "radius": 26.0}),
			D.obj("go", "talk_to", go_text, at, {"target": "scene_" + scene, "after": ["ask"], "scene": scene, "radius": 24.0}),
		],
		"rewards": rewards,
	}


# ===========================================================================
static func trees() -> Dictionary:
	return D.merge_trees([_offers(), _reports(), StoryCounsel.trees()])


static func _offers() -> Dictionary:
	return {
		"potter": {
			"entries": [{"node": "fp_jars_offer", "condition": ["seen:k_intro", "!seen:fp_jars_offer"]}],
			"nodes": {
				"fp_jars_offer": D.line(
					"A traveller on the paddy road asked for water this morning, and I had no jar to give him. Take this one to him, by "
						+ "the fields.",
					"",
					"Ghatikara",
					["give:water_jar:1", "quest_start:q_errand_jars"],
				),
			},
		},
		"fisherman": {
			"entries": [{"node": "fp_fish_offer", "condition": ["seen:kv_intro", "!seen:fp_fish_offer"]}],
			"nodes": {
				"fp_fish_offer": D.line(
					"I have three fish too many, and a hungry family at the crossing. Carry them for me? Keep them wrapped in leaf.", "",
					"Kevat", ["give:fish:3", "quest_start:q_errand_nets"]
				),
			},
		},
		"farmer": {
			"entries": [{"node": "fp_boundary_offer", "condition": ["seen:f_intro", "!seen:fp_boundary_offer"]}],
			"nodes": {
				"fp_boundary_offer": D.line(
					"Two neighbours have shouted over a boundary stone all week. Neither will hear me. Go to the stone by the fields, "
						+ "and judge it fairly. They both think they are fair.",
					"",
					"Halin",
					["quest_start:q_errand_boundary"],
				),
			},
		},
		"sita": {
			"entries": [
				{"node": "fp_day_offer", "condition": ["!quest:q_aranya_kanda:none", "!quest:q_forest_day:active", "newday:forest_day_offer"]},
			],
			"nodes": {
				"fp_day_offer": D.ask(
					"The hermitage needs fruit, roots, firewood and water. Will you gather what you can, and bring it here? We will eat it "
						+ "tonight.",
					[D.opt("Gladly.", "fp_day_yes", ["quest_start:q_forest_day"]), D.opt("Not today.", "")],
					"Sita",
					["markday:forest_day_offer"]
				),
				"fp_day_yes": D.line("Then the day is ours. I will keep the fire.", "", "Sita"),
			},
		},
	}


static func _reports() -> Dictionary:
	return {
		"sita": {
			"entries": [
				{"node": "fp_day_report", "condition": ["live:q_forest_day:report", "count:done_q_forest_day<%d" % PAID_RUNS]},
				{"node": "fp_day_report_plain", "condition": "live:q_forest_day:report"},
			],
			"nodes": {
				"fp_day_report": D.line(
					"You have remembered everything. It is a good day's work. Come and sit.",
					"",
					"Sita",
					[
						"take:forest_fruit:3", "take:forest_roots:2", "take:firewood:3", "take:water_jar:2", "bond:sita:+4",
						"bond:lakshmana:+3", "virtue:karuna:+1", "quest_advance:q_forest_day:report"
					],
				),
				"fp_day_report_plain": D.line(
					"Again you have remembered everything. Come and sit.", "", "Sita",
					["take:forest_fruit:3", "take:forest_roots:2", "take:firewood:3", "take:water_jar:2", "quest_advance:q_forest_day:report"]
				),
			},
		},
		"vishvamitra": {
			"entries": [
				{"node": "fp_vm_offer", "condition": ["quest:q_bala_kanda:complete", "!seen:fp_vm_offer"]},
				{"node": "fp_vm_report", "condition": "live:q_trial_vishvamitra:report"},
				{"node": "fp_vm_ask", "condition": "live:q_trial_vishvamitra:ask"},
			],
			"nodes": {
				"fp_vm_offer": D.line(
					"A bow that has not been tried is a promise. At the western trial stone stand seven sala trees. Send one arrow "
						+ "through them all.",
					"",
					"Vishvamitra",
					["quest_start:q_trial_vishvamitra"],
				),
				"fp_vm_ask": D.line(
					"Seven trees, one arrow. The trial stone is in the west, on the ridge of Rishyamukha.", "", "Vishvamitra",
					["quest_advance:q_trial_vishvamitra:ask"]
				),
				"fp_vm_report": D.line(
					"The trees are pierced. You have a steady hand. Keep your arrows for those who deserve them.", "", "Vishvamitra",
					["virtue:shaurya:+2", "quest_advance:q_trial_vishvamitra:report"]
				),
			},
		},
		"agastya": {
			"entries": [
				{"node": "fp_ag_offer", "condition": ["quest:q_aranya_kanda:complete", "!seen:fp_ag_offer"]},
				{"node": "fp_ag_report", "condition": "live:q_trial_agastya:report"},
				{"node": "fp_ag_ask", "condition": "live:q_trial_agastya:ask"},
			],
			"nodes": {
				"fp_ag_offer": D.line(
					"I have a trial for you. At the western trial stone stand seven sala trees. Send one arrow through all of them.", "",
					"Maharshi Agastya", ["quest_start:q_trial_agastya"]
				),
				"fp_ag_ask": D.line(
					"Seven trees, one arrow. The trial stone is on the ridge of Rishyamukha, in the west.", "", "Maharshi Agastya",
					["quest_advance:q_trial_agastya:ask"]
				),
				"fp_ag_report": D.line(
					"A clean shot. The bow of Vishnu is not lighter for those who skip the practice. Take these, and keep them for the "
						+ "sages.",
					"",
					"Maharshi Agastya",
					["virtue:shaurya:+2", "boon:max_arrows:5", "quest_advance:q_trial_agastya:report"],
				),
			},
		},
	}
