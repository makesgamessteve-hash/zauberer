## Why

The Ashen March has places but nothing in it fights back (milestone M3 of `docs/design/story/02-implementation-plan.md`). The Ashen need creatures of their own that grow stronger chapter by chapter, outposts that hold them, and a reason to clear those outposts.

## What Changes

- Seven species of the Ashen as data: cinder hound, ash golem, ashen acolyte, smoke wraith, blighted wolf, blighted boar and raider. Each has a strike (what it does to the heir), the colours of magic it shrugs off or fears, and a weakness. They are never strewn about the land, only made by their outposts.
- The creature simulation learns hostility (they hunt the player whatever their hunger), ranged attackers that keep their distance, fleeing when badly hurt, fliers that climb to a carpet, strength by chapter (health and strikes ×1 at chapter 1, rising evenly to ×2.5 at chapter 6) and yielding (`sim.set_strength`, `sim.yield_creature`).
- New `life/enemies.lua`: their strikes and what those do (embers that light dry ground, a veil of smoke before the eyes, spells, thrown blades), golems that regrow from ash while dry, hounds that leave embers as they run, raiders that yield when badly hurt and are spared once left behind. The HUD names the nearest foe with its health, and its weakness once the Codex has studied it.
- New capability `ashen-outposts` (`story/outposts.lua`): each outpost place of the March is a burnt watchtower, an ash kiln or a raider camp, laid out as a small settlement without people. Its garrison comes when an heir comes near, as strong as the hub's chapter. It is cleared when none of the garrison stands, and that is kept with the save. An outpost not cleared raids its hub's safe place every three days.
- Codex pages for the Ashen's creatures: where they come from, and at Studied their weakness and what they shrug off.
- Generated sprites (`tools/gen/gen_ashen.py`, `sprites/ashen.*`): eight directions, two steps, a kneeling raider and an ash heap. At most 24 are drawn, the nearest first.
- German for the new text.
- What the fallen leave behind comes with treasure (M4).

## Capabilities

### New Capabilities

- `ashen-outposts`: three kinds of outpost, garrisons by chapter, cleared and kept so, raids on the safe place.

### Modified Capabilities

- `creatures`: the Ashen's creatures, stronger with the chapters, golems, hounds, acolytes and raiders; the creature budget with them.
- `damage-model`: what their strikes do; the colours they shrug off or fear.
- `codex`: weakness by study; the foe on the HUD.
- `art-generators`: the Ashen's sprites.

## Impact

- C: `src/sim/creatures.[ch]` (hostile, range, flee_below, reach_air, strength, yield), `src/script/script_creatures.c`, `src/app/creature_view.c` (species drawn apart).
- Lua: new `life/enemies.lua`, `story/outposts.lua`; changed `main.lua`, `ui/hud.lua`, `player/health.lua`, `magic/effects.lua`, `life/codex.lua`, `story/march.lua`.
- Data: `creatures.lua`, `settlement_types.lua`, `buildings.lua`, `march.lua`, `locale/de/base.lua`, `credits.lua`.
- Art: `tools/gen/gen_ashen.py`, `sprites/ashen.png`, `sprites/ashen.lua`.
- Saves: the save gains `enemies` (raiders spared) and `outposts` (cleared, next raids); older saves load with none cleared.
