<!-- SPDX-License-Identifier: CC-BY-4.0 -->
# Story redesign: implementation plan

Plan for [the story redesign](01-story-redesign.md). Date: 2026-12-02.

## Decisions taken

| Question | Decision |
|---|---|
| Length | **12–18 hours** main path: prologue and nine chapters |
| Flight between steps | **Usually at most 4 km, never more than 7 km** |
| Enemies | **Ash creatures, blighted beasts, mages, and raiders who yield** (violence against people off-screen) |
| Lost Weaves | **A slow player can lose Weaves to Azhdar.** Each makes the duel harder, never a dead end |
| How to proceed | **Milestone by milestone, as fits.** Each milestone is shippable and playable; review points after M2 and M5 |

## Ground rules (every milestone)

- **One OpenSpec change per planned change.** Proposal, delta specs, tasks; validated and
  archived when done.
- **Gates.**
  - The fast gate at every change.
  - Coverage (≥ 95 % C and Lua), ASan, web builds, web-node and Playwright once per
    milestone.
  - gh-pages refreshed at each milestone.
- **Generated, reproducible art.** New sprites and models come from `tools/gen`
  (stdlib-only, palette-only, credited), as the visual style requires (style guide v1.0:
  CHR, FX, PAL rules).
- **Saves stay loadable.** A save from before a milestone keeps working. The March is
  built for an old save when it is loaded after the prologue. No index the save keeps
  changes meaning.
- **Determinism.** The same seed and choices give the same March, enemies and loot, so
  every problem is reproducible in a test.
- **Text is localised.** New strings go into English and German (`assets/base/locale/de`).
- **The two-minute rule is a test, not a hope** (M1).

## Milestones at a glance

| M | Change(s) | Size | Playable result |
|---|---|---|---|
| M1 | `add-ashen-march` | L | The existing story beats, placed in a chain of hubs near Anarvan; no long flights |
| M2 | `add-goal-guidance` | M | The journal and HUD show the next goals with distance and direction; exact rumours; hubs on the map |
| — | **Review 1** | — | You play from the prologue to the duel, with the old content, without long flights |
| M3 | `add-ashen-enemies` | L | Cinder hounds, blighted beasts, ash golems, acolytes, smoke wraiths, raiders who yield |
| M4 | `add-treasure` | M | Chests and drops; weave scrolls, mana crystals, cores, sigils, relics, lore pages |
| M5 | `add-chapter-template` | M | The chapter loop as data; the Refugee Camp (chapter 1) plays as designed |
| — | **Review 2** | — | You judge the feel of one full chapter before the other five are written |
| M6 | `add-circle-chapters` | L | Chapters 2–6 with trials, Weaves, dungeons |
| M7 | `add-lieutenant-duels` | M | Three boss duels in fortresses |
| M8 | `add-readiness-and-finale` | L | Readiness board, the Storm's Edge, the Citadel, the phased duel |
| M9 | `balance-and-playthrough` | M | Bot plays start to ending; tuning; playtest report |

---

## M1 `add-ashen-march`: the story region

**Goal.** The narrative director builds the March: hubs laid near Anarvan in the
generated world. All story beats are anchored there instead of across the planet.

**Specs.**

- New capability `ashen-march`.
- Modified:
  - `narrative-director` ("Beats anchored in the world", "Rumours and reunions");
  - `story-act-2` (the Circle's remnants placed in hubs);
  - `story-act-3-and-endings` (the citadel's drift: about 3 km round a nexus within 8 km
    of the last hub, not 20 km);
  - `enemy-campaign` (strikes within the March);
  - `settlements` ("Special places": story places from the March).

**Design.**

- `story/march.lua` builds the plan from the seed and the world:
  - **The chain.** Anchor 0 is Anarvan. Hubs 1–6, then the Storm's Edge and the
    citadel's nexus.
  - **Spacing.** Each next hub is 5–7 km from the last, searched on a ring:
    - 16 bearings × 3 distances;
    - scored by the chapter's preferred biome or class (wet for the herbalist, high for the
      hermit, coast or lake for the widow, open sky for the astronomer, an elder ruin or
      rough ground for the silent one);
    - land, not too steep;
    - not over water;
    - turning away from earlier hubs, so the chain does not fold back.
  - **Within a hub,** places sit on a 0.6–3.5 km ring round the hub centre:
    - the safe place;
    - the Circle site;
    - a dungeon entrance;
    - one or two outposts (empty markers until M3);
    - a nexus or lore stone.
  - **The nexus.** If no ley nexus lies within 8 km of the last hub, the citadel circles
    the strongest ley point there instead.
