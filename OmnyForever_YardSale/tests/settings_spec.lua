local H = require("harness")
local Settings = H.loadCore().Settings

H.test("a new account sells nothing by itself", function()
  H.eq(Settings.Open(nil), { auto = false, verdict = false, quality = 2, marks = {}, worn = {} })
end)

H.test("saved values stay, junk goes", function()
  local db = Settings.Open({ auto = true, verdict = "yes", quality = 7, marks = { [1] = "sell", [2] = "burn", x = "keep" },
    worn = { A = { [5] = true }, B = 3 } })
  H.eq(db, { auto = true, verdict = false, quality = 2, marks = { [1] = "sell" }, worn = { A = { [5] = true } } })
end)

H.test("an Alt-click goes round: sell, keep, none", function()
  H.eq({ Settings.NextMark(nil), Settings.NextMark("sell"), tostring(Settings.NextMark("keep")) }, { "sell", "keep", "nil" })
end)
