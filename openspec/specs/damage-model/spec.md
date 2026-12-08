# damage-model Specification

## Purpose
Defines harm and healing: the player's health through the same harms as the creatures,
wards, magic striking and mending creatures, and defeat and getting up again.

## Requirements

### Requirement: The player's health
The player SHALL have health up to 100, hurt through heat, impact, cold, poison, smoke and magic: flames and heat under a player on foot or within 3 m of the ground, thick smoke, bites while on foot, hard landings and weaves going off in the hand. A ward of the harm's colour SHALL let only 30 % through; healing SHALL mend up to full health, and health SHALL return slowly after ten seconds unharmed.

#### Scenario: Harm to the player
- **WHEN** the carpet hovers low over a fire, with and without a ward of Fire, the player is healed, and a weave goes off in the hand
- **THEN** the fire burns, the ward turns most of it aside, healing mends, the backfire costs half its power in health, and the HUD shows health and what happened

### Requirement: Magic against creatures
A bolt passing within 2 m of a living creature SHALL strike it (fire burns, water and stone strike) and go off there; withering SHALL hurt and healing mend the creatures within its reach; a spark SHALL jolt what it touches.

#### Scenario: Magic against creatures
- **WHEN** a Fireball is cast at a deer in its path, and a wolf is withered and then healed
- **THEN** the deer is burnt, the wolf loses health and then gains some back

### Requirement: Defeat
At no health the player SHALL be defeated: controls rest for three seconds, the hunters within 60 m turn away for five minutes, then the player gets up at half health where the carpet first set out, or, with fire or a hunter within 30 m of it, at the nearest place round it clear of both; health and the number of defeats SHALL be saved with the player; unknown harms SHALL be refused.

#### Scenario: Defeat
- **WHEN** the player takes more harm than health is left, waits, and the health is saved and restored; and is defeated again with a fire burning where the carpet set out, and near a wolf
- **THEN** the player is defeated, told so, gets up at half health where the carpet set out (away from the fire, at its height above the ground, and away from the wolf), and the saved health and defeats come back

### Requirement: Shelter and warnings
More than 1.5 m below the ground (a cellar, a cave) the surface's flames, heat and smoke SHALL NOT hurt the player; standing in flames or on scorching ground the HUD SHALL tell the player to get away from the fire.

#### Scenario: Shelter and warnings
- **WHEN** the player stands in thick smoke and above a fire 3 m below the ground, and then in the flames
- **THEN** below ground nothing hurts; in the flames the player burns and is told to get out of the fire

### Requirement: What their strikes do
A strike of one of the Ashen's creatures SHALL do its species' harm times its strength, with a message of its own (embers, a fist of ash, a spell, smoke, a thrown blade); a wraith's strike SHALL cover the eyes with smoke for 1.5 s; strikes from afar and a wraith's SHALL reach the heir on the carpet.

#### Scenario: What their strikes do
- **WHEN** a cinder hound at chapter 6 strikes, and a smoke wraith strikes
- **THEN** the hound's strike is heat of 2.5 times its harm, and the wraith's veils the eyes until 1.5 s have passed

### Requirement: Colours they shrug off or fear
Magic SHALL reach each of the Ashen's creatures by its colours: what it shrugs off less, its weakness more (a hound takes no fire and much water; a blighted beast takes life magic as harm, healing burning the blight out); other creatures as before.

#### Scenario: Colours they shrug off or fear
- **WHEN** magic of each colour reaches a hound, an acolyte, a blighted wolf and a grey wolf
- **THEN** fire does nothing to the hound and water more than its due, earth hurts the acolyte more, life the blighted wolf, and the grey wolf as before
