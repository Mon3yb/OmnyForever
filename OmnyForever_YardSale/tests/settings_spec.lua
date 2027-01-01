local H = require("harness")
local Settings = H.loadCore().Settings

H.test("a new account sells nothing by itself", function()
  H.eq(Settings.Open(nil), { auto = false, boe = false, sort = "rarity", signs = "marks", rarity = {}, marks = {}, worn = {}, agreed = {} })
end)

H.test("saved values stay, junk goes", function()
  local db = Settings.Open({ auto = true, rarity = { [0] = true, [2] = false, [3] = "yes", [5] = true, [7] = true, x = true }, marks = { [1] = "sell", [2] = "burn", x = "keep" },
    worn = { A = { [5] = true }, B = 3 } })
  H.eq(db, { auto = true, boe = false, sort = "rarity", signs = "marks", rarity = { [0] = true, [5] = true }, marks = { [1] = "sell" }, worn = { A = { [5] = true } }, agreed = {} })
end)

H.test("the first test builds' switch and limit become switches", function()
  H.eq(Settings.Open({ verdict = true, quality = 3 }).rarity, { [2] = true, [3] = true })
  local db = Settings.Open({ verdict = false, quality = 4 })
  H.eq({ db.rarity, tostring(db.verdict), tostring(db.quality) }, { {}, "nil", "nil" })
end)

H.test("where Sell would not count a click leaves it out", function()
  H.eq({ Settings.NextMark(nil, "set"), Settings.NextMark("sell", "set"), tostring(Settings.NextMark("keep", "set")) }, { "keep", "keep", "nil" })
end)

H.test("a click goes round: sell, keep, none", function()
  H.eq({ Settings.NextMark(nil), Settings.NextMark("sell"), tostring(Settings.NextMark("keep")) }, { "sell", "keep", "nil" })
end)