- **Into the world.** Each place becomes a record in the world database (`history.add`
  of a `settlement` with `story = "march:<hub>:<role>"`, or a `site`). The existing
  generator then realises it near the heirs, as it does Anarvan.
  - Set-piece templates in `places/setpieces.lua`: refugee camp, waystation, reed hollow,
    crag tower, harbour, star-grave, spire.
  - Each is a small parametric layout over the existing building kit. It reuses the
    families and styles of the culture around.
- **Dungeons.** A dungeon is placed under each hub's dungeon site, using
  `places.dungeons` (the graph grammar), seeded per hub.
- **Narrative.**
  - `narrative.anchor` picks the Circle sites from the March, not from planet-wide
    candidates. `narrative.PREFER` is gone.
  - The trail of ash is the first strike: a hamlet in hub 1's ring, burnt at the start
    of Act II.
- **Campaign.** `campaign.plan` takes the March's places in order (hub 2 ahead of the
  player, sometimes a place behind). Strikes keep their pace. Every third strike still
  goes for an unsecured Weave.
- **Old saves.** A save past the prologue without a March gets one built at load. Beats
  done stay done; sites already visited count as visited.

**Files.**

- New: `story/march.lua`.
- Changed:
  - `story/narrative.lua`, `story/saga.lua`, `story/campaign.lua`, `story/finale.lua`;
  - `places/setpieces.lua`, `places/places.lua` (story templates), `people/history.lua`
    (if needed);
  - `data/story.lua` (hub specs per Circle member), `data/march.lua` (new: hub templates
    and spacing).

**Tests.**

- `tests/lua/test_march.lua`, for worlds 1–20:
  - hub to hub 5–7 km;
  - every place within 4 km of its hub's centre;
  - every consecutive story goal at most 7 km from the previous one, most at most 4 km;
  - no place in water;
  - the citadel's circle within 8 km of the last hub.
  - Spec tag: `ashen-march: The two-minute rule`.
- A determinism case: the same seed gives the same March.
- A scenario, `tests/scenarios/march.lua`, plays through:
  - the March is built after the prologue;
  - the trail of ash is reached within 4 km;
  - the remnant sites are realised (stage 3) when approached;
  - the saved March comes back.
- The old-save case: a save from before M1, past the prologue, gets a March.
- Bot: `saga_target` uses the March. The revenge bot test from 2026-12-02 is rerun and
  logged.

**Accepted when** the gates pass and a bot run shows no flight over 7 km after the
prologue.

---

## M2 `add-goal-guidance`: always know what next

**Goal.** The player always sees the next 2–3 things to do, how far and in which
direction. Rumours about the March are exact.

**Specs.**

- Modified:
  - `narrative-director` ("The journal of goals");
  - `hud` (the goal line);
  - `world-map` (hubs and found places);
  - `npcs` ("Talking by topics": rumours about the March give distance and direction in
    km).

**Design.**

- `story/goals.lua` turns the narrative's state into an ordered list of goals:
  - each with id, text, position, kind (main, side) and the chapter;
  - the nearest main goal first, then up to two others.
- The HUD's story line shows the first goal: "Next: the reed hollow, 2.1 km north-west".
- The journal's page lists all open goals and the done ones by chapter.
- The world map marks found hubs and places, with the current goal ringed.
- The accessibility "quest markers" option (exists) shows the goal as a marker in the
  world.
