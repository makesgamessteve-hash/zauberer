-- SPDX-License-Identifier: MIT
-- The story's goals (story.goals) on a March laid out on the land: in
-- order (the nearest main goal first, at most three shown), with distances
-- and directions right; exact directions with a landmark between.
local march = require("story.march")
local narrative = require("story.narrative")
local goals = require("story.goals")

local T = march.terrain()
local home
do
  local r = 777
  while not home do
    r = (r * 1103515245 + 12345) % 2147483648
    local p = world.position(r % 6, (r // 7) % 12272, (r // 91) % 12272, 128, 128, 0)
    if world.height(p) > 3 and not T.water(p) then home = p end
  end
end
local M = march.build(5, home, T)
for _, pl in ipairs(M.places) do pl.name = pl.name or pl.tag end

local function saga_state()
  local S = { N = narrative.new(), M = M, trail = march.place(M, "march:camp:trail").pos, found = {} }
  narrative.anchor(S.N, M)
  return S
end

-- spec: narrative-director: The next goals
test.case("the trail of ash first, then the Circle, nearest first", function()
  local S = saga_state()
  local list = goals.list(S, home)
  test.expect_eq(#list, 1, "only the trail of ash before it is followed")
  test.expect_eq(list[1].id, "trail")
  test.expect(list[1].kind == "main" and list[1].chapter == "trail")
  test.expect(math.abs(list[1].dist - world.distance(home, S.trail)) < 1, "the distance to it")
  test.expect_eq(list[1].dir, (goals.bearing(home, S.trail)))
  S.N.done.trail = true
  local from = S.trail
  list = goals.list(S, from)
  local mains, nearest = 0, nil
  for _, g in ipairs(list) do
    if g.kind == "main" then
      mains = mains + 1
      nearest = (not nearest or g.dist < nearest) and g.dist or nearest
    end
  end
  test.expect_eq(mains, 5, "every remnant not met")
  test.expect(list[1].kind == "main" and list[1].dist == nearest, "the nearest main goal first")
  for i = 3, #list do
    test.expect(list[i].dist == nil or list[i - 1].dist == nil or list[i - 1].dist <= list[i].dist or i == 2,
      "the others by distance")
  end
  test.expect(#goals.shown(S, from) == goals.SHOWN, "three shown")
  local side = 0
  for _, g in ipairs(list) do if g.kind == "side" then side = side + 1 end end
  test.expect(side > 0, "March places near are side goals")
  -- A place found is no longer a goal.
  local safe = march.place(M, "march:camp:safe")
  goals.find(S, safe.pos)
  test.expect(S.found["march:camp:safe"], "found by coming to it")
  for _, g in ipairs(goals.list(S, from)) do test.expect(g.id ~= "march:camp:safe", "not a goal once found") end
end)

test.case("after the Circle: divination, then the storm at the Storm's Edge", function()
  local S = saga_state()
  for _, id in ipairs({ "trail", "circle", "truth" }) do S.N.done[id] = true end
  for _, m in ipairs(narrative.data().circle) do S.N.remnants[m.id] = true end
  S.found = {}
  for _, pl in ipairs(M.places) do S.found[pl.tag] = true end
  local list = goals.list(S, home)
  test.expect_eq(list[1].id, "divination")
  test.expect(list[1].pos == nil and goals.line(list[1]):find("ritual", 1, true), "a goal that is not a place")
  S.N.done.divination = true
  list = goals.list(S, home)
  test.expect_eq(list[1].id, "storm")
  test.expect(world.distance(list[1].pos, march.hub(M, "edge").places[1].pos) < 1, "at the Storm's Edge")
  S.N.done.storm, S.citadel = true, M.nexus
  test.expect_eq(goals.list(S, home)[1].id, "duel")
end)

test.case("the goal line and the journal", function()
  local g = { name = "the Reed Hollow", dist = 2140, dir = "north-west", text = "Find the old herbalist" }
  test.expect_eq(goals.line(g), "Next: the Reed Hollow, 2.1 km to the north-west")
  g.dist = 420
  test.expect_eq(goals.line(g, "Then"), "Then: the Reed Hollow, 400 m to the north-west")
  g.dist = 20
  test.expect_eq(goals.line(g), "Next: the Reed Hollow, here")
  test.expect_eq(goals.distance_text(2140, "north"), "2 km to the north")
  test.expect_eq(goals.distance_text(2400, "north"), "2.5 km to the north")
  test.expect_eq(goals.distance_text(730, "east"), "750 m to the east")
  local S = saga_state()
  S.N.done.trail = true
  S.N.remnants.herbalist = true
  local lines = goals.journal(S, home)
  test.expect_eq(lines[1], "Goals:")
  local text = {}
  for _, l in ipairs(lines) do text[#text + 1] = type(l) == "table" and l.raw or l end
  text = table.concat(text, "\n")
  test.expect(text:find("Find the hermit of the heights", 1, true), "an open goal")
  test.expect(text:find("Chapters done:", 1, true) and text:find("The trail of ash", 1, true), "a chapter done")
  S.N.done.circle = true
  text = {}
  for _, l in ipairs(goals.journal(S, home)) do text[#text + 1] = type(l) == "table" and l.raw or l end
  test.expect(table.concat(text, "\n"):find("Found the old herbalist", 1, true), "who was found in the Circle")
end)

test.case("a rival's sanctum near is a side goal until met", function()
  local S = saga_state()
  S.N.done.trail = true
  local near = world.move(home, 0, 3000, 0, 0)
  S.R = { list = { { id = "r1", name = "the Ember Witch", sanctum = "place:r1" } } }
  S.db = { by_id = { ["place:r1"] = { pos = near } } }
  local rival
  for _, g in ipairs(goals.list(S, home)) do rival = rival or (g.id == "rival:r1" and g) end
  test.expect(rival and rival.kind == "side" and rival.chapter == "rivals", "a rival near")
  S.met = { r1 = true }
  for _, g in ipairs(goals.list(S, home)) do test.expect(g.id ~= "rival:r1", "not once met") end
end)

-- spec: narrative-director: Exact rumours in the March
test.case("exact directions in the March", function()
  local S = saga_state()
  local site = S.N.sites.herbalist
  local r = narrative.rumour(S.N, home)
  test.expect(r:find("They say the old herbalist lives near ", 1, true) and r:find(" km to the ", 1, true), r)
  local text, dir, d = goals.directions(home, site.pos)
  test.expect(text:find(goals.distance_text(d, dir), 1, true) == 1, text)
  test.expect_eq(goals.landmark(home, world.move(home, 0, 1, 0, 0)), nil, "nothing between two steps")
end)

test.case("the goal line in German", function()
  local i18n = require("ui.i18n")
  i18n.set("de")
  local g = { name = "the Reed Hollow", dist = 2140, dir = "north-west" }
  local line = i18n.t(goals.line(g))
  local way = i18n.t(string.format("They say %s lives near %s, %s.", "the old herbalist", "the Reed Hollow",
    "2.5 km to the north-west, past the river"))
  i18n.set("en")
  test.expect(line:find("Als Nächstes: ", 1, true) and line:find("Nordwesten", 1, true), line)
  test.expect(way:find("2.5 km nach Nordwesten", 1, true) and way:find("hinter dem Fluss", 1, true), way)
end)

-- spec: hud: The goal line after the prologue
test.case("a goal coming nearer does not keep the HUD from calm", function()
  local hudui = require("ui.hud")
  local h = hudui.new()
  local src = { me = home, needs = {}, news = {}, objective = { id = "circle:herbalist", title = "Next: x, 2.1 km" } }
  hudui.gather(h, src, 0)
  for t = 1, hudui.CALM + 2 do
    src.objective = { id = "circle:herbalist", title = string.format("Next: x, %.1f km", 2.1 - t / 10) }
    hudui.gather(h, src, t)
  end
  test.expect(hudui.state(h).calm, "calm while the distance changes")
  src.objective = { id = "circle:hermit", title = "Next: y, 5.0 km" }
  hudui.gather(h, src, hudui.CALM + 3)
  test.expect(not hudui.state(h).calm, "a new goal is news")
end)
