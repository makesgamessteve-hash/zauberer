# ashen-march Specification

## Purpose
The Ashen March: the story region laid out from the home, with its hubs, set pieces, Circle sites, the Storm's Edge and the citadel, and the key goals that chain them.

## Requirements

### Requirement: Hubs near Anarvan
After the prologue the story SHALL be played in the Ashen March: seven hubs (the Refugee Camp, the Reed Hollow, the Crag Tower, the Harbour, the Star-Grave, the Spire and the Storm's Edge), the first 5-7 km from Anarvan and each next 5-7 km from the one before, on land, turned away from the hubs before and suited to the land its chapter wants; each hub's places (its safe place, the Circle member's site, a dungeon entrance, a lore stone, a hamlet and the Ashen's outposts) SHALL lie on dry land within 3.5 km of its centre.

#### Scenario: Hubs near Anarvan
- **WHEN** the March is built from twenty homes on land round the planet
- **THEN** every hub is 5-7 km from the one before and every place is on land within 3.5 km of its hub

### Requirement: The two-minute rule
The route's goals SHALL follow one another at most 7 km apart, and most at most 4 km; the first, the trail of ash, SHALL lie within 3.5 km of Anarvan, so that it is at most 7 km from wherever the prologue ends (3 km out of the valley); each hub's key goal (the trail of ash, the Circle member's site, the Storm's Edge) SHALL also be at most 7 km from the key goal before, so that going straight from one to the next keeps the rule; the citadel's circle SHALL lie within 7 km of the Storm's Edge.

#### Scenario: The two-minute rule
- **WHEN** the route is walked goal by goal from home in each of the twenty Marches
- **THEN** the trail of ash is within 3.5 km of home, no leg is longer than 7 km, more than half are at most 4 km, no key goal is more than 7 km from the one before, and the citadel's circle is within 7 km of the Storm's Edge

### Requirement: The same March from the same seed
The March SHALL depend only on the seed and the land: the same seed and home give the same places in the same order; the route begins with the trail of ash and ends with the Storm's Edge's lore stone.

#### Scenario: The same March from the same seed
- **WHEN** the March is built twice from the same seed and home, and its next goal is asked
- **THEN** both are the same, the trail of ash comes first, the camp next, and nothing after the last

### Requirement: The March in the world
The saga SHALL add the March's places to the world's history (settlements and sites tagged `march:<hub>:<role>`), count the world's own settlements before them, burn the first hub's hamlet as the trail of ash, anchor each Circle member at their hub's site, name the hub in rumours, and take the citadel's nexus from the March, the citadel circling about 3 km round it.

#### Scenario: The March in the world
- **WHEN** the saga begins after the prologue and the heir stands at the trail
- **THEN** the March is laid out, the trail hamlet burnt first and near Anarvan, the remnants in the March, the rumour names the Reed Hollow, the citadel within reach of the Storm's Edge, and the trail beat is done

### Requirement: Places come to be as the heirs approach
The March's settlements SHALL be laid out by the places pipeline when the heirs come near; a safe place SHALL be its set piece (its settlement type and the template's buildings: the Refugee Camp tents, a well, a shrine and a store); a dungeon site, the astronomer's grave, the silent one's ruin and the hermit's tower SHALL have dungeons under them, with ids of their own so that no dungeon of the world changes meaning.

#### Scenario: Places come to be as the heirs approach
- **WHEN** the heir comes near the camp, the herbalist's garden, the camp's dungeon site and the astronomer's grave
- **THEN** the camp is laid out as its set piece, the garden's buildings are planned, a hideout lies under the dungeon site and a tomb under the grave

### Requirement: The March kept with the save
A loaded game SHALL lay out the same March again, linked to the same records without adding any twice, and what the campaign burnt SHALL be burnt again in a world peopled anew.

#### Scenario: The March kept with the save
- **WHEN** the saga is saved and begun again from the save
- **THEN** every place has the same record, none is added twice, and what was done stays done

### Requirement: A save from before the March
A save past the prologue from before the March SHALL get one at load: its campaign planned again round it (Weaves already taken not gone for again), a remnant not met found in the March, a remnant met staying where it was met, and the trail of ash, if not followed yet, burning in the March.

#### Scenario: A save from before the March
- **WHEN** a save with a planet-wide campaign, a far remnant site, one remnant met and one Weave taken is begun
- **THEN** the campaign is planned round the March without that Weave, the far remnant is in the March, the met one stays, and the trail hamlet burns
