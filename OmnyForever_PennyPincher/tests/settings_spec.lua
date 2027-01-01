local H = require("harness")
local Settings = H.loadCore().Settings
print("Settings")

H.test("a new account: everything on, Caution normal, Auctionator's column, not told of it yet", function()
  H.eq(Settings.Open(nil),
    { enabled = true, rows = true, marks = true, usual = true, caution = "normal", auctionator = "column", told = false })
end)

H.test("what was saved stays, junk gets the default", function()
  H.eq(Settings.Open({ enabled = false, marks = "yes", caution = "loud", usual = false, auctionator = "window", told = true }),
    { enabled = false, rows = true, marks = true, usual = false, caution = "normal", auctionator = "column", told = true })
  H.eq(Settings.Open({ caution = "high" }).caution, "high")
  H.eq(Settings.Open({ auctionator = "panel" }).auctionator, "panel")
end)

H.test("Auctionator's tab stays as it is until the player was told, and with PennyPincher off", function()
  local db = Settings.Open(nil)
  H.eq(Settings.Place(db), "off")
  db.told = true
  H.eq(Settings.Place(db), "column")
  db.auctionator = "panel"
  H.eq(Settings.Place(db), "panel")
  db.enabled = false
  H.eq(Settings.Place(db), "off")
end)
