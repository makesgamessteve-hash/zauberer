# Proposal: People of their cultures, seen from every side, Remastered 1996 (M3)

Milestone: visual style, Remastered 1996 (docs/visual-style, plan 06, M3). Style rules CHR-1, CHR-2, PAL-1.

## Why

The settlements' people were one 12 × 13 pixel figure in four robe colours, always facing the camera. They were half the world's pixel density and the same in every culture. The style guide asks for people at the world's density, dressed by their style family, who turn and step as they walk.

## What Changes

- **The people sprite:** 16 × 32 pixel frames (1.7 m, about 19 texels per metre, close to the kit's 16).
  - Eight viewing directions and two step frames for each of the seven style families, 112 frames.
  - All colours from the base palette.
  - Dress per family:
    - persianate: a white turban and a lapis robe with a saffron sash;
    - arabian: a head-cloth with its band and a white robe;
    - anatolian: a madder cap, a cream tunic, indigo trousers;
    - steppe: a felt hat and a turquoise coat with a crimson belt, boots;
    - maghreb: an indigo hooded robe;
    - subcontinent: a marigold turban and a vermilion kurta over white;
    - far east: a conical straw hat and a jade tunic.
- **Facing and stepping:** a person is drawn from the side the viewer sees them by their heading (facing, three-quarter, side, back), steps twice a second while walking, and stands still otherwise. Caravans walk in profile.

## Impact

`tools/gen/gen_sprites.py` (`sprites/person.*` regenerated), `people/folk.lua` (`folk.frame`, `folk.draw`), tests.
