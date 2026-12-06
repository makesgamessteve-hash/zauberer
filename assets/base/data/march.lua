-- SPDX-License-Identifier: CC-BY-4.0
-- The Ashen March (story redesign, M1): the region near Anarvan where the
-- story after the prologue is played. A chain of hubs, each 5-7 km from the
-- last; round each hub's centre its places, 0.6-3.5 km out. The route of a
-- hub is the order its places are story goals in; the first is entered
-- from the side of the hub before. story.march lays them into the world.
return {
  spacing = { distances = { 5000, 6000, 7000 }, bearings = 16, apart = 4500 },
  ring = { min = 600, max = 3500, entry = 900, radii = { 900, 1700, 2500, 3300 }, bearings = 16 },
  limits = { leg = 7000, hop = 4000, gap = 450 },
  steep = 0.35,          -- rise over run at a place's centre at most
  nexus = { within = 4000, drift = 3000 },
  hubs = {
    { id = "camp", name = "the Refugee Camp", template = "refugee_camp", prefer = { "open" },
      route = { "trail", "safe", "dungeon", "lore" }, extra = { "outpost" }, dungeon = "hideout" },
    { id = "herbalist", circle = "herbalist", name = "the Reed Hollow", template = "reed_hollow",
      prefer = { "wet", "low" }, route = { "safe", "circle", "dungeon", "lore" }, extra = { "hamlet", "outpost" },
      dungeon = "crypt" },
    { id = "hermit", circle = "hermit", name = "the Crag Tower", template = "crag_tower", prefer = { "high" },
      route = { "safe", "circle", "dungeon", "lore" }, extra = { "hamlet", "outpost" }, dungeon = "mine" },
    { id = "navigator", circle = "navigator", name = "the Harbour", template = "harbour", prefer = { "coast" },
      route = { "safe", "circle", "dungeon", "lore" }, extra = { "hamlet", "outpost", "outpost" },
      dungeon = "catacomb" },
    { id = "astronomer", circle = "astronomer", name = "the Star-Grave", template = "star_grave",
      prefer = { "open", "high" }, route = { "safe", "circle", "dungeon", "lore" }, extra = { "hamlet", "outpost" },
      dungeon = "tomb" },
    { id = "silent", circle = "silent", name = "the Spire", template = "spire", prefer = { "rough" },
      route = { "safe", "circle", "dungeon", "lore" }, extra = { "hamlet", "outpost", "outpost" },
      dungeon = "elder_vault" },
    { id = "edge", name = "the Storm's Edge", template = "waystation", prefer = { "high", "open" },
      route = { "safe", "lore" }, extra = { "outpost", "outpost" }, edge = true },
  },
  -- What each role is in the world (story.march adds it to the history).
  roles = {
    safe = { radius = 900, prefer = { "open" } },
    trail = { radius = 900, settlement = "hamlet", buildings = 7, name = "Darvaz" },
    hamlet = { radius = 2400, settlement = "hamlet", buildings = 6 },
    circle = { radius = 2000 },
    dungeon = { radius = 2400, site = "dungeon entrance", prefer = { "rough" } },
    lore = { radius = 2800, site = "lore stone", prefer = { "high" } },
    outpost = { radius = 3000, site = "ash outpost" },
  },
  -- Where each Circle member is found: a settlement of a type, or a site.
  circle = {
    herbalist = { settlement = "hamlet", buildings = 3, name = "the herbalist's garden" },
    hermit = { settlement = "mage_tower", buildings = 2, name = "the hermit's tower", prefer = { "high" } },
    navigator = { settlement = "fishing_village", buildings = 10, name = "the widow's landing",
      prefer = { "coast" } },
    astronomer = { site = "tomb", name = "the astronomer's grave", prefer = { "high" } },
    silent = { site = "elder ruin", name = "the silent one's ruin", prefer = { "rough" } },
  },
  -- The safe places' set pieces: a settlement type and buildings set round
  -- its middle (type, metres east, metres north, plot size).
  templates = {
    refugee_camp = { type = "nomad_camp", buildings = 14, population = 60,
      add = { { "well", 0, 4, 3 }, { "shrine", -6, -2, 6 }, { "storehouse", 7, -3, 10 } } },
    reed_hollow = { type = "stilt_village", buildings = 10, population = 40,
      add = { { "shrine", 0, 12, 6 }, { "home", -14, 0, 10 } } },
    crag_tower = { type = "hamlet", buildings = 5, population = 25,
      add = { { "tower", 0, 0, 9 }, { "well", 10, 6, 3 } } },
    harbour = { type = "fishing_village", buildings = 16, population = 70,
      add = { { "teahouse", 0, 10, 11 }, { "well", -8, 0, 3 } } },
    star_grave = { type = "hamlet", buildings = 5, population = 20,
      add = { { "tower", 0, 0, 9 }, { "shrine", 9, 7, 6 }, { "well", -8, 5, 3 } } },
    spire = { type = "hamlet", buildings = 5, population = 20,
      add = { { "tower", 0, 0, 9 }, { "library", 12, 0, 12 } } },
    waystation = { type = "caravanserai", buildings = 1, population = 30,
      add = { { "tower", -26, 0, 9 } } },
  },
}
