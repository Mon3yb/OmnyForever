local H = require("harness")
local Margin = H.loadCore().Margin
print("Margin")

local function rating(price, count, vendor, deposit, caution)
  return Margin.Of({ price = price, count = count, vendor = vendor, deposit = deposit, caution = caution }).rating
end

-- Prices of 2026-12-26/27; Deposits as the game gave them on 2026-12-27.
H.test("5 Major Healing Potions at 38s 98c, 8 hours", function()
  H.eq(Margin.Of({ price = 3898, count = 5, vendor = 1000, deposit = 5000, caution = "normal" }),
    { net = 18515, vendor = 5000, deposit = 5000, margin = 13515, each = 2703, rating = "good" })
end)

H.test("a price at the vendor's: the cut makes it a loss", function()
  local r = Margin.Of({ price = 5000, count = 2, vendor = 5000, deposit = 0, caution = "off" })
  H.eq({ r.margin, r.rating }, { -500, "loss" })
end)

H.test("exactly the vendor price after the cut is no gain", function()
  H.eq(rating(100, 1, 95, 0, "off"), "loss")
  H.eq(rating(102, 1, 95, 0, "off"), "good")
end)

H.test("20 Silk Cloth at 1s 90c: by the duration's Deposit", function()
  -- 36s 10c after the cut, the vendor pays 30s: 6s 10c.
  H.eq(rating(190, 20, 150, 750, "normal"), "thin") -- 2 hours
  H.eq(rating(200, 20, 150, 750, "normal"), "good")
  H.eq(rating(200, 20, 150, 3000, "normal"), "thin") -- 8 hours
end)

H.test("Caution: off ignores the Deposit, high wants it twice", function()
  H.eq(rating(200, 20, 150, 750, "off"), "good")
  H.eq(rating(200, 20, 150, 750, "high"), "thin")
  H.eq(rating(240, 20, 150, 750, "high"), "good")
end)

H.test("an item no vendor buys", function()
  H.eq(rating(500, 1, nil, 1), "good")
  H.eq(rating(500, 1, 0, 0), "good")
end)

H.test("no price or no count: nothing", function()
  H.eq({ Margin.Of({ price = 0, count = 1 }) == nil, Margin.Of({ price = 5, count = 0 }) == nil,
    Margin.From({ count = 0 }) == nil }, { true, true, true })
end)

H.test("From is the lowest good price", function()
  for _, caution in ipairs({ "off", "normal", "high" }) do
    for _, a in ipairs({ { 1, 5042, 1008 }, { 5, 1000, 5000 }, { 105, 150, 15750 }, { 39, 250, 9750 }, { 7, 0, 0 }, { 3, 33, 1 } }) do
      local q = { count = a[1], vendor = a[2], deposit = a[3], caution = caution }
      local from = Margin.From(q)
      H.eq(rating(from, a[1], a[2], a[3], caution), "good")
      if from > 1 then H.eq(rating(from - 1, a[1], a[2], a[3], caution) ~= "good", true) end
    end
  end
end)
