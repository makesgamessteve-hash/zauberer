## 1. Night and haze

- [x] 1.1 Night ambient floor (0.12 / 0.18 under a full moon), night-blue tint; warm day fog (daylight.c, unit tests)

## 2. Local lights

- [x] 2.1 `zb_render_set_lights` (≤ 4), per-vertex light in the model, terrain, foliage and sprite shaders; `render.set_lights`; render unit tests
- [x] 2.2 The game's lights: fires and lit spells nearest the eye, each frame

## 3. Lit sprites

- [x] 3.1 Sprites lit by sun, ambient and local lights; `emissive` sprites full-bright (flame, mote, firefly)

## 4. Blob shadows

- [x] 4.1 `models/shadow.glb` generated (disc, checkered alpha); shadows under the carpet (≤ 20 m), people and creatures, at most 64 a frame

## 5. Evidence

- [x] 5.1 Scenario covering lights, lit sprites and shadows; baseline recaptured with `fire_dusk`; captures reviewed
