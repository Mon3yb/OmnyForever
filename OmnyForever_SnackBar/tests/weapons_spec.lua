-- Weapon Snacks: which weapon a stone, oil or poison fits, its time left on
-- the weapon, and what a click does (main hand first, then the off hand, or ask).
local H = require("harness")
local ns = H.loadCore()
local Weapons, View = ns.Weapons, ns.View

print("Weapons")

local DENSE_STONE, DENSE_WEIGHT, WIZARD_OIL, INSTANT, LURE, COATING = 12404, 12643, 20749, 6947, 6530, 228980
local SWORD = { classID = 2, subclassID = 7 }
local MACE = { classID = 2, subclassID = 4 }
local DAGGER = { classID = 2, subclassID = 15 }
local POLE = { classID = 2, subclassID = 20 }
local SHIELD = { classID = 4, subclassID = 6 }
local HELD = { classID = 4, subclassID = 0 } -- a held-in-off-hand item
local SHARPENED = 1643 -- Dense Sharpening Stone's enchant

local function slots(main, off)
  return {
    { slot = 16, gear = main and main.gear, enchant = main and main.enchant },
    { slot = 17, gear = off and off.gear, enchant = off and off.enchant },
  }
end

H.test("the data has the Classic stones, oils and poisons with their enchants", function()
  H.eq({ Weapons.Info(DENSE_STONE).enchant, Weapons.Info(DENSE_STONE).duration }, { 1643, 1800 })
  H.eq(Weapons.Info(20749).name, "Brilliant Wizard Oil")
  H.eq(Weapons.Info(8928).name, "Instant Poison VI")
  H.eq(Weapons.Info(13510), nil) -- a flask is no weapon Snack
end)

H.test("a sharpening stone fits blades, a weightstone blunt weapons, oils any weapon", function()
  H.eq({ Weapons.Fits(Weapons.Info(DENSE_STONE), SWORD), Weapons.Fits(Weapons.Info(DENSE_STONE), MACE),
    Weapons.Fits(Weapons.Info(DENSE_STONE), DAGGER) }, { true, false, true })
  H.eq({ Weapons.Fits(Weapons.Info(DENSE_WEIGHT), MACE), Weapons.Fits(Weapons.Info(DENSE_WEIGHT), SWORD) }, { true, false })
  H.eq({ Weapons.Fits(Weapons.Info(WIZARD_OIL), MACE), Weapons.Fits(Weapons.Info(WIZARD_OIL), POLE),
    Weapons.Fits(Weapons.Info(WIZARD_OIL), SHIELD), Weapons.Fits(Weapons.Info(WIZARD_OIL), HELD) }, { true, false, false, false })
  H.eq({ Weapons.Fits(Weapons.Info(LURE), POLE), Weapons.Fits(Weapons.Info(LURE), SWORD) }, { true, false })
  H.eq({ Weapons.Fits(Weapons.Info(COATING), SHIELD), Weapons.Fits(Weapons.Info(COATING), SWORD) }, { true, false })
end)

H.test("dual wield, nothing on: the main hand first, both missing", function()
  local s = Weapons.State(DENSE_STONE, slots({ gear = SWORD }, { gear = SWORD }))
  H.eq({ s.eligible, s.free, s.missing, s.other, s.timer }, { { 16, 17 }, 16, true, false, nil })
  H.eq(Weapons.Plan(s, true), { kind = "apply", slot = 16 })
end)

H.test("main hand done: the off hand next, its time shown, still missing", function()
  local s = Weapons.State(DENSE_STONE, slots({ gear = SWORD, enchant = { id = SHARPENED, remaining = 1500 } }, { gear = SWORD }))
  H.eq(Weapons.Plan(s, true), { kind = "apply", slot = 17 })
  H.eq({ s.timer.remaining, s.timer.duration, s.missing }, { 1500, 1800, true })
end)

H.test("both enchanted: ask first, or without asking the one that runs out first", function()
  local s = Weapons.State(DENSE_STONE, slots({ gear = SWORD, enchant = { id = SHARPENED, remaining = 1500 } },
    { gear = SWORD, enchant = { id = 2628, remaining = 300 } })) -- Brilliant Wizard Oil
  H.eq(Weapons.Plan(s, true), { kind = "ask", slots = { 16, 17 } })
  H.eq(Weapons.Plan(s, false), { kind = "apply", slot = 17, replaces = true })
  H.eq(Weapons.PlanKey(Weapons.Plan(s, false)), "apply:17:replace")
  H.eq({ s.missing, s.other, s.timer.remaining }, { false, false, 1500 })
  H.eq(Weapons.PlanKey(Weapons.Plan(s, true)), "ask:")
end)

