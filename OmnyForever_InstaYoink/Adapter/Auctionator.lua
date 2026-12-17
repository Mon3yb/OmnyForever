-- InstaYoink: an item's auction house price from Auctionator's stable API
-- (Auctionator.API.v1), when Auctionator is installed (an optional
-- dependency), after DustBuster's and GoldDigger's adapters (copied: Modules
-- stay independent). Read at the time of asking; guarded like every client
-- call: the API may be missing, may raise an error and its value may be secret.
local _, ns = ...

local CALLER_ID = "InstaYoink"

local Auction = {}
ns.Auction = Auction

local function api()
  local a = Auctionator
  local v1 = type(a) == "table" and type(a.API) == "table" and a.API.v1
  return type(v1) == "table" and v1 or nil
end

-- Whether Auctionator's API is there.
function Auction.Available()
  return api() ~= nil
end

-- Auctionator's last scanned price of one item `id`, in copper; nil and why
-- ("no Auctionator", "error", "secret", "no price") when there is none.
function Auction.Price(id)
  local v1 = api()
  if not (v1 and type(v1.GetAuctionPriceByItemID) == "function") then return nil, "no Auctionator" end
  local ok, price = pcall(v1.GetAuctionPriceByItemID, CALLER_ID, id)
  if not ok then return nil, "error" end
  if ns.Game.IsSecret(price) then return nil, "secret" end
  if type(price) ~= "number" or price <= 0 then return nil, "no price" end
  return price
end

-- Calls fn whenever Auctionator's prices change (a scan); whether it could.
function Auction.OnUpdate(fn)
  local v1 = api()
  if not (v1 and type(v1.RegisterForDBUpdate) == "function") then return false end
  return (pcall(v1.RegisterForDBUpdate, CALLER_ID, fn))
end
