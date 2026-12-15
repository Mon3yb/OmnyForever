-- GoldDigger: an item's auction house price from Auctionator's stable API
-- (Auctionator.API.v1), when Auctionator is installed (an optional
-- dependency), checked against the item's price history (ItemValue.AuctionPrice).
-- Guarded like every client call: the API may be missing, may raise an error
-- and its value may be secret.
local _, ns = ...

local CALLER_ID = "GoldDigger"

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

-- What Auctionator remembers of item `id` per day (up to its price history
-- days, 21 by default), newest first: { low (that day's lowest price),
-- available (how many were listed; nil when it does not say) }, for
-- ItemValue.AuctionPrice; empty when it gives nothing. Not part of its stable
-- API: `Auctionator.Database:GetPriceHistory` (each day's `minSeen` and
-- `available`), so anything unexpected is no history.
function Auction.History(id)
  local database = type(Auctionator) == "table" and Auctionator.Database
  local get = type(database) == "table" and database.GetPriceHistory
  if type(get) ~= "function" then return {} end
  local ok, days = pcall(get, database, tostring(id))
  if not ok or type(days) ~= "table" then return {} end
  local history = {}
  for _, day in ipairs(days) do
    local low = type(day) == "table" and day.minSeen
    if ns.Game.IsSecret(low) or type(low) ~= "number" then return {} end -- a day missing would shift the newest
    local available = day.available
    if ns.Game.IsSecret(available) or type(available) ~= "number" then available = nil end
    history[#history + 1] = { low = low, available = available }
  end
  return history
end

-- The auction house price of one item `id` to value it at, in copper:
-- Auctionator's last scanned price, unless that is a lone listing far above
-- the market of the last days (ItemValue.AuctionPrice): then the usual price,
-- and the last one as the third result. nil and why ("no
-- Auctionator", "error", "secret", "no price") when there is none.
-- Auctionator's price can be old; it is used as it is.
function Auction.Price(id)
  local v1 = api()
  if not (v1 and type(v1.GetAuctionPriceByItemID) == "function") then return nil, "no Auctionator" end
  local ok, price = pcall(v1.GetAuctionPriceByItemID, CALLER_ID, id)
  if not ok then return nil, "error" end
  if ns.Game.IsSecret(price) then return nil, "secret" end
  if type(price) ~= "number" or price <= 0 then return nil, "no price" end
  local usual, last = ns.ItemValue.AuctionPrice(price, Auction.History(id))
  return usual, nil, last
end
