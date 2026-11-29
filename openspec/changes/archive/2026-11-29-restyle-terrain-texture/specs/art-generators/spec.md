## ADDED Requirements

### Requirement: Calm terrain layers
Every terrain layer SHALL read as patches and clumps rather than single-texel grain: at most 10 % of its texels SHALL differ from all four of their neighbours (on the torus), while keeping the colour counts, the distances between materials and the seamless tiling.

#### Scenario: Calm terrain layers
- **WHEN** the terrain atlas is generated
- **THEN** each layer has at most 10 % single-texel speckles and still uses 3 to 10 palette colours and tiles seamlessly
