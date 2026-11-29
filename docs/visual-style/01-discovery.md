# Visual style: 01 Discovery

Phase 1 of the visual-style work (`.claude/skills/game-visual-style`). Date: 2026-11-29. Status: complete.
Evidence lives next to this file: `baseline/` (game captures) and `concepts/` (labelled concepts, see 02).

## 1. Sources read

| Source | What it fixes |
|---|---|
| `docs/concept/08-presentation-controls.md` §8.1–8.2 | The art direction **"1996, seen through modern eyes"**: low-poly, chunky pixel textures, billboards, palette quantisation with ordered dither, Gouraud light, fog, gradient sky; procedural-first art; Oriental cultural look (lapis, turquoise, saffron, pomegranate, ochre; domes, iwans, kilims, star patterns); pixel-font UI with carpet-border frames; four-level sprite forests |
| `openspec/specs/retro-rendering` | **Mandatory**: every scene pixel from the palette through a 32³ LUT after an 8×8 ordered dither (switchable off); text after quantisation; gradient sky with sun; distance fog to 98 % at fog distance; terrain LOD 4–64 m without cracks; exact curvature; translucent water; terrain ≤ 4,000 draw items, ≤ 1 M triangles, ≤ 3 ms main thread (desktop, 700 m) |
| `openspec/specs/rendering-core` | **Mandatory**: internal height 360 by default, nearest-neighbour upscale with integer factors; glTF 2.0 models with vertex colours and base-colour textures, per-vertex light (one directional + ambient); PNG billboard sprites, alpha-tested; bitmap fonts; multi-view (WebXR); **only GL 3.3 core ∩ GLES 3.0 features**; goldens match on desktop GL and WebGL 2; headless draw lists |
| `openspec/specs/art-generators` | **Mandatory**: generators are Python 3 stdlib only and byte-identical; 64-colour `palettes/base.png` on the LUT's 5-bit grid; `base_lut.png`; `bayer8.png` (standard 8×8 Bayer); 12-layer 64 px terrain atlas, seamless, 3–10 palette colours per layer, layers ≥ 0.04 apart in Oklab; ornaments star8, arabesque, kilim, carpet border; palette-only texels; CC BY 4.0 credits; textures ≤ 512 KiB |
| `openspec/specs/ui-art-kit`, `ui-drawing`, `ui-mood`, `hud`, `story-presentation`, `game-menu` | Generated nine-slice frames (kilim, thread, plate, chip, page, band) and 16 px icons; high-contrast and colour-vision variants; UI tinted by light ≤ 20 %, never the meaning colours; no free-floating text; the book menu |
| `openspec/specs/sky-and-time`, `weather`, `vegetation`, `water-bodies` | Day/twilight/night skies with stars and moon; seasons tint plants; snow; rain/snow/storm; four-level forests as camera-facing billboards; translucent water |
| `openspec/specs/accessibility` | Colour-vision LUTs (deuteranopia, protanopia, tritanopia), high contrast, brightness, reduced flashing, FOV, text size, look options |
| `openspec/specs/platform-targets`, `webxr-play` | Desktop (Linux, Windows, macOS), browser (WebGL 2, single- and multi-threaded builds), touch web, WebXR |
| `docs/design/ui/README.md` | The current UI direction (woven, framed, mood-tinted), seen from the rider's seat |

No CLAUDE.md or AGENTS.md exists; the working rules are the OpenSpec workflow (one change per planned change), coverage ≥ 95 %, all gates kept, push to main, no CI runs.

## 2. Gameplay invariants (must not change with any style)

