# Visual style: 02 Five art directions

Phase 2 of the visual-style work. Date: 2026-11-29. Status: **waiting for the selection**. No game implementation has been changed.

Every direction is shown on the same four scenes: flight from the rider's seat, an interior, a character, a UI screen (the book).

**The images are CONCEPTS, not game captures.** `tools/design/style_concepts.py` makes them by image processing of the real baseline captures in `baseline/`:

- **What they show:** colour, light and rendering treatment.
- **What they don't show:** new shapes, new models or new textures. Those are described in each brief.
- **UI panel:** shows only the direction's colours. The frames and type are in the brief.

Sheets: `concepts/0-overview.png` puts all five on the flight scene next to the baseline. `concepts/<n>-<name>.png` shows the four scenes for each direction.

Hard constraints referred to below (see 01 §5):

- **R1** palette LUT + 8×8 Bayer dither (`retro-rendering`, `art-generators`)
- **R2** 360 px internal height + nearest upscale (`rendering-core`)
- **R3** GL 3.3 ∩ GLES 3.0 only
- **R4** gradient sky + distance fog
- **R5** stdlib-only reproducible generators, palette-only texels
- **R6** UI kit and its accessibility variants
- **R7** performance budgets
- **C1** the concept's "1996, seen through modern eyes"

---

## 1. Remastered 1996

**Thesis.** The game as the best-looking 1996 game never made: the concept's own direction, applied to every asset with one rule book.

- **Player experience and mood:** sunlit, warm, adventurous; a wide land you want to fly to the edge of; nights that are blue and readable, not black.
- **Pillars:**
  - one texel density everywhere (about 1 texel per 6 cm near the player, 1 per metre on terrain);
  - colour by palette roles, with per-biome ramps;
  - warm aerial perspective;
  - every culture recognisable by its silhouette and ornament.
- **Shape and silhouette:**
  - low-poly, 100–2,000 triangles, bevel-free hard edges;
  - architecture with real silhouettes: domes on drums, iwans, windcatchers, crenellations, from the existing 47 kit families plus portals and arcades;
  - characters at 1:6 head-to-body, readable at 30 m.
- **Palette:** the existing 64 colours, used by role.
  - Sky lapis `#5284c5` → `#cee6f7` at the horizon.
  - Grass `#527a3a`/`#7bad4a`, sand `#dec594`, mud brick `#9c6321`.
  - Tiles turquoise `#42bdad`, lapis `#21318c`, saffron `#f7b529`, pomegranate `#a52131`.
  - Night ramp `#101952` → `#314abd`.
- **Materials and textures:**
  - 32–64 px pixel-art textures, point-sampled, palette-only, 3–10 colours each;
  - terrain at lower frequency (larger shapes, fewer single-pixel speckles);
  - tiles and ornaments per style family on walls, domes and portals.
- **Lighting:**
  - Gouraud sun/moon plus sky ambient;
  - baked vertex AO in kit pieces;
  - blob shadows under people, creatures and the carpet;
  - local point lights from fires and spells, at most 4 per object, per vertex;
  - a moonlit night with ambient ≥ 25 % of day.
- **Camera and post:**
  - the rider's seat as now;
  - fog that warms to the horizon by day and cools to blue by night;
  - dither and palette kept;
  - the comfort vignette unchanged.
- **Characters:**
  - 8-direction sprites at 24×48 px;
  - clothing and colours from the culture's style family;
  - an idle bob and a 4-frame walk.
- **Environments:** biome palettes, terrain atlas at lower frequency, forests and orchards as already specified.
- **Props:** furniture and carpets from the generated kit with cultural ornaments.
- **UI:** the existing woven kit (kilim frames, parchment book) unchanged, so it already fits.
- **Typography:** the pixel font.
- **Animation:** 8–12 fps sprite animation, smooth model motion.
- **Effects:** sprite fire, smoke and motes on the palette, with additive glow kept within the palette.
- **Examples.** `concepts/1-remastered-1996.png`:
  - *Flight:* the same scene with warmer lights, cooler shade, a warm haze at the horizon. In the full style, the start buildings also carry tiled portals and domes on drums.
  - *Interior:* walls with plastered lower bands and tile dados, a lamp light pooling on a carpet.
  - *Character:* an 8-direction villager in a striped robe and turban of the persianate family.
  - *UI:* unchanged.
