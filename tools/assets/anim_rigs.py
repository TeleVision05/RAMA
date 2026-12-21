"""Source-rig profiles for the clip retargeter.

Each profile says how one animation library's skeleton lines up with the MPFB
game-engine skeleton the cast uses: which source bone drives which target bone,
whether the two limbs' rest directions must be aligned first, and which bone is
each bone's "next joint" (used to measure a limb's direction).
"""

SIDES = (("l", "L"), ("r", "R"))
FINGERS = ("index", "middle", "ring", "pinky", "thumb")


def target_children():
    """Next-joint table for the MPFB game-engine rig."""
    out = {}
    for s, _ in SIDES:
        out.update({f"clavicle_{s}": f"upperarm_{s}", f"upperarm_{s}": f"lowerarm_{s}",
                    f"lowerarm_{s}": f"hand_{s}", f"hand_{s}": f"middle_01_{s}",
                    f"thigh_{s}": f"calf_{s}", f"calf_{s}": f"foot_{s}", f"foot_{s}": f"ball_{s}"})
        for f in FINGERS:
            out[f"{f}_01_{s}"] = f"{f}_02_{s}"
            out[f"{f}_02_{s}"] = f"{f}_03_{s}"
    return out


def kaykit():
    """KayKit Rig_Medium: stubby stylised body, no fingers, no clavicles."""
    bones, children = {"pelvis": ("hips", False), "spine_01": ("spine", False),
                       "spine_02": ("chest", False), "head": ("head", False)}, {}
    for s, _ in SIDES:
        bones.update({f"upperarm_{s}": (f"upperarm.{s}", True), f"lowerarm_{s}": (f"lowerarm.{s}", True),
                      f"hand_{s}": (f"hand.{s}", True), f"thigh_{s}": (f"upperleg.{s}", True),
                      f"calf_{s}": (f"lowerleg.{s}", True), f"foot_{s}": (f"foot.{s}", True),
                      f"ball_{s}": (f"toes.{s}", False)})
        children.update({f"upperarm.{s}": f"lowerarm.{s}", f"lowerarm.{s}": f"wrist.{s}",
                         f"upperleg.{s}": f"lowerleg.{s}", f"lowerleg.{s}": f"foot.{s}",
                         f"foot.{s}": f"toes.{s}"})
    return {"name": "kaykit", "hips": "hips", "bones": bones, "children": children,
            "arm_drop_deg": 30.0, "fingers": False}


def quaternius():
    """Quaternius Universal Animation Library: realistic proportions, Rigify DEF bones."""
    bones = {"pelvis": ("DEF-hips", False), "spine_01": ("DEF-spine.001", False),
             "spine_02": ("DEF-spine.002", False), "spine_03": ("DEF-spine.003", False),
             "neck_01": ("DEF-neck", False), "head": ("DEF-head", False)}
    children = {}
    for s, S in SIDES:
        bones.update({f"clavicle_{s}": (f"DEF-shoulder.{S}", True),
                      f"upperarm_{s}": (f"DEF-upper_arm.{S}", True),
                      f"lowerarm_{s}": (f"DEF-forearm.{S}", True), f"hand_{s}": (f"DEF-hand.{S}", True),
                      f"thigh_{s}": (f"DEF-thigh.{S}", True), f"calf_{s}": (f"DEF-shin.{S}", True),
                      f"foot_{s}": (f"DEF-foot.{S}", True), f"ball_{s}": (f"DEF-toe.{S}", False)})
        children.update({f"DEF-shoulder.{S}": f"DEF-upper_arm.{S}", f"DEF-upper_arm.{S}": f"DEF-forearm.{S}",
                         f"DEF-forearm.{S}": f"DEF-hand.{S}", f"DEF-hand.{S}": f"DEF-f_middle.01.{S}",
                         f"DEF-thigh.{S}": f"DEF-shin.{S}", f"DEF-shin.{S}": f"DEF-foot.{S}",
                         f"DEF-foot.{S}": f"DEF-toe.{S}"})
        for f in FINGERS:
            src = "DEF-thumb" if f == "thumb" else f"DEF-f_{f}"
            for j in ("01", "02", "03"):
                bones[f"{f}_{j}_{s}"] = (f"{src}.{j}.{S}", True)
            children[f"{src}.01.{S}"] = f"{src}.02.{S}"
            children[f"{src}.02.{S}"] = f"{src}.03.{S}"
    return {"name": "quaternius", "hips": "DEF-hips", "bones": bones, "children": children,
            "arm_drop_deg": 0.0, "fingers": True}


def quaternius_ue():
    """Universal Animation Library 2: same body as above, exported with Unreal bone names,
    which are also the target's names (except a capitalised Head)."""
    children = target_children()
    bones = {"pelvis": ("pelvis", False), "spine_01": ("spine_01", False), "spine_02": ("spine_02", False),
             "spine_03": ("spine_03", False), "neck_01": ("neck_01", False), "head": ("Head", False)}
    for name in children:
        bones[name] = (name, True)
    for s, _ in SIDES:
        bones[f"ball_{s}"] = (f"ball_{s}", False)
        for f in FINGERS:
            bones[f"{f}_03_{s}"] = (f"{f}_03_{s}", True)
            children[f"{f}_03_{s}"] = f"{f}_04_leaf_{s}"
    return {"name": "quaternius_ue", "hips": "pelvis", "bones": bones, "children": children,
            "arm_drop_deg": 0.0, "fingers": True}


PROFILES = {"kaykit": kaykit, "quaternius": quaternius, "quaternius_ue": quaternius_ue}


def detect(armature):
    """Pick the profile whose hips bone this armature has."""
    for make in PROFILES.values():
        profile = make()
        if profile["hips"] in armature.data.bones:
            return profile
    raise RuntimeError(f"no retarget profile for armature {armature.name}")
