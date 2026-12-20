"""The cast: who each character is, in body and dress. Pure data, no Blender imports.

Each entry gives MPFB body macros, a skin tint, a stature (the scale the game
applies to the model) and a list of things worn, applied in order. Names in a
wear step that match PALETTE are replaced by that material.

Sources for the choices: Valmiki's own descriptions (Rama dark as a rain cloud,
Lakshmana and Sita golden, Hanuman tawny like a mountain of gold, Ravana dark as
a mass of collyrium with ten heads), and for dress the Bharhut and Sanchi reliefs.
"""

PALETTE = {
    # name: (rgb, metallic, roughness)
    "bark": ((0.30, 0.13, 0.04), 0.0, 0.92),
    "bark_pale": ((0.52, 0.36, 0.17), 0.0, 0.92),
    "ochre": ((0.72, 0.36, 0.07), 0.0, 0.85),
    "deer_hide": ((0.36, 0.22, 0.09), 0.0, 0.95),
    "black_hide": ((0.07, 0.06, 0.05), 0.0, 0.9),
    "cotton": ((0.62, 0.57, 0.46), 0.0, 0.85),
    "cotton_dull": ((0.56, 0.50, 0.40), 0.0, 0.9),
    "indigo": ((0.07, 0.11, 0.30), 0.0, 0.8),
    "madder": ((0.48, 0.07, 0.05), 0.0, 0.8),
    "saffron": ((0.86, 0.42, 0.04), 0.0, 0.75),
    "turmeric": ((0.86, 0.66, 0.08), 0.0, 0.7),
    "silk_gold": ((0.82, 0.60, 0.12), 0.25, 0.45),
    "silk_red": ((0.60, 0.05, 0.06), 0.1, 0.45),
    "silk_green": ((0.06, 0.32, 0.16), 0.1, 0.45),
    "silk_white": ((0.90, 0.88, 0.80), 0.1, 0.5),
    "silk_blue": ((0.08, 0.16, 0.46), 0.1, 0.45),
    "silk_purple": ((0.30, 0.07, 0.34), 0.1, 0.45),
    "gold": ((0.95, 0.66, 0.16), 1.0, 0.28),
    "bronze": ((0.55, 0.34, 0.14), 1.0, 0.42),
    "iron": ((0.16, 0.16, 0.18), 1.0, 0.5),
    "ruby": ((0.62, 0.02, 0.05), 0.2, 0.15),
    "emerald": ((0.02, 0.42, 0.18), 0.2, 0.15),
    "pearl": ((0.90, 0.88, 0.82), 0.3, 0.25),
    "thread": ((0.80, 0.74, 0.60), 0.0, 0.8),
    "rudraksha": ((0.26, 0.11, 0.05), 0.0, 0.7),
    "hair_black": ((0.028, 0.02, 0.016), 0.0, 0.5),
    "hair_brown": ((0.10, 0.055, 0.03), 0.0, 0.55),
    "hair_grey": ((0.46, 0.45, 0.43), 0.0, 0.6),
    "hair_white": ((0.86, 0.85, 0.80), 0.0, 0.6),
    "fur_tawny": ((0.50, 0.30, 0.12), 0.0, 0.95),
    "fur_gold": ((0.70, 0.46, 0.17), 0.0, 0.95),
    "fur_brown": ((0.30, 0.17, 0.08), 0.0, 0.95),
    "fur_grey": ((0.44, 0.40, 0.34), 0.0, 0.95),
    "ivory": ((0.88, 0.84, 0.70), 0.0, 0.4),
    "cane": ((0.52, 0.36, 0.16), 0.0, 0.7),
    "wood": ((0.24, 0.13, 0.06), 0.0, 0.7),
    "reed": ((0.72, 0.62, 0.38), 0.0, 0.7),
    "feather": ((0.82, 0.80, 0.74), 0.0, 0.8),
    "leather": ((0.22, 0.12, 0.06), 0.0, 0.75),
}

