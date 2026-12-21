# RAMA: the overhaul

Written 2026-12-21 from the code on branch `overhaul/v2-assets-and-story`. The first version of
this file (2026-09-25) was a plan for four tracks: true 3D vegetation, rendering and
atmosphere, characters and creatures, content. What landed, and what is left, is below; the
order of future work is in `ROADMAP.md`.

## What changed

| track | state on 2026-12-21 | where |
|---|---|---|
| Characters | **Replaced.** 46 rigged characters built in Blender on one skeleton | `tools/assets/cast/`, `assets/models/cast/`, `scripts/player/cast_*.gd`, `humanoid_model.gd` |
| Animation | **Replaced.** One baked library of 60 clips and two grip poses | `tools/assets/retarget_anims.py`, `assets/models/cast/anim_library.glb` |
| Buildings and props | **Replaced** for the village and the story sets: 70 models (counted 2026-12-21; 39 when this file was first rewritten) | `tools/assets/props/`, `assets/models/props/`, `scripts/world/prop_library.gd`, `village_builder.gd` |
| Vegetation | **Reworked** as leaf-cluster card canopies, plus nine added Indian species | `scripts/world/flora_*.gd`, `tools/assets/flora/gen_leaf_cards.py` |
| Story | **New.** Six kandas, choices, virtues, bonds, a Grantha codex, free play | `scripts/story/` |
| Rendering and atmosphere | Not started as a track | see `ROADMAP.md` |
| Story sets, hilltop shrine, ruins | **Merged** (gate green on `1f478b1`, 2026-12-21). Ten sets; the shrine is the timber and brick `apsidal_chaitya`; ruins are brick and timber; `settlement.gd` split into `settlement_*.gd` | `scripts/world/story_plan*.gd`, `story_sets*.gd`, `architecture.gd`, `settlement_ruins.gd` |

The first plan's rule that every plant be real geometry, never a flat card, did not survive:
the forest is now built from leaf-cluster cards (`FloraCards`, `flora_cards.gd`). Whether that
reads well in the game has not been checked by renders in this pass.

## How the assets are made

### Characters

`tools/assets/cast/build_all.sh <out_dir> [cast_id ...]` runs Blender in the background, four
characters at a time, one `build_cast.py` run per character (Blender path hard-coded to
`/Applications/Blender.app`). The cast is data in `specs.py`; the ids and metadata the game
reads are in `assets/models/cast/cast.json` (46 entries).

1. **Body.** `castkit.py` builds an MPFB2 body (MakeHuman for Blender) from macro settings,
   with MPFB's game-engine skeleton and weights, so every character has the same bones at the
   same node path and one animation library fits all.
2. **Dress.** `garments.py`, `headgear.py` and `ornaments.py` cut garment shells out of the body
   itself and lay cords on it by ray casts; the vocabulary follows the Bharhut and Sanchi
   reliefs. Sashes, pleats, braids and tails get spring-bone chains named `sp_<chain>_NN`; in
   the game `SpringBoneSimulator3D` drives them (`HumanoidModel.SPRING`).
3. **Species.** `species.py` reshapes the head for vanaras and rakshasas, adds tails and tusks,
   and builds Ravana's ten heads. `coat.py` paints a vanara's fur into the body texture and
   swells the mesh where the fur is thick, because a separate fur shell left a visible rim.
4. **Two draw calls.** `atlas.py` packs the face textures into a strip of the body atlas and
   every flat costume colour into a 64-cell palette (8 × 8 cells of 32 px, with metalness and
   roughness in a matching texture). A character is one body surface and one costume surface.
5. **Export.** `build_cast.py` writes `<cast_id>.glb`.

Loader and use in the game: `scripts/player/humanoid_model.gd` (loads the GLB and the library,
spring settings, grips), `cast_modifier.gd` (grip, aim lean and head look laid over the clip),
`cast_rig.gd` (a stand-in for `ProcRig` that keeps the joint nodes the rest of the game reads),
`cast_driver.gd` (which clip plays), `cast_gear.gd` (weapons in hand), `cast_npc.gd` and
`cast_enemy.gd` (which model a villager or enemy is). Legacy `ProcRig` code is still in
`scripts/player/proc_rig*.gd`.

The four Quaternius Ultimate Modular character meshes are no longer used and have been removed
(`assets/models/characters/` no longer exists). The runtime retargeter `humanoid_retarget.gd` is gone;
the test `tests/humanoid_retarget_test.gd` now guards the baked library instead.

### Animation

`tools/assets/anim_clips.py` maps each game clip name to a source clip (60 clips: 34 from
Universal Animation Library 1, 18 from library 2, 4 from KayKit `CombatMelee`, 4 from KayKit
`CombatRanged`) and defines four hand grips (none, bow, sword, both). `retarget_anims.py` takes
each source bone's rotation away from its rest pose and applies the same delta to the target
bone after aligning rest directions, so a T-pose source and the A-pose MPFB rig agree; only
rotations are keyed, with hip travel scaled by hip height. `build_anim_library.sh` bakes the
library onto `assets/models/cast/rama.glb`. The Quaternius sources are fetched by
`tools/assets/fetch_sources.sh` into a gitignored folder and are not committed. The KayKit
sources are in `tools/assets/kaykit/` (moved 2026-12-21; not imported or exported by Godot).

