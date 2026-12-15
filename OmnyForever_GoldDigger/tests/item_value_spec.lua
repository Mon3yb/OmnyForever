-- The Item Value: what a looted item is worth, from the prices known of it.
-- `bind` is the item's bind type as the client gives it (0 none, 1 when
-- picked up, 2 when equipped, 3 when used, 4 quest).
local H = require("harness")
local ns = H.loadCore()
local ItemValue = ns.ItemValue

io.write("ItemValue\n")

H.test("an item is worth its vendor price times its count, the price source \"vendor\"", function()
  H.eq({ ItemValue.Of({ vendor = 400 }, 3) }, { 1200, "vendor" })
  H.eq({ ItemValue.Of({ vendor = 7 }, 1) }, { 7, "vendor" })
end)

H.test("an item without a vendor price is worth 0", function()
  H.eq({ ItemValue.Of({ vendor = 0 }, 5) }, { 0, "vendor" })
  H.eq({ ItemValue.Of({}, 5) }, { 0, "vendor" })
  H.eq({ ItemValue.Of(nil, 5) }, { 0, "vendor" })
  H.eq({ ItemValue.Of({ vendor = "12" }, 5) }, { 0, "vendor" })
  H.eq({ ItemValue.Of({ vendor = -3 }, 5) }, { 0, "vendor" })
end)

H.test("a count that is no positive number is worth 0", function()
  H.eq({ (ItemValue.Of({ vendor = 400 }, 0)), (ItemValue.Of({ vendor = 400 }, nil)) }, { 0, 0 })
end)

H.test("an item that can be traded is worth its auction price when that is higher, the price source \"auction\"", function()
  H.eq({ ItemValue.Of({ vendor = 400, auction = 1500, bind = 0 }, 3) }, { 4500, "auction" })
end)

H.test("an auction price at or below the vendor price leaves the item at its vendor price", function()
  H.eq({ ItemValue.Of({ vendor = 400, auction = 300, bind = 0 }, 2) }, { 800, "vendor" })
  H.eq({ ItemValue.Of({ vendor = 400, auction = 400, bind = 0 }, 2) }, { 800, "vendor" })
end)

H.test("an item bound when picked up and a quest item are worth their vendor price, whatever the auction price", function()
  H.eq({ ItemValue.Of({ vendor = 400, auction = 1500, bind = 1 }, 2) }, { 800, "vendor" })
  H.eq({ ItemValue.Of({ vendor = 0, auction = 1500, bind = 4 }, 2) }, { 0, "vendor" })
end)

H.test("an item bound when equipped or used can be traded as looted", function()
  H.eq({ ItemValue.Of({ vendor = 400, auction = 1500, bind = 2 }, 1) }, { 1500, "auction" })
  H.eq({ ItemValue.Of({ vendor = 400, auction = 1500, bind = 3 }, 1) }, { 1500, "auction" })
end)

H.test("an item whose bind type the client does not say counts as tradable", function()
  H.eq({ ItemValue.Of({ vendor = 400, auction = 1500 }, 1) }, { 1500, "auction" })
  H.eq({ ItemValue.CanTrade(nil), ItemValue.CanTrade(0), ItemValue.CanTrade(1), ItemValue.CanTrade(4) },
    { true, true, false, false })
end)

H.test("an auction price that is no positive number is no price", function()
  H.eq({ ItemValue.Of({ vendor = 400, auction = "1500", bind = 0 }, 1) }, { 400, "vendor" })
  H.eq({ ItemValue.Of({ vendor = 400, auction = -5, bind = 0 }, 1) }, { 400, "vendor" })
  H.eq({ ItemValue.Of({ auction = 0, bind = 0 }, 1) }, { 0, "vendor" })
end)

H.test("an item no vendor buys is worth its auction price", function()
  H.eq({ ItemValue.Of({ auction = 90, bind = 0 }, 4) }, { 360, "auction" })
end)

-- A plausible auction price: Auctionator's last price is the lowest listing
-- of its last scan; when that was a lone listing far above the market (a
-- single Scroll of Spirit III at 39g after days at 1s 34c and 2s 19c), the
-- usual price is used. `days`: per day Auctionator remembers, newest first
-- (the first is the last price's day), its lowest price and how many were listed.
io.write("ItemValue.AuctionPrice\n")

local function day(low, available) return { low = low, available = available } end

H.test("a lone listing far above every earlier day is replaced by the usual price", function()
  -- Scroll of Spirit III as Auctionator had it on 2026-12-15.
  H.eq({ ItemValue.AuctionPrice(390000, { day(390000, 1), day(134, 184), day(219, 324) }) }, { 134, 390000 })
end)

H.test("the usual price is the lower median of the earlier days", function()
  H.eq({ ItemValue.AuctionPrice(120000, { day(120000, 1), day(15025, 6), day(14999, 6), day(16000, 3) }) }, { 15025, 120000 })
end)

H.test("a price that rose with many listed is kept: the market moved", function()
  -- 2s with 207 listed after days at 15c.
  H.eq({ ItemValue.AuctionPrice(200, { day(200, 207), day(15, 458), day(15, 431) }) }, { 200 })
end)

H.test("a last price up to five times some earlier day is kept", function()
  H.eq({ ItemValue.AuctionPrice(1000, { day(1000, 1), day(150, 4), day(200, 3) }) }, { 1000 })
  H.eq({ ItemValue.AuctionPrice(60, { day(60, 1), day(100, 4) }) }, { 60 }, "a fall is no Lone Listing")
end)

H.test("without an earlier day the last price is kept", function()
  H.eq({ ItemValue.AuctionPrice(390000, { day(390000, 1) }) }, { 390000 })
  H.eq({ ItemValue.AuctionPrice(390000, {}) }, { 390000 })
  H.eq({ ItemValue.AuctionPrice(390000, nil) }, { 390000 })
end)

H.test("not knowing how many were listed counts as few", function()
  H.eq({ ItemValue.AuctionPrice(390000, { day(390000), day(134), day(219) }) }, { 134, 390000 })
end)

H.test("what is no day or no price among the earlier days is left out", function()
  H.eq({ ItemValue.AuctionPrice(390000, { day(390000, 1), "x", day("219", 3), day(-5, 3), day(0, 3), day(219, 3) }) }, { 219, 390000 })
end)
