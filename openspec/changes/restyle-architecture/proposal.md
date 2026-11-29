# Proposal: Ornamented architecture, Remastered 1996 (M4)

Milestone: visual style, Remastered 1996 (docs/visual-style, plan 06, M4). Style rules ARC-1 to ARC-5, PAL-1, PAL-3.

## Why

Buildings read as plain boxes. The kit's material colours were free RGB, off the palette. Nothing on a wall said which culture had built it, domes sat flat on their roofs, and walls met the ground without weight. The style guide asks for palette-only kit textures, a family ornament on every building, drums under the domes of the families that raise them, and darker bases.

## What Changes

- **Palette-only kit:** every kit texture's texels are snapped to the nearest base-palette colour.
- **Base shading:** kit pieces carry vertex colours darkening their base (75 % at the foot, full from a fifth of the height up).
- **Family trims:** a trim per style family, each a 16 × 16 band of its ornament in its colours:
  - persianate: star, turquoise and saffron;
  - arabian: chevron;
  - anatolian: kilim lozenge;
  - steppe: zigzag;
  - maghreb: check;
  - subcontinent: lattice;
  - far east: key fret.
- **Decor, visual only:**
  - Every building gets a 0.5 m band of its family's trim under the eaves of its outer walls, also on distant shells.
  - Domes of persianate, anatolian, subcontinent and steppe buildings stand on a drum and are drawn risen onto it.
  - Decor lives in its own list (`b.decor`), never in the pieces. The pieces' saved indices, floors, blocking, integrity and fire are untouched.
  - Each decor item hangs on a piece and is gone with it.

## Impact

`tools/gen/gen_kit.py`, `tools/gen/gen_home.py` (vertex colours in glTF), `models/kit/*.glb` (regenerated, 7 trims added), `places/buildings.lua` (`buildings.decorate`), `places/view.lua`, tests.
