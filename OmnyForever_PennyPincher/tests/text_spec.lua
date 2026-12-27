local H = require("harness")
local ns = H.loadCore()
local Text, Margin = ns.Text, ns.Margin
print("Text")

-- Coin icons as letters.
local function plain(s)
  return s and (s:gsub("|TInterface\\MoneyFrame\\UI%-(%a)%a+Icon[^|]*|t", function(c) return c:lower() end))
end

H.test("money", function()
  H.eq({ plain(Text.Money(18515)), plain(Text.Money(10005)), plain(Text.Money(0)), plain(Text.Signed(-500)), plain(Text.Signed(0)) },
    { "1g 85s 15c", "1g 5c", "0c", "-5s", "0c" })
end)

H.test("the rows; one of them each only for more than one", function()
  local r = Margin.Of({ price = 3898, count = 5, vendor = 1000, deposit = 5000 })
  local rows = Text.Rows(r, 5)
  H.eq({ rows[1][1], plain(rows[1][2]), plain(rows[2][2]), plain(rows[3][2]), plain(rows[3][3]) },
    { "After 5% cut", "1g 85s 15c", "50s", "+1g 35s 15c", "(+27s 3c each)" })
  H.eq(Text.Rows(Margin.Of({ price = 10, count = 1 }), 1)[3][3] == nil, true)
end)

H.test("what would be fine, only when it is not", function()
  H.eq({ plain(Text.Fix({ rating = "thin" }, 527)), Text.Fix({ rating = "good" }, 527) == nil }, { "Fine from 5s 27c each.", true })
end)

H.test("the hint", function()
  H.eq({ plain(Text.Hint("low", 467)), plain(Text.Hint("high", 2223)), Text.Hint(nil, 5) == nil },
    { "Price dip: usually 4s 67c", "Usually only 22s 23c", true })
end)

H.test("what fits under the button", function()
  H.eq({ Text.Fit(74, true) }, { 3, true, 18 })
  H.eq({ Text.Fit(200, true) }, { 3, true, 20 })
  H.eq({ Text.Fit(45, false) }, { 3, false, 15 })
  H.eq({ Text.Fit(45, true) }, { 1, true, 20 })
  H.eq({ Text.Fit(20, true) }, { 1, false, 14 })
end)
