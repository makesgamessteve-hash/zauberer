-- SPDX-License-Identifier: MIT
-- Reference stills of the game's look for the visual-style work
-- (docs/visual-style): the default world (Anarvan, where the story begins),
-- the same camera places, times and weather every run. Written into
-- ZB_GOLDEN_OUT as style_<name>.png. Run in a 1280x720 window:
--   SDL_VIDEO_DRIVER=offscreen ZB_WINDOW_SIZE=1280x720 ZB_GOLDEN_OUT=<dir> \
--     zauberer --assets assets --user-dir <empty dir> --scenario tools/design/style_baseline.lua
scenario { name = "style baseline" }
local game = demo.game
local places = demo.places
local camera = require("flight.camera")
local walker = require("player.walker")
local P = game.world_places.places

local function settle()
  for _ = 1, 900 do
    step(1)
    local s = world.stream_stats()
    if s.queued == 0 and s.jobs == 0 then return end
    sleep(5)
  end
end

local function ground(p, h)
  local q = world.move(p, 0, 0, 0, 0)
  q.alt = math.max(world.ground_height(q), 0) + (h or 0)
  return q
end

local function bearing(from, to)
  local a, b = world.to_local(from), world.to_local(to)
  return math.atan(b[1] - a[1], -(b[3] - a[3]))
end

local CLEAR = { wind_east = 1, wind_north = 0, cloud = 0.15, rain = 0, snow = 0, storm = 0 }
local c = game.carpet
local start = world.move(c.pos, 0, 0, 0, 0)
local x, y = world.to_cartesian(start)
local NOON = (math.pi - math.atan(y, x)) / (2 * math.pi) % 1 * 86400 + 86400
for _ = 1, 900 do
  step(1)
  if P.ready then break end
  sleep(5)
end
settle()
local anarvan = places.find(P, start, "Anarvan")
local plan = anarvan and places.plan(P, anarvan)

local function capture(name)
  game.hud = name == "flight_hud" or name == "book" -- (the scenes bare; the HUD and the book in their own stills)
  settle()
  step(30)
  render.match_golden("style_" .. name, "window")
  print("style frame " .. name)
end

-- From the rider's seat: a place, a heading, a height over the ground, a time, the weather, a pitch.
local function flight(name, at, h, alt, time, weather, pitch)
  game.walker = nil
  c.heading, c.speed = h, 0
  c.pos = ground(at, alt)
  world.set_time(time)
  sim.set_weather(weather or CLEAR)
  camera.reset(game.rider)
  game.rider.pitch = math.rad(-(pitch or 11))
  capture(name)
end

-- 1. Flight by day, out over the land from the start (the HUD as it is in play).
flight("flight_day", start, 0.6, 30, NOON + 2 * 3600)
-- 2. Towards Anarvan at dusk.
if plan then
  local from = world.move(anarvan.pos, 2.2, (plan.radius or 120) + 90, 0, 0)
  flight("village_dusk", from, bearing(from, anarvan.pos), 14, NOON + 5.6 * 3600, nil, 8)
end
-- 3. Night and 4. a storm over open land.
local open = world.move(start, 2, 700, 0, 0)
flight("night", open, 1.2, 25, NOON + 12 * 3600, nil, -4)
flight("storm", world.move(open, 2, 400, 0, 0), 2.4, 20, NOON + 1 * 3600,
  { wind_east = 8, wind_north = 3, cloud = 1, rain = 4, snow = 0, storm = 1 }, 6)
-- 4b. A grass fire at dusk, low over the steppe (its light on the ground).
do
  local at = world.move(start, 2, 500, 0, 0) -- (open grass steppe: fuel for a fire)
  local fire = world.move(at, 0.4, 30, 0, 0)
  local dry = { wind_east = 6, wind_north = 2, cloud = 0.1, rain = 0, snow = 0, storm = 0 }
  sim.set_weather(dry)
  c.pos = ground(at, 4) -- (the carpet there first: the fire's cells must be in the active tier)
  settle()
  sim.ignite(fire, 6)
  step(60 * 4)
  print("burning cells: " .. sim.fire_stats().burning)
  flight("fire_dusk", world.move(at, 0.4, 5, 0, 0), 0.4, 4, NOON + 6.2 * 3600, dry, 8)
end
-- 5. A person of Anarvan on the square, close, on foot (looking from the square's middle).
if plan and plan.people and #plan.people > 0 then
  world.set_time(math.floor(NOON / 86400) * 86400 + 10 * 3600)
  sim.set_weather(CLEAR)
  for _ = 1, 60 * 20 do step(1) end
  local who
  for _, p in ipairs(plan.people) do
    if p.pos and p.at == "plaza" and not who then who = p end
  end
  for _, p in ipairs(plan.people) do
    if p.pos and not who then who = p end
  end
  if who then
    c.pos = ground(anarvan.pos, 2.5)
    game.walker = walker.step_off(c, { move = world.move, height = world.ground_height, water = world.water })
    c.pos = ground(world.move(anarvan.pos, 0, 60, 0, 0), 2.5) -- (the carpet out of the picture)
    local w = game.walker
    w.pos = ground(anarvan.pos, 0) -- (the middle of the square, the villager brought before the heir)
    w.heading, w.pitch = 0.8, -0.08
    who.pos = ground(world.move(w.pos, w.heading, 3.0, 0, 0), 0)
    capture("character")
  end
end
-- 6. Inside a house of Anarvan (an interior), furnished, by day.
if plan then
  local house
  for _, b in ipairs(plan.buildings or {}) do
    if not house and b.household then house = b end
  end
  if house then
    places.realise(P, house, 3)
    local o, yaw = places.origin(P, house)
    c.pos = ground(world.move(o, 0, 0, 0, 0), 2.5)
    game.walker = walker.step_off(c, { move = world.move, height = world.ground_height, water = world.water })
    c.pos = ground(world.move(o, 0, 80, 0, 0), 2.5) -- (the carpet out of the picture)
    local w = game.walker
    w.pos = world.move(o, yaw + math.pi, 1.0, 0, 0)
    w.pos.alt = o.alt
    w.heading, w.pitch = yaw, -0.1
    world.set_time(math.floor(NOON / 86400) * 86400 + 11 * 3600)
    capture("interior")
  end
end
-- 7. The book (the menu) over flight.
game.walker = nil
game.tent = nil
flight("flight_hud", start, 2.0, 40, NOON + 1 * 3600)
input.inject("quit", 1, 1)
step(3)
capture("book")
input.inject("quit", 1, 1)
step(3)
