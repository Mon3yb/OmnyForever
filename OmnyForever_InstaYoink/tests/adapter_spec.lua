-- Adapter/Auctionator.lua, Adapter/DustBuster.lua and Adapter/GoldDigger.lua:
-- the auction price, DustBuster's Verdict and who dropped an item, read from the other AddOns' globals at the time of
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

local Droppers = ns.Droppers
local clock = 100
_G.GetTime = function() return clock end

H.test("without GoldDigger: nobody dropped anything", function()
  _G.OmnyForever_GoldDigger = nil
  H.eq({ Droppers.Available(), Droppers.Of(2589) }, { false, {} })
  _G.OmnyForever_GoldDigger = { DroppedBy = "odd" }
  H.eq({ Droppers.Available(), Droppers.Of(2589) }, { false, {} })
end)

H.test("GoldDigger's mobs for an item, also when it loads after InstaYoink; odd entries and values are left out", function()
  Droppers.Forget()
  local asked
  _G.OmnyForever_GoldDigger = { DroppedBy = function(id)
    asked = id
    return { { npc = 7267, name = "Chief Ukorz Sandscalp", boss = true, zone = "Zul'Farrak", count = 3, rate = "12%" },
      "odd", { name = 7 }, { name = "" }, { name = "Ruuzlu", zone = 4, count = "many", rate = 12, boss = "yes" } }
  end }
  H.eq({ Droppers.Available(), asked }, { true })
  H.eq(Droppers.Of(9999), { { name = "Chief Ukorz Sandscalp", boss = true, zone = "Zul'Farrak", count = 3, rate = "12%" },
    { name = "Ruuzlu", count = 0, boss = false } })
  H.eq(asked, 9999)
  H.eq(Droppers.Of("9999"), {}, "only an item ID is asked for")
end)

H.test("an answer is kept for 5 seconds, per item, then GoldDigger is asked again", function()
  Droppers.Forget()
  local asks = 0
  _G.OmnyForever_GoldDigger = { DroppedBy = function(id) asks = asks + 1; return { { name = "Mob " .. id .. " #" .. asks } } end }
  H.eq({ Droppers.Of(1)[1].name, Droppers.Of(1)[1].name, Droppers.Of(2)[1].name, asks }, { "Mob 1 #1", "Mob 1 #1", "Mob 2 #2", 2 })
  clock = clock + 5.5
  H.eq({ Droppers.Of(1)[1].name, asks }, { "Mob 1 #3", 3 })
  Droppers.Forget()
  H.eq({ Droppers.Of(1)[1].name, asks }, { "Mob 1 #4", 4 }, "Forget asks again at once")
  _G.GetTime = nil
  H.eq({ Droppers.Of(1)[1].name, Droppers.Of(1)[1].name }, { "Mob 1 #5", "Mob 1 #6" }, "a client without a clock keeps nothing")
  _G.GetTime = function() return clock end
end)

H.test("a GoldDigger that errors, answers no list or gives secret values: nobody, no error", function()
  Droppers.Forget()
  _G.OmnyForever_GoldDigger = { DroppedBy = function() error("boom") end }
  H.eq(Droppers.Of(1), {})
  Droppers.Forget()
  _G.OmnyForever_GoldDigger = { DroppedBy = function() return "odd" end }
  H.eq(Droppers.Of(1), {})
  Droppers.Forget()
  _G.issecretvalue = function(v) return v == "Hidden" or v == 77 end
  _G.OmnyForever_GoldDigger = { DroppedBy = function() return { { name = "Hidden" }, { name = "Seen", zone = "Hidden", count = 77 } } end }
  H.eq(Droppers.Of(1), { { name = "Seen", count = 0, boss = false } })
  _G.issecretvalue = nil
  _G.OmnyForever_GoldDigger = nil
  Droppers.Forget()
end)
