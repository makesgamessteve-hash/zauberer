-- SPDX-License-Identifier: CC-BY-4.0
-- Treasure (story redesign M4): what each source gives, by chapter. A source
-- is an outpost's chest, a dungeon's goal or side room, a lore stone, a
-- lieutenant, the citadel's vault, or one of the Ashen's creatures beaten.
-- story.treasure rolls them (the same for a source and a seed).
--   rolls     how many draws from entries
--   chance    the chance of any draw at all (creatures' drops)
--   entries   { what, weight, { least, most }, from = chapter }: what is an
--             item id (into the pack), or "crystal", "scroll", "sigil" or
--             "page"; from: only from that chapter on
--   chapters  [chapter] = { { what, count } }: given every time in that
--             chapter, before the draws ("letter": that chapter's page of
--             Farrokh's letter; "relic": the source's own relic)
--   relic     the source has a relic of its own (relics below, by source)
-- needs: what each chapter's trial asks of the chapter's sources (a test
-- checks that its sources give it).
return {
  crystal = { reservoir = 5, most = 20 }, -- mana: one crystal raises the reservoir by 5, at most 20 in the game
  pages_per_revelation = 4,
  coin_instead = { crystal = 10, scroll = 15, page = 5, relic = 40, letter = 0, sigil = 20 }, -- (none left of it)
  sources = {
    outpost_chest = { rolls = 3, entries = {
      { "coin", 30, { 10, 30 } }, { "crystal", 14 }, { "scroll", 10 }, { "page", 18 }, { "spices", 8, { 1, 3 } },
      { "silk", 5, { 1, 2 } }, { "dried_meat", 8, { 2, 4 } }, { "healing_draught", 6, { 1, 2 } },
      { "artifact_core", 5, { 1, 1 }, from = 3 }, { "sigil", 3, nil, from = 3 } },
      chapters = {
        [1] = { { "crystal", 1 }, { "scroll", 1 } },
        [2] = { { "blight_sample", 2 } },
        [3] = { { "sigil", 1 } },
        [4] = { { "crystal", 1 } },
        [5] = { { "page", 1 } },
        [6] = { { "scroll", 1 } },
        [7] = { { "artifact_core", 1 } },
      } },
    dungeon_goal = { rolls = 2, relic = true, entries = {
      { "coin", 20, { 20, 60 } }, { "crystal", 16 }, { "scroll", 14 }, { "page", 16 }, { "sigil", 6 },
      { "artifact_core", 8, { 1, 1 } }, { "silk", 6, { 1, 3 } }, { "rug", 3, { 1, 1 } } },
      chapters = {
        [1] = { { "letter", 1 }, { "relic", 1 } },
        [2] = { { "letter", 1 }, { "relic", 1 }, { "healing_draught", 2 } },
        [3] = { { "letter", 1 }, { "relic", 1 } },
        [4] = { { "letter", 1 }, { "relic", 1 }, { "page", 1 } },
        [5] = { { "letter", 1 }, { "relic", 1 }, { "page", 1 } },
        [6] = { { "letter", 1 }, { "relic", 1 }, { "artifact_core", 1 } },
      } },
    dungeon_side = { rolls = 2, entries = {
      { "coin", 30, { 10, 40 } }, { "crystal", 10 }, { "scroll", 8 }, { "page", 12 }, { "silk", 8, { 1, 2 } },
      { "spices", 8, { 1, 3 } }, { "lamp_oil", 6, { 1, 2 } } } },
    lore_stone = { rolls = 0, entries = {},
      chapters = { [1] = { { "page", 1 } }, [2] = { { "page", 1 } }, [3] = { { "page", 1 } }, [4] = { { "page", 1 } },
        [5] = { { "page", 2 } }, [6] = { { "page", 1 } }, [7] = { { "page", 1 }, { "letter", 1 } } } },
    lieutenant = { rolls = 2, relic = true, entries = {
      { "crystal", 20 }, { "scroll", 20 }, { "artifact_core", 20, { 1, 2 } }, { "sigil", 10 }, { "coin", 20, { 50, 100 } } },
      chapters = { [2] = { { "relic", 1 } }, [4] = { { "relic", 1 } }, [6] = { { "relic", 1 } } } },
    citadel = { rolls = 1, entries = { { "crystal", 1 } }, chapters = { [8] = { { "letter", 1 } } } },
    -- The Ashen's creatures, beaten.
    cinder_hound = { rolls = 1, chance = 0.5, entries = { { "cinder_core", 3, { 1, 1 } }, { "coin", 1, { 1, 3 } } } },
    blighted_wolf = { rolls = 1, chance = 0.6, entries = { { "hide", 2, { 1, 1 } }, { "blight_sample", 3, { 1, 1 } } } },
    blighted_boar = { rolls = 1, chance = 0.6, entries = { { "hide", 2, { 1, 1 } }, { "blight_sample", 3, { 1, 2 } },
      { "raw_meat", 1, { 1, 2 } } } },
    ash_golem = { rolls = 1, entries = { { "artifact_core", 1, { 1, 1 } } } },
    ashen_acolyte = { rolls = 1, chance = 0.6, entries = { { "scroll", 2 }, { "crystal", 1 }, { "page", 2 } } },
    smoke_wraith = { rolls = 1, chance = 0.7, entries = { { "wraith_silk", 1, { 1, 2 } } } },
    raider = { rolls = 1, entries = { { "coin", 4, { 5, 20 } }, { "spices", 1, { 1, 2 } }, { "dyed_cloth", 1, { 1, 1 } },
      { "dried_meat", 1, { 1, 3 } } } },
  },
  -- Weaves a scroll can teach, in the order they are given.
  scrolls = { "Fire Ward", "Shield of Light", "Chain Lightning", "Tidal Wave", "Cold Ward", "Stone Skin",
    "Healing Rain", "Thunderball", "Steam Blast", "Ice Bridge", "Blink", "Fire Rain" },
  -- Relics: one of each, from its source. power: reservoir (mana), channel
  -- (mana a second), ward = { harm = share it turns aside }.
  relics = {
    { id = "compass", source = "dungeon:camp", name = "Farrokh's compass",
      text = "Its needle points to the nearest ley line. Mana comes to you faster.", power = { channel = 2 } },
    { id = "reed_amulet", source = "dungeon:herbalist", name = "The Reed Mother's amulet",
      text = "Woven of river reeds that never dry. Poison takes less of you.", power = { ward = { poison = 0.3 } } },
    { id = "lodestone", source = "dungeon:hermit", name = "The hermit's lodestone",
      text = "Heavy as a sleeping mountain. Your reservoir holds more.", power = { reservoir = 10 } },
    { id = "drowned_bell", source = "dungeon:navigator", name = "The drowned bell",
      text = "It rings with the tide even on dry land. Heat takes less of you.", power = { ward = { heat = 0.25 } } },
    { id = "star_glass", source = "dungeon:astronomer", name = "The star-glass",
      text = "Through it the night is never dark. Your reservoir holds more.", power = { reservoir = 10 } },
    { id = "silent_ring", source = "dungeon:silent", name = "The silent one's ring",
      text = "It makes no sound, not even when dropped. Mana comes to you faster.", power = { channel = 3 } },
    { id = "widow_veil", source = "lieutenant:cinder", name = "The Cinder Widow's veil",
      text = "Grey lace that never burns. Heat and smoke take less of you.",
      power = { ward = { heat = 0.3, smoke = 0.3 } } },
    { id = "censer", source = "lieutenant:smoke", name = "The censer of seven towns",
      text = "Seven names are scratched on it. Magic takes less of you.", power = { ward = { magic = 0.25 } } },
    { id = "silt_crown", source = "lieutenant:silt", name = "The Silt King's crown",
      text = "Mud that set into a crown. Your reservoir holds more.", power = { reservoir = 15 } },
  },
  -- What each chapter's trial needs of the chapter's sources (story redesign
  -- section 4): the first fights and the first ward; antidotes; the first
  -- summoning; rain called by ritual; reading the sky; the void's weaves;
  -- the ash ward.
  needs = {
    [1] = { crystal = 1, scroll = 1 },
    [2] = { blight_sample = 2 },
    [3] = { sigil = 1 },
    [4] = { crystal = 1, page = 1 },
    [5] = { page = 2 },
    [6] = { scroll = 1, artifact_core = 1 },
    [7] = { artifact_core = 1 },
  },
}
