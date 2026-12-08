-- SPDX-License-Identifier: MIT
-- The Ashen's creatures (life.enemies) and their outposts (story.outposts),
-- on a stand-in for the creature simulation: species data, strength by
-- chapter, the colours each shrugs off or fears, what their strikes do, golems
-- that regrow only while dry, hounds that leave embers, raiders that yield and
-- are spared; garrisons that come and go, outposts cleared and kept so, raids
-- on the safe place.
local fauna = require("life.fauna")
local enemies = require("life.enemies")
local outposts = require("story.outposts")
local march = require("story.march")

-- A stand-in for sim: creatures as plain tables the test can push about.
local function fake_sim()
  local real = sim
  local F = { list = {}, next = 1, ignited = 0, depth = 0, rain = 0 }
  local api = setmetatable({}, { __index = real })
  function api.spawn_creature(species, pos)
    local id = F.next
    F.next = id + 1
    local s = fauna.species()[species]
    F.list[id] = { id = id, species = species, pos = pos, alive = true, health = s.health, strength = 1,
      action = "wander", speed = 0, heading = 0 }
    return id
  end
  function api.set_strength(id, s)
    F.list[id].strength = s
    F.list[id].health = fauna.species()[F.list[id].species].health * s
    return true
  end
  function api.creature(id) return F.list[id] end
  function api.remove_creature(id) F.list[id] = nil end
  function api.hurt(id, _, amount)
    local c = F.list[id]
    local full = fauna.species()[c.species].health * c.strength
    c.health = math.min(full, c.health - amount)
    if c.health <= 0 then c.health, c.alive = 0, false end
    return c.alive
  end
  function api.ignite() F.ignited = F.ignited + 1 end
  function api.yield_creature(id, y) F.list[id].yielded = y ~= false or nil end
  function api.water_at() return { loaded = true, depth = F.depth } end
  function api.weather() return { rain = F.rain } end
  F.api, F.real = api, real
  return F
end

local function with_sim(fn)
  local F = fake_sim()
  rawset(_G, "sim", F.api)
  local ok, err = pcall(fn, F)
  rawset(_G, "sim", F.real)
  if not ok then error(err, 0) end
end

local here = world.position(0, 4000, 4000, 128, 128, 0)

-- spec: creatures: The Ashen's creatures
test.case("the Ashen's species are data: hostile, with a sprite, a strike and a weakness", function()
  local names = { "cinder_hound", "ash_golem", "ashen_acolyte", "smoke_wraith", "blighted_wolf", "blighted_boar",
    "raider" }
  for _, id in ipairs(names) do
    local s = enemies.kind(id)
    test.expect(s ~= nil, id .. " is one of the Ashen's")
    test.expect(s.hostile and s.harm and s.strike and s.weakness, id .. " is complete")
    test.expect_eq(s.density, 0, id .. " is never strewn about the land")
    test.expect(s.sprite or s.blight, id .. " is drawn")
  end
  test.expect(enemies.kind("wolf") == nil and enemies.kind("nothing") == nil)
  test.expect(enemies.kind("ashen_acolyte").range > 0 and enemies.kind("ashen_acolyte").flee_below > 0)
  test.expect(enemies.kind("smoke_wraith").reach_air and enemies.kind("smoke_wraith").flies)
  test.expect(enemies.kind("ash_golem").regrows > 0)
  test.expect(enemies.kind("raider").yield_below == 0.3)
end)

-- spec: creatures: Stronger with the chapters
test.case("strength rises with the chapter from 1 to 2.5 and no further", function()
  test.expect_eq(enemies.strength(1), 1)
  test.expect_eq(enemies.strength(6), 2.5)
  test.expect_eq(enemies.strength(9), 2.5)
  test.expect_eq(enemies.strength(nil), 1)
  test.expect(math.abs(enemies.strength(3) - 1.6) < 1e-9)
end)

