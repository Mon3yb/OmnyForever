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
