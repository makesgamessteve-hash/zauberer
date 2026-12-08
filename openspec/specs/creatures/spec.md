# creatures Specification

## Purpose
Defines the first creatures: species as data, moving on the ground, ice and in the air,
senses and a utility choice of what to do, harm, healing and death, determinism, their
cost, and creatures in the game from Lua and on screen.

## Requirements

### Requirement: Species
Species SHALL be data: an id, length, mass, walking and running speed, whether they fly and at what height, diet, whether they keep in packs, sight, hearing and smell, health, aggression, fear of fire and of the player, resistance to each harm, and for magical ones their mana's colour and motes. A later definition with the same id SHALL replace the earlier one; values out of range and more than 32 species SHALL be refused.

#### Scenario: Species are data
- **WHEN** species are defined, looked up, redefined and defined with bad values or beyond the limit, and an unknown species is spawned
- **THEN** each gets its index, lookups find them or nothing, a redefinition replaces the old values, bad values and the 33rd species are refused, and no creature of an unknown species is made

### Requirement: Moving
Walkers SHALL keep to the ground, stand on ice and turn away from open water; fliers SHALL keep their cruising height above the ground; a creature outside the active tier SHALL wait where it is.

#### Scenario: On the ground, in the air, out of the water
- **WHEN** deer and a storm bird move about a meadow with a pond for a minute, a deer is placed on the frozen pond, and another far outside the active tier
- **THEN** the deer stay on the ground and out of the water and wander, the bird keeps above the ground, the deer on the ice stands at its level, and the far one waits without moving

### Requirement: Senses
Each creature SHALL sense the player within its sight (shorter at night) or close hearing, fire within two rings around it, scent on the air, and the noises, lights and threats the scripts raise; a light seen in the dark SHALL look like fire to it.

#### Scenario: Scent on the wind
- **WHEN** scent drifts past a wolf for ten seconds
- **THEN** it goes to investigate

### Requirement: Choice
Five times a second, staggered, each creature SHALL choose by utility between wandering, grazing, resting, fleeing, hunting the player and investigating: fear of fire, threats, noises and a nearby player makes it flee away from them, a hungry hunter goes for a player on foot (much less for one on the carpet) and attacks when close, a carnivore follows a scent upwind, and packs keep together.

#### Scenario: Fear of fire, hunters and the player
- **WHEN** a fire starts near a deer, a wolf is near a mage on foot who then rises high on the carpet, and a deer hears a loud noise and sees threats
- **THEN** the deer flees away from the fire and its flight is told once, the wolf hunts and attacks the mage on foot but gives up on the carpet, and the noise and threats make the other deer flee

### Requirement: Harm and death
Creatures SHALL be hurt by flames and heat, thick smoke and fast bodies, and by the scripts with a kind of harm, less their resistance to it; healing SHALL not exceed full health; pain SHALL frighten them; at no health a creature SHALL die, a dead flier SHALL fall to the ground, and the death SHALL be told with its cause, and for a magical creature its colour and motes.

#### Scenario: Harm and death
- **WHEN** a deer is hurt and healed, a storm bird resisting smoke breathes it and is struck down, a deer stands in a fire, and a boulder falls on a wolf
- **THEN** health drops and returns to full, pain frightens, the bird takes half the smoke, its death is told with the cause and it is magical, the dead feel nothing more and the bird falls to the ground, the fire burns the deer and the boulder hurts the wolf

### Requirement: Deterministic creatures
The same seed, species, creatures and world SHALL give the same creatures after the same time; another world SHALL start with none.

#### Scenario: Deterministic creatures
- **WHEN** a dozen creatures of three species live five seconds around a mage twice, and the creatures then follow the world anew
- **THEN** both runs hash the same and every creature is visited, and none are left

### Requirement: Creatures in the game
The active tier SHALL own the creatures and step them every tick; scripts SHALL define species, spawn, read, find, hurt, heal and remove creatures, raise stimuli, tell where the player is, and read events and counts; the game SHALL load the species from data, place some near the start, and draw them.

#### Scenario: Creatures from Lua
- **WHEN** a scenario defines a species, spawns creatures of the base species by the carpet, lights a fire by deer, hurts a storm bird to death and reads the events and counts, and errors are provoked
- **THEN** the creatures stand on the ground or fly, the deer flee the fire, the bird's death brings its storm motes, the counts add up, and bad arguments are refused

