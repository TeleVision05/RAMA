# RAMA — Architecture

Godot 4.7.2, Forward+ (Metal). GDScript. As of 2026-12-21 the assets come from four places:

| asset | made by |
|---|---|
| terrain, water, sky, trees' structure, animals, monuments, weapons | GDScript mesh code in `scripts/` |
| textures, sound, music | Python synthesisers in `tools/gen_*.py` |
| characters (46), animation library, buildings and props (70) | Blender scripts in `tools/assets/`, committed as `.glb` in `assets/models/` |
| leaf-card atlases | `tools/assets/flora/gen_leaf_cards.py` |

The character bodies and the animation clips come from CC0 sources credited in
`assets/CREDITS.md`. How each is built is in `OVERHAUL.md`.

## The one rule

`WorldMap` is the single source of truth for the world. Terrain meshing, prop
placement, foliage scatter, NPC spawns, navigation and water all query it. Nothing
re-derives ground height from noise. This is why nothing floats or sinks.

## Layout

```
scripts/
  core/     dev_capture.gd        automated screenshot + auto-quit harness
  world/    world_map.gd          heightfield, biomes, rivers, roads  (WorldMap)
            terrain.gd            chunked LOD mesher + heightfield collider (Terrain)
            sky_system.gd         day/night, lights, fog, grading  (SkySystem)
            materials.gd          central material library  (Mats)
            world_root.gd         assembles the world  (WorldRoot)
  player/   ...                   character, camera, combat; cast_*.gd and humanoid_model.gd
                                  (the rigged cast, see "Characters and animation")
  ai/       ...                   enemies, NPCs
  quest/    ...                   quests, dialogue, interactables
  story/    ...                   the six kandas: data/, story_state.gd, grantha_data.gd
  ui/       ...                   HUD, menus
  audio/    ...                   audio director
shaders/    terrain, sky, water, foliage, grass ...
assets/     textures/ audio/      generated PNG + WAV
            models/cast/          46 character .glb, cast.json, anim_library.glb
            models/props/         70 building and prop .glb
tools/      gd.sh                 dev loop wrapper; gen_*.py asset synthesisers
            assets/               Blender builders: cast/, props/, flora/, retarget_anims.py;
                                  kaykit/ holds the two KayKit clip files the retargeter reads
tests/      the gate suites (see tools/gate_suites.py); tests/probes/ holds one-off probes and shot scripts
```

## WorldMap API (scripts/world/world_map.gd)

Construct with `WorldMap.load_or_bake()` — uses a disk cache keyed on the script's
own md5, so editing the generator invalidates it automatically.

| call | meaning |
|---|---|
| `height_at(x, z) -> float` | ground height, bilinear. THE ground query. |
| `ground(x, z) -> Vector3` | `Vector3(x, height_at(x,z), z)` |
| `normal_at(x, z) -> Vector3` | surface normal |
| `slope_at(x, z) -> float` | 0 flat .. 1 vertical |
| `biome_at(x, z) -> int` | `WorldMap.Biome.{RIVERBED,SAND,MEADOW,FOREST,ROCK,MOUNTAIN,FIELD,VILLAGE,PATH}` |
| `path_at(x, z) -> float` | 0..1 how trodden this cell is |
| `wet_at(x, z) -> float` | 0..1 proximity to water |
| `water_y_at(x, z) -> float` | LOCAL water surface height (the river descends ~45 m) |
| `water_depth_at(x, z) -> float` | 0 on dry land |
| `is_underwater(x, z) -> bool` | |
| `river_dist(p: Vector2) -> float` | metres to the river centreline |
| `path_dist(p: Vector2) -> float` | metres to the nearest road |
| `forest_density(p: Vector2) -> float` | 0..1 where the forest wants to be |
| `river_points() -> Array[Vector2]` | dense centreline, north to south-west |
| `paths() -> Array` | array of polylines (`Array[Vector2]`) |
| `in_bounds(x, z) -> bool` | |

Constants: `WORLD_SIZE = 768`, `HALF = 384`, `CELL = 1.0`, `GRID = 769`.
Places: `P_VILLAGE (-120, 44)`, `P_SHRINE (158, -66)`, `P_RUINS (-168, -148)`,
`P_WATERFALL (38, -196)`, `P_FORD (-34, 8)`, `P_FOREST_CAMP (-196, -34)`,
`P_HIDDEN_GROVE (-322, 118)`, `P_BADLANDS (214, 178)`, `P_FIELDS (-92, 6)`,
`P_LOOKOUT (96, -150)`.

