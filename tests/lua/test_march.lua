-- SPDX-License-Identifier: MIT
-- The Ashen March (story.march) on the land itself: from twenty homes on
-- land round the planet, hub follows hub 5-7 km apart, every place lies on
-- land within 3.5 km of its hub's centre, the trail of ash lies within
-- 3.5 km of Anarvan (out of the valley it is at most 7 km), the route's
-- goals follow one another at most 7 km apart and most at most 4 km, and
-- so do the key goals (the two-minute rule),
-- and the citadel's circle stays within reach of the Storm's Edge.
local march = require("story.march")

local T = march.terrain()
local homes = {}
do
  local r = 12345
  while #homes < 20 do
    r = (r * 1103515245 + 12345) % 2147483648
    local p = world.position(r % 6, (r // 7) % 12272, (r // 91) % 12272, 128, 128, 0)
    if world.height(p) > 3 and not T.water(p) then homes[#homes + 1] = p end
  end
end

-- spec: ashen-march: The two-minute rule
-- spec: ashen-march: Hubs near Anarvan
for n, home in ipairs(homes) do
  test.case("the March from home " .. n, function()
    local M = march.build(n, home, T)
    local D = march.data()
    test.expect_eq(#M.hubs, #D.hubs, "every hub laid out")
    local prev = home
    for _, h in ipairs(M.hubs) do
      local d = world.distance(prev, h.centre)
      test.expect(d >= 4999 and d <= 7001, h.id .. " is 5-7 km on: " .. d)
      for _, pl in ipairs(h.places) do
        test.expect(world.distance(pl.pos, h.centre) <= 3600, pl.tag .. " near its hub")
        test.expect(world.height(pl.pos) > 1.5 and not T.water(pl.pos), pl.tag .. " on land")
      end
      prev = h.centre
    end
    test.expect(world.distance(home, M.goals[1].pos) <= 3500, "the trail of ash in sight of Anarvan")
    local from, short = home, 0
    for _, g in ipairs(M.goals) do
      local d = world.distance(from, g.pos)
      test.expect(d <= 7000, g.tag .. " no more than 7 km on: " .. d)
      if d <= 4000 then short = short + 1 end
      from = g.pos
    end
    test.expect(short * 2 > #M.goals, "most goals at most 4 km on: " .. short .. " of " .. #M.goals)
    test.expect_eq(#M.keys, #D.hubs, "a key goal in every hub")
    from = home
    for _, g in ipairs(M.keys) do -- (the trail, the Circle's sites, the Storm's Edge: what the story asks today)
      test.expect(world.distance(from, g.pos) <= 7000, g.tag .. " no more than 7 km from the key goal before")
      from = g.pos
    end
    local edge = march.hub(M, "edge")
    test.expect(M.nexus ~= nil and M.drift == D.nexus.drift, "the citadel's nexus")
    local safe = edge.places[1].pos
    test.expect(world.distance(safe, M.nexus) + M.drift <= 7000, "the citadel within reach of the Storm's Edge")
  end)
end

-- spec: ashen-march: The same March from the same seed
test.case("the same seed gives the same March", function()
  local a, b = march.build(7, homes[3], T), march.build(7, homes[3], T)
  test.expect_eq(#a.places, #b.places)
  for i, p in ipairs(a.places) do
    test.expect_eq(p.tag, b.places[i].tag)
    test.expect(world.distance(p.pos, b.places[i].pos) < 0.01, p.tag)
  end
  test.expect_eq(march.next_goal(a, {}).tag, "march:camp:trail", "the trail of ash first")
  test.expect_eq(march.next_goal(a, { ["march:camp:trail"] = true }).tag, "march:camp:safe")
  local all = {}
  for _, g in ipairs(a.goals) do all[g.tag] = true end
  test.expect_eq(march.next_goal(a, all), nil, "nothing after the last goal")
end)
