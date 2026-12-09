-- SPDX-License-Identifier: MIT
-- Treasure (story.treasure): the loot tables are sound and the same for a
-- source and a seed; each chapter's sources give what its trial needs;
-- scrolls teach weaves, crystals raise the reservoir (twenty at most),
-- sigils free bindings, relics give their power once, lore pages reveal the
-- story four at a time and Farrokh's letter comes a page a chapter; what was
-- opened stays opened with the save.
local treasure = require("story.treasure")
local march = require("story.march")
local narrative = require("story.narrative")
local spellbook = require("magic.spellbook")
local summoning = require("magic.summoning")
local mage = require("magic.mage")
local pack = require("player.pack")
local journal = require("ui.journal")

local function ctx()
  return { pack = pack.new(), mage = mage.new(), book = spellbook.new() }
end

local function copy(t)
  if type(t) ~= "table" then return t end
  local out = {}
  for k, v in pairs(t) do out[k] = copy(v) end
  return out
end

-- spec: treasure: Loot tables by source and chapter
test.case("the loot tables are sound: items exist, scrolls are weaves, forty pages, a letter of eight", function()
  test.expect(treasure.check())
  local P = treasure.pages()
  test.expect_eq(#P, 40)
  local lore, letter = 0, 0
  for _, p in ipairs(P) do
    if p.letter then letter = letter + 1 else lore = lore + 1 end
  end
  test.expect_eq(letter, 8)
  test.expect_eq(lore, 32)
  -- What a broken table is told.
  local function broken(change, want)
    local D, Pg = copy(treasure.data()), copy(treasure.pages())
    change(D, Pg)
    local ok, why = treasure.check(D, Pg)
    test.expect(not ok)
    test.expect(why:find(want, 1, true), why)
  end
  broken(function(D) D.sources.raider.entries[1][1] = "gold_bar" end, "no such item gold_bar")
  broken(function(D) D.sources.raider.entries[1][2] = 0 end, "weight of")
  broken(function(D) D.sources.lore_stone.chapters[1][1][1] = "nothing" end, "no such item nothing")
  broken(function(D) D.scrolls[1] = "Unknown Weave" end, "no named weave")
  broken(function(D) D.relics[2].source = D.relics[1].source end, "its source has one already")
  broken(function(_, Pg) Pg[2].id = Pg[1].id end, "twice")
  broken(function(_, Pg) Pg[3].title = nil end, "a title")
  broken(function(_, Pg) Pg[1].letter = nil end, "Farrokh's letter: page 1")
end)

test.case("a source gives the same for the same id and seed, and differs between sources", function()
  local a = treasure.roll("outpost_chest", 3, "chest:a", 7)
  local b = treasure.roll("outpost_chest", 3, "chest:a", 7)
  test.expect_eq(#a, #b)
  for i = 1, #a do
    test.expect_eq(a[i][1], b[i][1])
    test.expect_eq(a[i][2], b[i][2])
  end
  local differ = false
  for k = 1, 10 do
    local c = treasure.roll("outpost_chest", 3, "chest:" .. k, 7)
    for i = 1, #c do differ = differ or c[i][1] ~= a[i][1] or c[i][2] ~= a[i][2] end
  end
  test.expect(differ, "ten chests all alike")
  -- The chapter's own come first; later entries only from their chapter.
  test.expect_eq(a[1][1], "sigil")
  for k = 1, 30 do
    for _, g in ipairs(treasure.roll("outpost_chest", 1, "chest:" .. k, 3)) do
      test.expect(g[1] ~= "artifact_core", "a core in chapter 1's draws")
    end
  end
  test.expect_error(function() treasure.roll("nowhere", 1, "x", 1) end)
end)

-- spec: treasure: Each chapter gives what it needs
test.case("each chapter's sources give everything its trial needs, for any seed", function()
  local D = treasure.data()
  local home = world.position(0, 4000, 4000, 128, 128, 0)
  local M = march.build(11, home, march.terrain())
  for seed = 1, 20 do
    for i, hub in ipairs(M.hubs) do
      local chapter = treasure.chapter(M, hub.id)
      test.expect_eq(chapter, i)
      local T, c = treasure.new(), ctx()
      local got = {}
      local function count(list)
        for _, g in ipairs(list) do got[g[1]] = (got[g[1]] or 0) + g[2] end
      end
      for _, pl in ipairs(hub.places) do
        if pl.role == "outpost" then count(treasure.roll("outpost_chest", chapter, "chest:" .. pl.tag, seed)) end
        if pl.role == "dungeon" then count(treasure.roll("dungeon_goal", chapter, "goal:" .. pl.tag, seed)) end
        if pl.role == "lore" then count(treasure.roll("lore_stone", chapter, "lore:" .. pl.tag, seed)) end
      end
      for what, n in pairs(D.needs[chapter] or {}) do
        test.expect((got[what] or 0) >= n, string.format("chapter %d (hub %d), seed %d: %s %d of %d", chapter, i, seed,
          what, got[what] or 0, n))
      end
      test.expect(T and c)
    end
  end
  for chapter = 1, 7 do test.expect(D.needs[chapter], "chapter " .. chapter .. " has needs") end
end)

-- spec: treasure: Weave scrolls
-- spec: spellbook: A scroll is read
test.case("a scroll writes a weave into the spellbook; when all are known it is coin", function()
  local T, c = treasure.new(), ctx()
  local before = #c.book.order
  local text = treasure.open(T, "outpost_chest", 1, "chest:one", 5, c) -- (chapter 1: a crystal and a scroll)
  test.expect(text:find("a weave scroll: ", 1, true), text)
  test.expect(#c.book.order > before)
  local key = c.book.order[#c.book.order]
  test.expect_eq(c.book.journal[key].how, "scroll")
  -- Every scroll learnt: the next is coin.
  for _, name in ipairs(treasure.data().scrolls) do spellbook.learn(c.book, treasure.scroll_weave(name), "scroll") end
  local coin = pack.count(c.pack, "coin")
  local again = treasure.open(T, "outpost_chest", 1, "chest:two", 5, c)
  test.expect(not again:find("weave scroll", 1, true), again)
  test.expect(pack.count(c.pack, "coin") >= coin + treasure.data().coin_instead.scroll)
end)

-- spec: treasure: Mana crystals
-- spec: mana: A crystal is found
test.case("a crystal raises the reservoir by 5, twenty at most in the game", function()
  local T, c = treasure.new(), ctx()
  local cap = c.mage.capacity
  for k = 1, 25 do treasure.open(T, "citadel", 1, "crystal:" .. k, 1, c) end -- (the citadel: one crystal a draw)
  test.expect_eq(T.crystals, 20)
  test.expect_eq(c.mage.capacity, cap + 20 * treasure.data().crystal.reservoir)
  test.expect_eq(pack.count(c.pack, "coin"), 5 * treasure.data().coin_instead.crystal)
end)

-- spec: treasure: Lore pages and Farrokh's letter
-- spec: lore: Four pages reveal a revelation
test.case("four lore pages reveal a revelation; the letter comes a page a chapter", function()
  local N = narrative.new()
  local T, c = treasure.new(), ctx()
  c.reveal = function() return narrative.reveal(N) end
  local said = {}
  for k = 1, 3 do
    local _, s = treasure.open(T, "lore_stone", 1, "lore:" .. k, 1, c)
    for _, l in ipairs(s) do said[#said + 1] = l end
  end
  test.expect_eq(narrative.count(N.revealed), 0)
  local _, s = treasure.open(T, "lore_stone", 1, "lore:4", 1, c)
  test.expect_eq(narrative.count(N.revealed), 1)
  test.expect_eq(s[#s], narrative.data().revelations[1])
  test.expect_eq(N.journal[#N.journal], narrative.data().revelations[1])
  test.expect_eq(#said, 3)
  -- Chapter 1's five pages read, a sixth is coin.
  treasure.open(T, "lore_stone", 1, "lore:5", 1, c)
  local text = treasure.open(T, "lore_stone", 1, "lore:6", 1, c)
  test.expect(text:find("coin", 1, true), text)
  -- Letter pages: one a chapter, not counted towards revelations.
  local g = treasure.open(T, "dungeon_goal", 1, "goal:1", 1, c)
  test.expect(g:find("a page of Farrokh's letter", 1, true), g)
  test.expect(T.pages.letter1)
  test.expect(not T.pages.letter2)
  local lore, letter = treasure.read(T)
  test.expect_eq(lore, 5)
  test.expect_eq(letter, 1)
  -- A page with a flag keeps it (for the end).
  treasure.open(T, "lore_stone", 4, "lore:harbour", 1, c)
  for k = 1, 12 do treasure.open(T, "lore_stone", 4, "lore:more" .. k, 1, c) end -- (chapters 2 and 3 first)
  test.expect(treasure.flag(T, "rain_on_arena"))
  test.expect(treasure.flag(T, "widow_water"))
  -- All revealed: no more.
  for _ = 1, 10 do narrative.reveal(N) end
  test.expect_eq(narrative.reveal(N), nil)
end)

-- spec: treasure: Relics and binding sigils
-- spec: summoning: A sigil frees a binding
test.case("relics give their power once; sigils free bindings and call stronger beings", function()
  local T, c = treasure.new(), ctx()
  local cap, chan = c.mage.capacity, c.mage.channel
  c.source = "dungeon:hermit"
  local text = treasure.open(T, "dungeon_goal", 3, "goal:hermit", 2, c)
  test.expect(text:find("The hermit's lodestone", 1, true), text)
  test.expect_eq(c.mage.capacity - cap >= 10, true)
  test.expect_eq(c.mage.channel, chan)
  -- The same relic again (another source naming it): coin instead.
  local c2 = ctx()
  c2.source = "dungeon:hermit"
  local again = treasure.open(T, "dungeon_goal", 3, "goal:hermit2", 2, c2)
  test.expect(not again:find("lodestone", 1, true), again)
  -- Wards add up, at most 0.6.
  test.expect_eq(treasure.ward(T, "heat"), 0)
  T.relics.drowned_bell, T.relics.widow_veil = true, true
  test.expect(math.abs(treasure.ward(T, "heat") - 0.55) < 1e-9)
  T.relics.censer = true
  test.expect(math.abs(treasure.ward(T, "magic") - 0.25) < 1e-9)
  test.expect_eq(treasure.ward(T, "cold"), 0)
  T.relics.reed_amulet = true
  test.expect(treasure.ward(T, "poison") > 0)
  -- Sigils: one binding, one more a sigil; the storm bird needs one.
  test.expect_eq(treasure.slots(T), 1 + T.sigils)
  local s = summoning.new()
  s.slots, s.sigils = 1, 0
  local bird = summoning.get("storm_bird")
  local none, why = summoning.call(s, bird, world.position(0, 0, 0, 0, 0, 0), c.mage, 1)
  test.expect_eq(none, nil)
  test.expect(why:find("binding sigil", 1, true), why)
  s.bound = { { creature = 1, summons = "wisp", binding = 1 } }
  local full, why2 = summoning.call(s, summoning.get("wisp"), world.position(0, 0, 0, 0, 0, 0), c.mage, 1)
  test.expect_eq(full, nil)
  test.expect(why2:find("no binding free", 1, true), why2)
  -- A sigil found.
  local T2 = treasure.new()
  local t2 = treasure.open(T2, "outpost_chest", 3, "chest:sigil", 4, ctx())
  test.expect(t2:find("a binding sigil", 1, true), t2)
  test.expect(T2.sigils >= 1)
  test.expect_eq(treasure.slots(T2), 1 + T2.sigils)
end)

-- spec: treasure: Drops of the Ashen's creatures
-- spec: harvest-and-cooking: A golem's heart in the pack
test.case("a beaten creature leaves what its kind leaves, the same for its id", function()
  local T, c = treasure.new(), ctx()
  test.expect_eq(treasure.drop(T, "fox", 1, 1, 1, c), nil)
  local golem = treasure.drop(T, "ash_golem", 3, 9, 1, c)
  test.expect_eq(golem, "Found: artifact core 1")
  test.expect_eq(pack.count(c.pack, "artifact_core"), 1)
  local found, none = 0, 0
  for id = 1, 40 do
    local text = treasure.drop(T, "cinder_hound", 1, id, 1, c)
    if text then found = found + 1 else none = none + 1 end
  end
  test.expect(found > 5 and none > 5, found .. " of 40")
  test.expect(pack.count(c.pack, "cinder_core") > 0)
  -- Raiders always have a purse or goods.
  test.expect(treasure.drop(T, "raider", 1, 3, 1, c))
  -- An acolyte's page reveals with the others.
  local seen = false
  for id = 1, 30 do
    local text = treasure.drop(T, "ashen_acolyte", 4, id, 1, c)
    seen = seen or (text and text:find("lore page", 1, true) ~= nil)
  end
  test.expect(seen, "no page from thirty acolytes")
  -- Drops are not kept as opened.
  test.expect_eq(next(T.opened), nil)
end)

-- spec: treasure: Opened once, kept with the save
test.case("a source opened stays opened with the save; the journal lists the treasures", function()
  local T, c = treasure.new(), ctx()
  local text = treasure.open(T, "outpost_chest", 2, "chest:x", 1, c)
  test.expect(text:find("Found: ", 1, true) == 1, text)
  test.expect_eq(treasure.open(T, "outpost_chest", 2, "chest:x", 1, c), nil)
  test.expect(treasure.opened(T, "chest:x"))
  c.source = "dungeon:camp"
  treasure.open(T, "dungeon_goal", 1, "goal:camp", 1, c)
  local back = treasure.new(copy(treasure.snapshot(T)))
  test.expect(treasure.opened(back, "chest:x"))
  test.expect_eq(treasure.open(back, "outpost_chest", 2, "chest:x", 1, c), nil)
  test.expect_eq(back.crystals, T.crystals)
  test.expect(back.relics.compass)
  test.expect(back.pages.letter1)
  -- Bad saves are ignored.
  local odd = treasure.new({ opened = { [1] = true, a = "yes", b = true }, crystals = "x", found = 3 })
  test.expect(odd.opened.b and not odd.opened.a and not odd.opened[1])
  test.expect_eq(odd.crystals, 0)
  -- An empty source says so.
  test.expect_eq(treasure.open(treasure.new(), "lore_stone", 9, "lore:none", 1, {}), "Empty")
  -- The journal's Treasures section, before what was said.
  local lines = journal.lines(journal.new(), {}, 3, treasure.lines(back))
  local seen = {}
  for _, l in ipairs(lines) do seen[type(l) == "table" and l.raw or l] = true end
  test.expect(seen["Treasures:"])
  test.expect(seen["  Farrokh's letter: 1 of 8 pages"])
  test.expect(seen["  Farrokh's compass"])
  test.expect(seen["  " .. treasure.pages()[1].text])
  test.expect(seen["What was said:"])
end)

-- spec: artificing: The ash ward needs a core
test.case("the ash ward and the fire-ward lining need an artifact core", function()
  local artificing = require("magic.artificing")
  local c = ctx()
  for _, colour in ipairs(mage.COLORS) do c.mage.mana[colour] = 100 end
  pack.add(c.pack, "staff", 1, 0)
  local ward = artificing.get("ash_ward")
  test.expect_eq(artificing.lacks(ward, c.pack, c.mage, 1).artifact_core, 1)
  pack.add(c.pack, "artifact_core", 1, 0)
  test.expect_eq(next(artificing.lacks(ward, c.pack, c.mage, 1)), nil)
  test.expect_eq(artificing.get("fire_ward_lining").needs.artifact_core, 1)
end)
