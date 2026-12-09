-- SPDX-License-Identifier: MIT
-- The Ashen's creatures in play (story redesign M3): cinder hounds, ash
-- golems, acolytes, smoke wraiths, blighted beasts and raiders. The creature
-- simulation moves them (they hunt the player whatever their hunger; throwers
-- and casters keep their distance; acolytes flee when hurt badly; wraiths
-- climb to the carpet); this module gives them what they are: how hard each
-- strikes and what a strike does (embers that set dry ground alight, a spell
-- of the acolyte's colour, a veil of smoke before the eyes), the golem that
-- regrows from ash until water is on it, the raider who yields, the colours
-- of magic each shrugs off or fears, and their strength by chapter.
local fauna = require("life.fauna")

local enemies = {}

enemies.FULL_AT = 6        -- the chapter at which they are at their strongest
enemies.STRONGEST = 2.5    -- their strength then (1 at chapter 1)
enemies.WET = 20           -- seconds a golem stays wet after water touched it
enemies.VEIL = 1.5         -- seconds a wraith's veil covers the eyes
enemies.EMBERS_EVERY = 2   -- seconds between the embers a running hound leaves
enemies.SPARED = 60        -- metres from a yielded raider at which the heir has spared him
enemies.FOE_RANGE = 40     -- metres within which the nearest foe is named on the HUD

-- How strong the Ashen's creatures are in a chapter (1 at chapter 1, rising
-- evenly to STRONGEST at FULL_AT and no further).
function enemies.strength(chapter)
  local c = math.max(1, math.min(chapter or 1, enemies.FULL_AT))
  return 1 + (enemies.STRONGEST - 1) * (c - 1) / (enemies.FULL_AT - 1)
end

-- A species' data if it is one of the Ashen's, else nil.
function enemies.kind(species)
  local s = fauna.species()[species]
  return s and s.ashen and s or nil
end

function enemies.new()
  return { list = {}, veil_until = 0, time = 0, spared = 0, news = {}, yielded = {} }
end

-- Puts one of the Ashen's creatures into the world at pos, as strong as the
-- chapter makes it; returns its id (nil when it cannot be).
function enemies.spawn(E, species, pos, chapter)
  assert(enemies.kind(species), "not one of the Ashen's creatures: " .. tostring(species))
  local id = sim.spawn_creature(species, pos)
  if not id or id == 0 then return nil end
  local strength = enemies.strength(chapter)
  sim.set_strength(id, strength)
  E.list[id] = { species = species, strength = strength, wet_until = 0, embers = 0, chapter = chapter or 1 }
  return id
end

-- Takes one out of the world (an outpost no longer near, a spared raider).
function enemies.remove(E, id)
  sim.remove_creature(id)
  E.list[id] = nil
end

-- How much of a colour's magic reaches it: 1 for most, less for what it
-- shrugs off, more for its weakness.
function enemies.factor(species, colour)
  local s = enemies.kind(species)
  return s and colour and 1 - ((s.colours or {})[colour] or 0) or 1
end

-- Magic of a colour struck it (effects call this): water wets a golem.
function enemies.struck(E, id, colour)
  local e = E and E.list[id]
  if e and colour == "water" then e.wet_until = E.time + enemies.WET end
end

