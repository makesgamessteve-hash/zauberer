<!-- SPDX-License-Identifier: CC-BY-4.0 -->
# Story redesign: a long road, short hops

Status: **proposal**, for review. Date: 2026-12-02.

## 1. What is wrong now

The current story is written for a planet. It does not fit a player on a carpet who wants
something to do every minute. Measured in the generated worlds 1–3 (see
[the playtests](../../playtests/2026-12-02-revenge-runs-after-fixes.md)):

| Problem | Evidence |
|---|---|
| **Everything is far away** | The nearest other settlement to Anarvan is 43–66 km away. The first Act II goal (the trail of ash) was 426–462 km away. Circle remnants are placed about 60 km out (`narrative.PREFER`). The citadel circles 20 km from a nexus. At cruise (60 m/s) these flights take 12 minutes to 2 hours. |
| **The middle is empty** | Act II is "fly to three far places and touch them". Between them there is nothing the story asks of the player. |
| **Power is a hidden checklist** | The storm needs ritual mastery tier 3, a working ash ward and a bound ally. Divination needs three Weaves. Nothing in the world leads the player to those things, or says how far along they are. |
| **Little to fight** | Nine creature species: wolf, deer, hare, fox, boar, crane, storm bird, water elemental, wisp. None of the concept's Ashen, ash golems, cinder hounds or bandits exist. Rival mages are met by comparing a power number. |
| **The final duel is arithmetic** | Azhdar has 600 health and attacks every 2.5 s. The heir casts water or light until he falls. There are no phases, no arena and no use of the preparations beyond a multiplier. |
| **Directions are vague** | "The old herbalist lives near Shotnagar, 3 days' ride to the east." |

## 2. Design goals

1. **The two-minute rule.** From where one step of the story ends, the next is at most
   **4 km** away (about 70 s at cruise, 30 s at boost) and never more than **7 km**
   (2 minutes at cruise). The rule is measured, not hoped for: a test checks it on many
   worlds (section 8).
2. **Long, because it is full, not because it is far.** The main path takes **12–18
   hours**: a 40-minute prologue, then 9–11 chapters of 1–2 hours each. Every hour has
   fights, treasure, things to learn and a story turn.
3. **Power is the story.** The heir starts as a child with three weaves. Defeating Azhdar
   takes everything the game offers: spells, disciplines, artifacts, allies, the Great
   Weaves and knowledge of the enemy. The story's job is to lead the player through all of
   it.
4. **Easier to fulfil.** No single hard gate. Every requirement has two or three ways to
   meet it. Progress is always visible. Failing a fight never loses progress, and the
   world gives more to do while the player gets stronger.
5. **Keep what works.** The prologue, the backstory, the Circle, the revelations, the
   four endings, the rivals, the deep-time world and the systems all stay. What changes is
   *where* things are and *what the player does between them*.

## 3. The shape: the Ashen March

Instead of anchoring beats across the planet, the narrative director builds a **story
region** around Anarvan, called the **Ashen March**: the land Azhdar is burning his way
across. It is a chain of **hubs** about 35–45 km long, laid over the generated world.

```
                       [Citadel's storm]  Act III
                              |  6 km
           [Hub 6: the Hollow Spire] -- lieutenant fortress
                              |  6 km
           [Hub 5: the Star-Grave]
                              |  6 km
 [Hub 4: the Widow's Harbour] -- lieutenant fortress
                              |  6 km
           [Hub 3: the Hermit's Crag]
                              |  6 km
 [Hub 2: the Reed Hollow] -- lieutenant fortress
                              |  5 km
 [Hub 1: the Refugee Camp]  Act I
                              |  3 km
        [Anarvan]  prologue
```

- **A hub** is a cluster of places within a 3–4 km circle:
  - a **safe place**: a camp, waystation or small village with people, trade, a hearth,
    healing and rumours;
  - the **Circle site** of that chapter;
  - one **dungeon** or cave;
  - one or two **Ashen outposts** to clear;
  - **wild places**: hunting grounds, a ley nexus, ruins, a lore stone;
  - and the chapter's **trial**.
- **Hub to hub is 5–7 km.** Hubs are placed in a spiral or corridor that follows suitable
  terrain. The next hub is always visible from the last one: smoke, a tower or the
  storm's glow.