H.test("an imbue and a temporary enchant sit side by side: only the Snack's own layer counts", function()
  local WINDFURY, DEADLY = 1669, 7
  H.eq({ Weapons.LayerOf(Weapons.Info(INSTANT)), Weapons.LayerOf(Weapons.Info(WIZARD_OIL)) }, { "imbue", "temporary" })
  -- the client lists both layers: Windfury (imbue) on the main hand
  local list = {
    { slot = 16, gear = SWORD, enchant = { id = WINDFURY, remaining = 3540 }, layers = { imbue = { id = WINDFURY, remaining = 3540 } } },
    { slot = 17, gear = SWORD, layers = {} },
  }
  local oil = Weapons.State(WIZARD_OIL, list)
  H.eq({ oil.free, oil.missing }, { 16, true })
  H.eq(Weapons.Plan(oil, true), { kind = "apply", slot = 16 })
  -- an oil next to Windfury: the oil's own time, the off hand next
  list[1].layers.temporary = { id = 2628, remaining = 1700 }
  local again = Weapons.State(WIZARD_OIL, list)
  H.eq({ again.timer.remaining, again.free }, { 1700, 17 })
  -- a poison goes on the weapon with only an oil; one with a poison asks
  local poison = Weapons.State(INSTANT, { { slot = 16, gear = DAGGER, layers = { temporary = { id = 2628, remaining = 1700 } } },
    { slot = 17, gear = DAGGER, layers = { imbue = { id = DEADLY, remaining = 900 } } } })
  H.eq(Weapons.Plan(poison, true), { kind = "apply", slot = 16 })
  -- the client reports one enchant only: sorted by its ID
  local one = Weapons.State(WIZARD_OIL, slots({ gear = SWORD, enchant = { id = WINDFURY, remaining = 3540 } }))
  H.eq(one.free, 16)
  local unknown = Weapons.State(WIZARD_OIL, slots({ gear = SWORD, enchant = { remaining = nil } }))
  H.eq(unknown.free, nil) -- an enchant it can't name counts for either layer
end)

H.test("only the weapons it fits count: a stone with a mace in the off hand", function()
  local s = Weapons.State(DENSE_STONE, slots({ gear = SWORD, enchant = { id = SHARPENED, remaining = 900 } }, { gear = MACE }))
  H.eq({ s.eligible, s.missing }, { { 16 }, false })
  H.eq(Weapons.Plan(s, true).kind, "ask")
  local none = Weapons.State(DENSE_STONE, slots({ gear = MACE }, nil))
  H.eq(Weapons.Plan(none, true), { kind = "none" })
end)

H.test("another enchant on every weapon it fits is 'other'", function()
  local s = Weapons.State(DENSE_STONE, slots({ gear = SWORD, enchant = { id = 2628, remaining = 900 } }, nil))
  H.eq({ s.other, s.timer }, { true, nil })
  local c = View.Cell({ itemID = DENSE_STONE }, 5, nil, { lowCount = 3, warnSeconds = 120, highlightMissing = true }, nil, true, nil, s)
  H.eq({ c.covered, c.coveredLabel, c.missing, c.weapon }, { true, "other", false, true })
end)

H.test("the Bar's cell: the time on the weapon, missing while the off hand has none", function()
  local s = Weapons.State(DENSE_STONE, slots({ gear = SWORD, enchant = { id = SHARPENED, remaining = 1500 } }, { gear = SWORD }))
  local settings = { lowCount = 3, warnSeconds = 120, highlightMissing = true }
  local c = View.Cell({ itemID = DENSE_STONE }, 5, { remaining = 1500, duration = 1800 }, settings, nil, true, nil, s)
  H.eq({ c.active, c.timeText, c.missing }, { true, "25m", true })
  H.eq(View.Line(c, { remaining = 1500, duration = 1800 }), "5 in bags, 25 min left")
  local none = View.Cell({ itemID = DENSE_STONE }, 5, nil, settings, nil, true, nil,
    Weapons.State(DENSE_STONE, slots({ gear = SWORD }, nil)))
  H.eq(View.Line(none, nil), "5 in bags, not on a weapon")
end)

H.test("wizard and mana oils have 5 charges: the Bar counts the uses left", function()
  H.eq({ Weapons.Info(WIZARD_OIL).charges, Weapons.Info(20746).charges, Weapons.Info(COATING).charges }, { 5, 5, 5 })
  H.eq({ Weapons.Info(DENSE_STONE).charges, Weapons.Info(INSTANT).charges, Weapons.Info(23123).charges }, { nil, nil, nil })
  local settings = { lowCount = 3, warnSeconds = 120, highlightMissing = true }
  local s = Weapons.State(WIZARD_OIL, slots({ gear = SWORD }))
  local c = View.Cell({ itemID = WIZARD_OIL }, 13, nil, settings, nil, true, nil, s)
  H.eq({ c.count, c.countText, c.charges, c.stock }, { 13, "13", 5, "ok" })
  H.eq(View.Line(c), "13 charges in bags (5 per item), not on a weapon")
  local one = View.Cell({ itemID = WIZARD_OIL }, 1, nil, settings, nil, true, nil, s)
  H.eq({ one.stock, View.Line(one) }, { "low", "1 charge in bags (5 per item), not on a weapon" })
  local stone = View.Cell({ itemID = DENSE_STONE }, 4, nil, settings, nil, true, nil, Weapons.State(DENSE_STONE, slots({ gear = SWORD })))
  H.eq({ stone.charges, View.Line(stone) }, { nil, "4 in bags, not on a weapon" })
end)

H.test("the name of an enchant: ours, else the game's, else generic", function()
  H.eq(Weapons.EnchantName(SHARPENED), "Sharpened +8")
  H.eq(Weapons.EnchantName(9999, "Rockbiter 3"), "Rockbiter 3")
  H.eq(Weapons.EnchantName(nil), "an enchant")
end)
