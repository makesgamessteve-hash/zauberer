## ADDED Requirements

### Requirement: Palette-only kit
Every kit model's texture SHALL use base-palette colours only, kit pieces SHALL darken towards their base by vertex colour, and the kit SHALL include a trim for each of the seven style families.

#### Scenario: Palette-only kit
- **WHEN** the kit is generated
- **THEN** every texel of every kit texture is a palette colour and a trim exists for each style family