- Rumours:
  - March places: "2 km north-west, past the dry river". The landmark is taken from
    terrain (river, ridge, lake) between the two.
  - The wider world keeps vague directions.

**Files.**

- New: `story/goals.lua`.
- Changed:
  - `ui/journal.lua`, `ui/hud.lua`, `ui/worldmap.lua`, `people/npcs.lua` or
    `people/folk.lua` (rumours);
  - `story/narrative.lua` (`rumour`);
  - locale.

**Tests.**

- `test_goals.lua`: goals in order, distances and directions right, at most three shown.
- Scenario: the HUD line after the prologue names the trail of ash within 4 km; the map
  shows hub 1.
- Rumour text test.

**Accepted when** you can play prologue to duel by following only the HUD's line, without
long flights (**Review 1**).

---

## M3 `add-ashen-enemies`: something to fight

**Goal.** Enemies that rise with the chapters, fought with the weave grammar and the
simulation.

**Specs.**

- Modified:
  - `creatures` ("Species", "Choice": hostile behaviours; "Creatures in the game":
    outposts);
  - `damage-model` ("Magic against creatures": resistances per colour);
  - `codex` (weaknesses revealed by study);
  - `art-generators` (the new sprites).
- New capability `ashen-outposts`.

**Design.**

- **Species** in `data/creatures.lua`, with stats, resistances and drops:

  | Species | Kind | Behaviour |
  |---|---|---|
  | `cinder_hound` | pack | Runs at walkers; leaves embers (sets dry grass alight through `sim.ignite`) |
  | `ash_golem` | slow, heavy | Strikes hard; regrows from ash unless water is on it |
  | `ashen_acolyte` | caster | Picks weaves from its colours with the existing caster, keeps distance, shields, flees at low health |
  | `smoke_wraith` | flyer | Chases the carpet, blinds (a short screen veil) |
  | Blighted wolf and boar | variants | Existing species with a blight flag: erratic, aggressive, poison bite |
  | `raider` | person-like | Fights with thrown weapons; yields at 30 % health (stops, kneels); spared raiders leave and may come back as traders |

- **Behaviour** comes from the existing fauna choice: aggression, pack, senses, fears.
  New states: ranged attack, cast, yield, regrow. They are added in `life/fauna.lua`, and
  in C if the creature simulation needs it (`src/sim/creatures.c`; checked first, so as
  little goes into C as possible).
- **Outposts.**
  - Small built places from the kit: a burnt watchtower, an ash kiln, a raider camp.
  - Spawned groups are tied to the outpost; cleared is saved.
  - An uncleared outpost raids the hub's safe place every few days. A raid is a short
    defence event, never a loss of progress.
- **Strength by chapter.** Health, harm and group size scale with the chapter's number
  (1.0 at chapter 1, about 2.5 at chapter 6).
- **Sprites.** `gen_sprites.py` draws hound, golem, acolyte, wraith and raider in the
  people/creature sheet style (palette-only, 8 directions where they walk), plus
  emissive embers for hounds.
- **Codex.** Studying an enemy three times shows its weakness in the Codex and in the
  HUD's target line.

**Tests.**

- Species data validation.
- Fauna behaviour unit tests: a hound pack chases; a golem regrows only when dry; an
  acolyte flees; a raider yields.
- Scenario `ashen_outpost.lua`: an outpost is cleared with fire and water weaves, drops
  fall, and the outpost stays cleared after a reload.
- Render golden of the new sprites.
- Perf: the creature budget is kept (24 walkers drawn).

**Accepted when** fighting an outpost on the carpet and on foot is fun and readable. That
is judged in a recorded capture, and then by you at Review 2.

---

## M4 `add-treasure`: rewards that make the heir stronger

**Goal.** Every fight, chest and dungeon gives something that moves the player toward the
end.

**Specs.**

