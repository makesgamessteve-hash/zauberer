-- SPDX-License-Identifier: MIT
-- The narrative director (concept 1.7): the story after the prologue as a
-- graph of beats (data/story.lua), anchored into the generated world.
-- The Circle's remnants are found in the Ashen March (story.march), each
-- in its own hub near Anarvan (the same seed gives the same story).
-- Rumours point to what comes next: in the March exactly (the distance
-- in km, the compass point and a landmark between), elsewhere vaguely.
-- Heirs who join later meet the others at a reunion in a settlement on the
-- way. The backstory is already in the history
-- (people.chronicle weaves it in at world creation).
local npcs = require("people.npcs")

local narrative = {}

narrative.VISIT = 60          -- metres from a site that count as being there

local data
function narrative.data()
  if not data then
    local text = assert(vfs.read("data/story.lua"))
    data = assert(load(text, "=data/story.lua", "t", {}))()
  end
  return data
end

function narrative.new(saved)
  saved = type(saved) == "table" and saved or {}
  local N = { done = saved.done or {}, sites = saved.sites or {}, weaves = saved.weaves or {},
    remnants = saved.remnants or {}, revealed = saved.revealed or {}, rivals_met = saved.rivals_met or 0,
    divined = saved.divined, ready = saved.ready, defeated = saved.defeated, ending = saved.ending,
    journal = saved.journal or {}, reunions = saved.reunions or {} }
  for _, w in ipairs(narrative.data().weaves) do
    N.weaves[w.id] = N.weaves[w.id] or w.holder or "hidden"
  end
  N.weaves.wandering = "heirs"
  return N
end

function narrative.snapshot(N)
  return { done = N.done, sites = N.sites, weaves = N.weaves, remnants = N.remnants, revealed = N.revealed,
    rivals_met = N.rivals_met, divined = N.divined, ready = N.ready, defeated = N.defeated, ending = N.ending,
    journal = N.journal, reunions = N.reunions }
end

-- Anchors the Circle's remnants in the March (M: story.march, installed):
-- each member at their hub's Circle site. A remnant not met yet that a save
-- from before the March placed elsewhere is found in the March now.
function narrative.anchor(N, M)
  for _, m in ipairs(narrative.data().circle) do
    local pl = require("story.march").place(M, "march:" .. m.id .. ":circle")
    if pl and not N.remnants[m.id] then
      local hub = require("story.march").hub(M, m.id)
      N.sites[m.id] = { id = pl.id, pos = world.move(pl.pos, 0, 0, 0, 0), name = pl.name, near = hub and hub.spec.name }
    end
  end
  return N.sites
end

