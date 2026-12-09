-- SPDX-License-Identifier: MIT
-- The Ashen's outposts in the March (story redesign M3): each of the March's
-- outpost places is a burnt watchtower, an ash kiln or a raider camp (the
-- same for a seed), laid out as a small settlement without people. Its
-- garrison - hounds and acolytes, a golem, raiders, blighted beasts, wraiths
-- further on - comes when an heir comes near, as strong as the hub's chapter
-- makes it, and goes again when the heirs are far (the fallen stay fallen).
-- An outpost is cleared when none of its garrison stands and fights; that is
-- kept with the save. One not cleared raids its hub's safe place every few
-- days: when an heir is there, a party comes at it - a short fight, never a
-- loss of progress.
local march = require("story.march")
local enemies = require("life.enemies")
local rng = require("people.rng")

local outposts = {}

outposts.NEAR = 250        -- metres from an outpost at which its garrison comes
outposts.FAR = 600         -- metres beyond which a garrison not fighting goes again
outposts.SPREAD = 25       -- metres round the outpost its garrison stands
outposts.RAID_DAYS = 3     -- days between an uncleared outpost's raids
outposts.RAID_NEAR = 300   -- metres from the safe place within which an heir meets a raid
outposts.RAID_FROM = 120   -- metres from the safe place the raiders set out
outposts.RAID_TIME = 180   -- seconds a raiding party stays before it withdraws

-- The three kinds, the settlement each is laid out as, and their garrisons:
-- species and how many, then what joins from a chapter on.
outposts.KINDS = {
  watchtower = { settlement = "ash_watchtower", name = "burnt watchtower",
    garrison = { { "ashen_acolyte", 2 }, { "cinder_hound", 3 } }, later = { { 3, "smoke_wraith", 1 } } },
  kiln = { settlement = "ash_kiln", name = "ash kiln",
    garrison = { { "ash_golem", 1 }, { "cinder_hound", 2 } }, later = { { 4, "ash_golem", 1 } } },
  camp = { settlement = "raider_camp", name = "raider camp",
    garrison = { { "raider", 4 } }, later = { { 2, "blighted_wolf", 2 }, { 5, "raider", 2 } } },
}
outposts.ORDER = { "watchtower", "kiln", "camp" }
outposts.RAID = { "cinder_hound", 2 } -- (a raiding party: the fastest of them)

