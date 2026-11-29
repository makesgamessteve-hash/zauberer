# Proposal: Calm terrain textures, Remastered 1996 (M2)

Milestone: visual style, Remastered 1996 (docs/visual-style, plan 06, M2). Style rules WLD-2 and WLD-3.

## Why

The terrain layers were mostly single-texel grain. Between 14 % and 29 % of each layer's texels differed from all four neighbours (snow and ice excepted). From the rider's seat the land read as uniform high-frequency noise. The style guide asks for larger shapes: patches and clumps that read from the air.

## What Changes

- Each terrain layer gets a calming pass after it is generated.
  - Each texel takes the most common colour of its 3 × 3 neighbourhood, on the torus so the layer still tiles.
  - The pass repeats until at most 10 % of texels are single-texel speckles, at most three passes.
- Everything else stays: the palette-only texels, 3–10 colours per layer, the materials at least 0.04 apart in Oklab, seamless tiling.

## Impact

`tools/gen/gen_terrain.py`, `assets/base/textures/terrain/atlas.png` (regenerated), `tests/tools/test_art_generators.py`. Render goldens of terrain views are reviewed and updated if needed.
