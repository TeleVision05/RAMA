# RAMA: roadmap

Short entry point. What the overhaul changed and how the assets are made is `OVERHAUL.md`;
the history of what was built and what broke up to 2026-11-13 is `DEVELOPMENT_LOG.md`; the
systems and their contracts are `ARCHITECTURE.md`. This file says where the project stands
and what comes next, in order.

## Current state (2026-12-21)

**A large overhaul has landed on `overhaul/v2-assets-and-story`.** The full gate was run on
`1f478b1` on 2026-12-21 and ended `== ALL PASS: 23 pass ==` (`build/final_gate.log`, main
checkout). `perf` reported a mean of 23.65 ms (42 fps) and a worst leg, the badlands, of
26.26 ms (38 fps), CPU frame times at a load average of 4.7: indicative only.

- Engine: Godot 4.7.2 (Forward+ / Metal), found from `$GODOT`, `PATH`, or `~/tools/Godot.app`.
- **Characters:** 46 rigged characters (every human, vanara and rakshasa) in
  `assets/models/cast/`, built in Blender from MPFB2 bodies by `tools/assets/cast/`, one
  skeleton, two draw calls each. The four Quaternius meshes are no longer used.
- **Animation:** one baked library of 60 clips and two grip poses, retargeted offline from
  Quaternius Universal Animation Library 1 and 2 and KayKit clips. Spring bones drive sashes,
  pleats, braids and tails.
- **Buildings and props:** 70 models in `assets/models/props/` from Blender scripts in
  `tools/assets/props/`; the village is laid out by `scripts/world/village_builder.gd`.
- **Story sets, temple and ruins (merged):** ten sets for the six kandas
  (`scripts/world/story_plan*.gd`, `story_sets*.gd`): Vishvamitra's hermitage, Janaka's bow hall,
  the court of Ayodhya, Guha's landing, Rama's hermitages, Shabari's hut, the vanara hill, the
  causeway shore and Lanka. The hilltop shrine is the timber and brick `apsidal_chaitya`, the
  ruins are brick and timber (`arch_ruins.gd` is gone), gather spots have models, and
  `settlement.gd` is split into `settlement_*.gd` (255 lines left). The `sets` suite guards them.
- **Forest:** leaf-cluster card canopies and nine added Indian species.
- **Story:** six kandas (Sundara is new), 46 choices each with one canon option, four virtues,
  bonds, a choice log, a 57-entry Grantha codex, 16 quests, 25 NPCs, 6 endings, and free play.
  Counts are from the data on 2026-12-21.
- Generated, as before: textures, sound and music by Python in `tools/`; terrain, water, sky,
  wildlife, monuments, shrines and weapons in GDScript. Licensed CC0 content is listed in
  `assets/CREDITS.md`.
- Test gate: `tools/run_tests.sh`, 23 suites (19 headless, 4 render, 7 in `--fast`; counted
  from `tools/gate_suites.py` on 2026-12-21).

**What is not verified.** The whole story played through by a person; the sets walked one by
one (they were checked from fixed cameras); frame rate on an idle machine; and whether the new
forest reads well in close-up renders.

## Known gaps and bugs

| area | gap | where |
|---|---|---|
| performance | Frame rate measured once on the overhaul tree (2026-12-21, load 4.7, mean 42 fps), not on an idle machine. The old 2026-11-13 figures are dropped. `perf` needs a run with nothing else on the machine; under `--embedded` its GPU column reads 0, so only CPU frame times are real | `tools/run_tests.sh perf`, `tools/gate_suites.py` |
| story | Not played end to end by a person; `story` and `quests` drive it by script | `tests/story_test.gd`, `tests/quest_test.gd` |
| characters | Nobody sits: `scripts/ai/npc.gd:761` passes `seated = false`, though the `sit` clips exist | `scripts/player/cast_npc.gd` |
| characters | No ragdoll on death | `scripts/` has none |
| characters | Sprint feet run about 10% fast: planted-foot speed measured 2.15 m/s at a 2.15 walk, 5.07 at a 5.10 run, 8.82 at an 8.00 sprint (replaces the earlier unmeasured walk-to-run entry) | `scripts/player/cast_driver.gd`, `tests/cast_test.gd` |
| characters | The sword-ready stance is a wide crouch; a shrugged-off hit still flinches a beast (`hurt_amount`) | `scripts/player/cast_driver.gd`, `scripts/ai/beast_rig.gd` |
| characters | Vanara faces are still close to human | `tools/assets/cast/species.py` |
| buildings | Hut interiors are not modelled (doorways are open since `5a6e836`); the Ashoka grove's brick plinth shows a thin gap on its downhill edge | `tools/assets/props/make_hut_*.py`, `scripts/world/story_sets_garden.gd` |
| buildings | Anachronistic materials remain: sandstone-coloured sabha, torana, tree shrine and vedika; "carved" stone in `arch_mats.gd`; flagstones in `arch_meshes.gd`; the milestone's carved cap | `scripts/world/arch_mats.gd` |
| vegetation | Leaf-card canopies and the nine new species have not been checked in close-up renders in this pass | `scenes/qa3d_*.tscn`, `tests/probes/` |
| assets | Hunyuan3D textures are broken on this machine and TRELLIS.2 is blocked on gated weights; nothing from either ships | `OVERHAUL.md` |
| repo hygiene | 23 scripts and 2 test scripts are over the 500-line house limit (counted 2026-12-21). Largest: `quest/interactables.gd` 2545, `ai/enemy.gd` 1549, `world/wildlife.gd` 1456, `world/tree_builder.gd` 1448, `ui/hud.gd` 1405, `world/vegetation.gd` 1243, `world/vfx.gd` 1143, `world/ground3d_flora.gd` 1066, `quest/dialogue_data.gd` 1044, `world/water.gd` 996; tests `quest_test.gd` 976, `ui_test.gd` 794. `.gdlintrc` `max-file-lines` is 2550 and only goes down | `scripts/`, `.gdlintrc` |
| repo weight | `assets/` is 269 MB (2026-12-21), mostly generated WAV and PNG; history is not rewritten | owner decision |
| repo hygiene | `tests/probes/` holds about 100 one-off probe scripts. `scenes/qa_veg_split.tscn` still points at `tests/qa_veg_split.gd`, which does not exist | `tests/`, `scenes/` |
| branches | Several `worktree-agent-*` branches exist locally from the overhaul work | `git branch -a` |

