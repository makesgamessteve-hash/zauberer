-- SPDX-License-Identifier: MIT
-- Treasure (story redesign M4): rewards that make the heir stronger. Each
-- source - an outpost's chest, a dungeon's goal or side room, a lore stone,
-- a lieutenant, the citadel, one of the Ashen's creatures beaten - gives
-- what its table in data/loot.lua says for the chapter, the same for a
-- source and a seed. A chest or goal gives once, kept with the save.
-- What is found: things for the pack (coin, goods, reagents, artifact
-- cores, wraith silk); weave scrolls, which write a weave into the
-- spellbook; mana crystals, which raise the reservoir (twenty in the game
-- at most); binding sigils, which let more and stronger beings be bound;
-- relics, one of each, with a power; lore pages, every four of which
-- reveal one of the story's revelations, among them the eight pages of
-- Farrokh's letter, and some with something the end will use.
local rng = require("people.rng")
local items = require("life.items")
local pack = require("player.pack")
local spellbook = require("magic.spellbook")
local weave = require("magic.weave")

local treasure = {}

local data, pages
function treasure.data()
  if not data then
    local text = assert(vfs.read("data/loot.lua"))
    data = assert(load(text, "=data/loot.lua", "t", {}))()
  end
  return data
end

function treasure.pages()
  if not pages then
    local text = assert(vfs.read("data/lore_pages.lua"))
    pages = assert(load(text, "=data/lore_pages.lua", "t", {}))()
  end
  return pages
end

