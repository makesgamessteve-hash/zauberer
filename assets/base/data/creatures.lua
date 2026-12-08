-- SPDX-License-Identifier: CC-BY-4.0
-- The creatures of the base game (concept 5.12): what the simulation needs
-- of each species. Mods add or replace species by id.
--   length m, mass kg, walk and run m/s, flies with a cruising height (m),
--   diet, pack, senses in metres (sight by day; hearing; smell on the wind),
--   health, aggression and fears 0..1, flight: metres within which a mage
--   seen frightens it (default 25), resistances per harm 0..1, and for
--   magical creatures their mana's colour and the motes they leave.
-- Ecology (concept 5.13):
--   density  individuals per km^2 where the habitat suits it best
--   habitat  how well each class of land suits it, 0..1 (forest, open,
--            wetland, dry, cold)
--   growth   per game year (48 days) at low numbers
--   group    { least, most } in a herd, pack or flock (omitted: alone)
--   eats     prey species and how hard it hunts each (per year)
-- Behaviour (concept 5.12):
--   activity "day", "night", "twilight" (dusk to dawn) or "any": when it
--            is about (it rests the rest of the time)
--   thirst   per second while about (default 0.0015; 0: never drinks)
--   stamina  seconds it can run before it is spent and slows (default 50)
-- Butchering (concept 5.12): products: items and how many from a whole carcass
-- Summoning (concept 3.4): summoned = true for beings the mage forms (never wild)
-- The Ashen's creatures (story redesign M3): never wild (no density); they
-- live at the Ashen's outposts (story.outposts) and are made stronger with
-- the chapter. ashen = true, and:
--   hostile     hunts the player whatever its hunger or diet
--   range       metres it strikes the player from, keeping that far
--   flee_below  share of its full health under which it flees the player
--   reach_air   a flier that hunts the player on the carpet too
--   yield_below share of its full health under which it yields (a raider)
--   sprite      drawn as a frame of sprites/ashen (8 directions, 2 steps)
--   harm        { kind, amount } a strike does to the player at chapter 1
--   strike      what a strike is: "bite", "embers" (sets dry ground
--               alight), "slam", "bolt" (a spell of its colour), "veil"
--               (blinds for a moment) or "throw"
--   regrows     health a second it regrows from ash while dry (a golem)
--   colours     share of each colour's magic it shrugs off (negative: it is
--               weak to it, harmed the more)
--   weakness    the colour it is weakest to, shown once it is studied
return {
  {
    id = "wolf", products = { raw_meat = 6, hide = 1 }, stamina = 120, activity = "twilight", name = "Grey wolf", length = 1.4, mass = 40, walk = 1.6, run = 10,
    diet = "carnivore", pack = true, sight = 90, hearing = 150, smell = 300,
    health = 60, aggression = 0.8, fear_of_fire = 1.0, fear_of_player = 0.15,
    resist = { cold = 0.6 }, color = { 0.46, 0.45, 0.43 },
    density = 1.5, habitat = { forest = 1, open = 0.8, cold = 0.5 }, growth = 0.4, group = { 3, 5 },
    eats = { deer = 0.3, hare = 0.3, boar = 0.1 },
  },
  {
    id = "deer", products = { raw_meat = 16, hide = 1 }, stamina = 25, activity = "twilight", name = "Red deer", length = 1.9, mass = 120, walk = 1.4, run = 12,
    diet = "herbivore", pack = true, sight = 110, hearing = 180, smell = 150,
    health = 70, aggression = 0, fear_of_fire = 1.0, fear_of_player = 0.9, flight = 60,
    color = { 0.55, 0.36, 0.22 },
    density = 15, habitat = { forest = 1, open = 0.7, wetland = 0.3 }, growth = 0.6, group = { 3, 6 },
  },
  {
    id = "hare", products = { raw_meat = 3, hide = 1 }, stamina = 15, activity = "twilight", name = "Brown hare", length = 0.6, mass = 4, walk = 1.2, run = 14,
    diet = "herbivore", sight = 80, hearing = 160, smell = 80,
    health = 12, aggression = 0, fear_of_fire = 1.0, fear_of_player = 1.0,
    color = { 0.62, 0.56, 0.46 }, -- (grey-brown: apart from the earth mana colour)
    density = 40, habitat = { open = 1, forest = 0.5, dry = 0.3, cold = 0.4 }, growth = 2.0,
  },
  {
    id = "fox", products = { raw_meat = 2, hide = 1 }, stamina = 40, activity = "twilight", name = "Red fox", length = 0.9, mass = 7, walk = 1.3, run = 11,
    diet = "omnivore", sight = 70, hearing = 200, smell = 250,
    health = 18, aggression = 0.1, fear_of_fire = 1.0, fear_of_player = 0.7,
    color = { 0.78, 0.4, 0.16 },
    density = 3, habitat = { forest = 0.8, open = 1, wetland = 0.4, dry = 0.3 }, growth = 0.8,
    eats = { hare = 0.5 },
  },
  {
    id = "boar", products = { raw_meat = 14, hide = 1 }, stamina = 30, activity = "night", name = "Wild boar", length = 1.5, mass = 90, walk = 1.2, run = 9,
    diet = "omnivore", pack = true, sight = 40, hearing = 120, smell = 250,
    health = 80, aggression = 0.4, fear_of_fire = 0.9, fear_of_player = 0.4,
    resist = { impact = 0.2 }, color = { 0.28, 0.24, 0.2 },
    density = 8, habitat = { forest = 1, wetland = 0.6 }, growth = 0.8, group = { 2, 5 },
  },
  {
    id = "crane", products = { raw_meat = 3, feathers = 6 }, stamina = 150, activity = "day", name = "Common crane", length = 1.1, mass = 5, walk = 1.0, run = 12,
    flies = true, cruise = 15, diet = "omnivore", pack = true, sight = 120, hearing = 120, smell = 0,
    health = 20, aggression = 0, fear_of_fire = 0.8, fear_of_player = 0.8,
    color = { 0.7, 0.72, 0.74 },
    density = 10, habitat = { wetland = 1, open = 0.3 }, growth = 0.5, group = { 2, 4 },
  },
  {
    id = "storm_bird", products = { raw_meat = 3, feathers = 4, storm_feather = 2 }, stamina = 200, activity = "day", name = "Storm bird", length = 1.3, mass = 9, walk = 7, run = 20,
    flies = true, cruise = 25, diet = "carnivore", sight = 160, hearing = 120, smell = 0,
    health = 45, aggression = 0.2, fear_of_fire = 0.4, fear_of_player = 0.5,
    resist = { impact = 0.2, smoke = 0.5 }, magical = true, mana = "storm", motes = 40,
    color = { 0.85, 0.82, 0.35 },
    density = 0.5, habitat = { open = 0.6, cold = 0.4 }, growth = 0.3, eats = { hare = 0.1 },
  },
  -- Summoned (magic/summoning.lua): never wild (no density), formed by the mage.
  {
    id = "water_elemental", summoned = true, name = "Water elemental", length = 1.6, mass = 300, walk = 1.5, run = 5,
    diet = "herbivore", sight = 60, hearing = 60, smell = 0, health = 120, aggression = 0, fear_of_fire = 0.5,
    fear_of_player = 0, thirst = 0, resist = { cold = 0.8, heat = 0.3, impact = 0.5 }, magical = true,
    mana = "water", motes = 30, color = { 0.3, 0.5, 0.9 }, density = 0, habitat = {}, growth = 0,
  },
  {
    id = "wisp", summoned = true, name = "Wisp", length = 0.4, mass = 0.1, walk = 2, run = 8, flies = true, cruise = 3,
    diet = "herbivore", sight = 80, hearing = 40, smell = 0, health = 10, aggression = 0, fear_of_fire = 0,
    fear_of_player = 0, thirst = 0, magical = true, mana = "light", motes = 8, color = { 1, 1, 0.8 },
    density = 0, habitat = {}, growth = 0,
  },
  -- The Ashen's creatures (never wild).
  {
    id = "cinder_hound", ashen = true, hostile = true, sprite = "hound", name = "Cinder hound", length = 1.2, mass = 30,
    walk = 2, run = 11, diet = "carnivore", pack = true, sight = 120, hearing = 150, smell = 200, health = 40,
    aggression = 1, fear_of_fire = 0, fear_of_player = 0, thirst = 0, stamina = 300, activity = "any",
    resist = { heat = 1, smoke = 1 }, color = { 0.24, 0.2, 0.19 }, density = 0, habitat = {}, growth = 0,
    group = { 3, 5 }, harm = { "heat", 6 }, strike = "embers", colours = { fire = 1, water = -0.6 },
    weakness = "water",
  },
  {
    id = "ash_golem", ashen = true, hostile = true, sprite = "golem", name = "Ash golem", length = 2.4, mass = 400,
    walk = 1, run = 2, diet = "carnivore", sight = 60, hearing = 60, smell = 0, health = 200, aggression = 1,
    fear_of_fire = 0, fear_of_player = 0, thirst = 0, stamina = 600, activity = "any",
    resist = { heat = 0.8, impact = 0.3, smoke = 1 }, color = { 0.4, 0.38, 0.36 }, density = 0, habitat = {},
    growth = 0, harm = { "impact", 18 }, strike = "slam", regrows = 4, colours = { fire = 0.8, water = -0.6 },
    weakness = "water",
  },
  {
    id = "ashen_acolyte", ashen = true, hostile = true, sprite = "acolyte", name = "Ashen acolyte", length = 1.7,
    mass = 65, walk = 1.4, run = 4.5, diet = "omnivore", sight = 90, hearing = 100, smell = 0, health = 60,
    aggression = 1, fear_of_fire = 0.2, fear_of_player = 0, thirst = 0, stamina = 120, activity = "any",
    range = 18, flee_below = 0.3, color = { 0.22, 0.2, 0.24 }, density = 0, habitat = {}, growth = 0,
    harm = { "heat", 8 }, strike = "bolt", mana = "fire", colours = { fire = 0.5, earth = -0.5 }, weakness = "earth",
  },
  {
    id = "smoke_wraith", ashen = true, hostile = true, sprite = "wraith", name = "Smoke wraith", length = 1.6,
    mass = 5, walk = 4, run = 13, flies = true, cruise = 6, reach_air = true, diet = "carnivore", sight = 140,
    hearing = 120, smell = 0, health = 35, aggression = 1, fear_of_fire = 0, fear_of_player = 0, thirst = 0,
    stamina = 400, activity = "any", resist = { impact = 0.7, smoke = 1, heat = 0.5 }, color = { 0.5, 0.49, 0.5 },
    density = 0, habitat = {}, growth = 0, harm = { "magic", 4 }, strike = "veil",
    colours = { fire = 0.6, storm = -0.8 }, weakness = "storm",
  },
  {
    id = "blighted_wolf", ashen = true, hostile = true, blight = true, name = "Blighted wolf", length = 1.4, mass = 40,
    walk = 1.8, run = 10, diet = "carnivore", pack = true, sight = 90, hearing = 150, smell = 300, health = 60,
    aggression = 1, fear_of_fire = 0.5, fear_of_player = 0, thirst = 0, stamina = 150, activity = "any",
    resist = { cold = 0.6 }, color = { 0.36, 0.38, 0.3 }, density = 0, habitat = {}, growth = 0, group = { 2, 4 },
    harm = { "poison", 7 }, strike = "bite", colours = { life = -0.8 }, weakness = "life",
  },
  {
    id = "blighted_boar", ashen = true, hostile = true, blight = true, name = "Blighted boar", length = 1.5,
    mass = 90, walk = 1.3, run = 9, diet = "omnivore", sight = 40, hearing = 120, smell = 250, health = 90,
    aggression = 1, fear_of_fire = 0.5, fear_of_player = 0, thirst = 0, stamina = 60, activity = "any",
    resist = { impact = 0.2 }, color = { 0.3, 0.29, 0.22 }, density = 0, habitat = {}, growth = 0,
    harm = { "poison", 9 }, strike = "bite", colours = { life = -0.8 }, weakness = "life",
  },
  {
    id = "raider", ashen = true, hostile = true, sprite = "raider", name = "Raider", length = 1.7, mass = 70, walk = 1.4,
    run = 6, diet = "omnivore", sight = 100, hearing = 120, smell = 0, health = 70, aggression = 1,
    fear_of_fire = 0.4, fear_of_player = 0, thirst = 0, stamina = 90, activity = "any", range = 16,
    color = { 0.45, 0.35, 0.27 }, density = 0, habitat = {}, growth = 0, group = { 3, 5 },
    harm = { "impact", 7 }, strike = "throw", yield_below = 0.3, colours = {}, weakness = "storm",
  },
}