**There is no global water level.** The river's surface descends from ~32 m above the
falls to ~1 m at the south-west exit. Always use `water_y_at`.

## Mats API (scripts/world/materials.gd)

`Mats.tex(name)`, `Mats.pbr(base, uv_scale, alt)`, `Mats.terrain_material()`,
`Mats.brass()`, `Mats.foliage(atlas)`, `Mats.flat(color, rough, metal)`.

Textures live in `assets/textures/<name>.png` with `_albedo` / `_normal` / `_rough`
suffixes. A few were generated without `_albedo` — `bark_banyan`, `bark_palm`,
`cloth_saffron`, `cloth_indigo`, `cloth_white`, `skin_warm`, `demon_hide` — pass those
as the `alt` argument to `Mats.pbr`.

## Hard-won engine facts

| fact | consequence |
|---|---|
| Godot ArrayMesh front faces are **CLOCKWISE** | counter-clockwise winding renders the whole surface invisible from the front. Cost: one debugging cycle where only chunk skirts drew. |
| A shader writing `NORMAL_MAP` needs `ARRAY_TANGENT` | without tangents the TBN is degenerate and every lit pixel is black. |
| PNG imports default to **mipmaps off** | tiled ground aliases into shimmer. `tools/fix_imports.py` forces them on. |
| `--script` does not see `class_name` until the project is imported | use `tools/gd.sh`, which re-imports first. |
| Files under `build/` are ignored via `build/.gdignore` | otherwise Godot re-imports every screenshot. |

## Dev loop

```
tools/gd.sh import                 refresh the class cache
tools/gd.sh test tests/foo.gd      headless test
tools/gd.sh play                   run the game
~/tools/Godot.app/Contents/MacOS/Godot --path . --script tests/probes/flythrough.gd
                                   render viewpoints to build/screenshots/
```
Every render harness writes PNGs under `build/screenshots/`; read them to judge the
result rather than assuming it worked.

## Gameplay contracts

These are the seams between systems. Implement to them and the pieces compose.

**Autoloads** — `EventBus` (all cross-system signals, see `scripts/core/event_bus.gd`),
`GameState` (serialisable state + save/load), `AudioDirector` (`play_2d`, `play_3d`,
`play_ui`, `play_music`), `DevCapture`.

**Atmosphere** (`scripts/world/vfx.gd`, `WorldVFX`) — `setup(map, sky)`, `update_focus(pos)`,
`set_rain(0..1)`, `make_firelight(intensity, range) -> Node3D`, `make_smoke(scale)`,
`trigger_gust() -> bool`. Everything unshaded (smoke, mist, leaves) must have its tint
re-driven from `sky.light_level()` each evaluation, or it keeps its daylight colour after
dark. `set_rain` drives `sky.overcast`, and re-applies the sky itself when `sky.paused`
is set, because `SkySystem._apply` otherwise never runs and rain falls from a blue sky.

**Ambient life** (`scripts/world/wildlife.gd`, `Wildlife`) — `setup(map, sky = null)`,
`update_focus(pos)`, `nearest_deer(p)`, `nearest_monkey(p)`, `stats()`, `herd_homes()`,
`flock_homes()`, `monkey_homes()`. `WorldMap.slope_at` is `1 - normal.y`, so 0.55 is a
**63-degree cliff**; deer use 0.22 (39 degrees) and reject standing ground above 0.30.

**Player** (`scripts/player/player.gd`, group `player`):
`take_damage(amount, source, hit_pos, crit)`, `heal(amount)`, `is_dead()`,
`state_name()`, `aim_direction()`, `lock_input(bool)`, `current_interactable()`,
fields `aiming`, `draw_charge`, `using_bow`, `rig`, `cam_rig`, `world`.

**Enemy** — must be in group `enemy`, and implement:
`take_damage(amount: float, source: Node, hit_pos: Vector3, crit: bool) -> void`,
`is_alive() -> bool`. `Arrow` and the melee sweep both call exactly this.

