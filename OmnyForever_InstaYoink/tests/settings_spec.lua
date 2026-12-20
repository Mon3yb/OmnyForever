-- Core/Settings.lua: InstaYoinkDB, per account.
local H = require("harness")
local ns = H.loadCore()
local Settings = ns.Settings

print("Settings")

H.test("first start: Fast Loot on, BoP left behind in a group", function()
  local db = {}
  local s = Settings.Open(db)
  H.eq(s:FastLoot(), true)
  H.eq(s:BoP(), "group")
  H.eq(db.version, 1)
end)

H.test("the choices are kept in the saved table", function()
  local db = {}
  local s = Settings.Open(db)
  s:SetFastLoot(false)
  s:SetBoP("always")
  local again = Settings.Open(db)
  H.eq(again:FastLoot(), false)
  H.eq(again:BoP(), "always")
end)

H.test("an unknown BoP value is refused, a broken saved one falls back to 'group'", function()
  local s = Settings.Open({})
  H.eq(s:SetBoP("sometimes"), false)
  H.eq(s:BoP(), "group")
  H.eq(Settings.Open({ version = 1, fastLoot = "yes", bop = 7 }):BoP(), "group")
  H.eq(Settings.Open({ version = 1, fastLoot = "yes", bop = 7 }):FastLoot(), true)
end)

H.test("Own auto-loot: off at first, kept, a broken one falls back to off", function()
  local db = {}
  local s = Settings.Open(db)
  H.eq({ s:OwnLoot(), s:SavedAutoLoot() }, { false, nil })
  s:SetOwnLoot(true)
  s:SetSavedAutoLoot(true)
  local again = Settings.Open(db)
  H.eq({ again:OwnLoot(), again:SavedAutoLoot() }, { true, true })
  again:SetSavedAutoLoot(nil)
  H.eq(db.gameAutoLoot, nil)
  local broken = Settings.Open({ ownLoot = "yes", gameAutoLoot = 1 })
  H.eq({ broken:OwnLoot(), broken:SavedAutoLoot() }, { false, nil })
end)

H.test("first start: the Feed on, from grey quality, with money, at its default place", function()
  local s = Settings.Open({})
  H.eq({ s:Feed(), s:MinQuality(), s:ShowMoney(), s:Position() }, { true, 0, true })
end)

H.test("the Feed settings are kept; a broken one falls back to its default", function()
  local db = {}
  local s = Settings.Open(db)
  s:SetFeed(false)
  s:SetShowMoney(false)
  H.eq(s:SetMinQuality(3), true)
  H.eq(s:SetMinQuality(9), false)
  s:SetPosition("BOTTOMRIGHT", "BOTTOMRIGHT", -40.5, 200)
  local again = Settings.Open(db)
  H.eq({ again:Feed(), again:ShowMoney(), again:MinQuality(), again:Position() },
    { false, false, 3, { point = "BOTTOMRIGHT", relPoint = "BOTTOMRIGHT", x = -40.5, y = 200 } })
  again:ResetPosition()
  H.eq(Settings.Open(db):Position(), nil)
  local broken = Settings.Open({ feed = 1, minQuality = "rare", money = "yes", position = { point = 3 } })
  H.eq({ broken:Feed(), broken:MinQuality(), broken:ShowMoney(), broken:Position() }, { true, 0, true })
end)

H.test("first start: both prices on a Toast and the Verdict chip on", function()
  local s = Settings.Open({})
  H.eq({ s:Prices(), s:Chip() }, { "both", true })
end)

H.test("the price setting and the chip switch are kept; unknown or broken ones fall back", function()
  local db = {}
  local s = Settings.Open(db)
  H.eq({ s:SetPrices("ah"), s:SetPrices("gold") }, { true, false })
  s:SetChip(false)
  local again = Settings.Open(db)
  H.eq({ again:Prices(), again:Chip() }, { "ah", false })
  local broken = Settings.Open({ prices = 3, chip = "no" })
  H.eq({ broken:Prices(), broken:Chip() }, { "both", true })
end)

-- Always Yoink ------------------------------------------------------------------------

H.test("first start: the Always Yoink list is empty (no seed entries)", function()
  local s = Settings.Open({})
  H.eq({ s:Always(), s:IsAlways(1000013) }, { {}, false })
end)

H.test("Always Yoink: an item is added once, listed by item ID and removed again", function()
  local s = Settings.Open({})
  H.eq({ s:AddAlways(1000013), s:AddAlways(12345), s:AddAlways(1000013) }, { true, true, false })
  H.eq({ s:Always(), s:IsAlways(1000013), s:IsAlways(2589) }, { { 12345, 1000013 }, true, false })
  H.eq({ s:RemoveAlways(12345), s:RemoveAlways(12345) }, { true, false })
  H.eq(s:Always(), { 1000013 })
end)

H.test("Always Yoink: no item ID, a broken one or a text is refused", function()
  local s = Settings.Open({})
  H.eq({ s:AddAlways(nil), s:AddAlways(0), s:AddAlways(-3), s:AddAlways(1.5), s:AddAlways("12345") },
    { false, false, false, false, false })
  H.eq({ s:Always(), s:IsAlways("12345"), s:RemoveAlways("x") }, { {}, false, false })
end)

H.test("Always Yoink: the list is kept in the saved table, per account", function()
  local db = {}
  Settings.Open(db):AddAlways(1000013)
  local again = Settings.Open(db)
  H.eq({ again:Always(), again:IsAlways(1000013) }, { { 1000013 }, true })
  H.eq(again:AlwaysSet(), { [1000013] = true })
end)