### Buildings and props

One Blender script per prop in `tools/assets/props/` (`make_*.py`, helpers in `propkit.py` and
`parts*.py`), built together by `tools/assets/props/build_all.sh` into `assets/models/props/`
(70 `.glb` files on 2026-12-21: the village, the story sets, the ruins and the gather spots). Colour is a shared palette texture, each surface pointing its UVs at one
texel, so props share a handful of materials and `StaticMerge` can batch them
(`scripts/world/prop_library.gd`). `scripts/world/village_builder.gd` lays out Panchavati as a
ring of houses round a green, with the tree shrine and well on it, a torana where the path
enters, granaries and carts at the edge and the hermitage a little apart.

### Story sets

`scripts/world/story_plan*.gd` works out, from the world map alone, where each of ten sets
stands (Vishvamitra's hermitage, Janaka's bow hall, the court of Ayodhya, Guha's landing,
Rama's hermitages, Shabari's hut, the vanara hill, the causeway shore, Lanka's grove and
pavilion); it runs before the forest and village so neither grows through a set.
`story_sets*.gd` dresses each from `PropLibrary` models, and refuses a prop that would land on a
quest point, an NPC's post or a gather spot. The hilltop shrine is `apsidal_chaitya`
(timber and brick), the ruins are brick and timber (`settlement_ruins.gd`; `arch_ruins.gd` is
gone), and the gather spots (fruit, roots, firewood, water) have models. The `sets` suite checks
that every prop exists and stands on the ground, off the spawn circle and the roads. Checked from
fixed cameras only, not by walking each set. Known: the Ashoka grove's brick plinth shows a thin
gap on its downhill edge; the sabha, torana, tree shrine and vedika still use sandstone-coloured
materials, and `arch_mats.gd` still has "carved" stone and `arch_meshes.gd` flagstones.

### Forest

`scripts/world/flora_*.gd` build canopies from leaf-cluster cards using atlases made by
`tools/assets/flora/gen_leaf_cards.py`. `FloraSpecies` holds 16 ids: the original banyan,
palm, mango, sal, dead tree, bush and rock, plus nine added species (pipal, ashoka, jamun,
arjuna, bamboo, plantain, tulsi, kusha, lotus).

### What was evaluated and not used

| tool | what was found (project owner's notes, 2026-12-21) | verdict |
|---|---|---|
| MPFB2 | human bodies with a game-engine rig, the tool is GPL and the bodies and textures it exports are CC0 | used |
| Blender Python | precise control of props and dress | used |
| Quaternius and KayKit clips | CC0 motion that retargets cleanly | used |
| mflux (Z-Image Turbo) | fast concept images | used for concept images only |
| TripoSR | fast, blobby shapes, no rig | not used |
| Hunyuan3D 2.1 (Mac port) | good shapes, texture stage broken on this machine, restrictive licence | not used |
| build123d | precise shapes, colour-only materials | not used |
| TRELLIS.2 | weights are gated and need the owner's Hugging Face login | blocked |

The trial runs are not in the repository, so these verdicts cannot be re-derived from it. No
mesh from an image-to-3D model ships in the game.

## The story

`scripts/story/`: `story_data.gd` is the front door; the chapters are in `data/` (one file per
kanda, a `_scenes` file with the later scenes of Aranya, Ayodhya, Kishkindha and Sundara, `counsel.gd`
for free-play choices, `freeplay.gd`, `yuddha_end.gd` for the coronation and endings). Counted
2026-12-21: 46 choices, each with one canon option marked "As Valmiki tells it" (40 sourced to
Valmiki, 6 invented errands marked as the spirit of the telling); 16 quests; 57 Grantha entries;
25 NPCs; 6 endings. State (virtues, bonds, choice log, Grantha, chapter marks) is
`story_state.gd` and is saved with the game (`max_arrows` too). Behaviour fixed after two code
reviews and a re-review, each with a test: saving and loading are refused during a conversation, and saving while Rama is down;
the pause menu's Save and Load, and Continue and Load on the title screen, all go through
`Game.save_game`, `Game.load_game` and `Game.apply_state` (`MainMenu.restore_into`); a load repairs
the chapter chain (a complete kanda whose successor never started starts it,
`QuestSystem._reconcile_chain`); the in-game day advances at midnight (`Game._count_midnight`; it
never did before, and the once-a-day offers and gather spots depend on it); repeatable free-play
quests pay virtue and bond for the first 3 runs only (`StoryFreeplay.PAID_RUNS`). `tests/story_validate.gd` checks the data
(banned words, missing nodes, unreachable lines) and `story_test.gd` walks it.

## Rules for every change

1. **Verify by looking.** Render close-ups, read the PNGs. A claim without a screenshot is not a result.
2. **`tools/run_tests.sh` must stay green.** 23 suites (all passed on `1f478b1`, 2026-12-21). Do not weaken a test to pass.
3. **Commit gate is real.** `gdlint` plus the fast suites run pre-commit. Never `--no-verify`.
4. **Measure performance** with `tests/perf_test.gd` and `tests/probes/draw_audit.gd` on a quiet
   machine. The gate is 20 fps; the target is 60. Do not silently trade the whole frame for leaves.
