# RAMA: The Six Kandas of Dharma

An open-world action-adventure set in ancient India, telling the life and exile of
**Lord Rama** (*Suryavamsha Prince of Kosala*) through the **six kandas** of the
*Valmiki Ramayana* that lead to the coronation: Bala, Ayodhya, Aranya, Kishkindha,
Sundara and Yuddha. The Uttara Kanda is not part of the game
(`scripts/story/kanda_chronicle.gd`). Built in **Godot 4.7.2** (Forward+ / Metal), macOS only.

## How the assets are made

Not everything is generated in GDScript any more. As of 2026-12-21:

| what | how | where |
|---|---|---|
| Characters: every human, vanara and rakshasa (46 rigged models) | Blender scripts on a body from MPFB2 (MakeHuman for Blender); dress cut from the body by script; vanara and rakshasa head reshaping; fur painted into the vanara body; one shared skeleton; two draw calls per character | `tools/assets/cast/` builds `assets/models/cast/*.glb` |
| Animation: 60 clips and two hand-grip poses in one library | Quaternius Universal Animation Library 1 and 2 and KayKit Character Animations, retargeted offline onto the shared skeleton | `tools/assets/retarget_anims.py`, `tools/assets/build_anim_library.sh` build `assets/models/cast/anim_library.glb` |
| Buildings and props: 70 models | Blender Python scripts in the timber, thatch and brick vocabulary of the Bharhut and Sanchi reliefs | `tools/assets/props/` builds `assets/models/props/*.glb`; `scripts/world/prop_library.gd` loads them; `village_builder.gd` lays out the village; `story_plan*.gd` and `story_sets*.gd` place the ten story sets |
| Forest | Leaf-cluster card canopies in GDScript, with atlases from a Python script; nine Indian species added to the original seven | `scripts/world/flora_*.gd`, `tools/assets/flora/gen_leaf_cards.py` |
| Terrain, water, sky, wildlife, monuments and shrines, weapons | Generated as meshes in GDScript | `scripts/world/`, `scripts/ai/`, `scripts/quest/interactables.gd` |
| Textures, sound effects, ambience and music | Synthesised in Python | `tools/gen_*.py` |

Generators that were evaluated for the 3D work (2026-12-21, from the project owner's notes;
the trials themselves are not in the repository):

| tool | verdict |
|---|---|
| MPFB2 (bodies) | **used** |
| Blender Python (props and dress) | **used** |
| Quaternius and KayKit clips | **used** |
| mflux with Z-Image Turbo | **used for concept images only**; no image ships in the game |
| TripoSR | tried, not used: fast, but blobby shapes and no rig |
| Hunyuan3D 2.1 (Mac port) | tried, not used: good shapes, texture stage broken on the development machine, restrictive licence |
| build123d | tried, not used: precise, but colour-only materials |
| TRELLIS.2 | blocked: the weights are gated and need the owner's Hugging Face login |

No mesh from an image-to-3D model ships in the game. [OVERHAUL.md](OVERHAUL.md) has the
fuller account. [assets/CREDITS.md](assets/CREDITS.md) lists what ships and under which
licence: project code and generated assets are MIT, the MakeHuman bodies and textures and the
Quaternius and KayKit clips are CC0.