-- The beats open now (their requirements done, they not).
function narrative.open(N)
  local out = {}
  for _, b in ipairs(narrative.data().beats) do
    local ready = not N.done[b.id]
    for _, r in ipairs(b.requires) do ready = ready and N.done[r] end
    if ready then out[#out + 1] = b end
  end
  return out
end

-- How many Weaves the heirs hold.
function narrative.held(N)
  local n = 0
  for _, holder in pairs(N.weaves) do if holder == "heirs" then n = n + 1 end end
  return n
end

-- Meeting a Circle member's remnant at their site: what they teach, the
-- next revelation, and their Weave (secured, or already taken by Azhdar).
-- ctx: { learn(discipline) }. Returns lines said.
function narrative.meet_remnant(N, id, ctx)
  local m
  for _, x in ipairs(narrative.data().circle) do if x.id == id then m = x end end
  if not m or N.remnants[id] then return {} end
  N.remnants[id] = true
  local lines = {}
  if m.remnant == "teacher" or m.remnant == "student" then
    if ctx.learn then ctx.learn(m.discipline) end
    lines[#lines + 1] = m.role .. " teaches you " .. m.discipline
  else
    lines[#lines + 1] = "At the " .. (m.remnant == "grave" and "grave" or "tower") .. " of " .. m.role
      .. " you learn what " .. m.discipline .. " they left"
  end
  local revs = narrative.data().revelations
  for i, r in ipairs(revs) do
    if not N.revealed[i] then
      N.revealed[i] = true
      lines[#lines + 1] = r
      N.journal[#N.journal + 1] = r
      break
    end
  end
  if N.weaves[m.weave] == "azhdar" then
    lines[#lines + 1] = "The Weave that was kept here is gone: Azhdar came first."
  elseif N.weaves[m.weave] ~= "heirs" then
    N.weaves[m.weave] = "heirs"
    lines[#lines + 1] = "You secure " .. narrative.weave_name(m.weave)
  end
  return lines
end

-- The next revelation not yet known (four lore pages read reveal one):
-- noted in the journal; returns its text, or nil when all are known.
function narrative.reveal(N)
  for i, r in ipairs(narrative.data().revelations) do
    if not N.revealed[i] then
      N.revealed[i] = true
      N.journal[#N.journal + 1] = r
      return r
    end
  end
  return nil
end

function narrative.weave_name(id)
  for _, w in ipairs(narrative.data().weaves) do if w.id == id then return w.name end end
  return id
end

function narrative.count(t)
  local n = 0
  for _ in pairs(t) do n = n + 1 end
  return n
end

-- Moves the story on from what the heirs did. ctx: { pos (an heir), trail
-- (the burnt place's position), rival_met, divined, ready, defeated,
-- ending, learn }. Returns the beats completed now and lines said.
function narrative.tick(N, ctx)
  local completed, said = {}, {}
  for key, site in pairs(N.sites) do -- reaching a remnant
    if ctx.pos and not N.remnants[key] and world.distance(ctx.pos, site.pos) < narrative.VISIT then
      for _, l in ipairs(narrative.meet_remnant(N, key, ctx)) do said[#said + 1] = l end
    end
  end
  if ctx.rival_met then N.rivals_met = N.rivals_met + 1 end
  for _, b in ipairs(narrative.open(N)) do
    local t, ok = b.trigger, false
    if t == "visit_ruin" then ok = ctx.trail and ctx.pos and world.distance(ctx.pos, ctx.trail) < 300
    elseif t == "remnants" then ok = narrative.count(N.remnants) >= b.need
    elseif t == "rival_met" then ok = N.rivals_met > 0
    elseif t == "revelations" then ok = narrative.count(N.revealed) >= b.need
    elseif t == "divined" then ok = ctx.divined and (narrative.held(N) >= b.weaves or ctx.deep_divination)
    elseif t == "ready" then ok = ctx.ready
    elseif t == "azhdar_defeated" then ok = ctx.defeated
    elseif t == "ending_chosen" then ok = ctx.ending ~= nil end
    if ok then
      N.done[b.id] = true
      completed[#completed + 1] = b.id
      said[#said + 1] = b.title
      if t == "divined" then N.divined = true end
      if t == "ending_chosen" then N.ending = ctx.ending end
    end
  end
  return completed, said
end

-- A rumour pointing to what comes next, from where someone stands.
function narrative.rumour(N, from)
  for _, m in ipairs(narrative.data().circle) do
    local site = N.sites[m.id]
    if site and not N.remnants[m.id] then
      local way = site.near and require("story.goals").directions(from, site.pos) or npcs.directions(from, site.pos)
      return string.format("They say %s lives near %s, %s.", m.role, site.near or site.name, way)
    end
  end
  return nil
end

-- An heir who joins after the prologue meets the others at a reunion: the
-- nearest settlement still standing (a hub's safe place in the March).
function narrative.reunion(N, db, heir, pos)
  local best, bd
  for _, st in ipairs(db.settlement) do
    local ok = not st.story or (type(st.story) == "string" and st.story:match("^march:.*:safe$") ~= nil)
    if not st.destroyed and not st.ruined and ok then
      local d = world.distance(pos, st.pos)
      if not bd or d < bd then best, bd = st, d end
    end
  end
  if best then N.reunions[tostring(heir)] = { at = best.id, name = best.name } end
  return best
end

return narrative