- **Technical approach:** existing pipeline.
  - Shaders: vertex AO and a local-light term in `model.vert`/`terrain.vert`, a blob-shadow decal, a fog colour grade by time.
  - Generators: `gen_terrain.py` (lower frequency), `gen_kit.py` (portals, arcades, drums, crenellations, per-family trims), `gen_sprites.py` (8-direction people per family).
  - Data: `style_families.lua` gets palette roles.
- **Platforms:** all. No new GPU features.
- **Readability and accessibility:**
  - better at night;
  - colour-vision LUTs and high contrast unchanged;
  - mana colours untouched.
- **Performance:**
  - per-vertex lights add a few ALU per vertex;
  - blob shadows are a few hundred quads;
  - expected within budgets (to be measured).
- **Relative production cost:** medium (generators, not hand art).
- **Risks:** looks "the same as now" if done timidly; the improvement depends on the kit and the sprites.
- **Verdict: FEASIBLE.** It is C1 itself, breaks no hard constraint (R1–R7) and needs no spec amendment, only additions (local lights, blob shadows, 8-direction people).

---

## 2. Illuminated Miniature

**Thesis.** The world as a living page of a Persian manuscript miniature: flat fields of jewel colour, fine ink outlines, gold skies, patterned surfaces, light without shadow.

- **Player experience and mood:** wonder, storybook, the heir flying across a painted page; calm and luminous.
- **Pillars:**
  - outline everything;
  - flat colour, no shading gradients;
  - pattern instead of texture;
  - gold for the sky and the sacred.
- **Shape and silhouette:**
  - high-readability silhouettes;
  - stylised rock and hill forms (spongy "Chinese-cloud" rocks, stacked hills);
  - trees as rounded crowns with leaf patterns;
  - architecture as tiled flat planes.
- **Palette:** 16 pigments.
  - Ink `#1a1410`, ivory `#f3e7c9`, gold `#d9a520` and pale gold `#e8cf8a`.
  - Lapis `#1f3a93`/`#3d63c8`, turquoise `#2fa4a0`, malachite `#2e8b57`/`#6aa84f`.
  - Vermilion `#d2452b`, rose `#d98c8c`, sienna `#7a2e1d`, umber `#6b4f3a`, and white.
- **Materials and textures:**
  - no noise;
  - surfaces as flat colour with a tiled motif (floral, scale, wave, brick, tile);
  - motifs from the ornament generator at 16–32 px.
- **Lighting:**
  - flat, unshaded, with a fixed tone per face direction;
  - no time-of-day darkening of the land; night as a lapis sky with gold stars and silver ink outlines;
  - shadows none.
- **Camera and post:**
  - an outline pass on depth and normal discontinuities, 1 px ink;
  - fog replaced by a pale ivory fade;
  - no dither in flat fields; dither only in gold gradients.
- **Characters:**
  - sprite people with outlined, patterned robes;
  - faces as simple pale ovals;
  - turbans and headdresses per family.
- **Environments:**
  - malachite steppes with flower dots;
  - stylised rock towers;
  - rivers as ribbons of lapis with silver wave patterns.
- **Props:** carpets and tiles at full colour.
- **UI:** illuminated margins (gold rules, lapis panels, floral corner pieces).
- **Typography:** pixel font in ink on ivory, headings in vermilion.
- **Animation:** stepped, 6–8 fps.
- **Effects:** magic as gold filigree lines and flat flame shapes.
- **Examples.** `concepts/2-illuminated-miniature.png`:
  - *Flight:* gold sky, malachite fields, ink outlines on the carpet and buildings.
  - *Interior:* ink-outlined posts on an ivory floor.
  - *Character:* the villager outlined in ink.
  - *UI:* the book in pigment colours. In the full style, the book gains gold rules and corner pieces.
- **Technical approach:**
  - a depth/normal outline post pass (needs the depth texture and a normal target, both GL 3.3 ∩ GLES 3.0);
  - `terrain.frag` replaced by flat colour plus motif;
  - a new 16-colour palette and LUT;
  - generators for motifs and stylised rocks;
  - the sky shader with gold ramps.
- **Platforms:**
  - feasible in principle;
  - an extra full-screen pass at 640×360 is cheap on desktop;
  - on mobile web an extra target costs memory and bandwidth.
- **Readability and accessibility:**
  - outlines help silhouettes and threat recognition;
  - flat unshaded light loses the time of day, which the game uses (night danger, sleep);
  - colour-vision LUTs need regenerating for the new palette.
