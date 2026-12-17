local H = require("harness")
local ns = H.loadCore()
local Settings = ns.Settings
print("Settings")

H.test("a new account gets the defaults", function()
  H.eq(Settings.Open(nil), { enabled = true, point = "TOP", relPoint = "TOP", x = 0, y = -160 })
end)

H.test("the stand-alone LootWatch's settings are kept as they are", function()
  local db = { enabled = false, point = "CENTER", relPoint = "CENTER", x = 12.5, y = 40 }
  H.eq(Settings.Open(db), { enabled = false, point = "CENTER", relPoint = "CENTER", x = 12.5, y = 40 })
end)

H.test("a broken place goes back to the default, enabled stays", function()
  H.eq(Settings.Open({ enabled = false, point = "NOWHERE", relPoint = "TOP", x = 0, y = 0 }),
    { enabled = false, point = "TOP", relPoint = "TOP", x = 0, y = -160 })
  H.eq(Settings.Open({ enabled = "yes" }).enabled, true)
end)

H.test("Reset position keeps enabled", function()
  local db = { enabled = false, point = "LEFT", relPoint = "LEFT", x = 5, y = 5 }
  Settings.ResetPlace(db)
  H.eq(db, { enabled = false, point = "TOP", relPoint = "TOP", x = 0, y = -160 })
end)
