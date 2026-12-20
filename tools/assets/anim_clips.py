"""Which source clips become which game clips, and how the hands sit in each.

The game asks for clips by the names on the left; `scripts/character/character_model.gd`
reads the same names. `loop` is applied on the Godot side.
"""

FINGERS = {"index": ("01", "02", "03"), "middle": ("01", "02", "03"), "ring": ("01", "02", "03"),
           "pinky": ("01", "02", "03"), "thumb": ("01", "02", "03")}

RELAXED = (18.0, 24.0, 14.0)
FIST = (68.0, 82.0, 48.0)
GRIP = {
    "none": {"l": RELAXED, "r": RELAXED},
    "bow": {"l": FIST, "r": (40.0, 60.0, 35.0)},     # bow hand closed, draw hand hooked
    "sword": {"l": RELAXED, "r": FIST},
    "both": {"l": FIST, "r": FIST},
}

G, M, C, R = "General.glb", "MovementBasic.glb", "CombatMelee.glb", "CombatRanged.glb"

CLIPS = {
    "idle": {"file": G, "src": "Idle_A", "loop": True},
    "idle_b": {"file": G, "src": "Idle_B", "loop": True},
    "interact": {"file": G, "src": "Interact"},
    "pickup": {"file": G, "src": "PickUp"},
    "use_item": {"file": G, "src": "Use_Item"},
    "throw": {"file": G, "src": "Throw"},
    "hit": {"file": G, "src": "Hit_A"},
    "hit_b": {"file": G, "src": "Hit_B"},
    "death": {"file": G, "src": "Death_A"},
    "death_b": {"file": G, "src": "Death_B"},
    "walk": {"file": M, "src": "Walking_A", "loop": True},
    "walk_b": {"file": M, "src": "Walking_B", "loop": True},
    "walk_slow": {"file": M, "src": "Walking_C", "loop": True},
    "run": {"file": M, "src": "Running_A", "loop": True},
    "sprint": {"file": M, "src": "Running_B", "loop": True},
    "jump_start": {"file": M, "src": "Jump_Start"},
    "jump_idle": {"file": M, "src": "Jump_Idle", "loop": True},
    "jump_land": {"file": M, "src": "Jump_Land"},
    "melee_slash": {"file": C, "src": "Melee_1H_Attack_Slice_Horizontal", "grip": "sword"},
    "melee_diagonal": {"file": C, "src": "Melee_1H_Attack_Slice_Diagonal", "grip": "sword"},
    "melee_chop": {"file": C, "src": "Melee_1H_Attack_Chop", "grip": "sword"},
    "melee_stab": {"file": C, "src": "Melee_1H_Attack_Stab", "grip": "sword"},
    "melee_heavy": {"file": C, "src": "Melee_2H_Attack_Chop", "grip": "both"},
    "melee_spin": {"file": C, "src": "Melee_2H_Attack_Spin", "grip": "both"},
    "block": {"file": C, "src": "Melee_Blocking", "loop": True, "grip": "sword"},
    "block_hit": {"file": C, "src": "Melee_Block_Hit", "grip": "sword"},
    "punch": {"file": C, "src": "Melee_Unarmed_Attack_Punch_A", "grip": "both"},
    "kick": {"file": C, "src": "Melee_Unarmed_Attack_Kick"},
    "bow_idle": {"file": R, "src": "Ranged_Bow_Idle", "loop": True, "grip": "bow"},
    "bow_draw": {"file": R, "src": "Ranged_Bow_Draw", "grip": "bow"},
    "bow_aim": {"file": R, "src": "Ranged_Bow_Aiming_Idle", "loop": True, "grip": "bow"},
    "bow_release": {"file": R, "src": "Ranged_Bow_Release", "grip": "bow"},
    "cast_raise": {"file": R, "src": "Ranged_Magic_Raise"},
    "cast": {"file": R, "src": "Ranged_Magic_Spellcasting", "loop": True},
    "cast_release": {"file": R, "src": "Ranged_Magic_Shoot"},
}
