# Tasks: add-ashen-march

## 1. The March

- [x] 1.1 `data/march.lua`: hubs, roles, Circle sites, spacing, set-piece templates
- [x] 1.2 `story/march.lua`: `build` (hub chain, places on the ring, route, nexus), `install` (history records, idempotent), `place`, `hub`, `next_goal`
- [x] 1.3 Dungeons under the March's sites with ids of their own (`underground.add_story_dungeons`)
- [x] 1.4 Set pieces for the safe places (`setpieces.template`)

## 2. The story in the March

- [x] 2.1 `narrative.anchor` from the March; rumours name the hub; reunions at safe places; `PREFER` removed
- [x] 2.2 `campaign.plan` round the March (hamlets hub by hub, Weaves in hub order); `campaign.reapply`
- [x] 2.3 `saga.begin` builds and installs the March, burns the trail hamlet, takes the nexus from the March
- [x] 2.4 `finale.DRIFT` 3 km; rivals spare story places
- [x] 2.5 Old saves: a March at load, met remnants and taken Weaves kept

## 3. Tests and checks

- [x] 3.1 `tests/lua/test_march.lua` over twenty homes (the two-minute rule, determinism)
- [x] 3.2 `tests/scenarios/march.lua`; `tests/scenarios/story.lua` updated
- [x] 3.3 German strings
- [x] 3.4 Fast gate; milestone gates (coverage, ASan, web, Playwright); gh-pages
- [x] 3.5 Revenge bot rerun: no flight over 7 km after the prologue; playtest log (docs/playtests/2026-12-06-march-runs.md)