- **Fitting the world, not demanding it.** Today a beat demands "a swamp settlement" and
  the director searches the planet. Now each hub *prefers* a biome. It takes the best
  match within its 7 km window and dresses the set piece to suit:
  - the herbalist's reeds grow by the nearest water;
  - the hermit's crag is the highest ground in reach.
- **The generated world stays.** Hubs are set pieces placed by the director (as Anarvan
  is now). The world's own settlements, history, rivals and caravans go on around them.
  Lore and NPCs in the hubs draw on the real generated history, so the March feels part
  of the world.
- **Azhdar's campaign moves near.** His strikes burn places *in the March*, ahead of the
  player and sometimes behind. The trail of ash is no longer at his home 400 km away.
  "Follow the scorched earth" points 3 km down the valley.

## 4. The chapters

Every chapter follows one **template**. Players learn the rhythm, and the content stays
varied.

| Step | What the player does | What it gives |
|---|---|---|
| **Arrive** | Reach the hub's safe place. Meet its people, hear what happened, take up 3–5 tasks. | Rumours (exact: "the reed hollow, 2 km north-west, past the dry river"), trade, rest |
| **Clear** | Fight the Ashen outpost(s) near the hub, which threaten the safe place. | Combat practice, loot, codex entries on the enemy, the people's trust |
| **Delve** | Explore the dungeon or cave: keys, puzzles of the simulation, a guardian. | Treasure (section 6), a lore page, often a reagent the trial needs |
| **Learn** | Find the Circle member (or their grave or student). Pass their **trial**, which teaches the discipline by doing it (brew this, summon that, lay this ritual). | A discipline tier, a new weave or recipe, a revelation, Farrokh's letter page |
| **Secure** | Win the chapter's Great Weave. A small set-piece fight: Azhdar's hunters arrive for it. | The Weave (a unique power), a step on the readiness board |
| **Optional** | Side tasks from the hub's people, a rival mage, hunting rare beasts, the lore stone's riddle. | More treasure and standing, a domain, allies |

### The order

1. **Prologue: Anarvan** (unchanged, about 40 min, with the fixes already made).
2. **Act I, chapter 1: the Refugee Camp** (3 km from Anarvan).
   - Survivors of the burning; first Ashen scouts (cinder hounds).
   - The bag and the carpet's first upgrades. The first dungeon is Farrokh's old
     waystation cache.
   - Teaches fighting on the carpet, gathering, cooking and the Codex.
   - The trail of ash begins here.
3. **Act II, chapter 2: the Reed Hollow** (herbalist, **alchemy**, the **Verdant Weave**).
   - Poisoned water and blighted beasts. Brewing antidotes is the trial.
   - First lieutenant fortress nearby: **the Cinder Widow**, an optional boss now, needed
     later.
4. **Chapter 3: the Hermit's Crag** (hermit, **summoning**, the **Deep Weave**).
   - Climb and fly the heights; storm birds; ash golems quarrying the mountain.
   - The trial is the first summoning and bond, an ally for the rest of the game.
5. **Chapter 4: the Widow's Harbour** (navigator's widow, **ritual**, the **Tidal
   Weave**).
   - A coast or lake town besieged; ritual circles (call rain on a burning town).
   - Second fortress: **Smoke-of-Seven-Towns**.
6. **Chapter 5: the Star-Grave** (the astronomer's grave, **naturalism**, the **Dawn
   Weave**).
   - A night chapter: observatory ruins, wisps, reading the sky.
   - Divination becomes possible here, and the truth about Azhdar and Farrokh comes out.
7. **Chapter 6: the Hollow Spire** (the silent one, **spellcasting** and **void**, the
   **Hollow Weave**).
   - An elder ruin and a deep dungeon.
   - Third fortress: **the Silt King**. Azhdar strikes back, and a hub may burn if the
     player is slow.
8. **Act III, chapter 7: the Storm's Edge.**
   - Calm the ley storm; the lieutenants' last stands; the allies the player has made
     gather.
9. **Chapter 8: the Citadel.**
   - A multi-level dungeon in the storm; the Ash Weave's vault; Farrokh's last letter page.
10. **Chapter 9: the Ash Weaver**, the duel in phases (section 7), then the ending choice.

