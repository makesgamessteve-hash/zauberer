-- SPDX-License-Identifier: MIT
-- Rendered: the Ashen's creatures stand on the ground and are seen. A hound,
-- a golem, an acolyte, a wraith and a raider on open grass before the camera,
-- then gone; the pixels where they stood must differ. Thirty of them about
-- the heir: only the nearest are drawn (rendered tests).
-- spec: art-generators: The Ashen's sprites
scenario { name = "ashen view" }
local game = demo.game
local enemies = require("life.enemies")
game.hud = false
render.daylight(false)
for _ = 1, 900 do
  step(1)
  local s = world.stream_stats()
  if s.queued == 0 and s.jobs == 0 and game.world_places.places.ready then break end
  sleep(5)
end
step(60)
for _, id in ipairs(game.fauna.ids) do sim.remove_creature(id) end
local plan
for _, p in pairs(game.world_places.places.plans) do plan = p end
-- Open grass beyond the village; the carpet waits behind the camera (they are drawn near the heir).
local spot = world.move(plan.settlement.pos, 0, 0, -(plan.radius + 25), 0)
spot.alt = world.height(spot)
game.carpet.pos = world.move(spot, 0, 0, -20, 3)
local E = game.enemies
local kinds = { "cinder_hound", "ash_golem", "ashen_acolyte", "smoke_wraith", "raider" }
local ids = {}
for i, sp in ipairs(kinds) do
  ids[i] = enemies.spawn(E, sp, world.move(spot, 0, (i - 3) * 2.2, 0, 0), 1)
end
game.camera_override = function()
  return { eye = world.to_local(world.move(spot, 0, 0, -9, 1.8)),
    target = world.to_local(world.move(spot, 0, 0, 0, 1.0)), up = { 0, 1, 0 }, fov = 60, near = 0.1, far = 3000 }
end
render.pin_time(1000)
local function sample()
  local size = render.capture("internal")
  local px = {}
  for y = size.height * 3 // 10, size.height * 8 // 10, 2 do
    for x = size.width * 2 // 10, size.width * 8 // 10, 2 do
      local r, g, b = render.pixel(x, y)
      px[#px + 1] = r * 65536 + g * 256 + b
    end
  end
  return px
end
step(3)
local with = sample()
for _, id in ipairs(ids) do enemies.remove(E, id) end
step(3)
local without = sample()
local changed = 0
for i = 1, #with do changed = changed + (with[i] ~= without[i] and 1 or 0) end
expect(changed > #with // 40, "the Ashen's creatures are seen (" .. changed .. " of " .. #with .. " pixels)")
-- Many about the heir: no more than DRAW drawn.
for k = 1, 30 do enemies.spawn(E, "cinder_hound", world.move(spot, k * 0.21, 5 + k, 0, 0), 1) end
expect_eq(enemies.draw(E, spot, render.sprite("sprites/ashen.lua"), 0), enemies.DRAW)
render.pin_time(nil)