-- spec: damage-model: Colours they shrug off or fear
test.case("magic reaches each by its colours: water hurts a hound more, fire less", function()
  test.expect(enemies.factor("cinder_hound", "water") > 1.5)
  test.expect(enemies.factor("cinder_hound", "fire") == 0)
  test.expect(enemies.factor("ashen_acolyte", "earth") > 1)
  test.expect(enemies.factor("blighted_wolf", "life") > 1.5)
  test.expect_eq(enemies.factor("cinder_hound", "mind"), 1)
  test.expect_eq(enemies.factor("wolf", "water"), 1)
  test.expect_eq(enemies.factor("cinder_hound", nil), 1)
end)

-- spec: damage-model: What their strikes do
test.case("a strike is as hard as the creature is strong; a wraith's veils the eyes", function()
  with_sim(function()
    local E = enemies.new()
    local id = enemies.spawn(E, "cinder_hound", here, 6)
    local hit = enemies.strike(E, { species = "cinder_hound", id = id })
    test.expect_eq(hit.harm, "heat")
    test.expect_eq(hit.amount, enemies.kind("cinder_hound").harm[2] * 2.5)
    test.expect_eq(hit.strike, "embers")
    test.expect(enemies.strike(E, { species = "wolf", id = 99 }) == nil, "not one of theirs")
    test.expect(not enemies.veiled(E))
    local veil = enemies.strike(E, { species = "smoke_wraith", id = 77 })
    test.expect_eq(veil.amount, enemies.kind("smoke_wraith").harm[2])
    test.expect(enemies.veiled(E), "the veil")
    enemies.tick(E, enemies.VEIL + 0.1, here)
    test.expect(not enemies.veiled(E), "lifts")
    test.expect_error(function() enemies.spawn(E, "wolf", here, 1) end)
  end)
end)

-- spec: creatures: A golem regrows while dry
test.case("a golem regrows from ash while dry, not while wet", function()
  with_sim(function(F)
    local E = enemies.new()
    local id = enemies.spawn(E, "ash_golem", here, 1)
    sim.hurt(id, "magic", 100)
    enemies.tick(E, 5, here)
    test.expect(F.list[id].health > 100, "dry: it regrew")
    local before = F.list[id].health
    enemies.struck(E, id, "water")
    enemies.struck(E, 999, "water") -- (not one of theirs: nothing)
    enemies.tick(E, 5, here)
    test.expect_eq(F.list[id].health, before, "wet: no")
    enemies.tick(E, enemies.WET, here)
    enemies.tick(E, 1, here)
    test.expect(F.list[id].health > before, "dried, it regrows again")
    before = F.list[id].health
    F.rain = 0.8
    enemies.tick(E, 5, here)
    test.expect_eq(F.list[id].health, before, "in the rain: no")
    F.rain, F.depth = 0, 0.5
    enemies.tick(E, 5, here)
    test.expect_eq(F.list[id].health, before, "standing in water: no")
  end)
end)

-- spec: creatures: Hounds that leave embers
test.case("a hound running at its prey leaves embers behind it every few seconds", function()
  with_sim(function(F)
    local E = enemies.new()
    local id = enemies.spawn(E, "cinder_hound", here, 1)
    enemies.tick(E, 3, here)
    test.expect_eq(F.ignited, 0, "walking: none")
    F.list[id].action, F.list[id].speed = "hunt", 9
    for _ = 1, 10 do enemies.tick(E, 1, here) end
    test.expect(F.ignited >= 4 and F.ignited <= 6, "running: every two seconds, " .. F.ignited)
    F.list[id] = nil
    enemies.tick(E, 1, here)
    test.expect(E.list[id] == nil, "gone from the world: forgotten")
  end)
end)

