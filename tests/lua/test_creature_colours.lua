-- SPDX-License-Identifier: MIT
-- Creatures' colours (style guide CHR-4, PAL-2): ordinary creatures keep to
-- the colours of the land, away from the eight mana colours that carry
-- meaning; magical creatures wear their mana's colour on purpose.
local data = require("ui.kit_data")

-- spec: creatures: Colours that keep their meaning
test.case("ordinary creatures do not wear the mana colours", function()
  local species = load(assert(vfs.read("data/creatures.lua")), "=creatures", "t", {})()
  local checked = 0
  for _, s in ipairs(species) do
    if not s.magical then
      checked = checked + 1
      for name, m in pairs(data.mana.normal) do
        local d = math.sqrt((s.color[1] - m[1]) ^ 2 + (s.color[2] - m[2]) ^ 2 + (s.color[3] - m[3]) ^ 2)
        test.expect(d >= 0.1, s.id .. " is too near the " .. name .. " mana colour ("
          .. string.format("%.2f", d) .. ")")
      end
    end
  end
  test.expect(checked >= 5, "the ordinary creatures were checked")
end)
