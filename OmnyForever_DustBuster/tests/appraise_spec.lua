-- Appraise: one item from what the client says to its Verdict and tooltip context.
local H = require("harness")
local ns = H.loadCore()
local A = ns.Appraise

print("Appraise")

local MANTLE = { id = 9881, class = 4, quality = 2, level = 41, vendor = 3464, bind = 2 }
local PRICES = { [11137] = 1500, [11174] = 2500, [11177] = 1500 }
local AGES = { [11137] = 1, [11174] = 3, [11177] = 0 }
local function ctx(t)
  t.price = t.price or function(id) return PRICES[id] end
  t.age = t.age or function(id) return AGES[id] end
  return t
end

H.test("Sorcerer Mantle on an Enchanter with 150 skill: Disenchant, verified, prices up to 3 days old", function()
  local a = A.Of(MANTLE, ctx({ skill = 150, bound = true }))
  H.eq({ a.result.verdict, a.result.disenchant, a.bucket.key, a.context.verified, a.context.age, a.context.by },
    { "disenchant", 4524, "2:armor:41-45", true, 3, "you" })
end)

H.test("an unbound item is also offered at the auction house, and that price's age counts", function()
  local prices = { [9881] = 20000, [11137] = 1500, [11174] = 2500, [11177] = 1500 }
  local ages = { [9881] = 5, [11137] = 1, [11174] = 3, [11177] = 0 }
  local a = A.Of(MANTLE, ctx({ skill = 150, bound = false, price = function(id) return prices[id] end,
    age = function(id) return ages[id] end }))
  H.eq({ a.result.verdict, a.result.auction, a.context.age }, { "auction", 19000, 5 })
end)

H.test("a bound item is not offered at the auction house", function()
  local a = A.Of(MANTLE, ctx({ skill = 150, bound = true, price = function(id) return id == 9881 and 20000 or PRICES[id] end }))
  H.eq(a.result.auction, nil)
end)

H.test("a price Auctionator says no age for is older than 21 days", function()
  local a = A.Of(MANTLE, ctx({ skill = 150, bound = true, age = function(id) if id == 11174 then return false end return 1 end }))
  H.eq(a.context.ageOver, true)
end)

H.test("a price whose age cannot be read is not called old", function()
  local a = A.Of(MANTLE, ctx({ skill = 150, bound = true, age = function() return nil end }))
  H.eq({ a.context.ageOver, a.context.age }, { nil, nil })
end)

H.test("without Auctionator the context says so", function()
  local a = A.Of(MANTLE, ctx({ skill = 150, bound = true, noPrices = true, price = function() return nil end }))
  H.eq({ a.result.verdict, a.context.noPrices }, { "unknown", true })
end)

H.test("a bound item on an Enchanter whose skill is too low keeps its Disenchant Value and names the skill", function()
  local a = A.Of(MANTLE, ctx({ skill = 100, bound = true }))
  H.eq({ a.result.verdict, a.result.disenchant, a.result.vendor, a.context.need, a.context.have, a.context.bound },
    { "disenchant", 4524, 3464, 125, 100, true })
end)

H.test("a bound item on a character without enchanting: Vendor, no Disenchant Value, no Auction Value", function()
  local prices = { [9881] = 20000, [11137] = 1500, [11174] = 2500, [11177] = 1500 }
  local a = A.Of(MANTLE, ctx({ bound = true, price = function(id) return prices[id] end }))
  H.eq({ a.result.verdict, a.result.disenchant, a.result.auction, a.result.vendor, a.context.bound, a.context.age },
    { "vendor", nil, nil, 3464, true, nil })
end)

H.test("an unbound item on a character who cannot disenchant it gets one, by no Enchanter known", function()
  local a = A.Of(MANTLE, ctx({ bound = false }))
  H.eq({ a.result.verdict, a.context.by }, { "disenchant", nil })
end)

