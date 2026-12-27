local H = require("harness")
local Settings = H.loadCore().Settings
print("Settings")

H.test("a new account: everything on, Caution normal", function()
  H.eq(Settings.Open(nil), { enabled = true, rows = true, marks = true, usual = true, caution = "normal" })
end)

H.test("what was saved stays, junk gets the default", function()
  H.eq(Settings.Open({ enabled = false, marks = "yes", caution = "loud", usual = false }),
    { enabled = false, rows = true, marks = true, usual = false, caution = "normal" })
  H.eq(Settings.Open({ caution = "high" }).caution, "high")
end)
