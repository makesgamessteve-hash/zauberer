-- SPDX-License-Identifier: MIT
-- The Ashen March in the peopled world: after the prologue the saga lays
-- the March out near Anarvan and burns the first hub's hamlet (the trail
-- of ash, a short hop away); the hubs' places come to be as the heirs
-- approach, the safe places as their set pieces, with dungeons under the
-- dungeon sites; the March comes back the same with the save, and a save
-- from before the March gets one, keeping what was done.
scenario { name = "march" }
local places = demo.places
local saga = require("story.saga")
local march = require("story.march")
local narrative = require("story.narrative")
local campaign = require("story.campaign")
local underground = require("places.underground")
local history = require("people.history")
local game = demo.game
local goals = require("story.goals")
local P = game.world_places.places
for _ = 1, 600 do
  step(1)
  if P.ready then break end
end
local db = P.db
local home = history.get(db, db.story.anarvan).pos
local now = world.time().time
local base = #db.settlement

local function restore(S) -- (puts the world back for the cases after)
  for _, id in ipairs(S.C.struck) do
    local st = history.get(db, id)
    st.destroyed, st.ruined = nil, nil
  end
end

-- spec: ashen-march: The March in the world
-- spec: narrative-director: The saga in the game
local S = saga.begin(saga.new(), P, now)
do
  local M = S.M
  expect(M and #M.hubs == #march.data().hubs, "the March laid out")
  expect_eq(db.march_base, base, "the world's own places counted before the March's")
  local trail = march.place(M, "march:camp:trail")
  expect(trail.id and history.get(db, trail.id).destroyed, "the trail hamlet burnt")
  expect_eq(S.C.struck[1], trail.id, "the first burning")
  expect(world.distance(home, S.trail) <= 7000, "the trail of ash a short hop from Anarvan")
  for _, m in ipairs(narrative.data().circle) do
    local site = S.N.sites[m.id]
    expect(site and site.id == march.place(M, "march:" .. m.id .. ":circle").id, "remnant in the March: " .. m.id)
  end
  local r = narrative.rumour(S.N, home)
  expect(r and r:find("the Reed Hollow", 1, true), tostring(r))
  local finale = require("story.finale")
  expect(world.distance(S.nexus, march.hub(M, "edge").places[1].pos) + finale.DRIFT <= 7000,
    "the citadel drifts within reach of the Storm's Edge")
  local c = finale.citadel_at(S.nexus, now)
  expect(math.abs(world.distance(S.nexus, c) - finale.DRIFT) < 50, "about 3 km round its nexus")
  local done = saga.tick(S, { P = P, pos = S.trail, now = now, economy = game.world_places.folk.economy })
  expect(done[1] == "trail", "the trail followed")
end

-- spec: hud: The goal line after the prologue
-- spec: world-map: The first hub on the map
do
  S.N.done.trail = nil -- (as just after the prologue)
  local first = goals.shown(S, home)[1]
  expect(first and first.id == "trail" and first.dist <= 4000, "the HUD's goal: the trail of ash within 4 km")
  game.saga = S
  for _ = 1, 3 do step(1) end
  local st = game.hud_ui.state
  local title = st.objective and st.objective.title
  expect(title and title:find("^Next: the trail of ash, "), tostring(title))
  expect(st.compass and st.compass.marks, "the compass")
  local hub1 = false
  for _, p in ipairs(game.worldmap.places) do hub1 = hub1 or p.name == march.hub(S.M, "camp").spec.name end
  expect(hub1, "the first hub on the map")
  local journal = game.story_lines()
  expect(journal[1] == "Goals:", "the journal begins with the goals")
  -- With nothing left to go to, the HUD keeps to the story's own line.
  local found, remnants = S.found, S.N.remnants
  S.found, S.N.remnants, S.N.done.trail = {}, {}, true
  for _, pl in ipairs(S.M.places) do S.found[pl.tag] = true end
  for _, m in ipairs(require("story.narrative").data().circle) do S.N.remnants[m.id] = true end
  expect(#saga.goals(S, game.carpet.pos) == 0, "no goal with a place left")
  for _ = 1, 2 do step(1) end
  S.found, S.N.remnants = found, remnants
  game.saga = nil
  S.N.done.trail = true
end

-- spec: ashen-march: Places come to be as the heirs approach
do
  local safe = march.place(S.M, "march:camp:safe")
  local st = history.get(db, safe.id)
  expect(st.template == "refugee_camp" and st.type == "nomad_camp", "the camp's set piece")
  for _ = 1, 4 do places.tick(P, { safe.pos }) end
  local plan = P.plans[safe.id]
  expect(plan and plan.setpiece == "refugee_camp", "the camp laid out as its set piece")
  local kinds = {}
  for _, b in ipairs(plan.buildings) do kinds[b.type] = true end
  expect(kinds.tent and kinds.well and kinds.shrine and kinds.storehouse, "tents, a well, a shrine, a store")
  local herb = march.place(S.M, "march:herbalist:circle")
  for _ = 1, 30 do places.tick(P, { herb.pos }) end
  local hp = P.plans[herb.id]
  expect(hp and #hp.buildings > 0, "the herbalist's garden laid out")
  local stage = 0
  for _, b in ipairs(hp.buildings) do stage = math.max(stage, b.stage or 1) end
  expect(stage >= 2, "its buildings planned near the heir")
  local dg = march.place(S.M, "march:camp:dungeon")
  underground.tick(P.under, db, P.grid, { dg.pos })
  local g = P.under.dungeons["dungeon:march:camp:dungeon"]
  expect(g and g.kind == "hideout", "a hideout under the camp's dungeon site")
  local grave = march.place(S.M, "march:astronomer:circle")
  underground.tick(P.under, db, P.grid, { grave.pos })
  expect(P.under.dungeons["dungeon:march:astronomer:circle"], "a tomb under the astronomer's grave")
end

-- spec: ashen-march: The March kept with the save
do
  local count = #db.settlement
  local back = saga.begin(saga.new(saga.snapshot(S)), P, now)
  expect_eq(#db.settlement, count, "no place added twice")
  for i, p in ipairs(S.M.places) do
    expect_eq(back.M.places[i].id, p.id, "the same record: " .. p.tag)
  end
  expect(back.N.done.trail and #back.C.struck == #S.C.struck, "what was done stays done")
  restore(S)
end

-- spec: ashen-march: A save from before the March
do
  local old = { narrative = narrative.snapshot(narrative.new()), campaign = { targets = { { id = "settlement:1" } },
    next = now + campaign.INTERVAL, struck = {}, refugees = {}, blight = {}, taken = { "dawn" } } }
  old.narrative.sites = { hermit = { id = "settlement:1", pos = history.get(db, "settlement:1").pos, name = "far" },
    herbalist = { id = "settlement:2", pos = history.get(db, "settlement:2").pos, name = "met" } }
  old.narrative.remnants = { herbalist = true }
  local O = saga.begin(saga.new(old), P, now)
  expect(O.C.march, "the campaign planned again round the March")
  expect_eq(O.N.sites.hermit.id, march.place(O.M, "march:hermit:circle").id, "a remnant not met is in the March")
  expect_eq(O.N.sites.herbalist.name, "met", "a remnant met stays where it was met")
  expect_eq(O.C.struck[1], march.place(O.M, "march:camp:trail").id, "the trail of ash burns in the March")
  local astro = 0
  for _, t in ipairs(O.C.targets) do if t.circle == "astronomer" then astro = astro + 1 end end
  expect_eq(astro, 0, "a Weave already taken is not gone for again")
  restore(O)
end