H.test("Always Yoink: junk in the saved list is dropped, a broken list is empty", function()
  local s = Settings.Open({ always = { [1000013] = true, [0] = true, [2.5] = true, x = true, [12345] = "yes", [7] = false } })
  H.eq(s:Always(), { 1000013 })
  H.eq(Settings.Open({ always = "junk" }):Always(), {})
end)

-- The Feed look -----------------------------------------------------------------------

H.test("the Feed's strata: one of the client's frame strata, Dialog at first; junk is the default", function()
  local db = {}
  local s = Settings.Open(db)
  H.eq(Settings.STRATA, { "LOW", "MEDIUM", "HIGH", "DIALOG", "FULLSCREEN_DIALOG", "TOOLTIP" })
  H.eq(s:Look().strata, "DIALOG")
  H.eq({ s:SetLook("strata", "HIGH"), s:SetLook("strata", "high"), s:SetLook("strata", 2), s:SetLook("strata", "PARENT") },
    { true, false, false, false })
  H.eq(Settings.Open(db):Look().strata, "HIGH")
  H.eq(Settings.Open({ look = { strata = "TOPMOST" } }):Look().strata, "DIALOG")
  H.eq(Settings.Open({ look = { strata = {} } }):Look().strata, "DIALOG")
end)

H.test("a step of the strata goes to the next one of the list, no further than its ends", function()
  local s = Settings.Open({})
  H.eq({ s:StepLook("strata", 1), s:Look().strata }, { true, "FULLSCREEN_DIALOG" })
  H.eq({ s:StepLook("strata", 1), s:Look().strata }, { true, "TOOLTIP" })
  H.eq({ s:StepLook("strata", 1), s:Look().strata }, { false, "TOOLTIP" })
  for _ = 1, 9 do s:StepLook("strata", -1) end
  H.eq({ s:StepLook("strata", -1), s:Look().strata }, { false, "LOW" })
end)

H.test("first start: the Feed look is today's look", function()
  H.eq(Settings.Open({}):Look(), { scale = 1, opacity = 0.97, width = 290, life = 10, maxToasts = 6, grow = "up",
    icons = true, priceLine = true, strata = "DIALOG" })
end)

H.test("the Feed look is kept per account; a number is fitted into its range", function()
  local db = {}
  local s = Settings.Open(db)
  H.eq({ s:SetLook("scale", 1.25), s:SetLook("width", 999), s:SetLook("life", 1), s:SetLook("grow", "down"),
    s:SetLook("icons", false), s:SetLook("priceLine", false) }, { true, true, true, true, true, true })
  H.eq(Settings.Open(db):Look(), { scale = 1.25, opacity = 0.97, width = 380, life = 3, maxToasts = 6, grow = "down",
    icons = false, priceLine = false, strata = "DIALOG" })
end)

H.test("the Feed look refuses an unknown key or a wrong kind of value", function()
  local s = Settings.Open({})
  H.eq({ s:SetLook("colour", 1), s:SetLook("scale", "big"), s:SetLook("grow", "left"), s:SetLook("icons", 1),
    s:SetLook("maxToasts", 0 / 0) }, { false, false, false, false, false })
  H.eq(s:Look(), Settings.Open({}):Look())
end)

H.test("a step goes to the next value of the range, also from one between two steps", function()
  local s = Settings.Open({})
  H.eq({ s:StepLook("opacity", 1), s:Look().opacity }, { true, 1 }, "0.97 up: 1")
  H.eq({ s:StepLook("opacity", 1), s:Look().opacity }, { false, 1 }, "no further than the top")
  s:SetLook("opacity", 0.97)
  s:StepLook("opacity", -1)
  H.eq(s:Look().opacity, 0.95, "0.97 down: 0.95")
  for _ = 1, 3 do s:StepLook("scale", -1) end
  H.eq(s:Look().scale, 0.85)
  for _ = 1, 20 do s:StepLook("scale", 1) end
  H.eq(s:Look().scale, 1.6)
  for _ = 1, 30 do s:StepLook("scale", -1) end
  H.eq(s:Look().scale, 0.6, "steps of 0.05 add up to the bottom exactly")
  s:StepLook("width", 1)
  s:StepLook("maxToasts", -1)
  s:StepLook("life", 1)
  H.eq({ s:Look().width, s:Look().maxToasts, s:Look().life }, { 300, 5, 11 })
  H.eq({ s:StepLook("grow", 1), s:StepLook("icons", 1) }, { false, false }, "only numbers step")
end)

H.test("Reset look: back to today's look; junk in the saved look is dropped", function()
  local db = {}
  local s = Settings.Open(db)
  s:SetLook("width", 340)
  s:SetLook("grow", "down")
  s:ResetLook()
  H.eq(Settings.Open(db):Look(), Settings.LOOK_DEFAULTS)
  local broken = Settings.Open({ look = { scale = "x", opacity = 5, width = -1, life = {}, maxToasts = 8.4,
    grow = "sideways", icons = "no", priceLine = false, junk = 1 } })
  H.eq(broken:Look(), { scale = 1, opacity = 1, width = 240, life = 10, maxToasts = 8, grow = "up", icons = true,
    priceLine = false, strata = "DIALOG" })
  H.eq(Settings.Open({ look = "junk" }):Look(), Settings.LOOK_DEFAULTS)
end)
