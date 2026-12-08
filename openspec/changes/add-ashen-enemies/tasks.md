## 1. Creatures

- [x] 1.1 C: hostile, ranged, fleeing when hurt, reaching the air, strength, yield; Lua bindings
- [x] 1.2 Species data for the seven Ashen creatures
- [x] 1.3 `life/enemies.lua`: strikes, colours, golem regrowth, hound embers, raiders yielding and spared, the HUD's foe

## 2. Outposts

- [x] 2.1 `story/outposts.lua`: kinds, garrisons by chapter, cleared and kept, raids
- [x] 2.2 Settlement types and buildings for the watchtower, kiln and camp; the March lays them out

## 3. Shown

- [x] 3.1 `tools/gen/gen_ashen.py` and the sprite sheet; drawn (at most 24, the nearest)
- [x] 3.2 HUD foe line and smoke veil; strike messages
- [x] 3.3 Codex pages; German

## 4. Checks

- [x] 4.1 C unit test (`test_creatures`: the Ashen's creatures); creature budget with hostile and ranged kinds
- [x] 4.2 `tests/lua/test_enemies.lua`, codex and German tests
- [x] 4.3 Scenario `ashen_outpost`; rendered `ashen_view`; sprite-sheet tool test
- [ ] 4.4 Fast gate; milestone gates; gh-pages
