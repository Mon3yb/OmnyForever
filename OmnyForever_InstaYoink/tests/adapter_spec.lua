-- Adapter/Auctionator.lua and Adapter/DustBuster.lua: the auction price and
-- DustBuster's Verdict, read from the other AddOns' globals at the time of
-- asking (either may be missing, load later, error or give odd values).
local H = require("harness")
local ns = H.loadAdapters()
local Auction, Dust = ns.Auction, ns.Dust

print("Adapters")

local function v1(t) _G.Auctionator = { API = { v1 = t } } end

H.test("without Auctionator: no auction price, nothing to register for", function()
  _G.Auctionator = nil
  H.eq({ Auction.Available(), Auction.Price(2589), Auction.OnUpdate(function() end) }, { false, nil, false })
  _G.Auctionator = { API = "odd" }
  H.eq(Auction.Available(), false)
end)

H.test("Auctionator's last price, asked as InstaYoink; none or 0 is no price", function()
  local caller
  v1({ GetAuctionPriceByItemID = function(c, id) caller = c; return ({ [2589] = 120, [4306] = 0 })[id] end })
  H.eq({ Auction.Available(), Auction.Price(2589), Auction.Price(4306), Auction.Price(1), caller },
    { true, 120, nil, nil, "InstaYoink" })
end)

H.test("an Auctionator that errors or gives a secret value: no price", function()
  v1({ GetAuctionPriceByItemID = function() error("boom") end })
  H.eq(Auction.Price(2589), nil)
  _G.issecretvalue = function(v) return v == 77 end
  v1({ GetAuctionPriceByItemID = function() return 77 end })
  H.eq(Auction.Price(2589), nil)
  _G.issecretvalue = nil
end)

H.test("Auctionator's scans: InstaYoink registers to hear of them", function()
  local fn
  v1({ RegisterForDBUpdate = function(c, f) fn = f end })
  H.eq(Auction.OnUpdate(function() end), true)
  H.eq(type(fn), "function")
  v1({ RegisterForDBUpdate = function() error("no") end })
  H.eq(Auction.OnUpdate(function() end), false)
  _G.Auctionator = nil
end)

H.test("without DustBuster: no Verdict", function()
  _G.OmnyForever_DustBuster = nil
  H.eq({ Dust.Available(), Dust.Verdict("item:2589", 1) }, { false })
  _G.OmnyForever_DustBuster = { VerdictFor = "odd" }
  H.eq({ Dust.Available(), Dust.Verdict("item:2589", 1) }, { false })
end)

H.test("DustBuster's Verdict, also when it loads after InstaYoink; anything else than AH / vendor / DE is none", function()
  local asked
  _G.OmnyForever_DustBuster = { VerdictFor = function(link, count) asked = { link, count }; return "DE" end }
  H.eq({ Dust.Available(), Dust.Verdict("item:9881", 2), asked }, { true, "DE", { "item:9881", 2 } })
  for _, v in ipairs({ "AH", "vendor" }) do
    _G.OmnyForever_DustBuster.VerdictFor = function() return v end
    H.eq(Dust.Verdict("item:9881", 1), v)
  end
  _G.OmnyForever_DustBuster.VerdictFor = function() return "disenchant" end
  H.eq(Dust.Verdict("item:9881", 1), nil)
  _G.OmnyForever_DustBuster.VerdictFor = function() error("boom") end
  H.eq(Dust.Verdict("item:9881", 1), nil)
  _G.OmnyForever_DustBuster = nil
end)
