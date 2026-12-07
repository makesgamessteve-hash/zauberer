# world-map Specification

## Purpose
TBD - created by archiving change add-world-map. Update Purpose after archive.

## Requirements

### Requirement: The map
The map SHALL be painted across the book's pages from the land the heir has seen (within 2 km of where they went, by height as sea, shore, lowland, highland or peak in the parchment's inks; unseen land left as paper), with the places they came near by name, the heir, the carpet when on foot and the current goal, a north mark and a scale, measured from where the carpet set out; it SHALL open on the heir, move with the stick, zoom out with confirm from 1 to 20 km a step of the scale, and be kept with the save.

#### Scenario: Seen and unseen
- **WHEN** the heir flies 20 km east, a place is come near twice, the map is opened from the menu, moved and zoomed, and saved and restored
- **THEN** the flown strip is seen and land 10 km north is not, the heir sits 10 km east of the middle, the place is named once, the goal and the carpet are marked, the map opens on the heir, moves east and zooms out, and comes back from the save

### Requirement: The March on the map
The map SHALL name the Ashen March places the heirs know: the first hub's safe place and the trail of ash from the start, every place found (come within 100 m of), and the Circle's sites the story points to; places named alike in every hub (the sealed stair, the lore stone, an Ashen outpost) SHALL be named with their hub.

#### Scenario: The first hub on the map
- **WHEN** the story begins after the prologue
- **THEN** the map names the first hub