#### Scenario: Creatures are drawn
- **WHEN** walkers and fliers, living and dead, are drawn near the eye and far from it
- **THEN** those near are drawn with legs or wings in their colour and those beyond the range are not

### Requirement: Creature budget
Two hundred creatures in a desktop active tier, wolves hunting deer and the Ashen's hounds and raiders hunting the mage among them, all thirsty and leaving scent, SHALL cost at most 0.5 ms a tick on average in a release build on Linux.

#### Scenario: Creature budget
- **WHEN** 200 wolves, deer, birds, hounds and raiders live around a mage on foot for five seconds after a noise, the wolves hunting the deer and the hounds and raiders the mage
- **THEN** most are in the active tier and a tick costs at most 0.5 ms on average

### Requirement: A defeated player is spared
When the player is defeated, the creatures hunting the player within a radius SHALL turn away and leave the player alone for a while; scripts SHALL ask for it with a radius up to 500 m and up to an hour, and get how many did.

#### Scenario: A defeated player is spared
- **WHEN** a wolf hunting a mage on foot has reached the mage and the mage is defeated; and when no one hunts, or there is no player
- **THEN** the wolf stops hunting; none is counted when no one hunts or there is no player

### Requirement: Colours that keep their meaning
Ordinary creatures SHALL be coloured at least 0.1 (in RGB, 0..1) apart from each of the eight mana colours; magical creatures SHALL wear their mana's colour.

#### Scenario: Colours that keep their meaning
- **WHEN** the creatures' colours are compared with the mana colours
- **THEN** no ordinary creature is within 0.1 of a mana colour

### Requirement: The Ashen's creatures
The Ashen's creatures SHALL be species in the data like any other, marked as the Ashen's and never strewn about the land. A hostile species SHALL hunt the player whatever its hunger, and reach a player on a carpet only if it flies to it (`reach_air`) or strikes from afar (`range`).

#### Scenario: The Ashen's creatures
- **WHEN** a pack of cinder hounds is put 45 m from the heir on foot, and a hound and a wraith below the heir on a carpet
- **THEN** the hounds hunt and close in; the hound cannot reach the carpet while the wraith climbs to it

### Requirement: Keeping a distance, fleeing, yielding
A ranged creature SHALL keep between 0.4 and 0.8 of its range from the player and strike from there. One with `flee_below` SHALL flee the player when its health falls under that share. A yielded creature SHALL stand and do nothing until let go.

#### Scenario: Keeping a distance, fleeing, yielding
- **WHEN** a thrower is put near the heir, a hostile creature that keeps its life is hurt badly, and a hunting one is made to yield
- **THEN** the thrower strikes from its distance and backs off when too near, the hurt one flees, and the yielded one makes no attack until let go

### Requirement: Stronger with the chapters
The Ashen's creatures SHALL be as strong as the chapter where they are met: health and strikes ×1 at chapter 1, rising evenly to ×2.5 at chapter 6 and no further.

#### Scenario: Stronger with the chapters
- **WHEN** strength is asked for chapters 1, 3, 6 and 9
- **THEN** it is 1, 1.6, 2.5 and 2.5, and a creature at strength 2 has twice its health and is healed to that

### Requirement: Golems, hounds, acolytes and raiders
An ash golem SHALL regrow from ash while dry, and not for 20 s after water struck it, in the rain or standing in water. A cinder hound running at its prey SHALL leave embers every 2 s. An acolyte hurt below 30% SHALL flee. A raider hurt below 30% SHALL yield and kneel, and once the heir is 60 m from him he SHALL go his way, spared.

#### Scenario: A golem regrows while dry
- **WHEN** a golem is hurt, then struck by water, then left to dry, then rained on
- **THEN** it regrows while dry and not while wet

#### Scenario: Hounds that leave embers
- **WHEN** a hound walks, then runs at its prey for 10 s
- **THEN** no embers while it walks, about five while it runs

#### Scenario: An acolyte flees when hurt badly
- **WHEN** an acolyte hunting the heir is hurt below 30%
- **THEN** it flees

#### Scenario: A raider yields
- **WHEN** a raider is hurt below 30%, then the heir goes on
- **THEN** he kneels, the news says so, he is no longer a foe, and once left behind he is spared and gone
