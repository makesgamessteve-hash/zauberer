-- SPDX-License-Identifier: MIT
-- What the heirs should do next (the story's goals): the narrative's state
-- and the Ashen March turned into an ordered list. Each goal has an id, a
-- text (what to do), a name (where), a position (or none, for a goal that
-- is not a place), a kind (main or side) and its chapter (the beat it
-- belongs to). The nearest main goal comes first, then the two nearest of
-- the others: what the HUD, the journal and the map show. Directions to a
-- place give the distance in km, the compass point and a landmark between
-- (a river, a lake, a ridge) where there is one.
local narrative = require("story.narrative")
local march = require("story.march")
local i18n = require("ui.i18n")

local goals = {}

goals.SHOWN = 3        -- goals shown at once
goals.VISIT = 100      -- metres from a March place that count as finding it
goals.SIDE = 4000      -- metres within which a March place not found is a side goal
goals.RIVAL = 7000     -- metres within which a rival's sanctum is a side goal
goals.SAMPLES = 12     -- points looked at between two places for a landmark
goals.RIDGE = 100      -- metres above both ends that make a ridge

goals.SIDE_TEXT = { safe = "Rest at a safe place", dungeon = "Find the sealed stair", lore = "Read the lore stone" }

local DIRS = { "north", "north-east", "east", "south-east", "south", "south-west", "west", "north-west" }

-- The compass point (one of eight) from a position to another, and the bearing.
function goals.bearing(from, to)
  local a, b = world.to_local(from), world.to_local(to)
  local bearing = math.atan(b[1] - a[1], -(b[3] - a[3])) % (2 * math.pi)
  return DIRS[math.floor(bearing / (math.pi / 4) + 0.5) % 8 + 1], bearing
end

-- A landmark between two places: "past the river", "past the lake",
-- "over the ridge", or nil.
function goals.landmark(from, to)
  local _, bearing = goals.bearing(from, to)
  local d = world.distance(from, to)
  local top = math.max(world.height(from), world.height(to)) + goals.RIDGE
  local river, lake, ridge = false, false, false
  for i = 1, goals.SAMPLES - 1 do
    local p = world.move(from, bearing, d * i / goals.SAMPLES, 0, 0)
    local kind, surface = world.water(p)
    local wet = kind ~= nil and surface ~= nil and surface > world.height(p) + 0.3
    if wet and kind == "river" then river = true
    elseif wet and kind == "lake" then lake = true
    elseif world.height(p) > top then ridge = true end
  end
  return river and "past the river" or ridge and "over the ridge" or lake and "past the lake" or nil
end

-- "2.5 km to the north-west" (to half a km; metres under 1 km).
function goals.distance_text(d, dir)
  if d < 950 then return string.format("%d m to the %s", math.floor(d / 50 + 0.5) * 50, dir) end
  local km = math.floor(d / 500 + 0.5) / 2
  return string.format(km % 1 == 0 and "%d km to the %s" or "%.1f km to the %s", km, dir)
end

-- Exact directions from a position to another: the distance, the compass
-- point and a landmark between, if any.
function goals.directions(from, to)
  local dir = goals.bearing(from, to)
  local d = world.distance(from, to)
  local text = goals.distance_text(d, dir)
  local mark = goals.landmark(from, to)
  if mark then text = text .. ", " .. mark end
  return text, dir, d
end

-- The March places found: within VISIT of pos (marks them in S.found,
-- tag -> true). Returns the places found now.
function goals.find(S, pos)
  S.found = S.found or {}
  local now = {}
  if not S.M or not pos then return now end
  for _, pl in ipairs(S.M.places) do
    if not S.found[pl.tag] and world.distance(pos, pl.pos) < goals.VISIT then
      S.found[pl.tag] = true
      now[#now + 1] = pl
    end
  end
  return now
end

-- The places the heirs know of: found ones, the first hub (the trail of
-- ash leads there) and the Circle's sites rumours point to.
function goals.known(S)
  local out = {}
  if not S.M then return out end
  local first = S.M.hubs[1] and S.M.hubs[1].id
  for _, pl in ipairs(S.M.places) do
    local told = pl.hub == first and (pl.role == "trail" or pl.role == "safe")
    if (S.found or {})[pl.tag] or told then
      local hub = march.hub(S.M, pl.hub)
      local same = pl.role == "dungeon" or pl.role == "lore" or pl.role == "outpost" -- (named alike in every hub)
      local name = same and hub and string.format("%s by %s", pl.name, hub.spec.name) or pl.name
      out[#out + 1] = { tag = pl.tag, name = name, pos = pl.pos, role = pl.role }
    end
  end
  for _, m in ipairs(narrative.data().circle) do
    local site = S.N.sites[m.id]
    if site and S.N.done.trail and not S.N.remnants[m.id] then
      out[#out + 1] = { tag = "circle:" .. m.id, name = site.name, pos = site.pos, role = "circle" }
    end
  end
  return out
end

local function add(list, id, text, name, pos, kind, chapter)
  list[#list + 1] = { id = id, text = text, name = name, pos = pos, kind = kind, chapter = chapter }
end

-- Every open goal (unordered), from the saga S (its narrative, March,
-- citadel seen, rivals, rivals met and history) and where the heir is.
local function open_goals(S, from)
  local N, list = S.N, {}
  if not N.done.trail then
    add(list, "trail", "Follow the trail of ash", "the trail of ash", S.trail, "main", "trail")
    return list
  end
  for _, m in ipairs(narrative.data().circle) do
    local site = N.sites[m.id]
    if site and not N.remnants[m.id] then
      add(list, "circle:" .. m.id, "Find " .. m.role, site.name, site.pos, "main", "circle")
    end
  end
  local edge = S.M and march.hub(S.M, "edge")
  local edge_pos = edge and edge.places[1] and edge.places[1].pos
  if N.done.truth and not N.done.divination then
    add(list, "divination", "Divine where the citadel drifts (a ritual)", nil, nil, "main", "divination")
  end
  if N.done.divination and not N.done.storm then
    add(list, "storm", "Make ready for the storm", "the Storm's Edge", edge_pos, "main", "storm")
  end
  if N.done.storm and not N.defeated then
    add(list, "duel", "Face Azhdar in his citadel", "the citadel", S.citadel, "main", "duel")
  end
  -- Side goals: March places not found near the heirs, a rival close by.
  if S.M and from then
    for _, pl in ipairs(S.M.places) do
      local text = goals.SIDE_TEXT[pl.role]
      if text and not (S.found or {})[pl.tag] and world.distance(from, pl.pos) < goals.SIDE then
        add(list, pl.tag, text, pl.name, pl.pos, "side", "march")
      end
    end
  end
  if S.R and S.db and from and not N.done.rivals then
    for _, m in ipairs(S.R.list) do
      local st = require("people.history").get(S.db, m.sanctum)
      if st and not (S.met or {})[m.id] and world.distance(from, st.pos) < goals.RIVAL then
        add(list, "rival:" .. m.id, "Meet a rival mage", m.name, st.pos, "side", "rivals")
      end
    end
  end
  return list
end

-- The goals in order: the nearest main goal first, then the others by
-- distance (goals without a place after those with one). Each gets dist
-- and dir from pos.
function goals.list(S, from)
  local list = open_goals(S, from)
  for _, g in ipairs(list) do
    if g.pos and from then g.dist, g.dir = world.distance(from, g.pos), goals.bearing(from, g.pos) end
  end
  local function before(a, b)
    if (a.dist ~= nil) ~= (b.dist ~= nil) then return a.dist ~= nil end
    if a.dist and a.dist ~= b.dist then return a.dist < b.dist end
    return a.id < b.id
  end
  table.sort(list, before)
  for i, g in ipairs(list) do
    if g.kind == "main" then
      table.remove(list, i)
      table.insert(list, 1, g)
      break
    end
  end
  return list
end

-- The goals shown (at most SHOWN).
function goals.shown(S, from)
  local out = {}
  for i, g in ipairs(goals.list(S, from)) do
    if i > goals.SHOWN then break end
    out[#out + 1] = g
  end
  return out
end

-- A goal's line: "Next: the herbalist's garden, 2.1 km to the north-west"
-- (a goal without a place: its text).
function goals.line(g, prefix)
  prefix = prefix or "Next"
  if not g.dist then return string.format(prefix .. ": %s", g.text) end
  if g.dist < 50 then return string.format(prefix .. ": %s, here", g.name) end
  local km = g.dist < 950 and string.format("%d m", math.floor(g.dist / 50 + 0.5) * 50)
    or string.format("%.1f km", g.dist / 1000)
  return string.format(prefix .. ": %s, %s to the %s", g.name, km, g.dir)
end

-- The journal's page of goals: the open ones (what and where), then the
-- chapters done with what was found in them.
function goals.journal(S, from)
  local out = { "Goals:" }
  for _, g in ipairs(goals.list(S, from)) do
    out[#out + 1] = { raw = "  " .. i18n.t(g.text) }
    if g.dist then out[#out + 1] = { raw = "    " .. i18n.t(goals.line(g, "At")) } end
  end
  local done = {}
  for _, b in ipairs(narrative.data().beats) do
    if S.N.done[b.id] then done[#done + 1] = b end
  end
  if #done > 0 then
    out[#out + 1] = "Chapters done:"
    for _, b in ipairs(done) do
      out[#out + 1] = { raw = "  " .. i18n.t(b.title) }
      if b.id == "circle" or b.id == "truth" then
        for _, m in ipairs(narrative.data().circle) do
          if S.N.remnants[m.id] then out[#out + 1] = { raw = "    " .. i18n.t("Found " .. m.role) } end
        end
      end
    end
  end
  return out
end

return goals
