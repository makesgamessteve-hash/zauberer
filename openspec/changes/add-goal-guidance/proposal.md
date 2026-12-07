## Why

After the prologue the player should always know what to do next, how far it is and in which direction (milestone M2 of `docs/design/story/02-implementation-plan.md`). Today the HUD shows only the beat's title, and rumours give an hour's walk to a compass point.

## What Changes

- New `story/goals.lua`: the narrative's state and the Ashen March as an ordered list of goals (id, text, place, position, kind main or side, chapter). The nearest main goal comes first, then the two nearest others. Side goals are March places not yet found within 4 km and a rival mage within 7 km.
- The HUD's objective card shows "Next: the herbalist's garden, 2.1 km to the north-west" and the next two goals; the compass marks the first goal.
- The journal lists the open goals with where they are, and the chapters done with the Circle members found.
- The world map names the March places known: the first hub from the start, the places found (within 100 m), and the Circle's sites the story points to. Found places are kept with the save.
- Rumours about the March give the distance in km (to half a km), the compass point and a landmark between (a river, a ridge or a lake). The wider world keeps vague directions.
- German for the new text.

## Capabilities

### Modified Capabilities

- `narrative-director`: the journal of goals (the next goals in order), rumours (exact in the March).
- `hud`: the goal line.
- `world-map`: the March on the map.

## Impact

- New: `assets/base/scripts/story/goals.lua`, `tests/lua/test_goals.lua`.
- Changed: `story/saga.lua` (found places, kept with the save), `story/narrative.lua` (rumour), `main.lua` (HUD objective, compass goal, journal, map), `locale/de/base.lua`, `tests/scenarios/march.lua`, `tests/scenarios/water.lua`.