- Modified:
  - `caves-and-dungeons` ("Into a dungeon": loot tables);
  - `spellbook` (learning a weave from a scroll);
  - `mana` (reservoir raised by crystals);
  - `artificing` (cores);
  - `summoning` (sigils);
  - `lore` (pages with effects);
  - `harvest-and-cooking` (drops into the pack).
- New capability `treasure`.

**Design.**

- **Loot tables** in `data/loot.lua`: per source (an outpost chest, a dungeon goal, a
  boss, an enemy kind) and per chapter. Each entry has a weight and a count range.
  Results are deterministic per source id and seed.
- **Items:**
  - weave scrolls (each teaches one weave from `data/weaves.lua`; new weaves added as
    needed: ward, chain, area);
  - mana crystals (+5 reservoir, at most 20 in the game);
  - artifact cores (needed by the ash ward and new enchantments);
  - binding sigils (a summoning slot, a new summon);
  - relics (unique: per lieutenant and per dungeon goal);
  - lore pages (about 40, each with text and an optional effect flag);
  - coin and goods.
- **Lore pages** feed the revelations: four pages reveal one. They also restore
  Farrokh's letter (one page per chapter), and some flag a weakness used by M8.
- **Feedback.** A drop shows a short HUD line and a sound. The journal's "Treasures" page
  lists relics and pages found.

**Tests.**

- Loot determinism and table sanity: every item exists; every chapter's sources can give
  its needs.
- Learning a weave from a scroll.
- Crystal cap.
- Lore page counts towards revelations.
- Scenario: a chest opened gives its table's items; a reload keeps it open.

**Accepted when** each chapter's sources give everything that chapter's trial needs
(checked by test) and drops feel worth it.

---

## M5 `add-chapter-template`: the loop, and chapter 1

**Goal.** Chapters as data with the arrive, clear, delve, learn, secure loop and hub
tasks. The first chapter, the Refugee Camp, plays as designed.

**Specs.**

- New capability `story-chapters`.
- Modified:
  - `narrative-director` (beats come from chapters);
  - `npcs` ("Requests from the world": hub tasks);
  - `story-act-2`.

**Design.**

- **Chapters** in `data/chapters.lua`. Each has:
  - its hub;
  - steps (arrive, clear, delve, learn, secure) with triggers: place reached, outpost
    cleared, dungeon goal taken, trial passed, Weave fight won;
  - 3–5 tasks for the hub's people, built from existing request kinds (predators, a
    poisoned well, call rain, a lost child) plus "clear an outpost" and "bring a relic";
  - and a story turn: a revelation, a letter page or a scene in the story presenter.
- **The narrative opens the next chapter** when the current one's main steps are done.
  Tasks stay open as side content.
- **Chapter 1, the Refugee Camp (3 km from Anarvan):**
  - **Arrive:** survivors under awnings; Farrokh's neighbour remembers the heir.
  - **Clear:** a cinder-hound pack harrying the camp.
  - **Delve:** Farrokh's waystation cache, a small dungeon with a key and a lever puzzle;
    its goal holds the first lore page and a weave scroll (*Ward*).
  - **Learn:** carpet fighting from the camp's old soldier. The trial is to bring down
    three hounds from the carpet.
  - **Secure:** the trail of ash leads on. Chapter 2 opens.
  - **Tasks:** bring water (draw and boil), hunt for the camp, find the lost goat, patch
    a tent.
- **Bot.** The play bot learns the loop: go to the goal, clear (fight with the left hand
  by codex weakness), delve (follow dungeon keys), take chests, do the trial.

**Tests.**

- Chapter data validation: every trigger is reachable and every place is in the March.
- Scenario `chapter_1.lua` plays chapter 1 through with injected inputs.
- A bot run of the prologue and chapter 1 within the two-minute rule, logged.

**Accepted when** chapter 1 takes 60–90 minutes of real play with steady things to do
(**Review 2**).

---

## M6 `add-circle-chapters`: chapters 2–6

