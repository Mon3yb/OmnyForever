-- Disenchant Value, Auction Value and the Verdict.
local H = require("harness")
local ns = H.loadCore()
local T, V = ns.Table, ns.Verdict

print("Verdict")

local function yield(class, quality, level) return T.Yield(T.Bucket({ class = class, quality = quality, level = level })) end
local function prices(t) return function(id) return t[id] end end

-- Green armor 36-40: Vision Dust 20s, Greater Mystic Essence 30s, Large Glowing Shard 65s
-- → 0.95 × (0.75 × 1.5 × 2000 + 0.20 × 1.5 × 3000 + 0.05 × 6500) = 0.95 × 3475 = 3301.25 → 33s 01c.
local P36 = prices({ [11137] = 2000, [11135] = 3000, [11139] = 6500 })
local G36 = yield(T.ARMOR, T.GREEN, 38)

H.test("Disenchant Value is the Materials' expected auction value minus the 5 % cut", function()
  local r = V.Of({ yield = G36, price = P36, vendor = 1000, disenchant = true })
  H.eq(r.disenchant, 3301)
end)

H.test("below the threshold the Verdict is Disenchant, above it Vendor", function()
  H.eq(V.Of({ yield = G36, price = P36, vendor = 3300, disenchant = true }).verdict, "disenchant")
  H.eq(V.Of({ yield = G36, price = P36, vendor = 3302, disenchant = true }).verdict, "vendor")
end)

H.test("a tie goes to the vendor", function()
  H.eq(V.Of({ yield = G36, price = P36, vendor = 3301, disenchant = true }).verdict, "vendor")
end)

H.test("Sorcerer Mantle (ilvl 41, vendor 34s 64c) is disenchanted, by 10s 60c", function()
  -- Vision Dust 15s, Lesser Nether Essence 25s, Small Radiant Shard 15s
  -- → 0.95 × (0.75 × 3.5 × 1500 + 0.20 × 1.5 × 2500 + 0.05 × 1500) = 0.95 × 4762.5 = 4524.4
  local r = V.Of({ yield = yield(T.ARMOR, T.GREEN, 41), vendor = 3464, disenchant = true,
    price = prices({ [11137] = 1500, [11174] = 2500, [11177] = 1500 }) })
  H.eq({ r.verdict, r.disenchant, r.vendor, r.margin }, { "disenchant", 4524, 3464, 1060 })
end)

H.test("a blue item gives its one shard", function()
  local r = V.Of({ yield = yield(T.ARMOR, T.BLUE, 42), price = prices({ [11177] = 4000 }), vendor = 3000, disenchant = true })
  H.eq({ r.verdict, r.disenchant, r.margin }, { "disenchant", 3800, 800 })
end)

H.test("an item worth more at the auction house as it is gets Auction", function()
  local r = V.Of({ yield = G36, price = P36, vendor = 1000, auction = 10000, disenchant = true })
  H.eq({ r.verdict, r.auction, r.margin }, { "auction", 9500, 9500 - 3301 })
end)

H.test("an Auction Value below the vendor price loses to the vendor", function()
  local r = V.Of({ yield = G36, price = P36, vendor = 5000, auction = 5000, disenchant = true })
  H.eq({ r.verdict, r.auction }, { "vendor", 4750 })
end)

H.test("an unpriced Material with a chance of 10 % or more makes the Verdict Unknown", function()
  local r = V.Of({ yield = G36, price = prices({ [11135] = 3000, [11139] = 6500 }), vendor = 1000, disenchant = true })
  H.eq({ r.verdict, r.disenchant, r.missing, r.margin }, { "unknown", nil, { 11137 }, nil })
end)

H.test("an unpriced Material below 10 % counts as nothing and is named", function()
  local r = V.Of({ yield = G36, price = prices({ [11137] = 2000, [11135] = 3000 }), vendor = 1000, disenchant = true })
  -- 0.95 × (2250 + 900) = 2992.5
  H.eq({ r.verdict, r.disenchant, r.ignored }, { "disenchant", 2992, { 11139 } })
end)

H.test("without anyone to disenchant it, only vendor and auction count", function()
  local r = V.Of({ yield = G36, price = P36, vendor = 1000, auction = 2000, disenchant = false })
  H.eq({ r.verdict, r.disenchant, r.auction, r.margin }, { "auction", nil, 1900, 900 })
end)

H.test("without an item price the vendor price is 0", function()
  local r = V.Of({ yield = G36, price = P36, disenchant = true })
  H.eq({ r.verdict, r.vendor }, { "disenchant", 0 })
end)

