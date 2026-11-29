## MODIFIED Requirements

### Requirement: Daylight
With daylight on, the renderer SHALL take its sky colours, sun, light and ambient from the sky above the camera: a blue day, an orange twilight, a dark night lit by the moon by its phase, with stars that turn with the sky and the moon's disc. The night's ambient light SHALL keep the land readable (luminance at least 0.12 without a moon and 0.18 under a full moon, tinted night blue), and by day the horizon, which the fog takes, SHALL lean towards sand.

#### Scenario: Day, twilight and night
- **WHEN** daylight is computed at noon, at sunset and at midnight with a full and a new moon
- **THEN** noon has a bright blue sky and a sun light from above, sunset an orange horizon, midnight a dark sky with stars and the light from the moon, brighter under a full moon than a new one

#### Scenario: The night sky is drawn
- **WHEN** the flight scene is rendered at noon and at midnight looking up
- **THEN** the noon sky is bright and blue, and the midnight sky is dark with scattered bright stars

#### Scenario: A readable night
- **WHEN** daylight is computed at midnight without a moon and under a full moon, and at noon
- **THEN** the night ambient luminance is at least 0.12 and 0.18, bluer than it is red, and the noon horizon (the fog) has a red-to-blue ratio above the clear sky's 0.82
