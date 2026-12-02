# Proposal: Fix the blockers from the revenge playtest

## Why

Bot playtests (docs/playtests/2026-12-01-revenge-runs.md) stopped where a player could get stuck too:

1. The heir climbed out of the cellar into Farrokh's house, and the rug unrolled right there. Under the roof it hovered 2.6 m above their feet, beyond reach, and the story stopped. The rule said "once they are above the ground": the house's ground floor counted.
2. An unmanned carpet waits 2.5 m above the ground (its clearance). Reach was measured as a straight line, up included: standing 1.7 m from it, a heir was 3.02 m away and could not step on. A player would have to stand almost under it.

3. Foraging after the burning asks the heir to boil water. Around Anarvan in world 1 there is no river or lake within 3.5 km, only the sea, and the village's own water (the qanat outlet the heir filled the jar at that morning) gave nothing when gathered at. Nothing said where to go.

## What Changes

- The rug is unrolled once the heir is above the ground **and out of doors** (not inside a building's footprint).
- Stepping onto the carpet: within 3 m **along the ground**, with the carpet at most 3.5 m above the feet (its clearance and a metre to spare) and at most 1.5 m below them.

- At a settlement's well, cistern or qanat outlet, gathering draws four cups of fresh water.
- While foraging, until the water is boiled, the HUD names the qanat outlet.

## Impact

`assets/base/scripts/main.lua`, `assets/base/scripts/player/walker.lua`, `assets/base/scripts/places/places.lua` (`water_source`), `assets/base/scripts/life/harvest.lua` (`draw`), `assets/base/scripts/story/prologue.lua` (the goal). Tests: `tests/scenarios/slice_b.lua` (the rug stays rolled in the house; the HUD names the qanat outlet while foraging, and four cups are drawn there), `tests/scenarios/walking.lua` (reach along the ground).
