# Visual style: 07 Verification

Style guide v1.0 (Remastered 1996). Date: 2026-11-30.

**Evidence:**
- `baseline/` (before) and `after/` (after) are game captures from `tools/design/style_baseline.lua`.
  - Default world (Anarvan), with fixed places, times and weather.
  - 1280×720 window, offscreen SDL on Linux, Mesa software GL, stored at the internal 640×360.
- `before-after.png` puts the two side by side.

**Implemented changes** (OpenSpec, archived 2026-11-29):
- `restyle-light-and-atmosphere` (M1)
- `restyle-terrain-texture` (M2)
- `restyle-people` (M3)
- `restyle-architecture` (M4)
- `restyle-effects-and-creatures` (M5)

## Rules

| Rule | Result | Evidence |
|---|---|---|
| RND-1 retro pipeline kept | pass | Render goldens (25 rendered tests) pass; palette, dither and LUT untouched |
| RND-2 GL 3.3 ∩ GLES 3.0 | pass (desktop); web: see the platform gate below | Shaders use uniforms, arrays and loops only; `test_render` on GL 3.3 |
| RND-3 lit sprites, emissive marked | pass | `test_render.c` local lights and emissive; `night` capture (villagers dimmed); flame, motes and fireflies `emissive` |
| RND-4 no extra passes | pass | Code review: lights are uniforms, shadows are models |
| PAL-1 palette-only generated art | pass | Generator tests: terrain, ornaments, kit (all 54 models), all sprites |
| PAL-2 meaning colours kept | pass | `test_creature_colours.lua` (the hare moved); trims use no mana colours as large areas (reviewed: turquoise, saffron and madder grounds are palette roles, not the mana glyph colours) |
| PAL-3 family role palettes | pass (as trims) | `gen_kit.py` `TRIMS`: four palette roles per family |
| WLD-1 terrain rules | pass | Existing generator tests (colour counts, Oklab distance, seams) |
| WLD-2 speckle ≤ 10 % | pass | `test_calm_layers`: every layer 1–7 % |
| WLD-3 two-tone grass from the air | pass, minor | `flight_day`: patches read near; far terrain still shimmers (point sampling, no mipmaps, by design of R2) |
| ARC-1 palette-only kit | pass | `test_kit_textures_are_palette_colours` |
| ARC-2 family ornament | pass, minor | `test_buildings.lua` decor test (every family); `character`: the band reads but is modest at 360 p |
| ARC-3 decor visual only | pass | Decor in `b.decor`, never in pieces; pieces unchanged in number and order; integrity test passes (a first version that raised domes physically failed it and was fixed: domes are drawn lifted, borne where built) |
| ARC-4 drums | pass | Decor test; `character`, `flight_day` captures |
| ARC-5 base shading | pass | Vertex colours in every kit glb (COLOR_0) |
| CHR-1 people 16×32, 8 directions, families | pass | `test_people_sprites`; `character` capture |
| CHR-2 facing by bearing | pass | `test_people_look.lua` |
| CHR-3 blob shadows | pass | `light_and_shadow` rendered scenario (creature, carpet low and high, people) |
| CHR-4 creature colours | pass | `test_creature_colours.lua` |
| LGT-1 readable night | pass, minor | `test_daylight.c` (luminance ≥ 0.12 / 0.18; actual about 0.19 / 0.31); `night`: silhouettes and ground readable, but the moonless ground quantises to brown |
| LGT-2 local lights | pass | Render unit test; `fire_dusk` (the fire lights the ground); hearth golden |
| LGT-3 shadows | pass | As CHR-3 |
| ATM-1 fog | pass | Existing scenario |
| ATM-2 warm day haze | pass, minor | `test_daylight.c`; subtle in `flight_day` |
| FX-1 palette particles | pass | `test_sprites_are_palette_colours`; goldens updated after review (motes' violets) |
| CAM-1 cameras unchanged | pass | No camera code changed; flight and walking scenarios pass |
| UI-1 UI unchanged | pass | `book`, `flight_hud` identical in kind; UI scenarios pass |
| RDB-1 accessibility modes | pass | `accessibility`, `kit_variants` scenarios pass |
| RDB-3 materials at night | partial | Grass, soil and trees are told apart by shape at night, hardly by colour (see open findings) |
| PIP-1 generators reproducible | pass | `gen_all` reproduces the committed assets byte for byte (fast gate's generator step) |
| PIP-2 texture budget | pass | Core textures unchanged in size; people sheet 256 × 224 (224 KiB RGBA); kit trims 7 × 16 × 16 |
| PLT-1 platforms and budgets | see the platform gate | Terrain 2.29 ms (baseline 2.23 ms, budget 3 ms); vegetation within budget |

## Rubric (0–3, per `.claude/skills/game-visual-style/references/visual-audit.md`)

| Category | Score | Note |
|---|---|---|
| Rendering | 3 | Pipeline intact; lights and lit sprites consistent |
| Geometry | 2 | Drums and bands added; building shells still boxy (by kit) |
| World | 2 | Calmer terrain; far shimmer remains |
| Architecture | 2 | Family ornament and drums; interiors bare (see findings) |
| Characters | 3 | People of every family from every side, at the world's density |
| Objects | 2 | Kit palette-coherent; furniture unchanged |
| Lighting | 3 | Readable night, fire light, shadows, emissive marked |
| Motion | 2 | Step animation for people; creatures unchanged |
| Effects | 3 | Particles on the palette, fire lights its surroundings |
| Camera | 3 | Unchanged |
| Interface | 3 | Unchanged, already in style |
| Readability | 2 | Night readable by shape; band modest at distance |
| Pipeline | 3 | All art generated, reproducible, credited, tested |
| Platforms | 2 | Desktop and web gates pass; XR and mobile devices untested |

Every applicable category scores at least 2. No critical or major finding remains open.

## Open findings (minor)

1. **Interiors read bare.** The `interior` reference shows a house frame with no visible walls from inside. This is a building-generation matter (which walls exist at stage 3), not a style rule. It is recorded for a follow-up change.
2. **Moonless night ground quantises to brown** (RDB-3 partial). A night-specific palette ramp or a greener night tint would help. This is a follow-up; it needs a palette decision.
3. **Distant terrain shimmer** comes from point sampling without mipmaps, which the retro specs require. It is accepted.
4. **The trim band is modest at 360 p.** A stronger band (contrast, 0.7 m) is a later tuning choice.

## Platform gate

Run after M5, on 2026-11-30:

| Gate | Result |
|---|---|
| Fast gate (format, lint, licences, REUSE, credits, spec coverage 665/665, generators, dev tests, render goldens, release perf) | pass |
| C coverage | 97.01 % (gate ≥ 95 %), pass |
| Lua coverage | gate passed |
| ASan | 63/63 tests pass |
| Web builds (single- and multi-threaded) | build |
| Web-node tests | 60/60 pass |
| Playwright (browser) | 18/18 pass |

Real mobile and WebXR devices are untested here (software GL only).

## Subjective approval

The art direction and the look of these captures are for the user to approve.
