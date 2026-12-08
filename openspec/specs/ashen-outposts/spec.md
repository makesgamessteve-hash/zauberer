# ashen-outposts Specification

## Purpose
The Ashen's outposts in the March: the three kinds, the garrisons that hold them and stay beaten once cleared, and the raids that come at the safe place.

## Requirements

### Requirement: Three kinds of outpost
Each outpost place of the March SHALL be a burnt watchtower (acolytes and hounds, a wraith from chapter 3), an ash kiln (a golem and hounds, a second golem from chapter 4) or a raider camp (raiders, blighted wolves from chapter 2, more raiders from chapter 5), the same for a seed, laid out as a small settlement without people, with the chapter of its hub.

#### Scenario: Three kinds of outpost
- **WHEN** the outposts of a March are listed and their garrisons asked for by chapter
- **THEN** each is one of the three kinds, the same again, and the garrisons grow with the chapters

### Requirement: Garrisons, cleared and kept so
An outpost's garrison SHALL come when an heir is within 250 m, as strong as its chapter, and go again when no heir is within 600 m and none is fighting; those fallen SHALL stay fallen. When none of its garrison stands (dead or yielded) it SHALL be cleared, the news SHALL say so, the game SHALL save, and a cleared outpost SHALL be kept with the save and never be garrisoned again.

#### Scenario: Cleared and kept so
- **WHEN** an heir comes near an outpost, one of the garrison falls, the heir goes and comes back, and the rest fall or yield
- **THEN** the garrison came, came back one fewer, the outpost is cleared with news, and it stays cleared from the save

#### Scenario: An outpost in the game
- **WHEN** an heir on foot comes to an outpost of the March and strikes its garrison down with bolts of fire and water, then the game is saved and loaded
- **THEN** the outpost is cleared, and after the load still cleared with no garrison

### Requirement: Raids on the safe place
An outpost not cleared SHALL raid its hub's safe place every three days: when an heir is within 300 m of it, two hounds SHALL come from 120 m away; the raid SHALL end when they are beaten or after 180 s, and never cost progress.

#### Scenario: Raids on the safe place
- **WHEN** an heir waits at a hub's safe place past the raid's day, beats the raid, waits for the next, and is away at the third
- **THEN** a raid comes and is beaten off, the next withdraws in time, and with nobody there none comes