local function say(E, text)
  E.news[#E.news + 1] = { text = text, until_time = E.time + 4 }
end

-- What a strike of one of them does to the player: { harm, amount, strike }
-- (nil for a creature not of the Ashen's).
function enemies.strike(E, ev)
  local s = enemies.kind(ev.species)
  if not s then return nil end
  local e = E.list[ev.id]
  local strength = e and e.strength or 1
  local harm = s.harm or { "impact", 5 }
  if s.strike == "veil" then E.veil_until = E.time + enemies.VEIL end
  return { harm = harm[1], amount = harm[2] * strength, strike = s.strike }
end

-- Whether a wraith's veil covers the eyes now (the HUD darkens the view).
function enemies.veiled(E)
  return E.time < E.veil_until
end

local function wet(E, e, c)
  if E.time < e.wet_until then return true end
  local w = sim.water_at(c.pos)
  return w.loaded and w.depth > 0.05 or (sim.weather().rain or 0) > 0.3
end

-- One tick: golems regrow while dry, running hounds leave embers, raiders
-- hurt badly yield (and leave once the heir has gone by, spared). Returns the
-- news lines of this tick.
function enemies.tick(E, dt, player_pos)
  E.time = E.time + dt
  local said = {}
  for id, e in pairs(E.list) do
    local c = sim.creature(id)
    local s = enemies.kind(e.species)
    if not c then
      E.list[id] = nil
    elseif c.alive then
      local full = s.health * e.strength
      if s.regrows and c.health < full and not wet(E, e, c) then
        sim.hurt(id, "magic", -s.regrows * e.strength * dt) -- (ash gathers to it again)
      end
      if s.strike == "embers" and c.action == "hunt" and c.speed > s.walk then
        e.embers = e.embers - dt
        if e.embers <= 0 then
          sim.ignite(c.pos, 1)
          e.embers = enemies.EMBERS_EVERY
        end
      end
      if s.yield_below and not c.yielded and c.health < s.yield_below * full then
        sim.yield_creature(id)
        e.yielded = true
        E.yielded = E.yielded or {}
        E.yielded[#E.yielded + 1] = { id = id, species = e.species, chapter = e.chapter } -- (he hands over his purse)
        said[#said + 1] = "The " .. s.name:lower() .. " throws down his weapons and kneels"
      elseif c.yielded and player_pos and world.distance(c.pos, player_pos) > enemies.SPARED then
        enemies.remove(E, id) -- (he goes, and may come back one day to trade)
        E.spared = E.spared + 1
        said[#said + 1] = "The spared raider goes his way"
      end
    end
  end
  for _, text in ipairs(said) do say(E, text) end
  local kept = {}
  for _, n in ipairs(E.news) do
    if n.until_time > E.time then kept[#kept + 1] = n end
  end
  E.news = kept
  return said
end

-- The HUD lines of news about them.
function enemies.hud_lines(E)
  local out = {}
  for _, n in ipairs(E.news) do out[#out + 1] = n.text end
  return out
end

-- The nearest of them within FOE_RANGE of pos, for the HUD's target line:
-- { id, name, health (0..1), weakness (once known: known(species) -> bool) }.
function enemies.foe(E, pos, known)
  local best, best_d
  for id in pairs(E.list) do
    local c = sim.creature(id)
    if c and c.alive and not c.yielded then
      local d = world.distance(c.pos, pos)
      if d < enemies.FOE_RANGE and (not best_d or d < best_d) then best, best_d = id, d end
    end
  end
  if not best then return nil end
  local e, c = E.list[best], sim.creature(best)
  local s = enemies.kind(e.species)
  return { id = best, name = s.name, health = c.health / (s.health * e.strength),
    weakness = known and known(e.species) and s.weakness or nil }
end

enemies.DRAW = 24          -- the most of them drawn at once (the nearest)
enemies.DRAW_RANGE = 250   -- metres within which they are drawn
enemies.SHADOW_RANGE = 60  -- metres within which they cast a blob shadow
enemies.ROW = { hound = 0, golem = 1, acolyte = 2, wraith = 3, raider = 4 }
enemies.KNEELING, enemies.HEAP = 5, 6

-- The frame of sprites/ashen for one of them (a kind's sprite row, or the
-- kneeling raider, or the heap of ash where one fell) facing heading
-- (radians) seen from the bearing to_eye, moving or not, at time t: row * 16
-- + direction * 2 + step, as people are (folk.frame).
function enemies.frame(row, heading, to_eye, moving, t)
  local rel = (to_eye - heading) % (2 * math.pi)
  local dir = math.floor(rel / (math.pi / 4) + 0.5) % 8
  local step = moving and (math.floor((t or 0) * 3) % 2) or 0
  return row * 16 + dir * 2 + step
end

local function bearing(from, to)
  local a, b = world.to_local(from), world.to_local(to)
  return math.atan(b[1] - a[1], -(b[3] - a[3]))
end

-- Draws the nearest DRAW of them that have a sprite (the blighted beasts are
-- drawn by the creature view, as the beasts they were); returns how many.
function enemies.draw(E, eye, sprite, time, shadow)
  local near = {}
  for id, e in pairs(E.list) do
    local s = enemies.kind(e.species)
    local c = s and s.sprite and sim.creature(id)
    if c then
      local d = world.distance(eye, c.pos)
      if d < enemies.DRAW_RANGE then near[#near + 1] = { d = d, c = c, s = s } end
    end
  end
  table.sort(near, function(a, b) return a.d < b.d end)
  local n = math.min(#near, enemies.DRAW)
  for i = 1, n do
    local c, s = near[i].c, near[i].s
    local row = (not c.alive and enemies.HEAP) or (c.yielded and enemies.KNEELING) or enemies.ROW[s.sprite] or 0
    local at = world.to_local(c.pos)
    render.draw_sprite(sprite, at, 1, enemies.frame(row, c.heading or 0, bearing(c.pos, eye), c.alive and c.speed > 0.2,
      time) + 0.5)
    if shadow and near[i].d < enemies.SHADOW_RANGE and c.alive and not s.flies then
      render.draw_model(shadow, { position = { at[1], at[2] + 0.04, at[3] }, scale = { 1, 1, 1 } })
    end
  end
  return n
end

-- What the save keeps: spared raiders (the creatures themselves are made
-- again by their outposts).
function enemies.snapshot(E)
  return { spared = E.spared }
end

function enemies.load(saved)
  local E = enemies.new()
  E.spared = type(saved) == "table" and tonumber(saved.spared) or 0
  return E
end

return enemies
