-- GoldDigger: the Item Value (pure): what a looted item is worth, from the
-- prices known of it. `prices` is what the client knows of one item:
--   vendor   what a vendor pays for one, in copper (nil or 0: nothing)
--   auction  its auction house price for one, in copper (nil: none known)
--   bind     its bind type as the client gives it (BOUND below; nil: unknown)
--   exception  its Item Exception: "ignore", "vendor" (nil: none)
local _, ns = ...

local ItemValue = {}
ns.ItemValue = ItemValue

-- v when it is a positive number, else 0.
local function positive(v)
  return type(v) == "number" and v > 0 and v or 0
end

-- The client's bind types that keep a looted item from being traded: bound
-- when picked up (1) and quest items (4). Bound when equipped (2) or used
-- (3) and unbound (0) items can be traded as looted.
local BOUND = { [1] = true, [4] = true }

-- Whether an item of bind type `bind` can be traded as looted. An unknown
-- bind type (nil, the client did not say) counts as tradable: only items
-- that were on the auction house have an auction price at all.
function ItemValue.CanTrade(bind)
  return not BOUND[bind]
end

-- The Item Value of `count` of an item in copper, and the price it was
-- valued at (the price source): "auction" when the item can be traded and
-- its auction house price is higher than its vendor price, else "vendor".
-- 0 when the item has no price. An Item Exception goes first: "ignore" is 0
-- and "ignored", "vendor" never the auction house price.
function ItemValue.Of(prices, count)
  prices = type(prices) == "table" and prices or {}
  if prices.exception == "ignore" then return 0, "ignored" end
  local vendor, auction = positive(prices.vendor), positive(prices.auction)
  if prices.exception ~= "vendor" and ItemValue.CanTrade(prices.bind) and auction > vendor then return auction * positive(count), "auction" end
  return vendor * positive(count), "vendor"
end

-- A Lone Listing (AuctionPrice): a last price more than LONE_TIMES times
-- the lowest price of every earlier day, with at most LONE_LISTED items
-- listed on its day.
ItemValue.LONE_TIMES, ItemValue.LONE_LISTED = 5, 5

-- The lower median of a list of numbers (the ceil(n/2)-th lowest).
local function lowerMedian(list)
  local sorted = {}
  for i, v in ipairs(list) do sorted[i] = v end
  table.sort(sorted)
  return sorted[math.ceil(#sorted / 2)]
end

-- The auction price to value an item at, from Auctionator's last price
-- `price` (the lowest listing of its last scan) and `days`, what it
-- remembers of each day, newest first (the first is the day of the last
-- price): { low (that day's lowest price), available (how many were listed;
-- nil: not known) }. A Lone Listing (more than LONE_TIMES times the lowest
-- price of every earlier day, at most LONE_LISTED listed on its day; not
-- known: taken as few), as a single Scroll of Spirit III at 39g after days
-- at 1s 34c and 2s 19c, is no auction price for the market: the
-- usual price (the lower median of the earlier days' lowest prices) is used
-- instead, and the last price is the second result. Otherwise `price` as it
-- is: prices that rise with many listed rose.
function ItemValue.AuctionPrice(price, days)
  days = type(days) == "table" and days or {}
  local newest, earlier = days[1], {}
  for i = 2, #days do
    local low = type(days[i]) == "table" and days[i].low
    if type(low) == "number" and low > 0 then earlier[#earlier + 1] = low end
  end
  if type(price) ~= "number" or #earlier == 0 then return price end
  local available = type(newest) == "table" and newest.available
  if type(available) == "number" and available > ItemValue.LONE_LISTED then return price end
  for _, low in ipairs(earlier) do
    if price <= ItemValue.LONE_TIMES * low then return price end
  end
  return lowerMedian(earlier), price
end