H.test("without the bound state, the bind type decides (when picked up and quest are bound)", function()
  H.eq(A.Of({ id = 1, class = 4, quality = 2, level = 41, vendor = 100, bind = 1 }, ctx({})).context.bound, true)
  H.eq(A.Of({ id = 1, class = 4, quality = 2, level = 41, vendor = 100, bind = 4 }, ctx({})).context.bound, true)
  H.eq(A.Of({ id = 1, class = 4, quality = 2, level = 41, vendor = 100, bind = 2 }, ctx({})).result.verdict, "disenchant")
end)

H.test("a Bucket with Own Rates in use: valued by them, and the tooltip says own rates, n", function()
  local own = { materials = { { id = 11137, chance = 1, min = 4, max = 4, avg = 4 } }, verified = true }
  local a = A.Of(MANTLE, ctx({ skill = 150, bound = true, pick = function(bucket)
    assert(bucket.key == "2:armor:41-45")
    return own, 31
  end }))
  -- 0.95 × 4 × 1500 = 5700
  H.eq({ a.result.disenchant, a.context.own }, { 5700, 31 })
end)

H.test("an item that cannot be disenchanted has no Verdict", function()
  H.eq(A.Of({ id = 2, class = 15, quality = 2, level = 41, vendor = 100 }, ctx({ skill = 300 })), nil)
end)

H.test("the settings reach the Verdict: the auction's length and the caution", function()
  -- Vendor 34s 64c, disenchanting 45s 24c, auction house 60s → 57s: 11s 76c more. Deposit 8 h 6s 92c, 24 h 20s 78c.
  local prices = { [9881] = 6000, [11137] = 1500, [11174] = 2500, [11177] = 1500 }
  local function verdict(settings)
    local r = A.Of(MANTLE, ctx({ skill = 150, bound = false, settings = settings, price = function(id) return prices[id] end })).result
    return r.verdict, r.deposit
  end
  H.eq({ verdict({ hours = 8, caution = "normal" }) }, { "auction", 692 })
  H.eq({ verdict({ hours = 24, caution = "normal" }) }, { "disenchant", 2078 })
  H.eq({ verdict({ hours = 24, caution = "off" }) }, { "auction", 2078 })
end)

H.test("only an unbound item can be sold at the auction house", function()
  H.eq({ A.Of(MANTLE, ctx({ skill = 150, bound = false })).context.sellable,
    A.Of(MANTLE, ctx({ skill = 150, bound = true })).context.sellable }, { true, nil })
end)

H.test("Show Disenchant always: a bound item this character cannot disenchant says what it would give, still Vendor", function()
  local always = { showDisenchant = "always" }
  local a = A.Of(MANTLE, ctx({ bound = true, settings = always }))
  H.eq({ a.result.verdict, a.result.disenchant, a.context.wouldGive, a.context.age }, { "vendor", nil, 4524, 3 })
  a = A.Of(MANTLE, ctx({ bound = true, settings = always, price = function() return nil end }))
  H.eq({ a.result.verdict, a.context.wouldGive }, { "vendor", false }, "no prices")
  H.eq(A.Of(MANTLE, ctx({ bound = true, settings = { showDisenchant = "possible" } })).context.wouldGive, nil)
end)

H.test("white and legendary gear: vendor or auction house, no Verdict", function()
  local function plain(item, auction, bound)
    local r = A.Plain(item, { bound = bound, price = function() return auction end })
    return r and r.verdict
  end
  local white = { id = 1, class = 4, quality = 1, level = 20, vendor = 300 }
  H.eq(A.Of(white, { price = function() end }), nil)
  H.eq(plain(white, 200, false), "vendor")
  H.eq(plain(white, 2000, false), "auction")
  H.eq(plain(white, 2000, true), "vendor")
  H.eq(plain({ id = 1, class = 2, quality = 5, level = 60, vendor = 300 }, 200, false), "vendor")
  H.eq(plain({ id = 1, class = 7, quality = 1, vendor = 300 }, 200, false), nil)
  H.eq(plain({ id = 1, class = 4, quality = 2, vendor = 300 }, 200, false), nil)
  H.eq(plain({ id = 1, class = 4, quality = 1, vendor = 0 }, nil, true), nil)
end)