**Status (2026-12-21): branch `overhaul/v2-assets-and-story`, gate green at `1f478b1`.** The
full gate (`tools/run_tests.sh`, 23 suites: 19 headless and 4 that need a renderer) ended
`== ALL PASS: 23 pass ==` on that commit on 2026-12-21 (`build/final_gate.log` in the main
checkout). Its `perf` suite reported a mean of 23.65 ms (42 fps) with the worst leg, the
badlands, at 26.26 ms (38 fps), on a machine under load (load average 4.7, CPU frame times, the
GPU column reads 0 off-screen), so treat the frame rate as indicative only. Not verified:
nobody has played the story through by hand; the story sets were checked from fixed cameras, not
by walking each one; frame rate was not measured on an idle machine. See [Known gaps](#known-gaps)
and [ROADMAP.md](ROADMAP.md).

---

## Install

```bash
# 1. Godot 4.7.2 (any 4.7.x): set $GODOT, or put `godot` on PATH, or use ~/tools/Godot.app
# 2. Commit gate: gdlint on staged .gd files + the fast test suites (run_tests.sh --fast)
pip3 install "gdtoolkit==4.*"
git config core.hooksPath .githooks
# 3. Only if you regenerate textures or audio (tools/gen_*.py)
pip3 install numpy pillow
```

Rebuilding the character, prop or animation models is optional (the `.glb` files are
committed) and needs Blender with the MPFB extension; see [OVERHAUL.md](OVERHAUL.md).

## Configure

There are no environment variables and no `.env`. Everything is in `project.godot`.
Graphics tiers (LOW/MEDIUM/HIGH/ULTRA) are chosen in the in-game settings menu. The
first launch bakes the world heightfield and caches it at `user://worldmap.cache`;
delete that file to force a re-bake.

## Run

```bash
~/tools/Godot.app/Contents/MacOS/Godot --path .     # from the repo root
tools/make_app.sh                                    # optional: ~/Desktop/RAMA.app launcher
```

## Controls

Bindings are registered in code by `scripts/core/input_setup.gd`, not in `project.godot`.
Checked against it on 2026-12-21.

| input | action |
|---|---|
| `W A S D` / arrows / left stick | move |
| mouse / right stick | look |
| `Shift` | sprint (drains stamina) |
| `Space` | jump / swim upward |
| `Ctrl` or `C` | dodge roll (invulnerable through the roll) |
| `V` / `Z` | stealth crouch (halves enemy detection range) |
| **Right mouse (hold)** | draw the bow (*Kodanda*), hold longer for more power; with the sword out it is the parry |
| **Right mouse (release)** / **Left mouse (while aiming)** | loose arrow or invoked *Divya Astra*; arrows stick where they hit, and walking over one puts it back in the quiver |
| **Left mouse** | melee attack (3-hit *Nandaka* sword combo with golden slash arcs) |
| `F` / Right Shoulder | **Kshatriya Parry**: a 0.38 s window to deflect a strike, restoring 22 Prana and 18 Stamina and priming a 2.0x Counter-Strike for 3.5 s (`scripts/player/player.gd`) |
| `1` – `5` / `R` | select or cycle **Divya Astra** (`1` *Shara*, `2` *Agneyastra*, `3` *Varunastra*, `4` *Vayavyastra*, `5` *Brahmastra*) |
| `H` | quick-heal using satchel herbs, salves and berries |
| `Q` | swap between *Kodanda* (bow) and *Nandaka* (sword) |
| `E` | interact / talk / use selected item in the satchel |
| `I` or `Tab` | inventory satchel |
| `M` | full map: terrain, water, roads, places found, objective and Rama (`scripts/ui/map_panel.gd`); the round map in the top-left is always on (`scripts/ui/minimap.gd`) |
| `J` | journal: five tabs, Quests, Places, Kandas, Virtues, Grantha (`scripts/ui/journal_panel.gd`) |
| `Esc` | pause · `F5` quick save · `F6` quick load |
| `F7` | developer screenshot · `T` advances the time of day by three hours |

Gamepad: left stick move, right stick look, `A` jump, `B` dodge, `X` attack, `Y` interact,
left trigger aim, left shoulder swap weapon, right shoulder parry, `Back` journal, D-pad up map, `Start` pause.

## The six kandas and the world

A 768 × 768 m hand-composed valley with ten named places (the village of Panchavati, the
shrine, the ruins, the waterfall, the Godavari ford, the forest camp, the hidden grove, the
badlands, the fields and the lookout; `scripts/world/world_map_base.gd`).

The telling is six chapter quests, one per kanda (`scripts/story/story_data.gd`):

1. **Bala Kanda, The Bow of Shiva**: the sage Vishvamitra asks for Rama, Tataka, Mithila, the bow.
2. **Ayodhya Kanda, The Sandals of Dharma**: the coronation that does not happen, the exile, Bharata.
3. **Aranya Kanda, The Golden Deer**: Panchavati, Maricha, Jatayu, Sita taken.
4. **Kishkindha Kanda, The Pact with Sugriva**: Hanuman, Sugriva, Vali.
5. **Sundara Kanda, Hanuman's Journey**: the crossing to Lanka and what Hanuman finds.
6. **Yuddha Kanda, The Fall of Ravana**: the causeway, the war, and the coronation.

Counted from the data on 2026-12-21:

| what | count | where |
|---|---|---|
| story choices | 46: bala 6, ayodhya 6, aranya 6, kishkindha 6, sundara 7, yuddha 9, free play 6 | `scripts/story/data/*.gd` (`StoryDsl.pick`) |
| of those, with a canon option | 46: 40 mark what Valmiki tells ("As Valmiki tells it"), 6 invented errands mark the option closest to his spirit | same |
| quests | 16: 6 chapter, 7 free play, 3 village | `story_data.gd`, `data/freeplay.gd`, `scripts/quest/quest_data.gd` |
| Grantha codex entries | 57: 32 people, 7 places, 18 deeds and teachings | `scripts/story/grantha_data.gd` |
| scheduled NPCs | 25: 12 villagers, 6 companions (Sita, Lakshmana, Vishvamitra, Bharata, Hanuman, Agastya), 7 added by the story (Guha, Vasishtha, Anasuya, Shabari, Sugriva, Vibhishana, Sutikshna) | `scripts/ai/npc_director.gd`, `scripts/story/story_roster.gd` |
| endings | 6, chosen by the four virtues at the coronation | `scripts/story/data/yuddha_end.gd` |

Choices move four virtues (Dharma, Satya, Karuna, Shaurya; 0 to 100, start 50) and the bonds
with six companions (start 40). Each choice is kept in a log and the first answer stands. Free
play, all optional, is guarding a rite, a day living off the forest, two archery trials and
three errands (`scripts/story/data/freeplay.gd`); the three village quests are *The Path Through
the Forest*, *The Forgotten Chaitya* and *Into the Wild*.

The quests tell how Rama receives each Divya Astra but do not gate them: all five are selectable
with `1` – `5` from the start (`unlocked_astras` in `scripts/core/game_state.gd`), each costing
its Prana (0, 18, 18, 20 and 40), and a shot with too little Prana falls back to the standard *Shara*.

## Test

```bash
tools/run_tests.sh                              # the full 23-suite gate; quiet: no window, no focus, no sound
tools/run_tests.sh --headless-only              # the 19 suites that need no renderer (what CI runs)
tools/run_tests.sh --fast                       # the seven few-second suites (the pre-commit hook)
tools/run_tests.sh quests ui                    # just these suites; logs in build/test-logs/
tools/gd.sh scene res://scenes/playtest.tscn    # drives the game, asserts movement + combat
tools/gd.sh scene res://scenes/asset_test.tscn  # every texture, sound and shader loads
tools/gd.sh test tests/bake_map_test.gd         # world sanity + top-down map render
tools/gd.sh test tests/terrain_test.gd          # meshing, LODs, triangle budget
```

Counted from `tools/gate_suites.py` on 2026-12-21: 23 suites; 19 headless; 4 render suites
(`quests`, `perf`, `accept`, `ui`); 7 fast (`parse`, `input`, `assets`, `solids`, `meshkit`,
`npclod`, `audio`). Render harnesses write PNGs to `build/screenshots/` so results can be looked
at rather than assumed.

## Known gaps

Each item was checked against the code on 2026-12-21 unless it says otherwise.

- **Frame rate only indicative.** The 2026-12-21 run above was under load. `perf` needs a run
  with nothing else on the machine.
- **Story sets checked from fixed cameras only.** Nobody has walked each of the ten. The Ashoka
  grove's brick plinth shows a thin gap on its downhill edge.
- **The story has not been played end to end by a person.** `story` and `quests` drive it by
  script; nobody has read it through in the game.
- **Nobody sits.** The clips exist (`sit`, `sit_talk`), but `scripts/ai/npc.gd:761` calls
  `CastNpc.action_for` with `seated` set to `false`.
- **No ragdoll.** There is no ragdoll code in `scripts/`.
- **Hut interiors are not modelled.** The doorways are open (`tools/assets/props/make_hut_*.py`)
  but no furnished interior is authored.
- **Sprint feet run about 10% fast.** Playback rate goes through one path in `HumanoidModel`;
  `tests/cast_test.gd` measures the planted foot at 2.15 m/s for a 2.15 m/s walk, 5.07 at a
  5.10 run and 8.82 at an 8.00 sprint (as reported by the 2026-12-21 review; not re-run here).
- **The sword-ready stance is a wide crouch.**
- **A shrugged-off hit still flinches a beast** (`hurt_amount` in `scripts/ai/beast_rig.gd`).
- **Some anachronistic materials remain.** The sabha, torana, tree shrine and vedika use
  sandstone-coloured materials, `arch_mats.gd` still has "carved" stone materials, `arch_meshes.gd` lays
  flagstones, and the milestone has a carved cap, none of which fit the timber and brick
  vocabulary.
- **Vanara faces are still close to human.** Head reshaping in `tools/assets/cast/species.py`
  stays near the human body by design; not reviewed in renders in this pass.
- **Hunyuan3D textures and TRELLIS.2** are not usable (see the table above); nothing ships from them.
- **Large scripts.** 23 scripts and two test scripts are still over the 500-line house limit
  (`scripts/quest/interactables.gd` 2545 lines is the largest); see [ROADMAP.md](ROADMAP.md).

## Screenshots

These three frames predate the overhaul: they were recorded on 2026-11-13, before the new
characters, buildings, forest and story. Characters, buildings and forest have been replaced since, so
they no longer represent the game. New captures are owed.

![The waterfall at dusk](docs/media/falls.jpg)
![The river road and the bridge](docs/media/river.jpg)
![A conversation with the village elder](docs/media/dialogue.jpg)

## Download for macOS

The macOS build (a universal binary, unsigned release candidate; only the Apple Silicon half
has been run) is attached to the
[Releases page](https://github.com/TeleVision05/RAMA/releases). That release (tag `v0.1.0-rc1`) predates the
overhaul. It is ad-hoc signed, not
notarized, so macOS will refuse a plain double-click. Unzip it, then **right-click
`RAMA.app` and choose Open**, and confirm once; or run
`xattr -dr com.apple.quarantine RAMA.app`.

To build it yourself (export templates for 4.7.2 installed): `godot --headless --path .
--export-release "macOS" build/export/RAMA.app`, then `codesign --force --deep -s -
build/export/RAMA.app`. To check the result without opening a window:
`tools/run_tests.sh --exported build/export/RAMA.app`.

## License

Code and generated assets: MIT, see [LICENSE](LICENSE). The CC0 body models, textures and
animation clips are credited in [assets/CREDITS.md](assets/CREDITS.md).

## Documentation

- [ROADMAP.md](ROADMAP.md): current state, known gaps, milestones, open questions
- [OVERHAUL.md](OVERHAUL.md): the second pass, what changed and how the assets are made
- [ARCHITECTURE.md](ARCHITECTURE.md): systems, APIs, the contracts between them, and a table of
  Godot-4.7 traps that each cost a debugging cycle
- `DEVELOPMENT_LOG.md`: what was built, what broke, what was fixed, what is left (history up to
  2026-11-13; not updated for the overhaul)
