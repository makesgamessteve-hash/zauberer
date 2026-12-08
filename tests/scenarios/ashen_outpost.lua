-- SPDX-License-Identifier: MIT
-- The Ashen's creatures in the game (story redesign M3): a pack of cinder
-- hounds runs at the heir on foot; a golem regrows from ash while dry and not
-- once water is on it; an acolyte hurt badly flees; a raider hurt badly
-- kneels. Then an outpost of the March: its garrison comes as the heir comes
-- near, is cut down with bolts of fire and water (each struck with what it
-- fears most), the outpost is cleared, saved, and stays cleared once the game
-- is loaded again. (What the fallen leave behind comes with treasure, M4.)
-- spec: ashen-outposts: An outpost in the game
scenario { name = "ashen_outpost" }
local game = demo.game
local health = demo.health
local saga = require("story.saga")
local outposts = require("story.outposts")
local enemies = require("life.enemies")
local effects = require("magic.effects")
local P = game.world_places.places
for _ = 1, 900 do
  step(1)
  if P.ready and world.chunk_stage(game.carpet.pos) >= 2 and sim.water_at(game.carpet.pos).loaded then break end
  sleep(5)
end
expect(P.ready, "the peopled world")
game.save_name = "ashen"
sim.set_weather({ cloud = 0, rain = 0, snow = 0, storm = 0, wind_east = 0, wind_north = 0, temperature = 15 }, 1e6)
for _, id in ipairs(game.fauna.ids) do sim.remove_creature(id) end

-- On foot, and kept on its feet (the fights here are about the foes).
local function on_foot(pos)
  game.walker = demo.walker.new(pos, 0, { move = world.move, height = world.ground_height, water = world.water })
  game.walker.pos.alt = world.ground_height(game.walker.pos)
end
local function live(ticks)
  for _ = 1, ticks do
    health.heal(game.health, 1000)
    step(1)
  end
end
local function me() return game.walker.pos end
local function dist(id) return world.distance(sim.creature(id).pos, me()) end

-- A bolt of a colour at a creature, from a few metres off (as an heir aims one).
local fx = game.magic.caster.effects
local function bolt(colour, id, power)
  local c = sim.creature(id)
  if not (c and c.alive) then return end
  local from = world.move(c.pos, 0, 4, 0, 1.2)
  effects.apply(fx, { weave = { verb = "move", colors = { colour }, form = "line" }, power = power,
    extent = { radius = 1, duration = 1 } }, { origin = from, heading = math.pi, pitch = -math.atan(1.2, 4) })
end

local field = world.move(game.carpet.pos, 0, 0, 0, 0)
on_foot(field)
live(10)
local E = game.enemies

-- spec: creatures: The Ashen's creatures
-- A pack of hounds runs at the heir.
local pack = {}
for k = 1, 3 do pack[k] = enemies.spawn(E, "cinder_hound", world.move(field, 0.4 * k, 45, 0, 0), 1) end
local start = dist(pack[1])
live(60 * 2)
for _, id in ipairs(pack) do expect_eq(sim.creature(id).action, "hunt", "the pack hunts the heir") end
expect(dist(pack[1]) < start - 10, "and runs at the heir: " .. start .. " -> " .. dist(pack[1]))
local foe = enemies.foe(E, me(), function() return false end)
expect(foe and foe.name == "Cinder hound" and foe.weakness == nil, "the HUD names the nearest foe")
for _, id in ipairs(pack) do enemies.remove(E, id) end

-- spec: creatures: A golem regrows while dry
local golem = enemies.spawn(E, "ash_golem", world.move(field, 2, 30, 0, 0), 1)
sim.hurt(golem, "magic", 120)
local hurt = sim.creature(golem).health
live(60 * 3)
expect(sim.creature(golem).health > hurt + 5, "dry, it regrows: " .. hurt .. " -> " .. sim.creature(golem).health)
local struck
for _ = 1, 20 do
  local before = sim.creature(golem).health
  bolt("water", golem, 10)
  live(20)
  if sim.creature(golem).health < before then struck = true break end
end
expect(struck, "a bolt of water struck it")
expect(E.list[golem].wet_until > E.time, "and it is wet")
hurt = sim.creature(golem).health
live(60 * 3)
expect(sim.creature(golem).health <= hurt + 1e-6, "wet, it does not regrow")
enemies.remove(E, golem)

-- spec: creatures: An acolyte flees when hurt badly
local acolyte = enemies.spawn(E, "ashen_acolyte", world.move(field, 3, 25, 0, 0), 1)
live(60)
expect_eq(sim.creature(acolyte).action, "hunt")
sim.hurt(acolyte, "magic", sim.creature(acolyte).health * 0.8)
live(60)
expect_eq(sim.creature(acolyte).action, "flee", "hurt badly, it flees")
enemies.remove(E, acolyte)

-- spec: creatures: A raider yields
local raider = enemies.spawn(E, "raider", world.move(field, 4, 20, 0, 0), 1)
live(30)
sim.hurt(raider, "impact", sim.creature(raider).health * 0.8)
live(30)
expect(sim.creature(raider).yielded and sim.creature(raider).action == "yield", "the raider kneels")
enemies.remove(E, raider)

-- spec: ashen-outposts: Cleared and kept so
game.saga = saga.begin(saga.new(), P, world.time().time)
local op = outposts.list(game.saga.M)[1]
expect(op, "the March has an outpost")
local near = world.move(op.pos, 0, 40, 0, 0)
game.carpet.pos = world.move(near, 0, 0, 0, 30)
for _ = 1, 900 do
  step(1)
  if world.chunk_stage(near) >= 2 and sim.water_at(near).loaded then break end
  sleep(5)
end
on_foot(near)
live(10)
local g = game.outposts.garrison[op.tag]
expect(g and #g.ids == #outposts.garrison(op.kind, op.chapter), "the garrison came: " .. op.kind)
local cleared
for _ = 1, 400 do
  for _, id in ipairs(g.ids) do
    local c = sim.creature(id)
    if c and c.alive and not c.yielded then
      local colour = enemies.factor(c.species, "water") > enemies.factor(c.species, "fire") and "water" or "fire"
      bolt(colour, id, 20)
    end
  end
  live(15)
  for _, line in ipairs(game.pack.lines or {}) do
    if (type(line) == "table" and line.text or tostring(line)):find("is cleared", 1, true) then cleared = true end
  end
  if game.outposts.cleared[op.tag] then break end
end
expect(game.outposts.cleared[op.tag], "the " .. op.kind .. " is cleared")
live(10)
-- Saved, and loaded again: still cleared, and nothing comes back.
expect(game.save(), "saved")
expect(game.load_save("ashen"), "loaded")
for _ = 1, 600 do
  step(1)
  if P.ready and game.outposts then break end
end
expect(outposts.cleared(game.outposts, op.tag), "still cleared after the load")
step(60)
expect(game.outposts.garrison[op.tag] == nil, "and no garrison comes")
