# Proposal: The rug unrolls out of doors

## Why

In a bot playtest (docs/playtests/2026-12-01-revenge-runs.md, run 1) the heir climbed out of the cellar into Farrokh's house, and the rug unrolled right there. Under the roof it hovered 2.6 m above the heir's feet, beyond the 3 m they can step on from. The heir could not get onto it, and the story stopped. The rule said "once they are above the ground": the house's ground floor counted.

## What Changes

- The rug is unrolled once the heir is above the ground **and out of doors** (not inside a building's footprint).

## Impact

`assets/base/scripts/main.lua`; `tests/scenarios/slice_b.lua` checks that the rug stays rolled in the house.