- Collision and physics geometry: terrain heightfield (`src/world/terrain*`), building kit pieces' physical shapes and floor plans (`places/buildings.lua`, `places/integrity.lua`), creature bodies, rigid bodies. A style may change **visual** meshes and textures only.
- The rider's first-person seat (`flight/camera.lua`): the carpet only partly on screen; flying where the rider looks.
- Readability signals with meaning: the eight mana colours and their glyphs, danger edges (pomegranate), the compass marks, the health/needs icons, interactable prompts, colour-vision and high-contrast modes.
- Determinism: replays and co-op hash the simulation, not pixels; rendering may change freely, but no style may feed back into simulation.
- Content: every biome, culture style family, settlement type, creature species, item and story set piece stays.
- Performance budgets from the specs (terrain 3 ms / 4,000 items / 1 M triangles; vegetation 3 ms; mobile web texture budget 512 KiB for the core textures).

## 3. Visual inventory

| Category | What exists | Paths |
|---|---|---|
| Rendering | Forward renderer at 360 px internal height; post pass: brightness, comfort vignette, 8×8 Bayer dither + 64-colour LUT; colour-vision LUTs; nearest upscale; UI drawn after quantisation | `src/render/render.c`, `retro.c`, `assets/base/shaders/*.vert/.frag` (terrain, foliage, model, sprite, sky, water, text, post, fullscreen) |
| Palette | 64 colours: ink and greys, lapis/blue ramp, teal/turquoise, greens, olive, browns, ochres, sands, saffron, pomegranate reds, violets | `assets/base/palettes/base.png` (`#080810 … #9c73ce`), `base_lut*.png`, `bayer8.png`, `tools/gen/gen_palette.py` |
| World | 49 biome kinds (incl. magical biomes drawn violet on the globe); terrain LOD chunks on a cube-sphere; 12 terrain materials (64 px atlas); 19 plant species as billboards with seasons; rivers, lakes, sea; sky gradient, sun, moon, stars; weather (cloud, rain, snow, storm) | `src/world/`, `assets/base/textures/terrain/atlas.png`, `sprites/flora.png`, `data/flora.lua`, `tools/gen/gen_terrain.py`, `gen_flora.py` |
| Architecture | 7 style families (persianate, arabian, anatolian, steppe, maghreb, subcontinent, far east); 14 settlement types; 47 generated kit meshes (21 boxes, 8 vaults, 8 cylinders, 4 domes, 4 gables, 2 cones) by material; ornaments star8, arabesque, kilim, carpet border; castles, caves, dungeons, ruins | `models/kit/*.glb`, `tools/gen/gen_kit.py`, `gen_ornaments.py`, `data/style_families.lua`, `data/buildings.lua`, `places/*.lua` |
| Characters | People as 2D sprites (`person.png`, front-facing blocky figure); the heirs as the same; no portraits | `sprites/person.png`, `tools/gen/gen_sprites.py` |
| Creatures | 9 species drawn as procedural part meshes (body, head, legs) | `src/app/creature_view.c`, `data/creatures.lua` |
| Objects | Carpet (generated glb with border texture), tent, home rooms, furniture kit, items as icons only | `models/carpet.glb`, `tent.glb`, `room.glb`, `tools/gen/gen_carpet.py`, `gen_home.py` |
| Effects | Sprite particles: flame, smoke, mote, rain, snow; insects (bee, mosquito, firefly, butterfly); gesture trail as text glyphs | `sprites/*.png`, `main.lua` (draw_sprite calls) |
| Lighting | Per-vertex sun/moon + ambient from the sky; no shadows; no local lights in shaders yet (fires and spells are sprites) | `shaders/model.vert`, `terrain.frag`, `src/world/sky*` |
| Camera | Rider's seat (first person on the carpet), walker's eyes on foot, VR seat; FOV setting | `flight/camera.lua`, `player/walker.lua`, `xr/` |
| Interface | Generated UI kit (frames, 45 icons), pixel font + 7 script fonts, HUD zones, the book menu (5 tabs), story cards, mood tint and danger edges, world map painting, world explorer (testing) | `ui/*.lua`, `assets/base/ui/frames.png`, `icons.png`, `fonts/`, `tools/gen/gen_ui.py`, `gen_font.py` |
| Readability | Mana colours with glyphs per colour-vision mode; high-contrast frames; danger edges; prompts as chips | `ui/kit.lua`, `ui/kit_data.lua`, `ui/access.lua` |
| Pipeline | Procedural-first: 12 stdlib-only generators, byte-reproducible, credited CC BY 4.0; glTF models; Lua data | `tools/gen/gen_all.py`, `assets/base/credits.lua`, `REUSE.toml` |
| Platforms | Desktop GL 3.3, WebGL 2 (st/mt), touch web, WebXR; quality: pixel resolution 180–native, frame cap, vsync | `CMakePresets.json`, `web/`, `ui/settings.lua` |