Weaves the player is too slow for are taken by Azhdar, as now. Each one taken makes him
stronger in the duel (one more phase or more health) instead of locking anything. Being
slow is never fatal; the end is only harder.

## 5. Fighting: enemies of ash

Combat needs a roster that rises with the chapters. The concept names most of it. The
**Ashen** are Azhdar's made things, ash given shape. That keeps violence against people
off-screen, as the tone asks.

| Enemy | Chapters | Behaviour | Weak to / strong against | Drops |
|---|---|---|---|---|
| Cinder hound | 1– | Packs of 3–5, run down walkers, leave burning grass | water, cold / fire | ash motes, cinder cores |
| Blighted beast (wolf, boar) | 2– | Ordinary animals poisoned by blight, erratic | life, light / decay | hides, blight samples |
| Ash golem | 3– | Slow, heavy, shatters cover, regrows from ash | water and earth together / fire, impact | golem hearts (artifact cores) |
| Ashen acolyte | 4– | Casts with the same weave grammar as the heir, shields, flees | depends on colours | weave scrolls, mana crystals |
| Smoke wraith | 5– | Flies, blinds, chases the carpet | light, storm / void | wraith silk (best patch thread) |
| Raiders | any | People driven to banditry by the burning: they surrender at low health and can be spared | — | coin, trade goods |
| Lieutenants (3) | 2, 4, 6 | Boss duels in their fortress, three phases each, using the arena | per lieutenant | a lieutenant's relic, a domain |
| Azhdar | 9 | Section 7 | water, light / fire, decay | — |

- **Outposts.** Ashen outposts are small built places (a burnt tower, an ash kiln) with
  3–8 enemies and a chest. Cleared outposts stay cleared. An uncleared one sends raids on
  the hub, which gives a reason to fight now and not later.
- **The simulation is the weapon.** Outposts are placed where the land invites tactics:
  dry grass upwind, a lake to freeze, a cliff to drop. The Codex rewards study: a hound
  studied three times shows its weakness.
- **Difficulty.** Enemy strength scales with the chapter, not the player. Going back is
  easier, which is satisfying, and side content does not become pointless.

## 6. Treasure and knowledge

Every fight, dungeon and trial gives something that visibly moves the player toward the
end.

| Treasure | Found in | What it does |
|---|---|---|
| **Weave scrolls** | Acolytes, dungeons, lore stones | New weaves for the spellbook (shields, chains, area spells) |
| **Mana crystals** | Outposts, dungeons, nexuses | Raise the mana reservoir permanently (small steps) |
| **Reagents** | Beasts, plants, blight, golem hearts | Alchemy (potions, antidotes, ash salve) and artificing |
| **Artifact cores** | Golems, lieutenants | Enchanting: the ash ward, fire-ward lining, carpet upgrades |
| **Binding sigils** | Hermit's trial, dungeons | Summoning: more and stronger allies |
| **Relics** | Lieutenants, dungeon goals | Unique items with a power and a story |
| **Lore pages** | Everywhere, about 40 | Revelations, Farrokh's letter, the Codex. Some open optional dungeons or reveal a weakness |
| **Coin and goods** | Raiders, chests, trade | Buy reagents, tent rooms, carpet patches |

**Knowledge is power, literally.** Revelations are found in pages, not counted. Some
pages have an effect: "Azhdar's ward thins where water has fallen" means rain on the
duel's arena removes a phase.

## 7. Readiness instead of hidden gates

A **readiness board** in the journal replaces the hidden checks. It is a page titled
"What it will take". It lists what Azhdar has and what answers it, each with two or three
ways to get there, and ticks fill in as the player gathers them.

| Azhdar's strength | Ways to answer it (any one) | Effect in the duel |
|---|---|---|
| The ley storm hides the citadel | Divination ritual, or three Weaves, or the astronomer's star chart | The citadel can be found at all (the only real gate) |
| The storm guards the approach | Calm-storm ritual, or the Tidal Weave, or a storm-bird ally | The approach is safe; otherwise lightning |
| His ash rain burns | Ash ward, or the Verdant Weave's regrowth, or ash-salve potions | Removes the ash-rain phase |
| His ward against fire and decay | Water or light weaves, the Dawn Weave, or rain on the arena (lore page) | His ward is weaker |
| His constructs | Allies: summons, a freed lieutenant, the March's people | Allies hold the golems off |
| His lieutenants | Each lieutenant defeated | One fewer phase: they feed him power |
| The Weaves he holds | Each Weave the heir secured | Less health and fewer of his tricks |

