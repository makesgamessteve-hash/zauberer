## ADDED Requirements

### Requirement: The Ashen's sprites
`tools/gen/gen_ashen.py` SHALL generate the Ashen's creatures (hound, golem, acolyte, wraith, raider, kneeling raider, ash heap) as 32 × 48 frames, eight directions and two steps each, in palette colours only with all-or-nothing alpha, the same for every run; at most 24 SHALL be drawn, the nearest first.

#### Scenario: The Ashen's sprites
- **WHEN** the sheet is regenerated and read, and the creatures stand before the camera, and thirty are about the heir
- **THEN** it matches the committed one, every frame has a figure in palette colours, they are seen on screen, and 24 are drawn
