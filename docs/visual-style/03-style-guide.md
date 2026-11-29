# Visual style: 03 Style guide, Remastered 1996

Version 1.0, 2026-11-29. **Selected by the user** ("1 Remastered 1996", in answer to the selection asked at the end of 02). Status: frozen for implementation; changes need a new version.

**Thesis.** The best-looking 1996 game never made: the concept's "1996, seen through modern eyes" (docs/concept/08 §8.1), applied to every asset with one rule book.

Rules carry stable IDs:

- **H** marks a hard requirement (it must pass verification).
- **P** marks a preference (it should hold; deviations are recorded).
- Each rule gives its measurement or verification.
- "Palette" means `assets/base/palettes/base.png` (64 colours).

## 1. Rendering

| ID | Rule | Measure / verification |
|---|---|---|
| RND-1 H | The retro pipeline stays: 360 px internal height by default, nearest-neighbour upscale, palette LUT with 8×8 Bayer dither, switchable off. | `retro-rendering`/`rendering-core` scenarios and render goldens pass |
| RND-2 H | Only GL 3.3 core ∩ GLES 3.0 features; desktop and WebGL 2 goldens within tolerance. | `test_render`, Playwright |
| RND-3 H | Everything drawn in the 3D scene is lit by the scene's light (sun or moon plus ambient), including sprites and particles, except emissive things (fire, motes, magic, sun, moon, stars), which are full-bright. | Shader review; night capture: villagers no brighter than the ground they stand on (± 10 % luminance) |
| RND-4 H | No extra full-screen passes beyond the existing post pass. | Draw-call review |
| RND-5 P | Dither stays visible in gradients (sky, fog) and is not added to flat UI. | Visual review |

## 2. Palette roles

The 64 colours keep their values. Colour is assigned by role, not by asset:

| Role | Palette entries (hex) | Used for |
|---|---|---|
| Sky day | `#5284c5` zenith, `#a5c5ef`, `#cee6f7` horizon | Gradient sky (shader) |
| Sky dusk | `#e67b63`, `#f7b529`, `#3a2163` | Twilight horizon, zenith |
| Night | `#101952`, `#21318c`, `#314abd`, `#5a73de` | Night sky; moonlit ambient tint |
| Grass and foliage | `#295221`, `#3a6b29`, `#528c3a`, `#7bad4a`, `#424221` | Terrain grass, plants |
| Earth and brick | `#422921`, `#5a4229`, `#7b5a3a`, `#947352`, `#9c6321`, `#bd8431` | Soil, mud brick, timber |
| Sand and plaster | `#c5ad7b`, `#dec594`, `#efdeb5`, `#e6efef` | Sand, plaster, felt |
| Tile | `#106b6b`, `#21948c`, `#42bdad`, `#21318c`, `#314abd` | Domes, tile dados, portals |
| Accent (culture) | `#f7b529`, `#f7d66b`, `#a52131`, `#c5423a`, `#6b3a94` | Trims, robes, banners |
| Ink | `#080810`, `#191931` | Outlines in UI only; deepest shade |
| Meaning (reserved) | the eight mana colours, danger pomegranate, the compass marks | UI and magic only. **Never for scenery**: PAL-2 |

| ID | Rule | Measure |
|---|---|---|
| PAL-1 H | Every generated texel (terrain, ornaments, kit textures, sprites) is a palette colour. | Generator tests check every texel |
| PAL-2 H | Scenery does not use a meaning colour as a large flat area (≥ 25 % of an asset). | Generator test on kit textures and sprites |
| PAL-3 P | Each style family has a role palette of 4–6 palette entries (walls, roof, trim, accent, cloth). | `data/style_families.lua` gains `colours` |

## 3. World

| ID | Rule | Measure |
|---|---|---|
| WLD-1 H | Terrain layers keep the `art-generators` rules (64 px, seamless, 3–10 colours, ≥ 0.04 Oklab apart). | Existing generator tests |
| WLD-2 H | Terrain reads as larger shapes. Single-texel speckles cover at most 10 % of a layer, and the dominant patch scale is 8–32 texels. | New generator test: share of texels differing from all 4 neighbours ≤ 10 % |
| WLD-3 P | Grass is two-tone at distance (light and dark patches readable from 30 m altitude), not uniform noise. | Flight capture review |
| WLD-4 H | Seasons, snow, water, weather and four-level forests stay as specified. | Existing scenarios |

## 4. Architecture

| ID | Rule | Measure |
|---|---|---|
| ARC-1 H | Kit textures use only palette colours (PAL-1). They are 16×16 px patterns at 1 texel ≈ 6 cm on a 1 m piece. | Generator test |
| ARC-2 H | Each style family's buildings carry at least one family ornament: a band of `kilim`, `star8` or `arabesque` pattern, a tiled dado or a coloured trim course. Shown on walls ≥ 2 m high. | Scenario: every family's sample building has a decor piece; capture review |
| ARC-3 H | Decor pieces are visual only: no collision, no structural role, no effect on floor plans or integrity. | Unit test: decor pieces flagged and skipped by blocking and integrity |
| ARC-4 H | Domes and drums: a dome on a building of the persianate, anatolian, subcontinent or steppe family sits on a cylindrical drum. | Scenario on generated plans |
| ARC-5 P | Vertex AO: kit pieces are darker at their base (bottom 20 % of a wall at 75 % brightness). | Generator check of vertex colours |