**The duel in phases.** Each phase answered by readiness is skipped or softened:

1. Ash rain over the arena.
2. Constructs.
3. The lieutenants' borrowed power.
4. Azhdar unwarded, desperate, weaving the Ash Weave.

- A player with little readiness meets a hard but possible fight (5–6 phases). A
  well-prepared player meets 2–3 short ones.
- Defeat sends the heir back to the Storm's Edge camp with all progress kept.
- **Easier to fulfil:** the only hard requirement is finding the citadel, and it has
  three ways. Everything else is "the more, the easier".

## 8. Guidance and pacing

- **The journal always shows the next 2–3 goals**, each with direction and distance
  ("Ashen outpost, 1.4 km north-east"), plus the readiness board. The world map marks
  the hubs found.
- **Rumours are exact** about places in the March and vague only about the wider world.
- **The two-minute rule, enforced.** A test generates worlds 1–20 and builds each March.
  It checks:
  - every goal is at most 7 km from the place of the goal before it (most at most 4 km);
  - every hub is reachable on foot from its safe place;
  - the citadel lies within 8 km of the last hub.
- **The playthrough, enforced.** The gameplay bot learns the new loop (clear, delve,
  learn, secure, duel). A headless test then plays one world from start to ending,
  skipping travel and waiting time as the bot is allowed to. It fails if any step needs a
  flight longer than two minutes.
- **Pacing in time.**
  - About 40 min for the prologue.
  - 60–120 min per chapter, about a third fighting, a third exploring and gathering, and
    a third learning and story.
  - A side task or fight at least every 5 minutes.

## 9. Implementation plan

One OpenSpec change per step, each shipped and played before the next (as with the
visual style). Sizes: S is up to a day, M two to three days, L about a week of work.

| # | Change | Size | Contents |
|---|---|---|---|
| 1 | `add-ashen-march` | L | The director builds the hub chain: placement rules, set-piece kinds (camp, outpost, Circle sites, dungeon entrances), the distance test. Azhdar's strikes move into the March. Narrative anchoring is rewritten to use hubs. |
| 2 | `add-goal-guidance` | M | Journal shows the next goals with distance and direction; exact rumours; hubs on the world map |
| 3 | `add-ashen-enemies` | L | Cinder hounds, ash golems, acolytes, smoke wraiths, blighted beasts, raiders. Behaviours, sprites (generated), codex entries, spawning at outposts |
| 4 | `add-treasure` | M | Loot tables; chests; weave scrolls, mana crystals, cores, sigils, relics; lore pages with effects |
| 5 | `add-chapter-template` | M | The arrive/clear/delve/learn/secure loop as data; hub tasks; the Refugee Camp as the first chapter |
| 6 | `add-circle-chapters` | L | Chapters 2–6 with their trials, Weaves and dungeons |
| 7 | `add-lieutenant-duels` | M | Three boss duels in fortresses, with phases and arenas |
| 8 | `add-readiness-and-finale` | L | Readiness board, the citadel dungeon, the phased duel, endings wired to readiness |
| 9 | `balance-and-playthrough` | M | Bot learns the loop; full headless playthrough; tuning of fight strength and drop rates; a playtest report |

Order and checkpoints:

- **After 1–2** the story is already fully playable without long flights: the old beats,
  placed in the March.
- **After 3–5** the first chapter plays as intended. That is the moment to judge the feel
  before writing five more chapters.
- **6–9** fill out the rest.

## 10. Decisions for you

1. **Length.** 12–18 hours main path as proposed, or shorter (6–8 hours: three Circle
   chapters, two lieutenants)?
2. **Flight time.** "At most 4 km usually, 7 km at worst" (about 1 min at cruise, 2 at
   worst), or stricter?
3. **Who the enemies are.** Ash constructs and blighted beasts (keeps violence against
   people off-screen), with raiders who surrender, or also human enemies who fight to the
   end?
4. **Losing Weaves.** Keep "slow players lose Weaves to Azhdar" (harder duel, never a
   dead end), or let the player always secure all of them?
5. **Start with step 1–2 only** (the March and guidance), then decide on the rest after
   playing it?