**Interactable** — in group `interactable`, implement
`interact_prompt() -> String` and `interact(player) -> void`; optional
`can_interact(player) -> bool` and an `interact_range` property (default 3.2 m).
The player raycasts these every frame and raises `EventBus.interact_target_changed`.

**Game** (`scripts/core/game.gd`) instantiates optional systems by class name if the
class exists: `RiverWater`, `Vegetation`, `Settlement`, `WorldVFX`, `Wildlife`,
`EnemyDirector`, `NPCDirector`, `QuestSystem`, `HUD`. Each gets `setup(map)` or
`setup(map, sky)` by arity, and `update_focus(pos)` each frame if it has one.

`HUD` is the exception to the shape: it is a `CanvasLayer`, not a `Node3D`, so it goes
on the Game rather than into the world and comes through `_make_node`, not `_try_make`
(which returns `Node3D` and therefore silently produced no interface at all — measured
2026-08-28: `scenes/game.tscn` shipped with no UI). It is spawned idempotently — a
session built by `HUD.launch()` already has one next to the Game and the Game adopts
it, because two HUDs means two pause menus writing `get_tree().paused` and
`Input.mouse_mode`. Set `Game.spawn_hud = false` before it enters the tree for a
world-only measurement harness.

## Quest contract

`QuestSystem` is found at runtime by the group `quest_system` and by capability, never
by a hard reference — the HUD, the journal and the dialogue system all degrade
gracefully if it is absent.

| method | used by |
|---|---|
| `start_quest(id)` / `complete_quest(id)` / `advance_quest(id, obj, n)` | dialogue actions |
| `quest_title(id)` / `quest_summary(id)` | HUD objective line, journal |
| `objective_text(qid, oid)` / `objective_total(qid, oid)` | journal |
| `notify_interact(tag)` | world objects when used |
| `notify_talk(npc_id)` | NPCs when a conversation ends |
| `save_into(GameState)` / `load_from(GameState)` | `Game.save_game` / `load_game` |

State lives entirely in `GameState.quests` as
`{quest_id: {state, objectives: {objective_id: progress}}}`, which is exactly what the
journal reads and what the save file stores — so a quest round-trips with no extra code.

Dialogue actions are strings: `quest_start:q_shrine`, `quest_advance:q_shrine:lamp`,
`quest_complete:q_lost_goat`, `flag:key=value`, `give:item:n`, `take:item:n`,
`heal:n`, `sound:name`, `notify:Title|Body`.

## Godot 4.7 API gotchas found the hard way

