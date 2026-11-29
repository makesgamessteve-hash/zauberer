# Visual style: 05 Gap analysis

One row per affected system or asset family. Change types: retain, modify, replace, create, remove. Status as of 2026-11-29: all rows open unless marked.

Rule IDs refer to the style guide (03).

## Systems and shaders

| ID | Current | Target | Paths | Type | Depends | Method | Verification |
|---|---|---|---|---|---|---|---|
| G-01 | Night ambient 0.05–0.11 (no moon), moon light 0.3–0.48 | Floors: 0.12 without moon, 0.18 with full moon, night-blue tint (LGT-1) | `src/app/daylight.c` | modify | — | Raise the night term of `ambient` | Unit test at midnight with and without moon; `night` capture |
| G-02 | Fog colour = horizon colour | Warm by day (+15 % towards `#efdeb5`), cool at night (ATM-2) | `src/app/daylight.c` (atmosphere horizon used as fog) | modify | — | Blend the fog colour by daylight | Unit test; `flight_day` capture |
| G-03 | Sprites and foliage partly unlit | Sprites lit by sun + ambient (+ local lights) unless emissive (RND-3) | `assets/base/shaders/sprite.vert/.frag`, `foliage.*`, `src/render/render.c` (sprite draw takes an emissive flag), `sprites/*.lua` (`emissive = true` for flame, mote, firefly) | modify | G-04 | Pass the light uniforms to the sprite program; per-sprite emissive flag | `night` capture: villagers ≤ ground ± 10 %; flame stays bright |
| G-04 | No local lights | Up to 4 point lights per frame, per vertex in model, terrain, foliage and sprite shaders (LGT-2) | `src/render/render.{h,c}` (`zb_render_set_lights`), `src/script/script_api.c` (`render.set_lights`), shaders | create | — | Lua collects fires (sim fire cells near the eye), lamps, spells; nearest 4 to the eye | Render unit test (uniforms set, cap 4); `fire_dusk` capture |
| G-05 | No shadows | Blob shadows under the carpet, people and creatures (LGT-3, CHR-3) | `tools/gen/gen_home.py` or a new `gen_shadow` (disc `models/shadow.glb`, checkered alpha), `main.lua` (carpet), `places/play.lua` (people), `src/app/creature_view.c` (creatures) | create | — | Ground-aligned disc at ground height + 0.05 m, cap 64 per frame | Capture review (`character`, `flight_day` low) |

## Terrain and world

| ID | Current | Target | Paths | Type | Depends | Method | Verification |
|---|---|---|---|---|---|---|---|
| G-10 | 12 layers with strong white-noise grain | Same 12 layers, larger patches, speckle ≤ 10 % (WLD-2/3) | `tools/gen/gen_terrain.py` → `textures/terrain/atlas.png` | modify | — | Lower white-noise weights, drop the 2–4 texel octave where it dominates | New speckle test in `tests/tools/test_gen_terrain.py`; existing Oklab and colour-count tests |
| G-11 | Plants (19 species) | Retain | `sprites/flora.png` | retain | — | — | `flight_day` review |
| G-12 | Water, sky, weather | Retain (colours by daylight) | — | retain | G-01 | — | `storm`, `night` |

## Architecture

| ID | Current | Target | Paths | Type | Depends | Method | Verification |
|---|---|---|---|---|---|---|---|
| G-20 | 21 material colours in free RGB | Snapped to palette entries; texel test (ARC-1, PAL-1) | `tools/gen/gen_kit.py` → `models/kit/*.glb` (47 files) | modify | — | Map `COLOURS` to nearest palette entries, patterns from palette shades | Generator test over all embedded textures |
| G-21 | No vertex AO | Base of pieces darker (ARC-5) | `tools/gen/gen_kit.py` | modify | G-20 | Vertex colours by height in the unit piece | Generator check |
| G-22 | No ornament on walls | `decor` pieces: ornament band, tile dado, trim course per style family (ARC-2) | `tools/gen/gen_kit.py` (band pieces: `band_<ornament>.glb` from `textures/ornaments/*` and family colours), `places/buildings.lua` (add decor pieces at stage 2), `data/style_families.lua` (`colours`, `ornament`) | create | G-20, G-23 | Decor generated from the building's seed; one band at 2.2 m (outside) and a dado at 0–0.9 m (inside, plastered walls) | Scenario: each family's sample building has decor; capture review |
| G-23 | Pieces' consumers treat all kinds | `decor` excluded from integrity, floors, blocking (ARC-3) | `places/integrity.lua`, `places/places.lua` | modify | — | Kind check in `solid`, floors, `blocked` | Unit test |
| G-24 | Domes sit directly on walls | Drum under domes for persianate, anatolian, subcontinent, steppe (ARC-4) | `places/buildings.lua` | modify | G-23 | Add a visual cylinder piece (`decor`) under the dome | Scenario on plans |
| G-25 | Castles, caves, dungeons, ruins | Retain shapes; they gain G-20/G-21 automatically | — | retain | G-20 | — | Capture review later (not in the reference set) |

## Characters, creatures, objects, effects

| ID | Current | Target | Paths | Type | Depends | Method | Verification |
|---|---|---|---|---|---|---|---|
| G-30 | One 12×13 person sprite, 4 robe colours, front-facing | 16×32, 8 directions × 2 step frames × 7 style families (CHR-1) | `tools/gen/gen_sprites.py` → `sprites/people.png`, `sprites/people.lua` (replaces `person.*`) | replace | — | Pixel templates per direction (front, front-¾, side, back-¾, back) mirrored for the other side; clothing per family (turban, cap, veil, felt hat, kufi, topi, conical hat); colours from PAL-3 | Sprite sheet test (size, palette, frames); `character` capture |
| G-31 | People drawn with one frame | Frame by bearing and step (CHR-2) | `places/play.lua` (`play.draw`), `places/view.lua` | modify | G-30 | `frame = family_base + dir * 2 + step`; time passed to `draw_sprite` | Unit test of the frame choice |
| G-32 | Creatures' part meshes, colours per species | Colours checked against PAL-2; retain shapes (CHR-4) | `data/creatures.lua` | modify | — | Data test | Unit test |
| G-33 | Carpet, tent, home rooms | Retain (already palette-like); shadow from G-05 | — | retain | G-05 | — | `flight_day` |
| G-34 | Particles: flame, smoke, mote, rain, snow, insects | Palette check; lit vs emissive (FX-1) | `tools/gen/gen_sprites.py`, `sprites/*.lua` | modify | G-03 | `emissive` field; palette snap | Generator test; `night`, `fire_dusk` captures |

## Interface, camera, platforms

| ID | Current | Target | Paths | Type | Verification |
|---|---|---|---|---|---|
| G-40 | UI kit, HUD, book, story cards, mood | Retain (UI-1) | `ui/*` | retain | `flight_hud`, `book` captures unchanged |
| G-41 | Camera modes | Retain (CAM-1) | `flight/camera.lua`, `player/walker.lua` | retain | Existing scenarios |
| G-42 | Platforms | Retain (PLT-1) | — | retain | Web builds, web-node, Playwright at the end of each milestone |

## Not applicable

| Category | Rationale |
|---|---|
| Voxels | Optional in the concept; not implemented in the game; out of scope |
| Skeletal animation, facial animation | The engine has static meshes and sprites (`rendering-core`); the direction keeps sprite animation |
| Cutscenes | The game has none; story cards are UI (retained) |
| Weapons | The game's tools are weaves and the carpet; no weapon meshes |
