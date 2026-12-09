# treasure Specification

## Purpose
Treasure gives the Heir what each chapter needs: loot tables per source and chapter, deterministic per source and seed, with weave scrolls, mana crystals, artifact cores, binding sigils, relics, lore pages and Farrokh's letter, kept with the save and shown in the HUD and the journal.

## Requirements

### Requirement: Loot tables by source and chapter
Treasure SHALL come from loot tables by source: an outpost's chest, a dungeon's goal or side room, a lore stone, a lieutenant, the citadel, each of the Ashen's creatures. A table SHALL have weighted entries with count ranges (some only from a chapter on) and a chapter's own items, given every time. The same source and seed SHALL give the same. A check SHALL find any item, scroll, relic or page that is wrong.

#### Scenario: Loot tables by source and chapter
- **WHEN** the tables are checked, and a broken one is checked
- **THEN** the base game's pass, and the broken one is told what is wrong

### Requirement: Each chapter gives what it needs
What each chapter's trial needs SHALL be data, and the sources of that chapter's hub (its outposts' chests, its dungeon's goal, its lore stone) SHALL give it for any seed.

#### Scenario: Each chapter gives what it needs
- **WHEN** the March's hubs are rolled for twenty seeds
- **THEN** each hub's sources give its chapter's needs every time

### Requirement: Weave scrolls
A weave scroll SHALL write a named weave not yet known into the spellbook; with all known it SHALL be coin instead.

#### Scenario: Weave scrolls
- **WHEN** a chest of the first chapter is opened, and later one with every scroll known
- **THEN** a weave is learnt from the scroll, and then coin is given

### Requirement: Mana crystals
A mana crystal SHALL raise the reservoir by 5, at most twenty in the game; beyond them it SHALL be coin.

#### Scenario: Mana crystals
- **WHEN** twenty-five crystals are found
- **THEN** the reservoir is 100 more and five were coin

### Requirement: Lore pages and Farrokh's letter
Lore pages SHALL be read as found, the next of their chapter or before. Every four read SHALL reveal the next revelation. Farrokh's letter SHALL come a page a chapter and not count towards the revelations. A page's flag SHALL be kept.

#### Scenario: Lore pages and Farrokh's letter
- **WHEN** pages and a dungeon's goal are found
- **THEN** the fourth page reveals a revelation, the letter's first page comes with the goal, and flags are kept

### Requirement: Relics and binding sigils
A relic SHALL be given once, from its own source, with its power (reservoir, channel, or a share of a harm turned aside, at most 0.6 in all). Each binding sigil SHALL allow one more being bound at once; some beings SHALL need sigils.

#### Scenario: Relics and binding sigils
- **WHEN** a hub's dungeon goal is opened, and a being is called without a free binding
- **THEN** its relic raises the reservoir once, the wards add up, and the call is refused until a sigil is found

### Requirement: Drops of the Ashen's creatures
One of the Ashen's creatures beaten near the heir SHALL leave what its kind leaves (a golem its heart, a hound now and then a cinder core, an acolyte scrolls and pages), the same for its id; a raider who yields SHALL hand over his purse.

#### Scenario: Drops of the Ashen's creatures
- **WHEN** a golem, forty hounds and thirty acolytes are beaten
- **THEN** the golem leaves an artifact core, some hounds leave cores, an acolyte a page

### Requirement: Opened once, kept with the save
A source SHALL give once; what was opened, read and found SHALL be kept with the save. The journal SHALL list the treasures: crystals, sigils, pages read, the letter and the relics.

#### Scenario: Opened once, kept with the save
- **WHEN** a chest is opened twice, and the state is saved and loaded
- **THEN** the second time gives nothing, the load keeps it opened, and the journal lists the treasures

### Requirement: Chests and finds in the game
Each outpost SHALL have a chest beside it, guarded until the outpost is cleared, opened with "use" on foot. A dungeon's treasure SHALL come from its table, except the prologue's cellar. A lore stone found SHALL give its pages. A find SHALL be said on the HUD with a sound and noted in the journal.

#### Scenario: A chest in the game
- **WHEN** an outpost's garrison stands, is cut down, its chest is opened with use, and the game is saved and loaded
- **THEN** the chest is guarded, then gives its chapter's treasure (a crystal and a scroll), and is empty after the load