| symptom | cause / fix |
|---|---|
| whole mesh invisible | ArrayMesh front faces are CLOCKWISE |
| lit surface renders black | shader writes `NORMAL_MAP` but mesh has no `ARRAY_TANGENT` |
| `DEPTH_TEXTURE` shader error | removed; declare `uniform sampler2D DEPTH_TEXTURE : hint_depth_texture, filter_linear_mipmap;` |
| `SCREEN_TEXTURE` shader error | same: `uniform sampler2D SCREEN_TEXTURE : hint_screen_texture, filter_linear_mipmap;` |
| "Invalid assignment ... `lifetime_randomness`" | not on `GPUParticles3D`; it is on `ParticleProcessMaterial` |
| texture fails to load at runtime on macOS | `compress/high_quality=true` forces BPTC (BC7), which Apple GPUs do not support. Use `false`. |
| "Playback can only happen when a node is inside the scene tree" | `add_child()` the AudioStreamPlayer BEFORE `play()` |
| `StandardMaterial3D.specular` warning | property does not exist in Godot 4 |
| autoloads unresolved in a test | `--script` SceneTree scripts do not get autoloads. Run tests as SCENES: `tools/gd.sh scene res://scenes/foo.tscn` |
| controls all dead, no error | a hand-written `[input]` block in `project.godot` using Godot 3 dictionary syntax. The parser creates the ACTIONS and silently drops every event. Bind in code via `InputMap.action_add_event` instead — see `scripts/core/input_setup.gd`. |
| a test drives input and passes on a broken build | `Input.action_press()` sets the action state directly and never consults the InputMap. To test bindings, synthesise real events through `Input.parse_input_event()` and call `Input.flush_buffered_events()`. |
| `gdformat` breaks a file | it can relocate a file-header comment into the middle of an indented lambda body, producing `Unindent doesn't match the previous indentation level`. It hit 1 file in 130. The pre-commit parse check is what catches this — never format without re-running it. |
| `Node.look_at` errors | node not in tree yet; use `look_at_from_position` |
| `surface_get_arrays()[ARRAY_INDEX]` is null | a non-indexed surface; guard before assigning to `PackedInt32Array` |
| `MultiMesh.get_instance_transform()` reads back identity | only under `--headless`: the dummy renderer stores no instance buffer, so writes are accepted and lost. A headless test that needs instance positions must mirror them into a GDScript array as they are written (see `Wildlife.FishShoal.wp`). Cost: one debugging cycle chasing a "fish at the origin" bug that did not exist. |
| a WINDOWED run hangs with a blank window and never exits | a GDScript **parse error** in the scene's script. `--headless` prints it and quits; windowed sits there forever looking like a slow render. Always `grep -i "parse error"` the log before waiting. Cost: 25 minutes. |
| `Basis.looking_at(fwd, up)` produces a needle across the whole screen | `up` was zero or parallel to `fwd`; the result is garbage rather than an error. The usual substitute axis `Vector3(fwd.z, 0, -fwd.x)` is ITSELF zero when `fwd` is exactly vertical - guard that too. |
| a headless test of a `MultiMesh` passes while checking nothing | under `--headless` the dummy RenderingServer discards MultiMesh instance data: `set_instance_transform()` is dropped, `get_instance_transform()` returns IDENTITY for every instance and `.buffer` is empty. Audit or screenshot a MultiMesh **windowed** (no `--headless`), and have the test refuse to report a result it cannot trust. Cost: a settlement float-audit that read "0 issues" while never checking any of its 244 scattered props. |
| a full-screen panel draws in a 0×0 box in the top-left | `set_anchors_preset()` on a Control **already in the tree** keeps its current rect. Use `set_anchors_and_offsets_preset()`. Every state assertion still passes while nothing is on screen, so assert on pixels. |
| an `HSlider` draws no track | the slider takes its height from the stylebox's minimum size; a box with no content margins is invisible |
| `Time.get_datetime_dict_from_unix_time()` is an hour or eight out | it returns **UTC**. Add `Time.get_time_zone_from_system().bias * 60` for a stamp the player recognises. |

## Systems now present

| class | file | role |
|---|---|---|
| `WorldMap` | world/world_map.gd | heightfield, biomes, river, roads — the source of truth |
| `Terrain` | world/terrain.gd | chunked LOD mesher + world heightfield collider |
| `SkySystem` | world/sky_system.gd | day/night, sun/moon, fog, grading |
| `RiverWater` | world/water.gd | river ribbon, waterfall, ponds |
| `Vegetation` / `TreeBuilder` | world/vegetation.gd, tree_builder.gd | trees, grass, clutter, streaming |
| `Settlement` / `VillageBuilder` / `PropLibrary` / `Arch` | world/settlement.gd (and `settlement_camp`, `_fields`, `_ford`, `_ruins`, `_solids`), village_builder.gd, prop_library.gd, architecture.gd | village (laid out from the prop models), the timber and brick `apsidal_chaitya`, brick-and-timber ruins, camp |
| `StoryPlan` / `StorySets` | world/story_plan*.gd, story_sets*.gd | where the ten story sets stand, worked out from the `WorldMap` alone before the forest and village are built, and what dresses them from `PropLibrary`; the `sets` suite checks them |
| `FloraCards` / `FloraSpecies` and `flora_*.gd` | world/ | leaf-cluster card canopies and 16 plant species ids |
| `WorldVFX` / `Wildlife` | world/vfx.gd, wildlife.gd | atmosphere particles; deer, birds, monkeys, fish |
| `Player` / `PlayerCamera` / `Weapons` / `Arrow` | player/ | the character and everything it does |
| `HumanoidModel`, `CastRig`, `CastDriver`, `CastModifier`, `CastGear`, `CastNpc`, `CastEnemy` | player/ | the rigged cast and the clips it plays (next section) |
| `ProcRig` | player/proc_rig*.gd | the joint-node contract every character exposes; with a `model` in its config it builds a `CastRig` and nothing procedural |
| `Enemy` / `EnemyDirector` / `Perception` | ai/ | four archetypes, perception, state machine |
| `NPC` / `NPCDirector` | ai/ | villagers with daily schedules |
| `DialogueSystem` / `DialogueData` | quest/ | branching, conditional, quest-linked conversation |
| `QuestSystem` / `QuestData` | quest/ | data-driven quests, discovery zones, objective marker |
| `StoryData`, `StoryState`, `StoryDirector`, `GranthaData`, `KandaChronicle`, `Interludes`, `StoryRoster` | story/ | the six kandas; see "The story" below |
| `Interactables` | quest/ | shrine, lamps, pickups, arrow stands, campfires |
| `SolidStreamer` | world/solid_streamer.gd | pooled static collision for trees and buildings |
| `HUD` and panels | ui/ | HUD, compass, notifications, menus, journal, inventory |
| `Quality` | core/quality.gd | LOW/MEDIUM/HIGH/ULTRA graphics tiers |
| `Game` | core/game.gd | assembles a session; save, load, death, respawn |

