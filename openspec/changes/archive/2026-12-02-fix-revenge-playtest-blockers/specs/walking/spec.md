## MODIFIED Requirements

### Requirement: Stepping off and on
The mage SHALL step off a carpet that is slower than 3 m/s and within 4 m of the floor, onto the ground beside it, and step back on within 3 m of it along the ground while it hovers at most 3.5 m above their feet and at most 1.5 m below them; a faster or higher carpet SHALL not be left; a save made on foot SHALL come back on foot.

#### Scenario: Stepping off and on
- **WHEN** the mount action is used on a fast carpet, on a slow carpet near the ground, and again on foot beside the carpet, which then climbs
- **THEN** the fast carpet is not left, the mage stands on the ground beside the slow one, steps back on, and flies on; a carpet hovering 2.5 m up 2 m away is within reach, one 3.5 m away or 5 m up is not
