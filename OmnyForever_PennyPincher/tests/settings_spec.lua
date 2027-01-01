local H = require("harness")
local Settings = H.loadCore().Settings
print("Settings")

H.test("a new account: everything on, Caution normal, Auctionator's column, not told of it yet", function()
  H.eq(Settings.Open(nil),
    { enabled = true, rows = true, marks = true, usual = true, caution = "normal", column = true, panel = false, told = false })
end)

H.test("what was saved stays, junk gets the default", function()
  H.eq(Settings.Open({ enabled = false, marks = "yes", caution = "loud", usual = false, column = 1, auctionator = "window", told = true }),
    { enabled = false, rows = true, marks = true, usual = false, caution = "normal", column = true, panel = false, told = true })
  H.eq(Settings.Open({ caution = "high" }).caution, "high")
end)

H.test("the one choice of the first test builds carries over", function()
  local function places(choice)
    local db = Settings.Open({ auctionator = choice })
    return { db.column, db.panel, db.auctionator == nil }
  end
  H.eq(places("column"), { true, false, true })
  H.eq(places("panel"), { false, true, true })
  H.eq(places("off"), { false, false, true })
end)

H.test("Auctionator's tab stays as it is until the player was told, and with PennyPincher off", function()
  local db = Settings.Open(nil)
  local function shows() local c, p = Settings.Selling(db); return { c, p } end
  H.eq(shows(), { false, false })
  db.told = true
  H.eq(shows(), { true, false })
  db.panel = true
  H.eq(shows(), { true, true })
  db.enabled = false
  H.eq(shows(), { false, false })
end)