**Goal.** The five Circle chapters, each with its trial, Weave, dungeon and tasks.

**Specs.**

- Modified:
  - `story-act-2` ("The Circle's remnants", "The Great Weaves");
  - `discipline-progression` (trials as chapter steps);
  - the discipline capabilities as each trial needs: `alchemy-lab`, `summoning`,
    `ritual-magic`, `codex`, `spellbook`.

**Design (per chapter).**

| Ch | Hub | Trial (teaches by doing) | Weave and its power | Dungeon | Lieutenant nearby |
|---|---|---|---|---|---|
| 2 | Reed Hollow (herbalist) | Brew the antidote for the poisoned well; cure three blighted beasts | Verdant: regrowth, heals the land and the heir | Drowned cistern | Cinder Widow (M7) |
| 3 | Hermit's Crag (hermit) | Summon and bond the first ally; carry it to the summit | Deep: earth walls, shatter golems | Old mine | — |
| 4 | Widow's Harbour (navigator's widow) | Lay three ritual circles; call rain over the burning harbour | Tidal: floods and currents; calms the storm | Sea cave | Smoke-of-Seven-Towns (M7) |
| 5 | Star-Grave (astronomer) | Observe the sky at night; read the star chart (naturalism) | Dawn: blinding light; burns ash | Observatory vault | — |
| 6 | Hollow Spire (the silent one) | Master void weaves in the spire's silence | Hollow: void, unmaking wards | The spire's depths (largest dungeon) | Silt King (M7) |

- **Azhdar's hunters** come for each Weave: a set-piece fight at the Circle site. A
  heir who is too slow (the campaign reaches the site first) finds it taken. The chapter
  still completes, with a revelation instead of the Weave.

**Tests.** One scenario per chapter, played through. Trial unit tests. Weave powers.
Lost-Weave path. Bot runs of chapters 2–6.

---

## M7 `add-lieutenant-duels`: three boss fights

**Goal.** The three lieutenants as boss duels in fortresses near hubs 2, 4 and 6.

**Specs.**

- Modified:
  - `rival-mages-and-domains` ("Mages and how they take the heirs": lieutenants fight as
    duels with phases);
  - `damage-model`.
- New capability `boss-duels` (also used by M8).

**Design.**

- `story/boss.lua` generalises `story/duel.lua`. A boss has phases. Each phase has:
  - health, attacks (projectile weaves through the existing caster), adds (enemies
    spawned) and an arena effect (fire on the floor, smoke, rising water);
  - a condition to end (health or an objective, such as breaking the three ash pylons).
- **Fortresses** are set pieces with an arena.
- **The fight.** Defeat returns the heir to the hub with progress kept; the boss heals.
- **Victory gives:**
  - a relic;
  - the lieutenant's domain to claim (existing rivals code);
  - one less phase for Azhdar (M8).

| Lieutenant | Phases |
|---|---|
| **Cinder Widow** | (1) fire and decay bolts; (2) hounds; (3) burning arena |
| **Smoke-of-Seven-Towns** | (1) smoke and lightning; (2) a storm the heir must fly through; (3) a duel in the air |
| **Silt King** | (1) earth walls; (2) void drains mana; (3) collapse of the hall (structural integrity) |

**Tests.**

- Boss phase machine unit tests.
- A scenario per lieutenant with scripted casts.
- Defeat keeps progress.
- The domain claim works.

---

## M8 `add-readiness-and-finale`: the end, earned

**Goal.** The readiness board, Act III's Storm's Edge and Citadel, and the phased duel
with Azhdar.

**Specs.**

