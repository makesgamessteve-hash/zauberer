# Proposal: Light and atmosphere, Remastered 1996 (M1)

Milestone: visual style, Remastered 1996 (docs/visual-style, plan 06, M1). Style rules LGT-1, LGT-2, LGT-3, ATM-2, RND-3, CHR-3, FX-2.

## Why

The baseline captures show:

- a night where the land is almost black (ambient about 14 % of day);
- villagers and particles drawn unlit, so they glow at night;
- no local light from fires or spells;
- nothing grounding people, creatures or the carpet.

The style guide asks for readable moonlit nights, a warm day haze, light from fires, and blob shadows, the 1996 way: per-vertex light and dithered discs. No new GPU features.

## What Changes

- **Night floor:** the night's ambient light keeps the land readable, 0.12 without a moon to 0.18 under a full moon, tinted night blue. Day and twilight are unchanged.
- **Warm day haze:** by day the horizon, and with it the fog, is warmed 15 % towards sand (`#efdeb5`); at night it stays cool.
- **Local lights:**
  - up to four point lights each frame (fires, lamps, spells), applied per vertex to models, terrain, plants and sprites;
  - scripts set them with `render.set_lights`;
  - the game collects the fires and lit spells nearest the eye.
- **Lit sprites:** sprites take the scene's light like everything else, except those marked `emissive` in their sprite file (flame, motes, fireflies), which stay full-bright.
- **Blob shadows:** a dithered dark disc under the carpet (within 20 m of the ground), the people and the creatures, at most 64 a frame. The disc is a generated model with a checkered alpha texture.

## Platforms

All the same: uniforms and alpha-tested models only (GL 3.3 ∩ GLES 3.0).

## Impact

- `src/app/daylight.c`
- `src/render/render.{h,c}`, the shaders (model, terrain, foliage, sprite), `src/script/script_api.c`
- `src/app/creature_view.c`
- `tools/gen/gen_home.py` (`models/shadow.glb`)
- `sprites/*.lua` (`emissive`)
- `main.lua`, `places/play.lua`
- Render goldens are updated where the light changed, and each update is reviewed.
