## Why

The heirs fight the Ashen and clear their outposts, but nothing they win makes them stronger (milestone M4 of `docs/design/story/02-implementation-plan.md`). Every fight, chest and dungeon should give something that moves the heir towards the end.

## What Changes

- New capability `treasure` (`story/treasure.lua`, `data/loot.lua`, `data/lore_pages.lua`):
  - Loot tables by source: an outpost's chest, a dungeon's goal or side room, a lore stone, a lieutenant, the citadel, and each of the Ashen's creatures. Each table has entries with a weight and a count range, draws only from a chapter on, and a chapter's own items, given every time.
  - The same source and seed always give the same. A chest, goal or stone gives once, and that is kept with the save.
- What is found:
  - Coin and goods.
  - Reagents (cinder cores, blight samples), artifact cores and wraith silk, all into the pack.
  - Weave scrolls, which write a weave into the spellbook. Four new named weaves: Shield of Light, Chain Lightning, Tidal Wave and Fire Rain.
  - Mana crystals: +5 reservoir each, at most 20 in the game.
  - Binding sigils: one more being bound at once for each sigil; the storm bird needs one.
  - Relics: nine, one for each March dungeon and each lieutenant. Each has a power: reservoir, channel, or a ward against a harm.
  - Forty lore pages. Every four read reveal one of the story's revelations. Eight of them are Farrokh's letter, one a chapter. Some carry a flag the end will use, such as rain on the arena.
- Each chapter's trial needs are data (`needs`), and the chapter's sources give them.
- Outposts get a chest, guarded until the outpost is cleared and opened with "use". A dungeon's treasure comes from its loot table; the prologue's cellar keeps its own. A lore stone gives its pages when found. Beaten creatures leave their drops, and a raider who yields hands over his purse.
- A find is said on the HUD with a sound and noted in the journal. The journal has a Treasures section.
- The ash ward and the fire-ward lining need an artifact core.
- German for all the new text.

## Capabilities

### New Capabilities

- `treasure`: loot tables, what is found and what it does, chests and drops in the game, the journal's treasures.

### Modified Capabilities

- `caves-and-dungeons`: a dungeon's treasure from its loot table, once.
- `spellbook`: learning a weave from a scroll.
- `mana`: crystals raise the reservoir.
- `artificing`: artifact cores for the ash ward and the fire-ward lining.
- `summoning`: binding sigils.
- `lore`: lore pages that reveal.
- `harvest-and-cooking`: drops into the pack.

## Impact

- Lua:
  - New `story/treasure.lua`.
  - Changed `main.lua`, `story/outposts.lua` (the chest), `story/narrative.lua` (`reveal`), `life/enemies.lua` (chapter, purses), `magic/summoning.lua` (slots, sigils), `places/play.lua` (dungeon treasure), `ui/journal.lua` (extra lines).
- Data:
  - New `loot.lua` and `lore_pages.lua`.
  - Changed `items.lua` (cinder core, blight sample, artifact core, wraith silk), `weaves.lua` (four named weaves), `enchantments.lua` (cores), `summons.lua` (storm bird), `locale/de/base.lua`.
- Saves: a new `treasure` entry (opened, crystals, sigils, relics, pages, flags). Older saves load with nothing found.