-- spec: creatures: A raider yields
test.case("a raider hurt badly yields, and once left behind is spared", function()
  with_sim(function(F)
    local E = enemies.new()
    local id = enemies.spawn(E, "raider", here, 1)
    sim.hurt(id, "impact", 40)
    test.expect_eq(#enemies.tick(E, 1, here), 0, "not yet")
    sim.hurt(id, "impact", 15)
    local said = enemies.tick(E, 1, here)
    test.expect(F.list[id].yielded, "yielded")
    test.expect(said[1]:find("kneels", 1, true) ~= nil)
    test.expect(enemies.hud_lines(E)[1] == said[1], "news")
    test.expect(enemies.foe(E, here, function() return true end) == nil, "no longer a foe")
    enemies.tick(E, 1, here)
    test.expect(F.list[id] ~= nil, "stays while the heir is near")
    said = enemies.tick(E, 1, world.move(here, 0, 200, 0, 0))
    test.expect(F.list[id] == nil and E.spared == 1, "spared")
    test.expect(said[1]:find("goes his way", 1, true) ~= nil)
    enemies.tick(E, 10, here)
    test.expect_eq(#enemies.hud_lines(E), 0, "the news fades")
    local E2 = enemies.load(enemies.snapshot(E))
    test.expect_eq(E2.spared, 1, "kept with the save")
    test.expect_eq(enemies.load(nil).spared, 0)
    test.expect_eq(enemies.load({ spared = "x" }).spared, 0)
  end)
end)

-- spec: codex: Weakness by study
test.case("the nearest foe is named on the HUD; its weakness once studied", function()
  with_sim(function(F)
    local E = enemies.new()
    test.expect(enemies.foe(E, here) == nil)
    local far = enemies.spawn(E, "ash_golem", world.move(here, 0, 30, 0, 0), 2)
    local near = enemies.spawn(E, "cinder_hound", world.move(here, 1, 10, 0, 0), 2)
    enemies.spawn(E, "raider", world.move(here, 2, 300, 0, 0), 2)
    local f = enemies.foe(E, here, function() return false end)
    test.expect_eq(f.id, near)
    test.expect_eq(f.name, "Cinder hound")
    test.expect_eq(f.health, 1)
    test.expect(f.weakness == nil, "not studied: unknown")
    f = enemies.foe(E, here, function(sp) return sp == "cinder_hound" end)
    test.expect_eq(f.weakness, "water")
    F.list[near].alive = false
    test.expect_eq(enemies.foe(E, here).id, far, "the dead are no foes")
  end)
end)

-- spec: art-generators: The Ashen's sprites
test.case("the nearest of them are drawn, at most DRAW, with the right row and facing", function()
  local sheet = load(assert(vfs.read("sprites/ashen.lua")), "=ashen", "t", {})()
  test.expect_eq(sheet.frames, 16 * #sheet.rows)
  for kind, row in pairs(enemies.ROW) do test.expect_eq(sheet.rows[row + 1], kind) end
  test.expect_eq(sheet.rows[enemies.KNEELING + 1], "raider_kneeling")
  test.expect_eq(sheet.rows[enemies.HEAP + 1], "heap")
  test.expect_eq(enemies.frame(1, 0, 0, false, 0), 16, "a golem facing the viewer")
  test.expect_eq(enemies.frame(0, 0, math.pi, false, 0), 8, "a hound facing away")
  test.expect_eq(enemies.frame(0, 0, 0, true, 0.4), 1, "and its step")
  with_sim(function(F)
    local E = enemies.new()
    for k = 1, 30 do enemies.spawn(E, "cinder_hound", world.move(here, k, 5 + k, 0, 0), 1) end
    local wolf = enemies.spawn(E, "blighted_wolf", world.move(here, 0, 3, 0, 0), 1)
    local dead = enemies.spawn(E, "raider", world.move(here, 0, 4, 0, 0), 1)
    F.list[dead].alive = false
    local yielded = enemies.spawn(E, "raider", world.move(here, 0, 4.5, 0, 0), 1)
    F.list[yielded].yielded = true
    local wraith = enemies.spawn(E, "smoke_wraith", world.move(here, 0, 5, 0, 0), 1)
    F.list[wraith].speed = 5
    local drawn, shadows = {}, 0
    local real = render
    rawset(_G, "render", setmetatable({
      draw_sprite = function(_, _, _, f) drawn[#drawn + 1] = math.floor(f) end,
      draw_model = function() shadows = shadows + 1 end,
    }, { __index = real }))
    local ok, n = pcall(enemies.draw, E, here, 1, 0, 2)
    rawset(_G, "render", real)
    test.expect(ok, tostring(n))
    test.expect_eq(n, enemies.DRAW, "no more than DRAW")
    test.expect_eq(#drawn, enemies.DRAW)
    test.expect(F.list[wolf] ~= nil, "the blighted wolf is the creature view's")
    test.expect_eq(drawn[1] // 16, enemies.HEAP, "the fallen raider: a heap")
    test.expect_eq(drawn[2] // 16, enemies.KNEELING, "the spared raider kneels")
    test.expect_eq(drawn[3] // 16, enemies.ROW.wraith)
    test.expect(shadows == enemies.DRAW - 2, "shadows under all but the heap and the wraith: " .. shadows)
  end)
end)

-- A March to set the outposts on (as the goals' tests lay one out).
local T = march.terrain()
local home
do
  local r = 4242
  while not home do
    r = (r * 1103515245 + 12345) % 2147483648
    local p = world.position(r % 6, (r // 7) % 12272, (r // 91) % 12272, 128, 128, 0)
    if world.height(p) > 3 and not T.water(p) then home = p end
  end
end
local M = march.build(11, home, T)
for _, pl in ipairs(M.places) do pl.name = pl.name or pl.tag end

-- spec: ashen-outposts: Three kinds of outpost
test.case("each outpost is a watchtower, a kiln or a camp, the same for a seed, garrisoned by chapter", function()
  local list = outposts.list(M)
  test.expect(#list >= 3, "the March has outposts: " .. #list)
  for _, op in ipairs(list) do
    test.expect(outposts.KINDS[op.kind] ~= nil)
    test.expect_eq(outposts.kind_of({ tag = op.tag }), op.kind, "the same again")
    test.expect(op.chapter >= 1 and op.chapter <= enemies.FULL_AT)
  end
  test.expect_eq(#outposts.garrison("watchtower", 1), 5)
  test.expect_eq(#outposts.garrison("watchtower", 3), 6)
  test.expect_eq(#outposts.garrison("kiln", 4), 4)
  test.expect_eq(#outposts.garrison("camp", 1), 4)
  test.expect_eq(#outposts.garrison("camp", 5), 8)
  test.expect_eq(outposts.chapter(M, M.hubs[1].id), 1)
  test.expect_eq(outposts.chapter(M, "nowhere"), 1)
  for _, kind in ipairs(outposts.ORDER) do
    for _, sp in ipairs(outposts.garrison(kind, 6)) do test.expect(enemies.kind(sp) ~= nil, sp) end
  end
end)

-- spec: ashen-outposts: Cleared and kept so
test.case("a garrison comes when an heir is near; all down, the outpost is cleared and stays so", function()
  with_sim(function(F)
    local E, O = enemies.new(), outposts.new()
    local op = outposts.list(M)[1]
    test.expect_eq(#outposts.tick(O, { M = M, E = E, heirs = { M.hubs[1].places[1].pos }, now = 0 }), 0)
    test.expect(O.garrison[op.tag] == nil or world.distance(M.hubs[1].places[1].pos, op.pos) < outposts.NEAR)
    O = outposts.new()
    outposts.tick(O, { M = M, E = E, heirs = { op.pos }, now = 0 })
    local g = O.garrison[op.tag]
    test.expect(g and #g.ids == #outposts.garrison(op.kind, op.chapter), "the garrison came")
    -- One falls, and the heir goes away: the garrison goes, the fallen stay fallen.
    F.list[g.ids[1]].alive = false
    outposts.tick(O, { M = M, E = E, heirs = { (world.move(op.pos, 0, 2000, 0, 0)) }, now = 1 })
    test.expect(O.garrison[op.tag] == nil and O.fallen[op.tag] == 1)
    outposts.tick(O, { M = M, E = E, heirs = { op.pos }, now = 2 })
    g = O.garrison[op.tag]
    test.expect_eq(#g.ids, #outposts.garrison(op.kind, op.chapter) - 1, "one fewer")
    for k, id in ipairs(g.ids) do
      if k == 1 then F.list[id].yielded = true else F.list[id].alive = false end
    end
    local said = outposts.tick(O, { M = M, E = E, heirs = { op.pos }, now = 3 })
    test.expect(outposts.cleared(O, op.tag), "cleared")
    test.expect(said[1].text:find("is cleared", 1, true) ~= nil and said[1].tag == op.tag)
    outposts.tick(O, { M = M, E = E, heirs = { (world.move(op.pos, 0, 2000, 0, 0)) }, now = 4 })
    test.expect(O.garrison[op.tag] == nil, "what was left of it goes")
    local again = outposts.new(outposts.snapshot(O))
    test.expect(outposts.cleared(again, op.tag), "kept with the save")
    outposts.tick(again, { M = M, E = E, heirs = { op.pos }, now = 5 })
    test.expect(again.garrison[op.tag] == nil, "and nothing comes again")
    local junk = outposts.new({ cleared = { [1] = true, x = "yes" }, next_raid = { a = "nope", b = 5 } })
    test.expect(next(junk.cleared) == nil and junk.next_raid.b == 5 and junk.next_raid.a == nil)
    test.expect_eq(#outposts.tick(outposts.new(), { E = E }), 0, "no March: nothing")
  end)
end)

-- spec: ashen-outposts: Raids on the safe place
test.case("an outpost not cleared raids its hub's safe place every few days", function()
  with_sim(function(F)
    local E, O = enemies.new(), outposts.new()
    local op = outposts.list(M)[1]
    local safe = march.place(M, "march:" .. op.hub .. ":safe").pos
    outposts.tick(O, { M = M, E = E, heirs = { safe }, now = 0 })
    local due = O.next_raid[op.tag]
    test.expect(due >= outposts.RAID_DAYS * 86400, "not at once")
    local said = outposts.tick(O, { M = M, E = E, heirs = { safe }, now = due + 1 })
    local text = said[#said] and said[#said].text or ""
    test.expect(O.raid ~= nil and text:find("come at the camp", 1, true) ~= nil, "a raid: " .. text)
    test.expect_eq(#O.raid.ids, outposts.RAID[2])
    test.expect(O.next_raid[op.tag] > due + 1, "the next some days on")
    for _, id in ipairs(O.raid.ids) do F.list[id].alive = false end
    said = outposts.tick(O, { M = M, E = E, heirs = { safe }, now = due + 2 })
    test.expect(O.raid == nil and said[#said].text == "The raid is beaten off")
    -- The next one, left alone, withdraws in time.
    local next_due = O.next_raid[op.tag]
    outposts.tick(O, { M = M, E = E, heirs = { safe }, now = next_due + 1 })
    test.expect(O.raid ~= nil)
    said = outposts.tick(O, { M = M, E = E, heirs = { safe }, now = next_due + 2 + outposts.RAID_TIME })
    test.expect(O.raid == nil and said[#said].text == "The raiders withdraw")
    -- Nobody at the safe place: no raid, only the next date.
    local later = O.next_raid[op.tag]
    outposts.tick(O, { M = M, E = E, heirs = { (world.move(safe, 0, 5000, 0, 0)) }, now = later + 1 })
    test.expect(O.raid == nil and O.next_raid[op.tag] > later)
  end)
end)
