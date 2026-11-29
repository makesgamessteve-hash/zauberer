-- SPDX-License-Identifier: MIT
-- Rendered: blob shadows under a creature, the people and the low carpet,
-- none under the high carpet; four of five local lights kept.
-- spec: retro-rendering: Shadows on the ground
scenario { name = "light and shadow" }
local game = demo.game
local folk = require("people.folk")
game.hud = false
local c = game.carpet
local here = c.pos
for _ = 1, 900 do
  step(1)
  if sim.water_at(here).loaded and game.world_places.places.ready then break end
  sleep(5)
end
for _, id in ipairs(game.fauna.ids) do sim.remove_creature(id) end
demo.ecology.pause(game.ecology, true)
local function above(p, h)
  local q = world.move(p, 0, 0, 0)
  q.alt = math.max(world.ground_height(q), 0) + h
  return q
end
local spot = world.move(here, c.heading, 30, 0)
local back = { 14, 30 } -- (the camera's height and distance)
game.camera_override = function()
  local t = world.to_local(above(spot, 1))
  return { eye = { t[1], t[2] + back[1], t[3] + back[2] }, target = t, up = { 0, 1, 0 }, fov = 60, near = 0.5,
    far = 5000 }
end
step(120)
local function draws()
  step(2)
  return render.stats().model_draws
end
-- A creature: its eight parts and its shadow.
local before = draws()
local wolf = sim.spawn_creature("wolf", spot)
local with_wolf = draws()
expect_eq(with_wolf - before, 9, "eight parts and a shadow")
sim.remove_creature(wolf)
-- The carpet: a shadow when low, none when high (both in view).
back = { 30, 80 }
c.speed = 0
c.pos = above(spot, 3)
local low = draws()
c.pos = above(spot, 21)
local high = draws()
expect_eq(low - high, 1, "the low carpet casts a shadow, the high one none")
back = { 14, 30 }
-- People: shadows at their feet (counted by turning them off).
local P = game.world_places.places
local who
for _, plan in pairs(P.plans) do
  for _, p in ipairs(plan.people or {}) do
    if p.pos and not who then who = p end
  end
end
if who then
  c.pos = above(who.pos, 30)
  local with_people = draws()
  local keep = folk.SHADOWS
  folk.SHADOWS = 0
  local without = draws()
  folk.SHADOWS = keep
  expect(with_people - without >= 1, "people cast shadows: " .. (with_people - without))
end
-- Lights: four of five kept.
local five = {}
for i = 1, 5 do five[i] = { position = { i, 1, 0 }, radius = 6, color = { 1, 0.6, 0.3 } } end
expect_eq(render.set_lights(five), 4)
expect_eq(render.set_lights({}), 0)
