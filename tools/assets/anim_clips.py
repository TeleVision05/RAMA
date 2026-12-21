"""Which source clips become which game clips, and how the hands sit in each.

The game asks for clips by the names on the left (`scripts/player/humanoid_model.gd`
reads the same names); looping is decided on the Godot side. Locomotion, melee,
reactions and seated clips come from the Quaternius Universal Animation Library
(CC0, realistic proportions); only the bow clips and a few heavy attacks come from
KayKit (CC0), the one free set that has them.
"""

FINGER_JOINTS = ("01", "02", "03")
RELAXED = (18.0, 24.0, 14.0)
FIST = (68.0, 82.0, 48.0)
HOOK = (40.0, 60.0, 35.0)
GRIP = {
    "none": {"l": RELAXED, "r": RELAXED},
    "bow": {"l": FIST, "r": HOOK},        # bow hand closed, draw hand hooked on the string
    "sword": {"l": RELAXED, "r": FIST},
    "both": {"l": FIST, "r": FIST},
}

U1, U2 = "AnimationLibrary_Godot_Standard.glb", "UAL2_Standard.glb"
K_MELEE, K_RANGED = "CombatMelee.glb", "CombatRanged.glb"

CLIPS = {
    # standing and talking
    "idle": {"file": U1, "src": "Idle_Loop"},
    "idle_arms_folded": {"file": U2, "src": "Idle_FoldArms_Loop"},
    "talk": {"file": U1, "src": "Idle_Talking_Loop"},
    "yes": {"file": U2, "src": "Yes"},
    "no": {"file": U2, "src": "Idle_No_Loop"},
    # moving
    "walk": {"file": U1, "src": "Walk_Loop"},
    "walk_formal": {"file": U1, "src": "Walk_Formal_Loop"},
    "walk_carry": {"file": U2, "src": "Walk_Carry_Loop"},
    "run": {"file": U1, "src": "Jog_Fwd_Loop"},
    "sprint": {"file": U1, "src": "Sprint_Loop"},
    "crouch_idle": {"file": U1, "src": "Crouch_Idle_Loop"},
    "crouch_walk": {"file": U1, "src": "Crouch_Fwd_Loop"},
    "jump_start": {"file": U1, "src": "Jump_Start"},
    "jump_idle": {"file": U1, "src": "Jump_Loop"},
    "jump_land": {"file": U1, "src": "Jump_Land"},
    "roll": {"file": U1, "src": "Roll"},
    "swim": {"file": U1, "src": "Swim_Fwd_Loop"},
    "swim_idle": {"file": U1, "src": "Swim_Idle_Loop"},
    "push": {"file": U1, "src": "Push_Loop"},
    # seated, kneeling, resting
    "sit_down": {"file": U1, "src": "Sitting_Enter"},
    "sit": {"file": U1, "src": "Sitting_Idle_Loop"},
    "sit_talk": {"file": U1, "src": "Sitting_Talking_Loop"},
    "stand_up": {"file": U1, "src": "Sitting_Exit"},
    "kneel_work": {"file": U1, "src": "Fixing_Kneeling"},
    "rise_from_ground": {"file": U2, "src": "LayToIdle"},
    # daily work
    "interact": {"file": U1, "src": "Interact"},
    "pickup": {"file": U1, "src": "PickUp_Table"},
    "consume": {"file": U2, "src": "Consume"},
    "harvest": {"file": U2, "src": "Farm_Harvest"},
    "sow": {"file": U2, "src": "Farm_PlantSeed"},
    "pour_water": {"file": U2, "src": "Farm_Watering"},
    "chop_wood": {"file": U2, "src": "TreeChopping_Loop", "grip": "both"},
    "dance": {"file": U1, "src": "Dance_Loop"},
    # reactions
    "hit": {"file": U1, "src": "Hit_Chest"},
    "hit_b": {"file": U1, "src": "Hit_Head"},
    "knockback": {"file": U2, "src": "Hit_Knockback"},
    "death": {"file": U1, "src": "Death01"},
    # melee
    "sword_idle": {"file": U1, "src": "Sword_Idle", "grip": "sword"},
    "melee_slash": {"file": U1, "src": "Sword_Attack", "grip": "sword"},
    "melee_quick": {"file": U2, "src": "Sword_Regular_A", "grip": "sword"},
    "melee_diagonal": {"file": U2, "src": "Sword_Regular_B", "grip": "sword"},
    "melee_chop": {"file": U2, "src": "Sword_Regular_C", "grip": "sword"},
    "melee_combo": {"file": U2, "src": "Sword_Regular_Combo", "grip": "sword"},
    "block": {"file": U2, "src": "Sword_Block", "grip": "sword"},
    "punch": {"file": U1, "src": "Punch_Jab", "grip": "both"},
    "punch_b": {"file": U1, "src": "Punch_Cross", "grip": "both"},
    "hook": {"file": U2, "src": "Melee_Hook", "grip": "both"},
    "throw": {"file": U2, "src": "OverhandThrow"},
    "melee_heavy": {"file": K_MELEE, "src": "Melee_2H_Attack_Chop", "grip": "both"},
    "melee_spin": {"file": K_MELEE, "src": "Melee_2H_Attack_Spin", "grip": "both"},
    "melee_stab": {"file": K_MELEE, "src": "Melee_1H_Attack_Stab", "grip": "sword"},
    "kick": {"file": K_MELEE, "src": "Melee_Unarmed_Attack_Kick"},
    # astra invocation
    "cast_raise": {"file": U1, "src": "Spell_Simple_Enter"},
    "cast": {"file": U1, "src": "Spell_Simple_Idle_Loop"},
    "cast_release": {"file": U1, "src": "Spell_Simple_Shoot"},
    "cast_lower": {"file": U1, "src": "Spell_Simple_Exit"},
    # archery
    "bow_idle": {"file": K_RANGED, "src": "Ranged_Bow_Idle", "grip": "bow"},
    "bow_draw": {"file": K_RANGED, "src": "Ranged_Bow_Draw", "grip": "bow"},
    "bow_aim": {"file": K_RANGED, "src": "Ranged_Bow_Aiming_Idle", "grip": "bow"},
    "bow_release": {"file": K_RANGED, "src": "Ranged_Bow_Release", "grip": "bow"},
}