- Modified:
  - `story-act-3-and-endings` ("Ready for the storm" becomes readiness; "The duel" becomes
    phases);
  - `narrative-director`;
  - `ui-art-kit` / `story-presentation` (the board's page).
- New capability `readiness`.

**Design.**

- `story/readiness.lua` computes the board from the game state (section 7 of the
  redesign). Each row has its answers, ticked, and its effect on the duel.
  - The only gate: the citadel is found (divination ritual, three Weaves, or the
    astronomer's chart).
- **The Storm's Edge** (chapter 7) is a hub with the allies the player made gathering:
  freed rivals, summons and the March's people, by what was done. Its tasks are the last
  preparations.
- **The Citadel** (chapter 8) is a multi-level dungeon in the storm, built with the
  dungeon grammar and set pieces. It holds the Ash Weave's vault and the last letter
  page.
- **The duel** (chapter 9) is a boss (M7) with up to six phases. Each is skipped or
  softened by readiness. A lost Weave adds a phase or health.
- **Endings** as now (requirements unchanged), presented by the ending sequence.

**Tests.**

- Readiness board unit tests (every row, every answer).
- Duel phase selection by readiness.
- Scenario: prepared and unprepared duels both winnable with scripted play.
- The citadel gate's three ways.

---

## M9 `balance-and-playthrough`: proven end to end

**Goal.** The whole story is proven playable within the two-minute rule, and tuned.

- The bot learns trials, crafting the ash ward, summoning, rituals and the duel's phases.
- **A headless playthrough test.**
  - It plays one world from prologue to ending.
  - The bot may skip waiting (sleep, the arrival at dusk) but not travel.
  - It logs every flight's length and fails on one over 7 km.
  - It runs nightly (manually triggered, as CI is).
- **Ten-world bot runs**, reported as in `docs/playtests`: time per chapter, deaths,
  stuck points.
- **Tuning.** Enemy strength, drop rates and trial difficulty, toward the 60–120 minutes
  per chapter target and a duel winnable by a prepared player at the first or second try.
- **A final playtest report and a short "how the story plays" guide for you.**

---

## Risks and how they are met

| Risk | Answer |
|---|---|
| The March lands in bad terrain (sea, cliffs) on some seeds | Placement scoring with fall-backs (relax the biome, then any land); a 20-world test; a set piece can terrace or stilt |
| Creature behaviour in C grows complex | Keep new behaviour in Lua where the tick budget allows; measure with the perf tests; only hot loops go to C |
| Scope creep in chapters | The chapter template is data; every chapter reuses the same step kinds; Review 2 sets the bar before five more are written |
| Old saves | A load-time March builder; old-save fixtures in tests |
| Balance takes long | M9 is its own milestone; the bot gives numbers before anyone plays by hand |
| Web performance with more creatures | The creature budget stays (24 drawn); the perf gate on web-node |

---

## Progress

### M1 `add-ashen-march` (2026-12-06)

Built as planned, with these differences:

- **The citadel's nexus** lies within 3 km of the Storm's Edge's safe place, not within 8 km of the last hub. With a 3 km drift, 8 km could put the citadel 11 km from the hub and break the two-minute rule. The nexus is the ley network's own nexus when it is that near, otherwise the point nearest a ley line.
- **The twenty-world test** builds the March from twenty homes on land round the planet in one process (`tests/lua/test_march.lua`, about 7 s). Twenty full world generations would take far longer. The scenario `tests/scenarios/march.lua` covers the March in a peopled world.
- **The trail of ash lies within 3.5 km of Anarvan**, and the first hub 5–5.5 km out. The prologue ends 3 km out of the valley, in whatever direction the player flew, so the trail is at most about 7 km from there. The first bot run showed a 7.5 km leg before this rule.
- **Key goals form a chain of their own.** Until chapters give the safe places, dungeons and lore stones content (M5), the story asks only for the trail, the Circle's sites and then the Storm's Edge. Each of these is at most 7 km from the one before, as well as every route goal from the goal before. The second bot run showed a 7.7 km leg between two Circle sites before this rule.
- **Each hub also has a hamlet.** It is what Azhdar burns, so the campaign strikes inside the March. The first hub's hamlet is the trail of ash.
- **Story places are no rival mage's sanctum.** The bot visits a rival only within 7 km, since rivals are not on the story's path.
- **Set pieces** are a settlement type plus a few template buildings (data/march.lua). Bespoke layouts can come with their chapters (M5, M6).

Gates: coverage C 97.41%, Lua gate passed; ASan 63/63; web builds; web-node 60/60 (one word-wrap check in `kit_variants` failed once under load and passed on rerun); Playwright 18/18. Bot runs: [2026-12-06-march-runs.md](../../playtests/2026-12-06-march-runs.md).

Local coverage note: hit counts kept across many local runs pass gcovr's suspicious-hits threshold (2^32), and gcovr then counts those lines as uncovered. CI starts fresh and is not affected; locally use `--gcov-suspicious-hits-threshold 0`.

### M2 `add-goal-guidance` (2026-12-07)

Built as planned, with these differences:

- **Side goals** are the March places not yet found within 4 km (safe places, sealed stairs, lore stones) and a rival mage within 7 km. A place counts as found within 100 m and stays found with the save.
- **The goal line in the objective card** reads "Next: the herbalist's garden, 2.1 km to the north-west", with the next two goals under it. The calm HUD watches the goal, not its distance.
- **The quest markers option** was not needed: the compass always marks the first goal.
- **Landmarks** are a river, a ridge (100 m above both ends) or a lake on the way. They are tested in a created world (the water scenario), since the noise world has no rivers.
- **The bot follows only the goal line.** Two of three runs went through the whole March; after the Circle the goal is the ritual, which has no place yet (M8). Runs: [2026-12-07-goal-runs.md](../../playtests/2026-12-07-goal-runs.md).

### M3 `add-ashen-enemies` (2026-12-08)

Built as planned, with these differences:

- **No separate glow sheet.** The glowing parts of the Ashen's sprites (hound embers, golem cracks, acolyte eyes) are drawn unshaded and unedged at their full palette colour in the one sheet, `sprites/ashen.png`. An emissive glow sheet would have meant a second sprite drawn over each creature and kept in step with its frame; that doubles the draw calls for a small gain.
- **Drops come with M4.** A beaten creature leaves a heap of ash; what it drops is treasure, so it comes with `add-treasure`.
- **The outpost scenario** clears a garrison with fire or water bolts, whichever the garrison is weaker to, then saves, loads and checks that the outpost stays cleared.
- **Up to 24 creatures are drawn**, the nearest within 250 m, with shadows within 60 m. Perf: 0.22 ms per creature tick with five kinds (budget 0.5 ms).
- **The flaky `living_things` check** (sick from swamp water, a chance with each drink) now drinks up to 8 times, not 4.

Gates: coverage C 97.41%, Lua 98.11%; ASan 63/63; web builds; web-node 60/60; Playwright 18/18.

### M4 `add-treasure` (2026-12-09)

Built as planned, with these differences:

- **Chests are two plain boxes** (a timber chest and a stone lid, raised once opened); an outpost's chest stands 8 m from its centre and opens with the use action once the garrison is beaten.
- **The trial needs are set in `loot.lua`** (`needs` per chapter) and checked against what that chapter's sources give. M5 and M6 bring the trials themselves and may revise them.
- **Lieutenant and citadel tables are written now** (relics in chapters 2, 4 and 6; Farrokh's last letter page in the citadel), ready for M7 and M8.
- **The ash ward and the fire-ward lining need an artifact core**, so cores have a use from chapter 6 on.
- **Summoning has a limit:** one binding, plus one for each binding sigil; the storm bird needs a sigil.
- **The HUD says "Found: …"** ("Gefunden: …") with the pickup sound, or "Empty" when a source held nothing. A scroll, crystal or relic you cannot use any more turns to coin.
- **The journal's Treasures page** lists relics, crystals, sigils, the lore pages read and the letter pages found.

Gates: coverage C 97.41%, Lua 98.10%; ASan 63/63; web builds; web-node WEBNODE; Playwright PLAYWRIGHT.
