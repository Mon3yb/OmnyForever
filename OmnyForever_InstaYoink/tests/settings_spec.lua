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
