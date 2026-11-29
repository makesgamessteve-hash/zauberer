## ADDED Requirements

### Requirement: Local lights
The renderer SHALL light models, terrain, plants and sprites per vertex with up to four point lights set each frame (position, colour, radius), falling off to nothing at the radius; lights beyond four SHALL be dropped, and scripts SHALL set them.

#### Scenario: A fire lights the ground
- **WHEN** five lights are set and a light is placed beside a wall and a sprite at dusk
- **THEN** four lights are kept, the wall and the sprite near the light are brighter than without it, and those beyond its radius are not

### Requirement: Lit and emissive sprites
Sprites SHALL take the scene's light (the sun or moon, the ambient and the local lights) unless their sprite file marks them emissive, which stay full-bright.

#### Scenario: A villager at night
- **WHEN** a person sprite and a flame sprite are drawn at midnight
- **THEN** the person is dimmed like the ground around it and the flame keeps its full colours

### Requirement: Blob shadows
The carpet within 20 m of the ground, the people and the creatures SHALL cast a blob shadow: a dithered dark disc on the ground beneath them, at most 64 a frame.

#### Scenario: Shadows on the ground
- **WHEN** the carpet hovers 3 m over open ground with a person and a creature nearby, and then flies 60 m up
- **THEN** shadows are drawn under the person, the creature and the low carpet, and none under the high carpet