`HUD.launch(tree)` builds a whole session (Game + HUD) and makes it the current scene —
that is how the main menu hands over.

## Characters and animation

Every human, vanara and rakshasa is one of 46 cast members (ids and metadata in
`assets/models/cast/cast.json`, counted 2026-12-21). They share one skeleton at one node path,
so one `AnimationLibrary` (`assets/models/cast/anim_library.glb`: 60 clips and two grip poses,
names in `tools/assets/anim_clips.py`) serves all of them.

| piece | file | job |
|---|---|---|
| loader | `player/humanoid_model.gd` | loads a cast GLB and the library; spring settings for `sp_<chain>_NN` bones (`SpringBoneSimulator3D`); hand grips |
| layers | `player/cast_modifier.gd` | a `SkeletonModifier3D` that lays the grip, an aim lean and a head turn over whatever clip plays |
| rig | `player/cast_rig.gd` | builds the joint nodes the rest of the game reads (`hips`, `chest`, `head`, `hand[side]`, `hand_attach[side]`, `eye`) and keeps them on the bones |
| clips | `player/cast_driver.gd` | chooses the clip from speed, floor contact, dodge, crouch, aim, swing, hurt, dead; scales playback to ground speed using measured foot speeds (`NATURAL`, `PLANTS`, 2026-12-20) |
| gear | `player/cast_gear.gd` | weapons in the hands |
| NPC and enemy | `player/cast_npc.gd`, `cast_enemy.gd` | which model a villager or enemy is, what it holds, which routine clip it plays |

A bow or sword action while moving plays on a second `AnimationPlayer` holding only the spine,
arms and head tracks, so the legs keep walking. The gameplay capsule is as tall as the model
(1.89 m at stature 1.0, `CastRig.HEIGHT_AT_STATURE_1`).

The animation sources are retargeted offline (`tools/assets/retarget_anims.py`), not at run
time; the old runtime retargeter `humanoid_retarget.gd` is gone. `tests/humanoid_retarget_test.gd`
skins vertices on the CPU for every clip and asserts each body stays person-sized.

Per character: a body atlas and a costume palette, so two draw calls (`tools/assets/cast/atlas.py`).

Behaviour fixed after code review, each with a test (2026-12-21):

- **Playback rate** goes through one path (`HumanoidModel`; one-shots restart without `stop()`).
  Planted-foot speed measured 2.15 m/s at a 2.15 m/s walk, 5.07 at a 5.10 run and 8.82 at an
  8.00 sprint, so sprint feet run about 10% fast (`tests/cast_test.gd`, `_check_rates`).
- **Camera** (`PlayerCamera`): the swept free distance shortens the camera's whole offset, shoulder
  included, and the player's body is hidden when the camera reaches the head.

## The story

`scripts/story/`, six chapters (`StoryData.CHAPTERS`): `q_bala_kanda`, `q_ayodhya_kanda`,
`q_aranya_kanda`, `q_kishkindha_kanda`, `q_sundara_kanda`, `q_yuddha_kanda`, plus free play
(`data/freeplay.gd`).

