# narrative-director Specification

## Purpose
The narrative director places the story in each generated world: it anchors the Circle's remnants in the world's own history, spreads rumours that lead to them, paces the acts and keeps the story's state with the save.

## Requirements

### Requirement: Beats anchored in the world
Each Circle member's beat SHALL be anchored at their hub's site in the Ashen March (a settlement for the herbalist and the navigator's widow, a mage tower for the hermit, a grave for the astronomer, an elder ruin for the silent one), the same every time, no site twice; the story SHALL open with the trail of ash.

#### Scenario: Beats anchored in the world
- **WHEN** the director anchors twice
- **THEN** every member has a site of their kind in their hub, the same both times, none shared, and the trail of ash is the first open beat

### Requirement: Rumours and reunions
Rumours SHALL point to the next remnant by its hub, direction and distance; in the Ashen March the way SHALL be exact: the distance in km to half a km (in metres under 1 km), the compass point and a landmark between where there is one (past the river, over the ridge, past the lake); with none left there is none; an heir joining late SHALL be met at the nearest settlement still standing (a hub's safe place counts, other story places do not).

#### Scenario: Rumours and reunions
- **WHEN** rumours are asked before and after all remnants are found, and a reunion for a late heir
- **THEN** the rumour points the way, then there is none, and the reunion is at a standing place

#### Scenario: Exact rumours in the March
- **WHEN** a rumour about the herbalist is asked near Anarvan, in English and in German
- **THEN** it names the hub and gives the distance in km and the compass point, in either language

#### Scenario: A landmark on the way
- **WHEN** the way between two places 1.2 km apart crosses a river
- **THEN** it is "past the river"

### Requirement: The saga in the game
After the prologue the saga SHALL lay out the Ashen March and begin with Azhdar's first burning, the trail of ash at the first hub's hamlet, with its mages and the nexus by the Storm's Edge that the citadel drifts round; following the trail completes its beat; divination without three Weaves tells why not; the saga SHALL be kept with the save.

#### Scenario: The saga in the game
- **WHEN** the saga begins, the heir stands at the trail, tries to divine and the game is saved
- **THEN** the trail beat is done, divination is refused with why, and the saga comes back

### Requirement: The M10 exit demo
A story bot SHALL play the whole story headlessly on the fixed seed - the prologue, the trail, the Circle, a rival, divination, readiness, the duel with real casts - and from the moment of choice each of the four endings.

#### Scenario: The M10 exit demo
- **WHEN** the story bot plays
- **THEN** every beat completes and each ending is reached with its consequences

### Requirement: The journal of goals
The story SHALL keep an ordered list of goals (what to do, where, kind main or side, chapter): the trail of ash until it is followed; then each Circle member not met, the March places not found within 4 km and a rival mage within 7 km; then divining the citadel, making ready at the Storm's Edge and facing Azhdar. The nearest main goal SHALL come first, then the others by distance; at most three are shown. A journal page SHALL show the open goals with their place, distance and direction and the chapters done, the requests people made with who asked and where, what is finished, and the last 100 lines said with their game time, newest first; a line repeated is noted once and a request once per place; the journal and the places found SHALL be kept with the save.

#### Scenario: Goals and what was said
- **WHEN** a line is said twice, a request is heard twice in a village, a story beat is finished, the page is opened, 150 lines are noted and the journal is saved and restored
- **THEN** the line is noted once with its time, the request once with its giver and place, the beat under finished, the page shows the goal, request, finished and lines, 100 lines are kept, and all come back from the save

#### Scenario: The next goals
- **WHEN** the goals are listed before the trail is followed, after it, with a place found, and after the Circle
- **THEN** first only the trail of ash with its distance and direction; then the nearest remnant first and three shown with side goals among them; the place found is no goal; then divination (no place), the Storm's Edge and the citadel in turn

### Requirement: Hurrying a story moment
During a timed story moment (Azhdar's arrival, the hiding) holding use for a second SHALL hurry it to its end, keeping every line it says.

#### Scenario: Hurrying the hiding
- **WHEN** use is held during Azhdar's arrival, and the hiding is hurried
- **THEN** the arrival ends with his demand said, the hiding ends with every fragment said, and nothing is hurried in the village
