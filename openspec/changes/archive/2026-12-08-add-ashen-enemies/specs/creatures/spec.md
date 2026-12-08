## ADDED Requirements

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

## MODIFIED Requirements

### Requirement: Creature budget
Two hundred creatures in a desktop active tier, wolves hunting deer and the Ashen's hounds and raiders hunting the mage among them, all thirsty and leaving scent, SHALL cost at most 0.5 ms a tick on average in a release build on Linux.

#### Scenario: Creature budget
- **WHEN** 200 wolves, deer, birds, hounds and raiders live around a mage on foot for five seconds after a noise, the wolves hunting the deer and the hounds and raiders the mage
- **THEN** most are in the active tier and a tick costs at most 0.5 ms on average