## Milestones

### M1: Re-run the gate on an idle machine
- [x] Full gate on `1f478b1`: `== ALL PASS: 23 pass ==` (2026-12-21, load 4.7)
- [ ] Re-run `perf` with nothing else running and record the figures and load average in
      `DEVELOPMENT_LOG.md` or a new section

**Done when:** `perf` figures from an idle machine are in the log.

### M2: Look at it
- [ ] Render the cast sheet, the village, the forest close-ups and `scenes/back_view.tscn` to
      `build/screenshots/` and read them
- [ ] Replace the three stills in `docs/media/` (they predate the overhaul)
- [ ] Play the story through once and write down what reads wrong

**Done when:** each render is in the log with a one-line verdict, and the README screenshots
are new.

### M3: Finish the story sets
- [x] Story sets, the apsidal chaitya and brick ruins merged (gate green, 2026-12-21)
- [ ] Walk each of the ten sets in the game, not only from fixed cameras
- [ ] Replace the remaining sandstone and carved-stone materials; close the Ashoka plinth gap

**Done when:** each set has a walked-through note in the log and `arch_mats.gd` carries no stone
vocabulary the sets do not use.

### M4: Characters, finish
- [ ] Seat NPCs (pass `seated` true where a bench or stool exists)
- [ ] Bring sprint foot speed to ground speed (8.82 against 8.00 m/s)
- [ ] Push vanara faces further from human, if renders say they need it
- [ ] Ragdoll or a better death

**Done when:** `tests/cast_test.gd` covers each, and the renders are in the log.

### M5: Rendering and atmosphere
- [ ] Distant backdrop beyond the world edge; first-entry shader hitches
- [ ] Contact shadows, terrain detail normals, better water, sun shafts, colour grading, night

**Done when:** `tests/probes/flythrough.gd` re-renders its viewpoints next to the previous
render and `perf_test` still passes at every `Quality` tier.

### M6: Repo hygiene
- [x] Gate suites separate from probes (`tests/probes/`; suites listed in `tools/gate_suites.py`)
- [x] KayKit sources moved to `tools/assets/kaykit/`; unused Quaternius meshes removed (2026-12-21)
- [ ] No script grows past its current size; new systems land under 500 lines
- [ ] Delete stale branches once the overhaul is merged

**Done when:** `tools/run_tests.sh` still runs all 23 suites and `git branch -a` shows only `main`.

## Won't do / out of scope

- Third-party assets beyond what `assets/CREDITS.md` lists: MakeHuman bodies and textures
  (CC0, via MPFB2), Quaternius and KayKit animation (CC0). Any new third-party file needs a
  confirmed redistributable licence and a CREDITS row before it is committed.
- Shipping a mesh made by an image-to-3D model (see `OVERHAUL.md`).
- Weakening or skipping a test to keep the gate green.
- The Uttara Kanda: the telling stops at the coronation.
- Exports for Windows or Linux. The only preset is macOS (`export_presets.cfg`, unsigned);
  the renderer is Forward+/Metal.
- CI for the rendered suites. `.github/workflows/ci.yml` runs gdlint and the headless suites on
  ubuntu-latest. `quests`, `perf`, `accept` and `ui` need the macOS embedded renderer and a GPU,
  so they run on the owner's Mac. Check with `tools/run_tests.sh --list`.
- Multiplayer or mobile.

## Open questions for the owner

1. `OVERHAUL.md` sets the gate at 20 fps and the target at 60. Which is the bar for calling
   this finished?
2. Should `perf` stay inside `tools/run_tests.sh`, or move to a separate nightly-style command
   with the fast suites as the pre-push gate?
3. The GitHub repo is `TeleVision05/RAMA` while the folder is `UltraOpen`. Is `RAMA` the final name?
4. The repo is public (MIT). The `v0.1.0-rc1` release predates the overhaul: replace it, or not,
   after an independent review.
