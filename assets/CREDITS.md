# Asset credits

Date checked: **2026-12-21**. The licence texts were **not re-downloaded** in this pass: the
statements below were read from the project's own notes and the earlier verification of
2026-11-13 (kept at the end for the two KayKit files that remain), not from the authors' pages
today. Re-check the source pages before a store release.

## What ships and where it comes from

| part of the game | where it comes from | source | licence |
|---|---|---|---|
| Project code (`scripts/`, `tools/`, `tests/`, `shaders/`) | written for this project | this repository | MIT, copyright 2026 Tarun Vadapalli |
| World meshes built in GDScript: terrain, water, sky, trees, monuments, animals, weapons | `scripts/` | this repository | MIT |
| Textures (`assets/textures/*.png`) | `tools/gen_tex_*.py` | this repository | MIT |
| Sound effects, ambience and music (`assets/audio/*.wav`) | `tools/gen_audio_*.py` | this repository | MIT |
| UI icons and panel art | generated in `scripts/ui/` at run time | this repository | MIT |
| Buildings and props (`assets/models/props/*.glb`, 39 models) | Blender scripts in `tools/assets/props/` | this repository | MIT |
| Leaf-card atlases for the forest | `tools/assets/flora/gen_leaf_cards.py` | this repository | MIT |
| The 46 characters (`assets/models/cast/*.glb`, with their `*_body_atlas`, `*_costume_palette` and face textures) | human bodies and skin, eye, brow, lash, teeth and tongue textures exported from MPFB2 (MakeHuman for Blender), then dressed, reshaped, rigged and atlased by `tools/assets/cast/` | https://extensions.blender.org/add-ons/mpfb/ and http://www.makehumancommunity.org/ | CC0 1.0 for the exported bodies and textures; the dress, head reshaping, fur and rig added by this project are MIT |
| The animation library (`assets/models/cast/anim_library.glb`, 60 clips and two hand-grip poses) | baked offline by `tools/assets/retarget_anims.py` from the sources in the next three rows | this repository | MIT for the retargeting; the motion is from the sources below |
| Locomotion, melee, reaction and work clips | Quaternius, Universal Animation Library 1 and 2 | https://quaternius.com/packs/universalanimationlibrary.html , https://quaternius.com/packs/universalanimationlibrary2.html ; fetched by `tools/assets/fetch_sources.sh` from https://opengameart.org/content/universal-animation-library and https://opengameart.org/content/universal-animation-library-2 | CC0 1.0 |
| Bow clips and a few heavy attacks (`melee_heavy`, `melee_spin`, `melee_stab`, `kick`, `bow_idle`, `bow_draw`, `bow_aim`, `bow_release`) | Kay Lousberg, KayKit Character Animations (`CombatMelee.glb`, `CombatRanged.glb`) | https://kaylousberg.itch.io/kaykit-character-animations | CC0 1.0 |

Text is drawn with the operating system's fonts (Godot `SystemFont`); no font files ship with
the game.

### About the MakeHuman and MPFB licences

The MakeHuman community states that models exported from MakeHuman, and the textures that go
with them, are CC0. That statement covers **exported models** and their textures. **MPFB itself
is GPL**; it is a build tool run inside Blender, and **it is not shipped** with the game, only
what it exported. The cast's bodies are a base mesh with this project's own modifications
(dress cut from the body, reshaped heads, painted fur).

### Where the animation sources live

The Quaternius files are not committed. `tools/assets/fetch_sources.sh` downloads them into a
gitignored folder (`tools/assets/.sources/`), and only the baked library ships. The KayKit
`CombatMelee.glb` and `CombatRanged.glb` are build-time sources too: they are being moved from
`assets/models/characters/anims/` to `tools/assets/kaykit/`; as of 2026-12-21 they are still at
the old path in this branch, and `tools/assets/build_anim_library.sh` still reads them from there.
`General.glb` and `MovementBasic.glb` are being removed and the game does not use them. The four
Quaternius Ultimate Modular character meshes (`adventurer`, `farmer`, `king`, `woman_medieval`)
are no longer used by the game and are being removed; this table no longer lists them.

Credit lines, if you want them in-game or in a store listing:

- Character bodies: MakeHuman community (MPFB2), CC0.
- Animation: Quaternius (quaternius.com) and Kay Lousberg (www.kaylousberg.com), CC0.

## Licence statements as published (read 2026-11-13, not re-read 2026-12-21)

- Quaternius pack pages list "License CC0" and link
  https://creativecommons.org/publicdomain/zero/1.0/. The Universal Animation Library pages
  were not read in this pass; their CC0 status is taken from the pack pages and the OpenGameArt
  listings named above and needs re-checking.
- KayKit Character Animations 1.1, `License.txt`: "License: (Creative Commons Zero,
  CC0) ... This content is free to use in personal, educational and commercial
  projects." The itch.io page: "Free for personal and commercial use, no attribution
  required. (CC0 Licensed)". An earlier version of the same pack is also on
  OpenGameArt under CC0 (https://opengameart.org/content/kaykit-character-animations).
- MakeHuman: the CC0 statement for exported models is on http://www.makehumancommunity.org/ ;
  not re-read in this pass.

## How the two KayKit files were matched (checked 2026-11-13)

The files in this repo are conversions, not byte copies, so hashes alone do not match.

| file in this repo | source file | clips in the file (counted 2026-12-21) |
|---|---|---|
| `models/characters/anims/CombatMelee.glb` | `Animations/gltf/Rig_Medium/Rig_Medium_CombatMelee.glb` | 22 |
| `models/characters/anims/CombatRanged.glb` | `Animations/gltf/Rig_Medium/Rig_Medium_CombatRanged.glb` | 20 |

- Each file has the same 23 `Rig_Medium` bone names and the same clip list as the KayKit 1.1
  file of the same category.
- The repo copies were re-exported with Blender 4.3 without the pack's mannequin mesh, which
  shifts every key by one frame (1/30 s) and rotates the `root` bone by 90° (axis change).
  Allowing for that, the clips compared matched the pack within 1.1° on every bone at every
  sampled time. The three clips that matched less well in that check (`Spawn_Air`,
  `Spawn_Ground`, `Running_B`) do not occur in either of these two files (searched by name,
  2026-12-21).