-- A hub's chapter for treasure: its place on the March's chain (the
-- Refugee Camp 1 .. the Storm's Edge 7); 1 when there is no such hub.
function treasure.chapter(M, hub_id)
  for i, h in ipairs(M and M.hubs or {}) do
    if h.id == hub_id then return i end
  end
  return 1
end

treasure.KINDS = { crystal = true, scroll = true, sigil = true, page = true, letter = true, relic = true }

-- The named weave a scroll teaches, by name.
function treasure.scroll_weave(name)
  for _, w in ipairs(weave.data().named) do
    if w.name == name then
      return { verb = w.verb, colors = { w.colors[1], w.colors[2] }, form = w.form, modifiers = {}, power = 1 }
    end
  end
end

function treasure.relic(id)
  for _, r in ipairs(treasure.data().relics) do
    if r.id == id then return r end
  end
end

local function relic_of_source(source)
  for _, r in ipairs(treasure.data().relics) do
    if r.source == source then return r end
  end
end

-- Checks the tables: every item exists, every scroll is a named weave,
-- every relic has a source of its own, the pages are well made and the
-- letter has its eight pages. Returns true, or nil and what is wrong.
function treasure.check(D, P)
  D, P = D or treasure.data(), P or treasure.pages()
  local function what_ok(what) return treasure.KINDS[what] or items.get(what) ~= nil end
  for name, src in pairs(D.sources) do
    for _, e in ipairs(src.entries) do
      if not what_ok(e[1]) then return nil, "loot " .. name .. ": no such item " .. tostring(e[1]) end
      if type(e[2]) ~= "number" or e[2] <= 0 then return nil, "loot " .. name .. ": weight of " .. e[1] end
    end
    for c, list in pairs(src.chapters or {}) do
      for _, g in ipairs(list) do
        if not what_ok(g[1]) then return nil, "loot " .. name .. " chapter " .. c .. ": no such item " .. g[1] end
      end
    end
  end
  for _, name in ipairs(D.scrolls) do
    if not treasure.scroll_weave(name) then return nil, "scroll: no named weave " .. name end
  end
  local sources = {}
  for _, r in ipairs(D.relics) do
    if sources[r.source] then return nil, "relic " .. r.id .. ": its source has one already" end
    sources[r.source] = true
  end
  local ids, letter = {}, {}
  for _, p in ipairs(P) do
    if ids[p.id] then return nil, "page " .. p.id .. ": twice" end
    ids[p.id] = true
    if type(p.title) ~= "string" or type(p.text) ~= "string" or type(p.chapter) ~= "number" then
      return nil, "page " .. p.id .. ": a title, a text and a chapter"
    end
    if p.letter then letter[p.letter] = (letter[p.letter] or 0) + 1 end
  end
  for n = 1, 8 do
    if letter[n] ~= 1 then return nil, "Farrokh's letter: page " .. n end
  end
  return true
end

function treasure.new(saved)
  saved = type(saved) == "table" and saved or {}
  local function set(t)
    local out = {}
    for k, v in pairs(type(t) == "table" and t or {}) do
      if type(k) == "string" and v == true then out[k] = true end
    end
    return out
  end
  return { opened = set(saved.opened), relics = set(saved.relics), pages = set(saved.pages), flags = set(saved.flags),
    crystals = tonumber(saved.crystals) or 0, sigils = tonumber(saved.sigils) or 0,
    revealed = tonumber(saved.revealed) or 0, found = type(saved.found) == "table" and saved.found or {} }
end

function treasure.snapshot(T)
  return { opened = T.opened, relics = T.relics, pages = T.pages, flags = T.flags, crystals = T.crystals,
    sigils = T.sigils, revealed = T.revealed, found = T.found }
end

-- What a source gives in a chapter, before it is given: a list of
-- { what, count } (the chapter's own first, then the draws). source_id
-- and seed make it the same each time.
function treasure.roll(kind, chapter, source_id, seed)
  local src = assert(treasure.data().sources[kind], "no loot for " .. tostring(kind))
  local s = rng.new(seed or 0, "loot", source_id)
  local out = {}
  for _, g in ipairs((src.chapters or {})[chapter] or {}) do out[#out + 1] = { g[1], g[2] } end
  if src.chance and not s:chance(src.chance) then return out end
  local choices = {}
  for i, e in ipairs(src.entries) do
    if (e.from or 1) <= (chapter or 1) then choices[#choices + 1] = { i, e[2] } end
  end
  for _ = 1, src.rolls do
    local i = s:weighted(choices)
    if i then
      local e = src.entries[i]
      local range = e[3] or { 1, 1 }
      out[#out + 1] = { e[1], s:int(range[1], range[2]) }
    end
  end
  return out
end

local function note(T, kind, name)
  T.found[#T.found + 1] = { kind = kind, name = name }
end

-- The next page not yet read of a chapter or before (letter pages only by
-- their own chapter).
local function next_page(T, chapter, letter)
  for _, p in ipairs(treasure.pages()) do
    if not T.pages[p.id] and p.chapter <= chapter and ((letter and p.letter == chapter) or
      (not letter and not p.letter)) then
      return p
    end
  end
end

-- Reads a page: it counts towards the revelations, and its flag is kept.
-- Returns the lines said.
local function read_page(T, p, ctx)
  local said = { p.title }
  T.pages[p.id] = true
  note(T, p.letter and "letter" or "page", p.title)
  if p.flag then T.flags[p.flag] = true end
  if not p.letter then
    local read = 0
    for _, q in ipairs(treasure.pages()) do
      if T.pages[q.id] and not q.letter then read = read + 1 end
    end
    local per = treasure.data().pages_per_revelation
    if read // per > T.revealed then
      T.revealed = read // per
      local text = ctx.reveal and ctx.reveal()
      if text then said[#said + 1] = text end
    end
  end
  return said
end

-- Gives one thing found. ctx: { pack, mage, book, reveal() (the next
-- revelation, or nil), source }. Returns the words for it (nil when it
-- came to nothing) and lines said besides.
local function give(T, what, count, chapter, ctx)
  local D = treasure.data()
  local function instead()
    local coin = D.coin_instead[what] or 0
    if coin > 0 and ctx.pack then
      local n = pack.add(ctx.pack, "coin", coin, 0)
      return n > 0 and ("coin " .. n) or nil
    end
  end
  if what == "crystal" then
    if T.crystals >= D.crystal.most then return instead() end
    T.crystals = T.crystals + 1
    if ctx.mage then ctx.mage.capacity = ctx.mage.capacity + D.crystal.reservoir end
    note(T, "crystal", "a mana crystal")
    return "a mana crystal"
  elseif what == "scroll" then
    local list = D.scrolls
    local start = rng.new(ctx.seed or 0, "scroll", ctx.source or ""):int(1, #list)
    for k = 0, #list - 1 do
      local name = list[(start - 1 + k) % #list + 1]
      local w = treasure.scroll_weave(name)
      if ctx.book and not spellbook.entry(ctx.book, w) then
        spellbook.learn(ctx.book, w, "scroll")
        note(T, "scroll", name)
        return "a weave scroll: " .. name
      end
    end
    return instead()
  elseif what == "sigil" then
    T.sigils = T.sigils + count
    note(T, "sigil", "a binding sigil")
    return "a binding sigil"
  elseif what == "relic" then
    local r = relic_of_source(ctx.source or "")
    if not r or T.relics[r.id] then return instead() end
    T.relics[r.id] = true
    note(T, "relic", r.name)
    local m = ctx.mage
    if m then
      m.capacity = m.capacity + (r.power.reservoir or 0)
      m.channel = m.channel + (r.power.channel or 0)
    end
    return r.name, { r.text }
  elseif what == "page" or what == "letter" then
    local words, said = {}, {}
    for _ = 1, count do
      local p = next_page(T, chapter, what == "letter")
      if p then
        words[#words + 1] = what == "letter" and "a page of Farrokh's letter" or "a lore page"
        for _, l in ipairs(read_page(T, p, ctx)) do said[#said + 1] = l end
      else
        local c = instead()
        if c then words[#words + 1] = c end
      end
    end
    return #words > 0 and table.concat(words, ", ") or nil, said
  end
  local n = ctx.pack and pack.add(ctx.pack, what, count, 0) or 0 -- (what is too heavy stays behind: the pack says so)
  return n > 0 and (items.name(what):lower() .. " " .. n) or nil
end

-- Gives what a list of { what, count } holds; returns the words for each
-- and the lines said.
local function give_all(T, list, chapter, ctx)
  local words, said = {}, {}
  for _, g in ipairs(list) do
    local w, s = give(T, g[1], g[2], chapter, ctx)
    if w then words[#words + 1] = w end
    for _, l in ipairs(s or {}) do said[#said + 1] = l end
  end
  return words, said
end

-- Opens a source that gives once (a chest, a dungeon's goal, a lore stone,
-- a lieutenant's hoard): kind (its table), chapter, source_id (kept: once
-- opened, it stays open), seed, ctx { pack, mage, book, reveal, source
-- (a relic's source, as "dungeon:camp") }. Returns "Found: ..." and the
-- lines said ("Empty" when it held nothing), or nil when it was opened
-- before.
function treasure.open(T, kind, chapter, source_id, seed, ctx)
  if T.opened[source_id] then return nil end
  T.opened[source_id] = true
  ctx = ctx or {}
  ctx.seed, ctx.source = seed, ctx.source or source_id
  local words, said = give_all(T, treasure.roll(kind, chapter, source_id, seed), chapter, ctx)
  return #words > 0 and ("Found: " .. table.concat(words, ", ")) or "Empty", said
end

function treasure.opened(T, source_id)
  return T.opened[source_id] == true
end

-- What one of the Ashen's creatures leaves when it is beaten (species,
-- the chapter it was as strong as, its id). Returns "Found: ..." (nil for
-- nothing) and the lines said.
function treasure.drop(T, species, chapter, id, seed, ctx)
  if not treasure.data().sources[species] then return nil end
  ctx = ctx or {}
  ctx.seed, ctx.source = seed, "drop:" .. tostring(id)
  local words, said = give_all(T, treasure.roll(species, chapter, ctx.source, seed), chapter, ctx)
  if #words == 0 then return nil, said end
  return "Found: " .. table.concat(words, ", "), said
end

-- The share of a harm the relics turn aside (at most 0.6).
function treasure.ward(T, harm)
  local share = 0
  for id in pairs(T.relics) do
    local r = treasure.relic(id)
    share = share + (r and r.power.ward and r.power.ward[harm] or 0)
  end
  return math.min(share, 0.6)
end

-- How many beings can be bound at once: one, and one more a sigil.
function treasure.slots(T)
  return 1 + T.sigils
end

function treasure.flag(T, flag)
  return T.flags[flag] == true
end

-- How many pages are read (lore pages, letter pages).
function treasure.read(T)
  local lore, letter = 0, 0
  for _, p in ipairs(treasure.pages()) do
    if T.pages[p.id] then
      if p.letter then letter = letter + 1 else lore = lore + 1 end
    end
  end
  return lore, letter
end

-- The journal's Treasures page.
function treasure.lines(T)
  local D = treasure.data()
  local lore, letter = treasure.read(T)
  local total = #treasure.pages()
  local out = { "Treasures:" }
  out[#out + 1] = { raw = string.format("  " .. require("ui.i18n").t("Mana crystals: %d of %d"), T.crystals,
    D.crystal.most) }
  out[#out + 1] = { raw = string.format("  " .. require("ui.i18n").t("Binding sigils: %d"), T.sigils) }
  out[#out + 1] = { raw = string.format("  " .. require("ui.i18n").t("Lore pages: %d of %d"), lore, total - 8) }
  out[#out + 1] = { raw = string.format("  " .. require("ui.i18n").t("Farrokh's letter: %d of %d pages"), letter, 8) }
  for _, r in ipairs(D.relics) do
    if T.relics[r.id] then out[#out + 1] = { raw = "  " .. require("ui.i18n").t(r.name) } end
  end
  for _, p in ipairs(treasure.pages()) do
    if T.pages[p.id] and p.letter then
      out[#out + 1] = { raw = "  " .. require("ui.i18n").t(p.text) }
    end
  end
  return out
end

return treasure