## 5. Characters and creatures

| ID | Rule | Measure |
|---|---|---|
| CHR-1 H | People sprites are 16×32 px per frame (1.7 m tall, about 19 texels per metre). They have 8 viewing directions and a 2-frame step, per style family (robe, head cover and colours from the family). | Sprite sheet test; character capture |
| CHR-2 H | A person's sprite faces by bearing: the frame is chosen from the person's heading relative to the viewer. | Unit test of the direction choice |
| CHR-3 H | People and creatures cast a blob shadow (dark ellipse, about 0.8 × body width, under the feet). | Capture review; draw-list test |
| CHR-4 P | Creatures keep their procedural part meshes, coloured from the earth/foliage roles (never meaning colours, PAL-2). | Data check |

## 6. Lighting

| ID | Rule | Measure |
|---|---|---|
| LGT-1 H | A moonlit night keeps the land readable: ambient luminance at least 0.18 with the full moon up and 0.12 without moon, tinted night blue. The day is unchanged. | Unit test of `zb_daylight_compute` at midnight |
| LGT-2 H | Local lights: fires, lamps and spells light nearby surfaces per vertex. At most 4 lights per draw, warm (`#f7b529`-like) for fire, mana colour for spells, radius 4–12 m. | Unit test of light selection; fire capture at dusk |
| LGT-3 H | Blob shadows under the carpet (when within 20 m of the ground), people and creatures. | Capture review |
| LGT-4 P | Twilight is warm, night is cool, day is neutral (existing colours kept). | Captures |

## 7. Atmosphere

| ID | Rule | Measure |
|---|---|---|
| ATM-1 H | Distance fog follows the sky's horizon colour (existing), reaching 98 % at the fog distance (existing). | Existing scenario |
| ATM-2 P | Aerial perspective is warm by day (horizon fog mixed 15 % towards `#efdeb5` in clear daylight) and cool at night. | Unit test of the fog colour; capture |

## 8. Effects

| ID | Rule | Measure |
|---|---|---|
| FX-1 H | Particle sprites (flame, smoke, rain, snow, motes, insects) use palette colours only. Smoke and rain are lit (RND-3); fire, motes and fireflies are emissive. | Generator test; night capture |
| FX-2 P | Fire carries a local light (LGT-2). | Fire capture |

## 9. Camera

| ID | Rule |
|---|---|
| CAM-1 H | The rider's seat, the walker's eyes, the VR seat, FOV and comfort settings are unchanged. |

## 10. Interface

| ID | Rule |
|---|---|
| UI-1 H | The UI kit (frames, icons, pixel font, book, HUD zones, mood tint, accessibility variants) is unchanged. It already fits the direction. |
| UI-2 P | The world explorer's globe uses the same biome colours. |

## 11. Readability and accessibility

| ID | Rule | Measure |
|---|---|---|
| RDB-1 H | Colour-vision LUTs, high contrast, brightness, reduced flashing and text size work as before. | Existing scenarios (accessibility, kit_variants) |
| RDB-2 H | Meaning colours stay unique to their meaning (PAL-2). | Generator tests |
| RDB-3 H | At night (LGT-1), terrain materials remain distinguishable (grass vs sand vs rock in a night capture). | Capture review |

## 12. Pipeline and platforms

| ID | Rule |
|---|---|
| PIP-1 H | All new and changed art is made by stdlib-only, byte-reproducible generators in `tools/gen/`, credited CC BY 4.0. |
| PIP-2 H | Texture memory: the core textures stay within 512 KiB. The people sheet (7 families × 8 directions × 2 frames × 16×32 px ≈ 112 KiB RGBA) and the kit textures are reported separately. |
| PLT-1 H | Desktop, WebGL 2 (single- and multi-threaded), touch web and WebXR keep working. Performance stays within the spec budgets (terrain 3 ms, vegetation 3 ms). |

## 13. Intentional variation

- **By biome:** terrain materials and plants (existing) and the snow cover.
- **By style family:** wall materials, role palette (PAL-3), ornament (ARC-2), clothing (CHR-1).
- **By time of day:** the sky, light and fog colours (existing), the night floor (LGT-1).
- **By weather:** overcast greys and rain (existing).
- **By gameplay state:** danger edges and the mood tint in the UI only (existing).

## 14. Anti-patterns

- Uniform single-texel noise over large areas.
- Unlit sprites at night.
- Meaning colours on scenery.
- Smooth gradients inside textures.
- Bilinear filtering.
- Real-time shadow maps by default.
- Characters at a different pixel density from the world (more than 2× apart).
- Decor that blocks movement.

## 15. Reference scenes and acceptance

The references are the captures of `tools/design/style_baseline.lua` (same places, times and weather):

- `flight_day`, `village_dusk`, `night`, `storm`;
- `character`, `interior`, `flight_hud`, `book`;
- added in Phase 6: `fire_dusk` (a fire lighting the ground at dusk).

**Acceptance:**

- every H rule passes its measure;
- every reference scene is captured after the change and reviewed against the guide;
- the rubric of `.claude/skills/game-visual-style/references/visual-audit.md` scores at least 2 in every applicable category;
- no critical or major defect remains.
