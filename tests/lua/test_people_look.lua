-- SPDX-License-Identifier: MIT
-- How people look (assets/base/scripts/people/folk.lua): the frame of the
-- people sprite by style family, facing and step.
local folk = require("people.folk")

-- spec: npcs: Seen from every side
test.case("a person's frame by family, facing and step", function()
  local q = math.pi / 2
  -- Facing the viewer: direction 0; turned to the viewer's right: 2; away: 4; to the left: 6.
  test.expect_eq(folk.frame("persianate", 1.0, 1.0, false, 0), 0)
  test.expect_eq(folk.frame("persianate", 1.0 - q, 1.0, false, 0), 4)
  test.expect_eq(folk.frame("persianate", 1.0 + math.pi, 1.0, false, 0), 8)
  test.expect_eq(folk.frame("persianate", 1.0 + q, 1.0, false, 0), 12)
  test.expect_eq(folk.frame("persianate", 1.0 - q / 2, 1.0, false, 0), 2, "between: the three-quarter view")
  -- The family's row; an unknown family takes the first.
  test.expect_eq(folk.frame("far_east", 0, 0, false, 0), 6 * 16)
  test.expect_eq(folk.frame("nowhere", 0, 0, false, 0), 0)
  -- Walking steps twice a second; standing does not.
  test.expect_eq(folk.frame("steppe", 0, 0, true, 0.1), 3 * 16)
  test.expect_eq(folk.frame("steppe", 0, 0, true, 0.6), 3 * 16 + 1)
  test.expect_eq(folk.frame("steppe", 0, 0, false, 0.6), 3 * 16)
  -- The families are the sprite's rows, in its order.
  local sheet = load(assert(vfs.read("sprites/person.lua")), "=person", "t", {})()
  test.expect_eq(#sheet.families, #folk.FAMILIES)
  for i, f in ipairs(folk.FAMILIES) do test.expect_eq(sheet.families[i], f) end
  test.expect_eq(sheet.frames, 16 * #folk.FAMILIES)
end)
