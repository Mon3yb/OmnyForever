-- Copper as text.
local H = require("harness")
local ns = H.loadCore()
local M = ns.Money

print("Money")

H.test("copper as gold, silver and copper, leaving out leading zero units", function()
  H.eq({ M.Text(0), M.Text(64), M.Text(3300), M.Text(3464), M.Text(10950), M.Text(10900), M.Text(1000000) },
    { "0c", "64c", "33s", "34s 64c", "1g 09s 50c", "1g 09s", "100g" })
end)

H.test("signed for a Gain or a difference", function()
  H.eq({ M.Signed(1060), M.Signed(-250), M.Signed(0) }, { "+10s 60c", "-2s 50c", "0c" })
end)

H.test("short money: whole silver from one gold on", function()
  H.eq({ M.Short(71685), M.Short(13387), M.Short(9950), M.Short(70000), M.Short(9999), M.Short(0) },
    { "7g 17s", "1g 34s", "99s 50c", "7g", "99s 99c", "0c" })
end)