- **Authoring** is a small script language (`story_dsl.gd`): `line`, `ask`, `route`, `opt`,
  `pick` (a story choice), `canon` (the one option Valmiki records), `spirit` (for an invented
  errand, the option closest to his conduct), `obj` (a quest objective). Fragments from each
  chapter are merged per conversation tree, latest chapter's greeting first
  (`StoryData.overlay`).
- **State** (`story_state.gd`, saved as `GameState.story`): four virtues (dharma, satya, karuna,
  shaurya; 0 to 100, start 50), bonds with six companions (start 40), the choice log (the first
  answer to a choice stands), unlocked Grantha ids and per-chapter virtue marks. Rules are in
  `story_rules.gd`.
- **Director** (`StoryDirector`, a `Node3D` made by `Game` like the other optional systems):
  plays scenes at their places, shows the opening and closing card of each kanda
  (`interludes.gd`), reports which virtues a choice moved, and puts the forest's gathering spots
  in the world.
- **Checks:** `tests/story_validate.gd` walks all data (banned words, dangling nodes, unreachable
  lines, exactly one canon option per choice); `tests/story_test.gd` is the `story` suite.

**Saving and loading.** `Game.save_game` and `load_game` refuse while a conversation or scene is
open, and `save_game` also refuses while Rama is down, so no slot holds zero health. Every route restores through the game's own `Game.apply_state`: the pause menu's Save and
Load, and the title screen's Continue and Load via `MainMenu.restore_into` (which falls back to
`SaveMenu.apply_loaded_state` only for a node without `apply_state`). A load repairs the chapter
chain: `QuestSystem._reconcile_chain` starts the next kanda when one is complete and its successor
never started. `max_arrows` is saved. The in-game day (`GameState.day`) advances when the clock
passes midnight (`Game._count_midnight`); once-a-day offers and gather spots depend on it.
Repeatable free-play quests pay virtue and bond for their first 3 runs only
(`StoryFreeplay.PAID_RUNS`).

Counts on 2026-12-21: 46 choices, 16 quests (6 chapter, 7 free play, 3 village), 57 Grantha
entries, 25 NPCs, 6 endings.

## Testing

| command | what it does |
|---|---|
| `tools/gd.sh scene res://scenes/playtest.tscn` | drives the real game with synthetic input, asserts movement/combat/grounding |
| `tools/gd.sh scene res://scenes/asset_test.tscn` | every texture, sound and shader loads |
| `tools/gd.sh test tests/bake_map_test.gd` | world heightfield sanity + top-down map render |
| `tools/gd.sh test tests/terrain_test.gd` | terrain meshing, LODs, triangle budget |
| `tools/gd.sh scene res://scenes/ui_test.tscn` | every panel and HUD state, 16 screenshots, settings and save round-trips |
| `tools/gd.sh scene res://scenes/ui_qa_perf.tscn` | what the interface costs per frame |

**Measuring a frame cost in this project.** Do not compare two runs. Two runs on the
same build disagree by more than 10 ms — shader cache, streaming state, and whatever
else is on the machine — and comparing across them once "showed" that a HUD which was
not drawing at all cost 4 ms more than one that was. Alternate the two conditions
inside one process and take the **median of the paired differences**; a mean is still
dragged around by a single streaming hitch, which is how the same harness reported the
same HUD at +1.5 ms and then at -1.8 ms. `tests/probes/ui_qa_perf.gd` is the worked example.
| `tools/gd.sh scene res://scenes/acceptance_test.tscn` | the full checklist, menu to gameplay |
| `tools/gd.sh scene res://scenes/cast_test.tscn` / `story_test.tscn` | the cast models and clips; the story data and its walk-through |
| `tools/gd.sh scene res://scenes/save_test.tscn` | save/load round-trips the live world |
| `tools/gd.sh scene res://scenes/leak_test.tscn` | streaming frees what it replaces |
| `tools/gd.sh scene res://scenes/perf_test.tscn` | honest frame times (vsync off, warmed up) |
| `tools/run_tests.sh` | runs the whole gate quietly (see "The test gate" below) |
| `~/tools/.../Godot --path . --script tests/probes/flythrough.gd` | renders 10 viewpoints to `build/screenshots/` |