SKIN = {
    "megha": ((0.30, 0.44, 0.78), 1.10),     # megha-shyama: dark as a rain cloud
    "golden": ((1.00, 0.86, 0.68), 1.0),
    "wheat": ((0.90, 0.74, 0.58), 1.0),
    "brown": ((0.72, 0.56, 0.44), 1.05),
    "dark": ((0.50, 0.38, 0.30), 1.08),
    "ash": ((0.70, 0.62, 0.56), 1.0),
    "collyrium": ((0.30, 0.30, 0.36), 1.15),  # Ravana: a mass of black collyrium
    "copper": ((0.74, 0.40, 0.28), 1.08),
    "moss": ((0.42, 0.50, 0.36), 1.10),
    "fur_tawny": ((0.86, 0.56, 0.26), 1.0),
    "fur_gold": ((1.00, 0.72, 0.30), 0.95),
    "fur_brown": ((0.50, 0.32, 0.18), 1.05),
    "fur_grey": ((0.62, 0.58, 0.50), 1.0),
}


def body(gender=1.0, age=0.5, muscle=0.6, weight=0.45, skin="young_asian_male", **more):
    out = {"gender": gender, "age": age, "muscle": muscle, "weight": weight, "proportions": 0.8,
           "height": 0.55, "skin": skin}
    out.update(more)
    return out


MAN = body()
HERO = body(muscle=0.80, weight=0.44, proportions=0.85, height=0.62)
YOUTH = body(age=0.45, muscle=0.70, weight=0.42, proportions=0.85, height=0.60)
ELDER = body(age=0.82, muscle=0.35, weight=0.42, skin="old_asian_male", eyebrows="eyebrow001")
MATURE = body(age=0.66, muscle=0.55, weight=0.55, skin="middleage_asian_male")
BRUTE = body(muscle=1.0, weight=0.62, proportions=0.6, height=0.7, skin="middleage_asian_male")
WOMAN = body(gender=0.0, muscle=0.40, weight=0.42, skin="young_asian_female", cupsize=0.45, firmness=0.6,
             proportions=0.85)
MATRON = body(gender=0.0, age=0.66, muscle=0.35, weight=0.52, skin="middleage_asian_female", cupsize=0.5)
CRONE = body(gender=0.0, age=0.88, muscle=0.25, weight=0.40, skin="old_asian_female", cupsize=0.35)

JATA = [("hair_cap", {"mat": "hair_black"}), ("topknot", {"mat": "hair_black", "tie_mat": "bark_pale", "scale": 0.86}),
        ("back_locks", {"mat": "hair_black"})]
EXILE = [("antariya", {"mat": "bark"}), ("sash", {"mat": "madder"}), ("pleat_fall", {"mat": "bark"}),
         ("sacred_thread", {"mat": "thread"}), ("uttariya", {"mat": "deer_hide", "name": "Ajina"})] + JATA
QUIVER = [("quiver", {"wood": "wood", "cane": "cane", "feather": "feather", "shaft": "reed"})]
PRINCE = [("antariya", {"mat": "silk_gold", "hem": 0.16}), ("sash", {"mat": "silk_red"}),
          ("pleat_fall", {"mat": "silk_gold", "length": 0.22}), ("sacred_thread", {"mat": "thread"}),
          ("uttariya", {"mat": "silk_red"}), ("hair_cap", {"mat": "hair_black", "nape": 0.19}),
          ("kirita", {"gold": "gold", "jewel": "ruby"}), ("earrings", {"gold": "gold"}),
          ("necklace", {"mat": "gold", "drop": 0.085, "pendant": "ruby"}), ("armlets", {"mat": "gold"}),
          ("bangles", {"mat": "gold"})]


def rishi(hair="hair_white", cloth="ochre", beard_len=0.20):
    return [("wrap_skirt", {"mat": cloth, "hem": 0.11, "flare": 0.03}), ("sash", {"mat": "bark_pale", "tails": ()}),
            ("sacred_thread", {"mat": "thread"}), ("shawl", {"mat": cloth}),
            ("hair_cap", {"mat": hair}), ("topknot", {"mat": hair, "tie_mat": "bark_pale"}),
            ("back_locks", {"mat": hair, "count": 7}), ("beard", {"mat": hair, "length": beard_len}),
            ("moustache", {"mat": hair}), ("necklace", {"mat": "rudraksha", "drop": 0.12, "thick": 0.006})]


