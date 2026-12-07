## ADDED Requirements

### Requirement: The goal line
After the prologue the objective card SHALL show the first goal as "Next: <place>, <distance> to the <direction>" (or the goal's text when it is not a place) and the next two goals under it, and the compass SHALL mark the first goal with its name and distance; a new goal SHALL be marked new when the goal changes, not when its distance does.

#### Scenario: The goal line after the prologue
- **WHEN** the story begins after the prologue and the HUD is drawn
- **THEN** the first goal is the trail of ash within 4 km and the objective card reads "Next: the trail of ash, ..."