**Writing a test that boots the game:** `HUD.launch()` replaces and frees
`tree.current_scene`. A test node loaded as the current scene therefore frees ITSELF
when the game starts — hand that role to a decoy node first. Also `await
get_tree().process_frame` before adding anything to `root`: during `_ready` the root is
still setting up children and `add_child` fails outright.

Synthetic input in a scene test: `Input.action_press("move_forward")`, wait
`await get_tree().physics_frame`, then `Input.action_release(...)`.

## The 3D rule (added after review; corrected 2026-12-21)

**Original rule (September 2026):** no flat cards for anything the player can get close to.
Leaves, grass and flowers had been alpha-cut quads, which read as paper edge-on, so every plant
was to be real geometry with volume (cupped leaves, ribbon blades, petalled flowers, 3D leaf
sprigs), with only the FAR LOD (beyond about 90 m) allowed a cheaper form.

**Corrected 2026-12-21:** tree and bush canopies are now built from **leaf-cluster cards**
(`scripts/world/flora_cards.gd`, atlases from `tools/assets/flora/gen_leaf_cards.py`), so the
rule no longer holds for canopies. The ground-cover builders for grass and flowers (class `Ground3D`,
`ground3d_flora.gd`) are still called by `vegetation.gd`. Whether the cards read as volume
close up has not been checked in renders in this pass; render before relying on either form.

The budgets still apply: near-field foliage about 350k triangles, a near tree about 6k, a grass
tuft about 60. Use LODs and instancing, and measure with `tests/probes/draw_audit.gd` and
`tests/perf_test.gd`.

## Git and the commit gate

The repo enforces linting before commits land, per house policy. `git config
core.hooksPath` points at `.githooks/`, which is committed, so the gate travels with
the repo rather than living in one machine's `.git/`.

`.githooks/pre-commit` runs two checks when a `.gd`, `.tscn`, `.tres`, `.gdshader` or
`project.godot` is staged:

1. **`gdlint`** against `.gdlintrc` on the staged `.gd` files — style and naming.
2. **The fast test suites** (`tools/run_tests.sh --fast`: parse, input, assets, solids, meshkit, npclod, audio;
   headless; about 10 s when measured on 2026-11-13). `parse` loads every script, and is the important one. A
   GDScript parse error does not stop the game booting; the script simply fails to load
   and the node it backs silently never appears. That is how the wildlife system went
   missing for an hour with no error anyone noticed.

### The test gate

`tools/run_tests.sh` (runner: `tools/run_tests.py`, suite table: `tools/gate_suites.py`)
has 23 suites (counted from the table on 2026-12-21; all passed on `1f478b1`) and can run while someone is using the
computer. Launch behaviour measured 2026-11-13:

| suite kind | how it launches | what you see |
|---|---|---|
| logic (the 19 headless suites: parse, input, assets, worldmap, solids, meshkit, npclod, cast, sets, failsafe, riggolden, mapgolden, retarget, terrain, playtest, audio, saveload, story, leaks) | `--headless --audio-driver Dummy` | nothing |
| needs pixels or GPU timing (quests, perf, accept, ui) | `--embedded -d --ignore-error-breaks`: Godot's embedded display server renders with Metal into an off-screen layer; macOS lists the process as `BackgroundOnly` | nothing; the frontmost app never changes |
| a plain windowed launch, even through `open -g -j` | not used | Godot calls `activateIgnoringOtherApps` when it shows its main window and becomes the frontmost app within 0.4 s |

Every launch passes `-- --quiet-test`; `scripts/core/quiet_mode.gd` is the one place that
decides whether the game may capture the mouse, come to the front or make a sound. The
runner kills a render suite at once if its process ever becomes the frontmost app
(status `FOCUS`), kills any suite that outlives its timeout (`TIMEOUT`), stamps every
perf figure with the 1-minute load average, and writes full logs, `failures.txt` and
`summary.json` to `build/test-logs/<run>/`. The headless renderer never emits
`RenderingServer.frame_post_draw`, so a suite that awaits it must be a render suite or
it hangs until its timeout.

Never commit with `--no-verify`. If a rule is wrong for this codebase, change
`.gdlintrc` and say why in its header — several rules there are already widened with
their reasons recorded.

Setup on a fresh clone:

```bash
pip3 install "gdtoolkit==4.*"      # gdlint + gdformat
git config core.hooksPath .githooks
```
