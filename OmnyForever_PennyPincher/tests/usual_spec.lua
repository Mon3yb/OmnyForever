local H = require("harness")
local Usual = H.loadCore().Usual
print("Usual Price")

local function days(first, ...)
  local out = {}
  for i, price in ipairs({ ... }) do out[i] = { rawDay = first - i + 1, minSeen = price } end
  return out
end

H.test("the median of the days before today", function()
  -- Mageweave Cloth, 2026-12-26 back to 12-21.
  local h = days(2551, 299, 480, 467, 462, 467, 448)
  H.eq(Usual.Price(h, 2551), 467)
  H.eq(Usual.Compare(299, 467), "low")
end)

H.test("one crazy day does not move it", function()
  H.eq(Usual.Price(days(9, 390000, 134, 219, 150), 10), 184)
end)

H.test("too few or too old days: none", function()
  H.eq(Usual.Price(days(10, 5, 5, 5), 10) == nil, true)
  H.eq(Usual.Price(days(10, 5, 5, 5), 40) == nil, true)
  H.eq(Usual.Price({}, 10) == nil, true)
end)

H.test("at most 7 days", function()
  H.eq(Usual.Price(days(9, 1, 1, 1, 1, 9, 9, 9, 9, 9, 9, 9), 10), 1)
end)

H.test("only far from it counts", function()
  H.eq({ Usual.Compare(3898, 2223), Usual.Compare(200, 190) == nil, Usual.Compare(5, nil) == nil, Usual.Compare(0, 9) == nil },
    { "high", true, true, true })
end)