- **Performance:** one extra pass, one extra render target, likely under 0.5 ms at 360 p on desktop (to be measured).
- **Relative production cost:** high (every surface's treatment changes; rocks and trees reshaped).
- **Risks:**
  - the 3D world viewed in motion may read as noisy outline "shimmer" at 360 p;
  - losing day/night conflicts with gameplay.
- **Verdict: CONDITIONAL.**
  - Needs amendments to **R1** (a 16-pigment palette and no dither in flat fields), **R4** (fog as an ivory fade; unshaded light against `sky-and-time` "Daylight") and **C1** (no longer "1996").
  - The outline pass itself is feasible within R3.

---

## 3. Kilim World

**Thesis.** The world woven like the carpet you ride: every surface built of stitches, stepped diagonals and natural dyes, as if the land were a vast kilim seen from above.

- **Player experience and mood:** cosy, crafted, intimate; the carpet and the world are one fabric; strong identity in screenshots.
- **Pillars:**
  - the stitch is the pixel;
  - only stepped diagonals, no smooth curves at the texel level;
  - a small dye palette per region;
  - pattern bands instead of gradients.
- **Shape and silhouette:**
  - geometry kept, but textures and sprites built on a 4-px stitch grid;
  - hills shown as stepped contour bands;
  - trees as lozenge and comb motifs;
  - buildings with banded walls (stripes, gul medallions over doors).
- **Palette:** 11 natural dyes plus shades.
  - Charcoal `#2a2622`, undyed wool `#efe3c6`, madder `#9e2a2b`, rust `#c4572c`.
  - Indigo `#22305e`/`#3f5d8c`, weld saffron `#e0a526`, walnut `#5a3e2b`.
  - Pistachio `#7d9a4a`, teal `#2c6e6a`, camel `#b9a27a`.
  - Each region uses 6–8 of them.
- **Materials and textures:** woven textures with warp/weft shading (darker weft line every 4 texels, slanted stitch highlight); terrain materials as motifs (grass as comb rows, sand as plain weave with camel flecks, water as indigo zig-zags).
- **Lighting:**
  - day/night by shifting the dye ramp (dyes "in shade" are the next darker dye);
  - no smooth gradients: light steps;
  - shadows as stepped dark bands under objects.
- **Camera and post:**
  - post-dither replaced by a **stitch matrix** (a 4×4 cross-stitch pattern instead of Bayer 8×8);
  - fog as bands of undyed wool at the horizon;
  - the sky as stripes.
- **Characters:** sprite people on the stitch grid, robes in banded dyes, like woven figures in a kilim.
- **Environments:** each biome a "carpet design": steppe in pistachio and camel bands, desert in camel and rust, forest in teal combs, mountains in indigo steps.
- **Props:** carpets naturally at home; furniture with woven covers.
- **UI:** already kilim-framed; frames gain weft shading; panels as plain-weave wool.
- **Typography:** the pixel font, which fits the grid.
- **Animation:** 6–8 fps, stepped.
- **Effects:**
  - fire as rust and saffron lozenges;
  - magic as coloured warp threads streaming;
  - rain as indigo dashes on the grid.
- **Examples.** `concepts/3-kilim-world.png`:
  - *Flight:* sky as woven bands, fields as stitch fields in pistachio and walnut, the carpet blending into the world.
  - *Interior:* posts and floor in wool colours.
  - *Character:* the villager as a woven figure.
  - *UI:* the book in dyes.
- **Technical approach:**
  - a new palette (≈ 32 colours: 11 dyes × shades) and LUT;
  - `bayer8.png` replaced by a stitch matrix for the scene;
  - an optional 2×2 block snap in the post pass for the stitch look;
  - generators re-draw terrain layers, ornaments, sprites and kit textures on the stitch grid;
  - the sky shader draws stripe bands.
  - All within R3.
- **Platforms:** all; no new GPU features.
- **Readability and accessibility:**
  - risk: coarse stitches lower detail, so distant creatures and small items read worse;
  - mitigation: keep 1-px detail for creatures, people and items (stitch only on world surfaces);
  - colour-vision LUTs regenerate for the dye palette;
  - high contrast unchanged.
- **Performance:** equal to now (texture and LUT swaps).
- **Relative production cost:** medium-high (all textures and sprites redrawn by generators).
- **Risks:**
  - monotony over hours;
  - text and UI must not get the stitch treatment;
  - the land may read as noisy if motifs are too small (the concept shows this on the grass).
- **Verdict: CONDITIONAL.**
  - Needs amendments to **R1**/`art-generators` ("Ordered dither matrix" becomes a stitch matrix; palette size and colours change) and to the terrain-material colour rules (3–10 colours per layer still holds).
  - **C1** stays partly true: low-poly and pixel textures remain; the 1996 reference becomes "a woven 1996".
  - Everything else is compatible.

---

## 4. Shadow Theatre

**Thesis.** The world as a shadow-puppet play: near things as black cut-out silhouettes with translucent dyed-hide inlays, before a luminous lantern-lit screen of sky.

- **Player experience and mood:** dramatic, mysterious, theatrical; storytelling by the fire; strong at dawn, dusk and night.
- **Pillars:**
  - silhouette first;
  - three values (ink, dyed hide, glowing screen);
  - light comes from behind;
  - holes and filigree cut into the shapes.
- **Shape and silhouette:**
  - all shapes designed for a strong silhouette;
  - buildings and trees with cut-out windows and filigree;
  - characters in profile, jointed like puppets.
- **Palette:**
  - ink `#180e0a`;
  - screen `#fadb96` → `#d66e32`;
  - hides madder `#8c2f1e`, indigo `#2f5d73`, ochre `#b8862b`;
  - paper `#f7efe0`.
- **Materials and textures:** almost none on near objects (flat ink); translucent hide panels as coloured windows; the screen with a soft paper grain.
- **Lighting:**
  - backlight only;
  - the world gets darker nearer to the camera;
  - the sky is the light source;
  - no front light.
- **Camera and post:**
  - depth-based value bands (near = ink, mid = hide, far = screen);
  - vignette as lamp falloff;
  - dither in the screen gradient only.
- **Characters:** profile puppets with jointed limbs and a translucent coloured costume panel.
- **Environments:** layered ridges as cut-outs, like stage flats; forests as lace.
- **Props:** silhouettes with coloured inlays.
- **UI:** paper screen panels with ink frames; text in ink on paper.
- **Typography:** pixel font in ink.
- **Animation:** puppet-like 2-joint motion, deliberate pacing.
- **Effects:** magic as light shining through, glowing hide colours; fire as bright screen holes.
- **Examples.** `concepts/4-shadow-theatre.png`:
  - *Flight:* a lantern sky over black fields.
  - *Interior:* dark posts before the screen.
  - *Character:* the villager almost lost in the dark, which shows the direction's main readability problem.
  - *UI:* paper and ink.
- **Technical approach:**
  - a depth-banded post pass (value from depth and light);
  - flat-ink materials;
  - a new palette;
  - puppet-profile sprites;
  - sky shader re-done.
  - Within R3.
- **Platforms:** all; one extra depth read.
- **Readability and accessibility:**
  - **poor for gameplay as is**: threats, interactables and terrain detail near the player are black;
  - the land's materials (grass, sand, rock, water) become indistinguishable, conflicting with `art-generators` "Readable terrain materials";
  - colour-vision is fine, but low vision is hard.
- **Performance:** cheap.
- **Relative production cost:** high (every asset re-shaped for silhouettes).
- **Risks:**
  - daytime flight and navigation suffer;
  - gameplay readability regression;
  - it may suit cutscenes and story cards better than play.
- **Verdict: CONDITIONAL, HIGH RISK.**
  - Needs amendments to **R1** (palette), **R4** (fog and light model) and `art-generators` "Readable terrain materials".
  - It also conflicts with the readability invariants in 01 §2 unless near-field colour is kept.
  - Recommended only for story presentation, not as the game-wide style.

---

## 5. Painted Twilight

**Thesis.** A modern, smooth, painterly stylised world: soft gradients, flat-shaded low-poly forms, glowing magic, colour-graded skies, with no pixels or dither.

- **Player experience and mood:** serene, cinematic, "modern indie"; long golden evenings; soft and dreamy.
- **Pillars:**
  - gradient over texture;
  - flat-shaded facets;
  - atmospheric colour grading;
  - glow for magic.
- **Shape and silhouette:** low-poly faceted terrain and rocks, rounded tree crowns, smooth architecture.
- **Palette:** continuous, graded teal-to-amber.
  - Shadows `#285a78`, highlights `#ffbe78`, foliage `#5f8f5a`, sand `#e8c99a`, magic `#9ef0ff`.
  - Not quantised.
- **Materials and textures:** mostly untextured vertex colours with subtle noise; bilinear filtering; higher internal resolution (native or 720 p+).
- **Lighting:** directional sun with soft shadow maps, rim light, bloom; strong time-of-day grading.
- **Camera and post:**
  - native resolution, FXAA, bloom, colour grading LUT, depth of field in menus;
  - no palette, no dither.
- **Characters:** low-poly 3D models with simple rigs; would replace the sprites.
- **Environments:** faceted, smooth; water with soft gradients.
- **Props:** smooth low-poly.
- **UI:** clean, rounded, translucent panels.
- **Typography:** a vector or high-res font.
- **Animation:** smooth, interpolated.
- **Effects:** glowing particles with bloom.
- **Examples.** `concepts/5-painted-twilight.png`:
  - *Flight:* the scene softened and graded teal-amber with bloom.
  - *Interior:* softened.
  - *Character:* the villager blurred. In the full style, a 3D low-poly model.
  - *UI:* softened.
- **Technical approach:**
  - new post chain (tone map, bloom, FXAA);
  - shadow maps (a depth texture; feasible in GLES 3.0 but costly on mobile web);
  - new 3D characters with skinning, which the engine does not have (`rendering-core` loads static meshes only);
  - a smooth font renderer.
- **Platforms:**
  - desktop fine;
  - mobile web and WebXR at risk (bloom and shadow maps at native resolution, fill rate).
- **Readability and accessibility:**
  - good at native resolution;
  - colour-vision LUTs no longer apply (palette gone), so they need another approach.
- **Performance:**
  - several times the fill cost (native vs 360 p);
  - shadow maps and bloom add milliseconds;
  - exceeds mobile web budgets without quality tiers.
- **Relative production cost:** very high (characters need skinning and rigs; every asset changes; procedural-first pipeline partly abandoned).
- **Risks:**
  - loses the game's identity;
  - large engine work;
  - mobile and WebXR performance.
- **Verdict: INCOMPATIBLE as specified.**
  - Breaks **R1**, **R2**, **C1** and the concept's procedural-first rule for characters, and likely **R7** on mobile web.
  - It would need amendments to `retro-rendering`, `rendering-core` (skinned meshes, native resolution, post chain), `art-generators` and `accessibility` (colour-vision approach), plus new performance budgets.
  - Listed for comparison, as the skill asks for five materially distinct options.

---

## Comparison

| | 1 Remastered 1996 | 2 Illuminated Miniature | 3 Kilim World | 4 Shadow Theatre | 5 Painted Twilight |
|---|---|---|---|---|---|
| Identity | Strong, familiar | Very strong, unique | Very strong, on-theme (the carpet) | Very strong, theatrical | Generic modern indie |
| Fits the concept (C1) | Yes (it is C1) | No | Partly ("woven 1996") | No | No |
| Spec amendments | None (additions only) | R1, R4, sky-and-time daylight, C1 | R1 dither matrix and palette | R1, R4, readable terrain | R1, R2, R7, rendering-core, accessibility, C1 |
| Gameplay readability | Better than now (night, characters) | Good silhouettes, loses time of day | Risk at distance; mitigable | Poor near the player | Good |
| Accessibility modes | Unchanged | LUTs regenerated | LUTs regenerated | Low-vision risk | Colour-vision needs a new approach |
| Platforms (desktop, web, touch, WebXR) | All | All (extra pass) | All | All | Desktop only without tiers |
| Performance | ≈ now | + 1 pass | ≈ now | ≈ now | Much higher |
| Production cost | Medium | High | Medium-high | High | Very high |
| Verdict | **Feasible** | Conditional | Conditional | Conditional, high risk | Incompatible as specified |

## Recommendation

**1, Remastered 1996.** It is the direction the concept already promises. It needs no spec amendment, keeps every platform and accessibility mode, and fixes the weaknesses the baseline shows:

- the black night;
- the noisy uniform terrain;
- boxy, under-ornamented buildings;
- the generic, front-facing villager.

If a bolder identity is wanted, **3, Kilim World** is the strongest alternative that keeps the retro pipeline. Its only hard conflict is the dither matrix and palette, a contained amendment. It ties the world to the carpet the game is about.

Elements of 2 (ink outlines, gold skies) could also be borrowed by direction 1 for story cards and holy sites, without making them game-wide.

**Selection needed:** choose one of 1–5 (optionally with named borrowings). Phase 3 (the style guide) starts only after the selection.