## 4. Baseline evidence

Captured with `tools/design/style_baseline.lua` (default world: Anarvan; fixed places, times and weather), 1280×720 window, offscreen SDL on Linux, Intel Xeon 2.1 GHz ×4, Mesa software GL (llvmpipe). Stored at the internal resolution (640×360) in `baseline/`:

| Capture | Scene | Observations |
|---|---|---|
| `flight_day.png` | Rider's view over the start, 30 m, 2 h after noon | Readable horizon and carpet; terrain a uniform high-frequency green noise; acacias read well; buildings near the start are flat white and teal-checkered boxes and domes |
| `village_dusk.png` | Towards Anarvan at dusk | Orange sun and gradient sky work; the village is a low row of boxes, hard to read; fog weakly warm |
| `night.png` | Open land at midnight | **Land almost black**; only stars and HUD read; weak night readability |
| `storm.png` | Storm, rain | Grey sky and rain streaks work; the land loses little colour |
| `character.png` | A villager on Anarvan's square, 3 m | Blocky, front-facing 2D sprite at a different pixel density from the world; walls of plain mud-brick boxes with a teal patterned dome |
| `interior.png` | Inside a house of Anarvan | The house reads as posts on a stone floor; walls and roof of the interior are not visible from inside here; the carpet-shaped acacias float |
| `flight_hud.png` | Flight with the HUD | Framed HUD zones read clearly; hand medallions and compass consistent |
| `book.png` | The book menu | Parchment pages and tabs consistent with the UI kit |

Tests at baseline (same commit): fast gate green (lint, spec coverage 654/654, 63 dev tests, render goldens), Lua 152/152, Playwright 18/18. Performance (release, same machine): terrain view 2.23 ms/frame with 3,755 items and 757,888 triangles (budget 3 ms); with 88,256 plants 2.25 ms; vegetation stage 3 0.96 ms, billboards 0.24 ms (budgets 3 ms). Memory and GPU frame times were not measured (software GL in a container; no GPU counters).

## 5. Constraints for any new style

1. **Hard** (specs): palette quantisation through a 64-colour LUT with 8×8 Bayer dither (switchable); 360 px default with nearest upscale; GL 3.3 ∩ GLES 3.0 only; gradient sky and distance fog; generators stdlib-only and reproducible; palette-only terrain and ornament texels; CC BY 4.0 credits; the UI kit and its accessibility variants; performance budgets.
2. **Hard** (concept): procedural-first assets; hand-made art only for the carpet, heirs, characters, creatures and set pieces; the Oriental cultural look per style family without clichés.
3. A direction that breaks a hard constraint needs the named spec amended first (see 02 for each).

## 6. Uncertainties and gaps

- Concept images in 02 are made by image processing of these captures (`tools/design/style_concepts.py`); they show colour, light and rendering treatment, not new shapes or assets. No image-generation model is available here.
- GPU performance on real devices (mobile web, WebXR headsets) is untested; this machine renders in software.
- Interiors: the house sample shows almost nothing of walls from inside; interior coverage needs a better reference scene (a furnished room, Farrokh's cellar) before Phase 3.
- People and the heirs use one generic sprite; per-culture clothing is not yet drawn, though the data (`style_families.lua` clothing) exists.
- Magical biomes and the violet palette entries have no reference capture yet.
