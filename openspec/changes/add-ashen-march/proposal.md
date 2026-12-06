# Proposal: The Ashen March

## Why

After the prologue the story sent the heirs across the planet. The Circle's remnants were placed about 60 km from Anarvan; Azhdar's first burning (the trail of ash) was 400 km or more away; the citadel circled its nexus 20 km out. A player flew for half an hour between goals, and the bot playtests of 2026-12-01 and 2026-12-02 could not reach the story's second goal in ten minutes.

The story redesign ([docs/design/story/01-story-redesign.md](../../../docs/design/story/01-story-redesign.md)) puts the whole story near Anarvan: never more than 7 km between goals, usually at most 4 km. This is milestone M1 of [the implementation plan](../../../docs/design/story/02-implementation-plan.md).

## What Changes

- **New capability `ashen-march`.** After the prologue the saga lays out the Ashen March from the seed and the land.
  - **Hubs.** Seven hubs, each 5–7 km on from the one before: the Refugee Camp, the Reed Hollow (the herbalist), the Crag Tower (the hermit), the Harbour (the navigator's widow), the Star-Grave (the astronomer), the Spire (the silent one) and the Storm's Edge.
  - **Choosing a hub.** Candidates lie on a ring of bearings and distances. They must be on land and turned away from the hubs before, and are scored by the land the chapter wants.
  - **Places.** Round each hub's centre, 0.6–3.5 km out: its safe place (a set piece), the Circle member's site, a dungeon entrance, a lore stone, a hamlet and the Ashen's outposts.
  - **Route.** A hub's goals follow one another at most 4 km apart. Its first goal is at most 7 km from the last goal of the hub before.
  - **Citadel.** The citadel's nexus is within 3 km of the Storm's Edge.
- **Into the world.** The places are added to the world's history as settlements and sites tagged `march:<hub>:<role>`. The places pipeline makes them as the heirs approach, as it does Anarvan.
  - Safe places are laid out from set-piece templates (data/march.lua) over the existing building kit.
  - Dungeon sites, the astronomer's grave, the silent one's ruin and the hermit's tower get dungeons with ids of their own. No existing dungeon's id changes meaning.
- **Narrative.** The Circle's remnants are anchored at their hubs, and rumours name the hub. Distances read "an hour's walk" and "a day's ride", not "1 hours' walk". `narrative.PREFER` and the planet-wide candidate search are gone. Reunions may be at a hub's safe place.
- **The trail of ash** is the burning of the first hub's hamlet, within 3.5 km of Anarvan (the first hub lies 5–5.5 km out), so it is at most 7 km from wherever the prologue ends, 3 km out of the valley.
- **Campaign.** Azhdar strikes the March's hamlets hub by hub, then the world beyond. Every third strike goes for a Circle member's Weave, in hub order. A campaign planned before the March is planned again round it. What the campaign burnt is put back on a loaded world.
- **Finale.** The citadel circles 3 km round the nexus by the Storm's Edge (`finale.DRIFT` 20 km → 3 km).
- **Old saves.** A save past the prologue without a March gets one at load. Beats done stay done. A remnant already met stays where it was met. Weaves already taken are not gone for again.
- **Rivals.** Story places are no rivals' sanctums. Lieutenants keep their homes among the world's own places.

## Impact

- **New:** `assets/base/scripts/story/march.lua`, `assets/base/data/march.lua`.
- **Changed:**
  - `story/saga.lua`, `story/narrative.lua`, `story/campaign.lua`, `story/finale.lua`, `story/rivals.lua`;
  - `places/setpieces.lua` (`template`), `places/places.lua`, `places/underground.lua` (`add_story_dungeons`);
  - the German locale.
- **Tests:**
  - `tests/lua/test_march.lua` (twenty homes; the two-minute rule; determinism);
  - `tests/scenarios/march.lua` (the March in the world, set pieces, dungeons, save, old save);
  - `tests/scenarios/story.lua` (anchoring and campaign in the March).
- **Bot:** the revenge bot is rerun and its flights logged.