-- An outpost place's kind (by the place's tag: the same for a seed).
function outposts.kind_of(pl)
  local r = rng.new(0, pl.tag)
  return outposts.ORDER[r:int(1, #outposts.ORDER)]
end

-- The chapter of a hub (its place on the chain: the camp's is 1; the edge
-- counts as the last).
function outposts.chapter(M, hub_id)
  for i, h in ipairs(M.hubs) do
    if h.id == hub_id then return math.min(i, enemies.FULL_AT) end
  end
  return 1
end

-- What stands at an outpost in a chapter: a list of species, one per creature.
function outposts.garrison(kind, chapter)
  local K = outposts.KINDS[kind]
  local out = {}
  for _, g in ipairs(K.garrison) do
    for _ = 1, g[2] do out[#out + 1] = g[1] end
  end
  for _, l in ipairs(K.later or {}) do
    if chapter >= l[1] then
      for _ = 1, l[3] do out[#out + 1] = l[2] end
    end
  end
  return out
end

-- The outposts of a March: { tag, pos, hub, kind, chapter, name }.
function outposts.list(M)
  local out = {}
  for _, pl in ipairs(M.places) do
    if pl.role == "outpost" then
      local kind = outposts.kind_of(pl)
      out[#out + 1] = { tag = pl.tag, pos = pl.pos, hub = pl.hub, kind = kind, chapter = outposts.chapter(M, pl.hub),
        name = pl.name }
    end
  end
  return out
end

-- The state: what was cleared (tag -> true), when each raids next, and what
-- is in the world now (not kept: made again).
function outposts.new(saved)
  saved = type(saved) == "table" and saved or {}
  local O = { cleared = {}, next_raid = {}, garrison = {}, raid = nil, news = {}, fallen = {} }
  for tag, v in pairs(type(saved.cleared) == "table" and saved.cleared or {}) do
    if v == true and type(tag) == "string" then O.cleared[tag] = true end
  end
  for tag, t in pairs(type(saved.next_raid) == "table" and saved.next_raid or {}) do
    if type(tag) == "string" and tonumber(t) then O.next_raid[tag] = tonumber(t) end
  end
  return O
end

function outposts.snapshot(O)
  return { cleared = O.cleared, next_raid = O.next_raid }
end

local function spawn_group(E, species_list, centre, chapter, seed)
  local ids = {}
  for k, sp in ipairs(species_list) do
    local a = (seed + k * 2.39996) % (2 * math.pi) -- (round the centre, the golden angle apart)
    local at = world.move(centre, a, outposts.SPREAD * (0.4 + 0.6 * ((k * 0.618) % 1)), 0, 0)
    local id = enemies.spawn(E, sp, at, chapter)
    if id then ids[#ids + 1] = id end
  end
  return ids
end

-- Whether a group still has one standing and fighting.
local function standing(ids)
  for _, id in ipairs(ids) do
    local c = sim.creature(id)
    if c and c.alive and not c.yielded then return true end
  end
  return false
end

local function fighting(ids)
  for _, id in ipairs(ids) do
    local c = sim.creature(id)
    if c and c.alive and c.action == "hunt" then return true end
  end
  return false
end

local function nearest(heirs, pos)
  local d
  for _, h in ipairs(heirs) do
    local x = world.distance(h, pos)
    d = (not d or x < d) and x or d
  end
  return d or math.huge
end

-- One tick. ctx: M (the March), E (enemies), heirs (positions), now (game
-- seconds). Garrisons come and go; an outpost whose garrison is all down is
-- cleared; raids come. Returns the news of this tick: { text, tag }.
function outposts.tick(O, ctx)
  local said = {}
  local M, E, heirs, now = ctx.M, ctx.E, ctx.heirs or {}, ctx.now or 0
  if not M then return said end
  O.list = O.list or outposts.list(M)
  for i, op in ipairs(O.list) do
    local d = nearest(heirs, op.pos)
    local g = O.garrison[op.tag]
    if not O.cleared[op.tag] then
      if not g and d < outposts.NEAR then
        local left = outposts.garrison(op.kind, op.chapter)
        for _ = 1, math.min(O.fallen[op.tag] or 0, #left - 1) do table.remove(left, 1) end -- (the fallen stay fallen)
        g = { ids = spawn_group(E, left, op.pos, op.chapter, i) }
        O.garrison[op.tag] = g
      elseif g and not standing(g.ids) then
        O.cleared[op.tag] = true
        said[#said + 1] = { text = "The " .. outposts.KINDS[op.kind].name .. " is cleared", tag = op.tag }
      elseif g and d > outposts.FAR and not fighting(g.ids) then
        for _, id in ipairs(g.ids) do
          local c = sim.creature(id)
          if c and not c.alive then O.fallen[op.tag] = (O.fallen[op.tag] or 0) + 1 end
          enemies.remove(E, id)
        end
        O.garrison[op.tag] = nil
      end
      -- Raids on the hub's safe place.
      O.next_raid[op.tag] = O.next_raid[op.tag] or now + outposts.RAID_DAYS * 86400 * (1 + (i % 3) / 3)
      if not O.raid and now >= O.next_raid[op.tag] then
        O.next_raid[op.tag] = now + outposts.RAID_DAYS * 86400
        local safe = march.place(M, "march:" .. op.hub .. ":safe")
        if safe and nearest(heirs, safe.pos) < outposts.RAID_NEAR then
          local from = world.move(safe.pos, i * 1.7, outposts.RAID_FROM, 0, 0)
          local party = {}
          for _ = 1, outposts.RAID[2] do party[#party + 1] = outposts.RAID[1] end
          O.raid = { ids = spawn_group(E, party, from, op.chapter, i), until_time = now + outposts.RAID_TIME,
            tag = op.tag }
          said[#said + 1] = { text = "Hounds from the " .. outposts.KINDS[op.kind].name .. " come at the camp!",
            tag = op.tag }
        end
      end
    elseif g then -- (cleared: what is left of it - the yielded - stays until the heirs go)
      if d > outposts.FAR then
        for _, id in ipairs(g.ids) do
          if sim.creature(id) then enemies.remove(E, id) end
        end
        O.garrison[op.tag] = nil
      end
    end
  end
  if O.raid and (now > O.raid.until_time or not standing(O.raid.ids)) then
    local beaten = not standing(O.raid.ids)
    for _, id in ipairs(O.raid.ids) do
      if sim.creature(id) then enemies.remove(E, id) end
    end
    said[#said + 1] = { text = beaten and "The raid is beaten off" or "The raiders withdraw", tag = O.raid.tag }
    O.raid = nil
  end
  return said
end

outposts.CHEST = 8 -- metres from an outpost's centre its chest stands

-- Where an outpost's chest stands (on the ground beside it).
function outposts.chest_at(op)
  if not op.chest then
    local p = world.move(op.pos, 0.6, outposts.CHEST, 0, 0)
    p.alt = math.max(world.height(p), 0)
    op.chest = p
  end
  return op.chest
end

-- Whether an outpost was cleared.
function outposts.cleared(O, tag)
  return O.cleared[tag] == true
end

return outposts