def townsman(cloth="cotton", turban="cotton", sash="indigo", hem=0.20):
    return [("antariya", {"mat": cloth, "hem": hem}), ("sash", {"mat": sash}), ("pleat_fall", {"mat": cloth}),
            ("hair_cap", {"mat": "hair_black"}), ("turban", {"mat": turban}), ("moustache", {"mat": "hair_black"})]


def lady(cloth, band, upper, jewels="gold", royal=False, hair="hair_black"):
    wear = [("wrap_skirt", {"mat": cloth}), ("breast_band", {"mat": band}),
            ("uttariya", {"mat": upper, "width": 0.078, "lift": 0.020}),
            ("girdle", {"mat": jewels, "clasp": "ruby" if royal else None}),
            ("hair_cap", {"mat": hair, "nape": 0.20, "fringe": 0.052}), ("braid", {"mat": hair, "tie_mat": jewels}),
            ("earrings", {"gold": jewels}), ("necklace", {"mat": jewels, "drop": 0.06}),
            ("bangles", {"mat": jewels, "count": 3 if royal else 2}), ("anklets", {"mat": jewels})]
    if royal:
        wear += [("necklace", {"mat": "pearl", "drop": 0.13, "name": "Muktahara", "pendant": "ruby"}),
                 ("diadem", {"gold": "gold", "jewel": "ruby"}), ("armlets", {"mat": "gold"})]
    return wear


def vanara(fur, crown=False, cloth="madder", jewel=True):
    wear = [("vanara_head", {}), ("face_skin", {"tint": (0.95, 0.56, 0.46)}), ("fur", {"colour": PALETTE[fur][0]}),
            ("antariya", {"mat": cloth, "hem": 0.30}), ("sash", {"mat": "turmeric"}), ("tail", {"mat": fur})]
    if jewel:
        wear += [("necklace", {"mat": "gold", "drop": 0.07}), ("armlets", {"mat": "gold"}), ("bangles", {"mat": "gold"})]
    if crown:
        wear += [("diadem", {"gold": "gold", "jewel": "ruby"})]
    return wear


def rakshasa(cloth="black_hide", armour="bronze", hair="hair_black", tusk=True, wild=True):
    wear = [("rakshasa_head", {}), ("eye_colour", {"tint": (1.0, 0.25, 0.18)}),
            ("antariya", {"mat": cloth, "hem": 0.26}), ("sash", {"mat": "madder"}),
            ("cuirass", {"mat": armour}), ("cross_belts", {"mat": "leather"}),
            ("hair_cap", {"mat": hair, "lift": 0.014, "nape": 0.21}),
            ("back_locks", {"mat": hair, "count": 9, "length": 0.42, "thick": 0.018}),
            ("armlets", {"mat": armour, "width": 0.02}), ("bangles", {"mat": armour})]
    if tusk:
        wear.insert(2, ("tusks", {"mat": "ivory"}))
    if not wild:
        wear = [w for w in wear if w[0] != "back_locks"]
    return wear


def who(body_spec, skin, wear, stature=1.0, **body_changes):
    spec = dict(body_spec)
    spec.update(body_changes)
    return {"body": spec, "skin": skin, "wear": wear, "stature": stature}