H.test("green weapons 36-40 weigh the essence: Vision Dust 20s, Greater Mystic 30s, Large Glowing 65s → 40s 85c", function()
  -- 0.95 × (0.20 × 1.5 × 2000 + 0.75 × 1.5 × 3000 + 0.05 × 6500) = 0.95 × 4300 = 4085
  local r = V.Of({ yield = yield(T.WEAPON, T.GREEN, 40), price = P36, vendor = 4084, disenchant = true })
  H.eq({ r.verdict, r.disenchant }, { "disenchant", 4085 })
  H.eq(V.Of({ yield = yield(T.WEAPON, T.GREEN, 40), price = P36, vendor = 4086, disenchant = true }).verdict, "vendor")
end)

H.test("blue 46-50 with a Large Radiant Shard at 1g 81s: threshold 1g 71s 95c", function()
  local y = yield(T.WEAPON, T.BLUE, 47)
  local p = prices({ [11178] = 18100 })
  H.eq(V.Of({ yield = y, price = p, vendor = 17194, disenchant = true }).verdict, "disenchant")
  H.eq(V.Of({ yield = y, price = p, vendor = 17196, disenchant = true }).verdict, "vendor")
end)

H.test("the Verdict other Modules get (VerdictFor): AH, vendor or DE; Unknown and none are no Verdict", function()
  H.eq({ V.Public("auction"), V.Public("vendor"), V.Public("disenchant"), V.Public("unknown"), V.Public(nil) },
    { "AH", "vendor", "DE" })
end)

-- The deposit and the caution.

H.test("the deposit is 5, 20 or 60 % of the vendor price for 2, 8 or 24 hours, rounded down", function()
  -- Measured in game 2026-12-23: an item with a vendor price of 80s 47c → 402, 1609, 4828 copper.
  H.eq({ V.Deposit(8047, 2), V.Deposit(8047, 8), V.Deposit(8047, 24) }, { 402, 1609, 4828 })
end)

H.test("the deposit is at least 1 copper", function()
  H.eq({ V.Deposit(1, 8), V.Deposit(0, 24) }, { 1, 1 })
end)

local function sell(t)
  return V.Of({ yield = G36, price = P36, disenchant = false, vendor = t.vendor, auction = t.auction, hours = t.hours,
    caution = t.caution })
end

H.test("vendor 7g, auction house 8g: 60s more is not worth 1g 40s at risk, Vendor", function()
  local r = sell({ vendor = 70000, auction = 80000, hours = 8, caution = "normal" })
  H.eq({ r.verdict, r.auction, r.deposit, r.risky, r.margin }, { "vendor", 76000, 14000, true, nil })
end)

H.test("the same for 2 hours risks only 35s: Auction", function()
  local r = sell({ vendor = 70000, auction = 80000, hours = 2, caution = "normal" })
  H.eq({ r.verdict, r.deposit, r.risky, r.margin }, { "auction", 3500, nil, 6000 })
end)

H.test("caution off: one copper more is enough", function()
  H.eq(sell({ vendor = 70000, auction = 73686, hours = 24, caution = "off" }).verdict, "auction")
end)

H.test("normal caution wants the deposit as the lead, high caution twice the deposit", function()
  -- Vendor 1g, 8 hours: deposit 20s. Auction house 1g 26s 32c → 1g 20s after the cut; 1g 47s 37c → 1g 40s.
  local function verdict(auction, caution) return sell({ vendor = 10000, auction = auction, hours = 8, caution = caution }).verdict end
  H.eq({ verdict(12631, "normal"), verdict(12632, "normal") }, { "vendor", "auction" })
  H.eq({ verdict(14735, "high"), verdict(14737, "high") }, { "vendor", "auction" })
end)

H.test("a risky auction falls back to the best of the others, disenchanting too", function()
  -- Disenchant 3301; auction house 3600 → 3420, 119 more; vendor 1000 → deposit 200.
  local r = V.Of({ yield = G36, price = P36, vendor = 1000, auction = 3600, disenchant = true, hours = 8, caution = "normal" })
  H.eq({ r.verdict, r.risky, r.deposit }, { "disenchant", true, 200 })
end)

H.test("no deposit at stake when the auction does not earn the most", function()
  local r = sell({ vendor = 70000, auction = 70000, hours = 8, caution = "normal" })
  H.eq({ r.verdict, r.deposit, r.risky, r.margin }, { "vendor", nil, nil, 3500 })
end)
