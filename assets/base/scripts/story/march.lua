-- SPDX-License-Identifier: MIT
-- The Ashen March (story redesign, M1): the story after the prologue is
-- played in a chain of hubs near Anarvan, never across the planet. Each hub
-- lies 5-7 km on from the one before (searched on a ring of bearings and
-- distances, on land, scored by the land its chapter wants, turning away
-- from the hubs before); round its centre its places lie 0.6-3.5 km out:
-- the safe place, the Circle member's site, a dungeon, a lore stone, a
-- hamlet and the Ashen's outposts. The places of a hub's route are story
-- goals in order, each at most 4 km from the one before, and no goal is
-- more than 7 km from the last (the two-minute rule). The last hub, the
-- Storm's Edge, has the nexus the citadel drifts round within reach. The
-- plan depends only on the seed and the land, so it is built again the
-- same whenever a game is loaded; march.install adds its places to the
-- world's history, where the places pipeline makes them as for Anarvan.
local rng = require("people.rng")

local march = {}

local data
function march.data()
  if not data then
    local text = assert(vfs.read("data/march.lua"))
    data = assert(load(text, "=data/march.lua", "t", {}))()
  end
  return data
end

-- The land the March is laid on: { height(pos), water(pos) (true where
-- there is water standing), class(pos) (the land cell's class, or nil),
-- ley(pos) (as mana.ley, or nil) }.
function march.terrain(grid)
  local land = grid and require("people.land")
  return {
    height = world.height,
    water = function(pos)
      local kind, surface = world.water(pos)
      return kind ~= nil and surface ~= nil and surface > world.height(pos) + 0.3
    end,
    class = land and function(pos)
      local c = land.cell_at(grid, pos)
      return c and c.class
    end or nil,
    ley = mana and mana.ley or nil,
  }
end

-- The heading from one place to another (0 north, east a quarter turn).
function march.bearing(from, to)
  local a, b = world.to_local(from), world.to_local(to)
  return math.atan(b[1] - a[1], -(b[3] - a[3])) % (2 * math.pi)
end

local function dry(T, p)
  return T.height(p) > 1.5 and not T.water(p)
end

-- Rise over run at a place (the steepest of four 25 m steps).
local function slope(T, p)
  local h, worst = T.height(p), 0
  for k = 0, 3 do
    local q = world.move(p, k * math.pi / 2, 25, 0, 0)
    worst = math.max(worst, math.abs(T.height(q) - h) / 25)
  end
  return worst
end

-- How well a place suits what a hub or role prefers (higher is better).
local function suits(T, p, prefer)
  local score = 0
  for _, want in ipairs(prefer or {}) do
    if want == "high" then
      score = score + math.min(1.5, T.height(p) / 600)
    elseif want == "low" then
      score = score + math.max(0, 1 - T.height(p) / 300)
    elseif want == "wet" or want == "coast" then
      local near = 0
      for k = 0, 7 do
        if T.water(world.move(p, k * math.pi / 4, want == "coast" and 350 or 700, 0, 0)) then near = near + 1 end
      end
      score = score + math.min(near, 3) / 2
      local cls = T.class and T.class(p)
      if want == "wet" and (cls == "swamp" or cls == "forest") then score = score + 0.5 end
    elseif want == "open" then
      score = score + math.max(0, 1 - slope(T, p) * 6)
    elseif want == "rough" then
      local h, rough = T.height(p), 0
      for k = 0, 3 do rough = rough + math.abs(T.height(world.move(p, k * math.pi / 2, 200, 0, 0)) - h) end
      score = score + math.min(1.5, rough / 200)
    end
  end
  return score
end

-- The share of a hub's ring that is dry land.
local function land_share(T, c)
  local n, dryn = 0, 0
  for k = 0, 7 do
    for _, r in ipairs({ 900, 2000, 3200 }) do
      n = n + 1
      if dry(T, world.move(c, k * math.pi / 4 + r / 5000, r, 0, 0)) then dryn = dryn + 1 end
    end
  end
  return dryn / n
end

-- The centre of the next hub: from the hub before (prev) on a ring of
-- bearings and distances; last: the last goal reached so far; earlier:
-- the centres before. relax: 0 (strict) .. 3 (anything on land).
local function next_centre(T, seed, hub, prev, last, earlier, relax, key)
  local D = march.data()
  local best, bs
  local bearings = relax >= 1 and 32 or D.spacing.bearings
  local dists = hub.distances or D.spacing.distances
  if relax >= 2 then dists = { 4000, 5000, 6000, 7000, 8000 } end
  local s = rng.new(seed, "march", hub.id, relax)
  local turn = s:float()
  for i = 0, bearings - 1 do
    for _, d in ipairs(dists) do
      local a = (i + turn) / bearings * 2 * math.pi
      local jitter = s:float()
      local c = world.move(prev, a, d, 0, 0)
      local ok = dry(T, c) and world.distance(c, last) - D.ring.entry <= D.limits.leg
        and (relax >= 2 or world.distance(c, key) <= D.limits.leg + D.limits.key_reach)
      local spread = math.huge
      for _, e in ipairs(earlier) do spread = math.min(spread, world.distance(c, e)) end
      if relax < 3 and spread < (relax >= 2 and 3000 or D.spacing.apart) then ok = false end
      if ok then
        local share = land_share(T, c)
        if relax < 2 and share < 0.6 then ok = false end
        if ok then
          local score = share * 3 + suits(T, c, hub.prefer) + math.min(spread, 15000) / 5000
            + jitter * 0.3
          if not bs or score > bs then best, bs = c, score end
        end
      end
    end
  end
  return best
end

-- A place for a role round a hub centre. from: the goal before (or nil for
-- places off the route); hop: how far from it at most; placed: places so far;
-- key: the key goal before (a hub's own key goal is at most 7 km from it).
local function place_for(T, seed, hub, centre, role, from, hop, placed, prefer, key)
  local D = march.data()
  local R = D.roles[role] or {}
  local want = R.radius or 2000
  for relax = 0, 3 do
    local best, bs
    local s = rng.new(seed, "march", hub.id, role, #placed, relax)
    local turn = s:float()
    local grid = role == "trail" and D.first or D.ring -- (the trail of ash: a finer search)
    for i = 0, grid.bearings - 1 do
      for _, r in ipairs(grid.radii) do
        local a = (i + turn) / grid.bearings * 2 * math.pi
        local jitter = s:float()
        local p = world.move(centre, a, r, 0, 0)
        local ok = not (from and world.distance(from, p) > (relax >= 1 and D.limits.leg or hop))
          and not (key and relax < 3 and world.distance(key, p) > D.limits.leg)
        for _, q in ipairs(placed) do
          if ok and world.distance(p, q.pos) < (relax >= 3 and 150 or D.limits.gap) then ok = false end
        end
        ok = ok and dry(T, p) and (relax >= 2 or slope(T, p) <= D.steep)
        if ok then
          local score = suits(T, p, prefer or R.prefer) - math.abs(r - want) / 1500
            + jitter * 0.25
          if from then score = score - world.distance(from, p) / 4000 end
          if not bs or score > bs then best, bs = p, score end
        end
      end
    end
    if best then return best, relax end
  end
  return world.move(centre, 0, 0, 0, 0), 4 -- (nowhere dry: the centre itself)
end

-- Where the citadel's nexus is: the network's own nexus if it lies near the
-- Storm's Edge, else the point nearest a ley line round it.
local function find_nexus(T, edge, safe)
  local D = march.data()
  if T.ley then
    local s = T.ley(safe)
    if s.nexus and world.distance(s.nexus, safe) <= D.nexus.within then
      local n = world.move(s.nexus, 0, 0, 0, 0)
      n.alt = 0
      return n, "nexus"
    end
    local best, bd
    for k = 0, 11 do
      for _, r in ipairs({ 0, 1000, 2000, D.nexus.within }) do
        local p = world.move(safe, k * math.pi / 6, r, 0, 0)
        local ld = T.ley(p).line_distance
        if not bd or ld < bd then best, bd = p, ld end
        if r == 0 then break end
      end
    end
    best.alt = 0
    return best, "ley point"
  end
  local n = world.move(edge.centre, 0, 0, 0, 0)
  n.alt = 0
  return n, "hub"
end

-- Builds the March from the seed and Anarvan's position (home). T: the
-- land (march.terrain). Returns { hubs = { { id, centre, places, ... } },
-- goals = the route's places in order, nexus, drift }.
function march.build(seed, home, T)
  local D = march.data()
  T = T or march.terrain()
  local M = { seed = seed, home = world.move(home, 0, 0, 0, 0), hubs = {}, goals = {}, places = {} }
  local prev, last, earlier, key = home, home, { home }, home
  M.keys = {}
  for _, spec in ipairs(D.hubs) do
    local centre, relax
    for r = 0, 3 do
      centre = next_centre(T, seed, spec, prev, last, earlier, r, key)
      if centre then relax = r break end
    end
    centre = centre or world.move(prev, rng.float(seed, "march", spec.id) * 2 * math.pi, 6000, 0, 0)
    local hub = { id = spec.id, spec = spec, centre = centre, places = {}, relax = relax or 4 }
    local placed = {}
    local from = last
    for k, role in ipairs(spec.route) do
      local prefer = role == "circle" and D.circle[spec.circle].prefer or nil
      local k_at = role == spec.key and key or nil
      local p, how
      if k == 1 and #M.goals == 0 then -- the first goal of all, in sight of Anarvan
        p, how = place_for(T, seed, spec, centre, role, from, D.limits.first, placed, prefer, k_at)
      elseif k == 1 then -- entered from the side of the hub before
        p, how = place_for(T, seed, spec, world.move(centre, march.bearing(centre, from), D.ring.entry, 0, 0), role,
          from, D.limits.leg, placed, prefer, k_at)
      else
        p, how = place_for(T, seed, spec, centre, role, from, D.limits.hop, placed, prefer, k_at)
      end
      p.alt = math.max(T.height(p), 0)
      local pl = { role = role, hub = spec.id, pos = p, goal = true, relax = how,
        tag = "march:" .. spec.id .. ":" .. role }
      placed[#placed + 1] = pl
      hub.places[#hub.places + 1] = pl
      M.goals[#M.goals + 1] = pl
      if role == spec.key then
        pl.key, key = true, p
        M.keys[#M.keys + 1] = pl
      end
      from = p
    end
    for k, role in ipairs(spec.extra or {}) do
      local p, how = place_for(T, seed, spec, centre, role, nil, nil, placed)
      p.alt = math.max(T.height(p), 0)
      local tag = "march:" .. spec.id .. ":" .. role .. (role == "outpost" and k or "")
      local pl = { role = role, hub = spec.id, pos = p, relax = how, tag = tag }
      placed[#placed + 1] = pl
      hub.places[#hub.places + 1] = pl
    end
    for _, pl in ipairs(hub.places) do M.places[#M.places + 1] = pl end
    if spec.edge then
      M.nexus, M.nexus_kind = find_nexus(T, hub, hub.places[1].pos)
      M.drift = D.nexus.drift
    end
    M.hubs[#M.hubs + 1] = hub
    prev, last = centre, from
    earlier[#earlier + 1] = centre
  end
  return M
end

-- A hub of the March by id, and a place by its tag.
function march.hub(M, id)
  for _, h in ipairs(M.hubs) do if h.id == id then return h end end
end

function march.place(M, tag)
  for _, p in ipairs(M.places) do if p.tag == tag then return p end end
end

-- The name a place is known by.
local function name_of(db, rec_culture, pl)
  local D = march.data()
  for _, h in ipairs(D.hubs) do
    if h.id == pl.hub then
      if pl.role == "safe" then return h.name end
      if pl.role == "circle" then return D.circle[h.circle].name end
    end
  end
  if pl.role == "dungeon" then return "the sealed stair" end
  if pl.role == "lore" then return "the lore stone" end
  if pl.role == "outpost" then return "an Ashen outpost" end
  local language, peopling = require("people.language"), require("people.peopling")
  return language.name(peopling.speech(db, rec_culture), "settlement", pl.tag)
end

-- Adds the March's places to the world's history (once; a history kept
-- with the save that has them already is linked to them): settlements are
-- laid out by the places pipeline when the heirs come near, sites have
-- dungeons under them. Each place's record id is kept on it (pl.id).
function march.install(M, db, grid)
  local D = march.data()
  local history = require("people.history")
  local land = require("people.land")
  local have = {}
  for _, kind in ipairs({ "settlement", "site" }) do
    for _, rec in ipairs(db[kind]) do
      if type(rec.story) == "string" and rec.story:sub(1, 6) == "march:" then have[rec.story] = rec end
    end
  end
  if not db.march_base then -- (how many settlements the world had before the March's)
    db.march_base = 0
    for _, st in ipairs(db.settlement) do
      if not (type(st.story) == "string" and st.story:sub(1, 6) == "march:") then db.march_base = db.march_base + 1 end
    end
  end
  local anarvan = db.story and history.get(db, db.story.anarvan)
  for _, pl in ipairs(M.places) do
    local rec = have[pl.tag]
    if not rec then
      local cell = land.cell_at(grid, pl.pos)
      local culture = db.cell_culture[cell.id] or (anarvan and anarvan.culture) or db.culture[1].id
      local hub = march.hub(M, pl.hub).spec
      local R = D.roles[pl.role] or {}
      local settle, site = R.settlement, R.site
      local tpl
      if pl.role == "safe" then tpl = D.templates[hub.template]; settle = tpl.type end
      if pl.role == "circle" then
        local c = D.circle[hub.circle]
        settle, site = c.settlement, c.site
      end
      if pl.role == "outpost" then -- (a burnt watchtower, an ash kiln or a raider camp: story.outposts)
        local outposts = require("story.outposts")
        settle = outposts.KINDS[outposts.kind_of(pl)].settlement
      end
      local name = name_of(db, culture, pl)
      local base = { name = name, pos = world.move(pl.pos, 0, 0, 0, 0), cell = cell.id, story = pl.tag }
      if settle then
        base.type, base.culture = settle, culture
        base.faith = db.cell_faith[cell.id] or (anarvan and anarvan.faith) or db.faith[1].id
        base.realm = db.cell_realm[cell.id] or (anarvan and anarvan.realm)
        base.buildings = (tpl and tpl.buildings) or (pl.role == "circle" and D.circle[hub.circle].buildings)
          or R.buildings or 6
        base.population = (tpl and tpl.population) or R.population or base.buildings * 5
        base.prosperity, base.founded = 0.4, db.year - 30 - rng.new(db.seed or 0, pl.tag):int(0, 200)
        base.template = tpl and hub.template or nil
        rec = history.add(db, "settlement", base)
        db.cell_settlements[cell.id] = db.cell_settlements[cell.id] or {}
        table.insert(db.cell_settlements[cell.id], rec.id)
      else
        base.kind, base.reserved = site, true
        if pl.role == "dungeon" then base.dungeon = hub.dungeon end
        rec = history.add(db, "site", base)
      end
      history.refer(db, rec.id)
      have[pl.tag] = rec
    end
    pl.id, pl.name = rec.id, rec.name
  end
  if db.dungeon_sites then require("places.underground").add_story_dungeons(db) end
  db.march = true
  return M
end

-- The route's next goal: the first goal place not yet reached (visited:
-- set of tags), or nil.
function march.next_goal(M, visited)
  for _, g in ipairs(M.goals) do
    if not visited[g.tag] then return g end
  end
  return nil
end

return march