CAST = {
    # the house of Raghu
    "rama": who(HERO, "megha", EXILE + QUIVER + [("armlets", {"mat": "rudraksha", "width": 0.008})]),
    "rama_prince": who(HERO, "megha", PRINCE),
    "lakshmana": who(YOUTH, "golden", EXILE + QUIVER, stature=0.985, eyebrows="eyebrow003"),
    "lakshmana_prince": who(YOUTH, "golden", PRINCE, stature=0.985, eyebrows="eyebrow003"),
    "bharata": who(YOUTH, "megha", EXILE, stature=0.98, weight=0.40, eyebrows="eyebrow004"),
    "shatrughna": who(YOUTH, "golden", PRINCE, stature=0.975, eyebrows="eyebrow005"),
    "sita": who(WOMAN, "golden", lady("turmeric", "madder", "turmeric"), stature=0.93),
    "sita_royal": who(WOMAN, "golden", lady("silk_red", "silk_gold", "silk_gold", royal=True), stature=0.93),
    "dasharatha": who(ELDER, "wheat", [w for w in PRINCE if w[0] not in ("hair_cap", "uttariya")] + [
        ("hair_cap", {"mat": "hair_white", "nape": 0.19}), ("beard", {"mat": "hair_white", "length": 0.10}),
        ("moustache", {"mat": "hair_white"}), ("shawl", {"mat": "silk_purple"})], muscle=0.5, weight=0.55),
    "kausalya": who(MATRON, "wheat", lady("silk_white", "silk_gold", "silk_white", royal=True, hair="hair_grey"), 0.93),
    "kaikeyi": who(WOMAN, "golden", lady("silk_green", "silk_gold", "silk_purple", royal=True), 0.94, age=0.58),
    "sumitra": who(MATRON, "wheat", lady("silk_blue", "silk_gold", "silk_white", royal=True), 0.93),
    "manthara": who(CRONE, "brown", lady("cotton_dull", "indigo", "cotton_dull", jewels="bronze", hair="hair_grey"), 0.84),
    "janaka": who(MATURE, "wheat", PRINCE + [("beard", {"mat": "hair_black"}), ("moustache", {"mat": "hair_black"})]),
    "sumantra": who(MATURE, "brown", townsman("silk_white", "silk_red", "silk_gold", hem=0.14) + [
        ("necklace", {"mat": "gold", "drop": 0.08})]),
    # sages and ascetics
    "vishvamitra": who(ELDER, "brown", rishi(), muscle=0.5),
    "vasishtha": who(ELDER, "wheat", rishi(cloth="cotton", beard_len=0.26), age=0.9),
    "agastya": who(ELDER, "dark", rishi(hair="hair_grey", beard_len=0.14), stature=0.88, weight=0.6),
    "rishi": who(ELDER, "brown", rishi(hair="hair_grey", cloth="bark_pale", beard_len=0.16), age=0.74),
    "brahmachari": who(YOUTH, "brown", [("antariya", {"mat": "cotton_dull"}), ("sash", {"mat": "bark_pale"}),
                                        ("sacred_thread", {"mat": "thread"}), ("hair_cap", {"mat": "hair_black"}),
                                        ("topknot", {"mat": "hair_black", "tie_mat": "thread", "high": False})],
                       stature=0.94, muscle=0.4, age=0.40),
    "tapasvini": who(CRONE, "brown", [("wrap_skirt", {"mat": "bark_pale"}), ("breast_band", {"mat": "bark_pale"}),
                                      ("shawl", {"mat": "ochre"}), ("hair_cap", {"mat": "hair_white", "nape": 0.2}),
                                      ("low_bun", {"mat": "hair_white"}),
                                      ("necklace", {"mat": "rudraksha", "drop": 0.11, "thick": 0.006})], 0.88),
    # people of town, village and forest
    "villager_m": who(MAN, "brown", townsman()),
    "villager_m_b": who(MATURE, "dark", townsman("cotton_dull", "madder", "cotton", hem=0.26), eyebrows="eyebrow002"),
    "farmer": who(MAN, "dark", [("antariya", {"mat": "cotton_dull", "hem": 0.30}), ("sash", {"mat": "cotton"}),
                                ("hair_cap", {"mat": "hair_black"}), ("topknot", {"mat": "hair_black", "tie_mat": "cotton",
                                                                                 "high": False, "scale": 0.8})], muscle=0.7),
    "villager_f": who(WOMAN, "brown", lady("indigo", "madder", "cotton", jewels="bronze"), 0.92),
    "villager_f_b": who(MATRON, "dark", lady("madder", "cotton_dull", "turmeric", jewels="bronze"), 0.91),
    "guha": who(HERO, "dark", [("antariya", {"mat": "deer_hide", "hem": 0.30}), ("sash", {"mat": "leather"}),
                               ("cross_belts", {"mat": "leather"}), ("hair_cap", {"mat": "hair_black", "nape": 0.2}),
                               ("topknot", {"mat": "hair_black", "tie_mat": "madder", "high": False}),
                               ("moustache", {"mat": "hair_black"}), ("necklace", {"mat": "ivory", "drop": 0.07}),
                               ("armlets", {"mat": "bronze"})] + QUIVER, weight=0.5),
    "soldier": who(HERO, "brown", townsman("cotton", "madder", "madder") + [("cross_belts", {"mat": "leather"}),
                                                                             ("armlets", {"mat": "bronze"})] + QUIVER),
    # vanaras
    "hanuman": who(BRUTE, "dark", vanara("fur_gold") + [("sacred_thread", {"mat": "thread"})], 1.04, weight=0.5,
                   height=0.62),
    "sugriva": who(HERO, "dark", vanara("fur_tawny", crown=True)),
    "vali": who(BRUTE, "dark", vanara("fur_brown", crown=True) + [
        ("necklace", {"mat": "gold", "drop": 0.15, "thick": 0.008, "name": "IndraMala", "pendant": "gold"})], 1.08),
    "angada": who(YOUTH, "dark", vanara("fur_tawny", cloth="silk_green"), 0.97),
    "vanara": who(MAN, "dark", vanara("fur_brown", jewel=False), 0.96, muscle=0.75),
    "vanara_b": who(MAN, "dark", vanara("fur_grey", jewel=False, cloth="indigo"), 0.99, muscle=0.8, weight=0.55),
    # rakshasas
    "ravana": who(BRUTE, "collyrium", [("eye_colour", {"tint": (1.0, 0.30, 0.20)})] + [w for w in PRINCE if w[0] not in (
        "antariya", "uttariya", "pleat_fall")] + [("antariya", {"mat": "silk_red", "hem": 0.16}),
                                                 ("pleat_fall", {"mat": "silk_red", "length": 0.22}),
                                                 ("uttariya", {"mat": "silk_gold"}), ("moustache", {"mat": "hair_black"}),
                                                 ("necklace", {"mat": "pearl", "drop": 0.14, "name": "Muktahara"}),
                                                 ("extra_heads", {})], 1.16, weight=0.56),
    "kumbhakarna": who(BRUTE, "collyrium", rakshasa(cloth="madder", armour="gold"), 2.6, weight=0.85),
    "indrajit": who(HERO, "collyrium", rakshasa(cloth="silk_red", armour="gold", tusk=False, wild=False) + [
        ("kirita", {"gold": "gold", "jewel": "emerald", "height": 0.13})] + QUIVER, 1.08),
    "vibhishana": who(MATURE, "ash", [w for w in PRINCE if w[0] != "kirita"] + [("diadem", {"gold": "gold"}),
                                                                                 ("moustache", {"mat": "hair_black"})], 1.06),
    "khara": who(BRUTE, "copper", rakshasa(armour="iron"), 1.22),
    "maricha": who(MAN, "moss", rakshasa(cloth="deer_hide", armour="leather", tusk=False), 1.05, weight=0.36),
    "rakshasa": who(BRUTE, "moss", rakshasa(), 1.12),
    "rakshasa_b": who(BRUTE, "copper", rakshasa(cloth="indigo", armour="iron", hair="hair_brown"), 1.10, weight=0.5),
    "rakshasa_archer": who(HERO, "ash", rakshasa(cloth="madder", armour="leather", tusk=False) + QUIVER, 1.06),
    "shurpanakha": who(MATRON, "moss", [("rakshasa_head", {}), ("eye_colour", {"tint": (1.0, 0.3, 0.2)}),
                                        ("tusks", {"mat": "ivory", "size": 0.02})] + lady("black_hide", "madder",
                                                                                          "silk_purple", jewels="bronze"),
                       1.05, muscle=0.6, weight=0.6),
    "tataka": who(MATRON, "copper", [("rakshasa_head", {}), ("eye_colour", {"tint": (1.0, 0.3, 0.2)}),
                                     ("tusks", {"mat": "ivory"}), ("wrap_skirt", {"mat": "black_hide", "hem": 0.2}),
                                     ("breast_band", {"mat": "black_hide"}), ("hair_cap", {"mat": "hair_brown", "lift": 0.016,
                                                                                         "nape": 0.22}),
                                     ("back_locks", {"mat": "hair_brown", "count": 11, "length": 0.5, "thick": 0.02}),
                                     ("necklace", {"mat": "ivory", "drop": 0.12, "thick": 0.008})], 1.9, muscle=0.8,
                  weight=0.7),
    "rakshasi": who(MATRON, "ash", [("rakshasa_head", {}), ("eye_colour", {"tint": (1.0, 0.3, 0.2)})] + lady(
        "indigo", "black_hide", "madder", jewels="bronze"), 1.04, muscle=0.6),
}
