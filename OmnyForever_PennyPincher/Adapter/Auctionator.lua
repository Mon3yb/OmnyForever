-- PennyPincher: the Usual Price from Auctionator's price history, when it is
-- installed (an optional dependency). The history is not part of its stable
-- API, so anything unexpected is no Usual Price.
local _, ns = ...

local Auction = {}
ns.Auction = Auction

local function days(database, key)
  local ok, history = pcall(database.GetPriceHistory, database, key)
  if not ok or type(history) ~= "table" then return {} end
  local out = {}
  for _, day in ipairs(history) do
    if type(day) ~= "table" or ns.Game.IsSecret(day.minSeen) or ns.Game.IsSecret(day.rawDay) then return {} end
    out[#out + 1] = { rawDay = day.rawDay, minSeen = day.minSeen }
  end
  return out
end

-- Calls done(price) with the Usual Price of the item `link`, at once or once
-- the item's data has come; never when there is none. For gear only the very
-- item with its suffix counts ("of the Bear"), not all suffixes together.
function Auction.Usual(link, done)
  pcall(function()
    local database, day0 = Auctionator.Database, Auctionator.Constants.SCAN_DAY_0
    Auctionator.Utilities.DBKeyFromLink(link, function(keys)
      if type(keys) ~= "table" or not keys[1] then return end
      local price = ns.Usual.Price(days(database, keys[1]), math.floor((time() - day0) / 86400))
      if price then done(price) end
    end)
  end)
end
