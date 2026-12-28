-- PennyPincher: the Usual Price, what an item cost on the days before, and
-- whether a price is far from it. Pure.
local _, ns = ...

local Usual = {}
ns.Usual = Usual

-- The days looked at: at most DAYS of them, none older than MAX_AGE, and at
-- least MIN_DAYS, or there is no Usual Price.
Usual.DAYS, Usual.MAX_AGE, Usual.MIN_DAYS = 7, 14, 3
-- Below LOW or above HIGH times the Usual Price a price is unusual.
Usual.LOW, Usual.HIGH = 0.75, 1.7

-- The median of the lowest prices on the days before `today` (a day number);
-- history = { { rawDay, minSeen }, ... }, newest first (Auctionator's). nil
-- when too few days are known.
function Usual.Price(history, today)
  local prices = {}
  for _, day in ipairs(history) do
    local n, price = day.rawDay, day.minSeen
    if type(n) == "number" and type(price) == "number" and price > 0 and n < today and today - n <= Usual.MAX_AGE
      and #prices < Usual.DAYS then
      prices[#prices + 1] = price
    end
  end
  if #prices < Usual.MIN_DAYS then return nil end
  table.sort(prices)
  local mid = math.floor(#prices / 2)
  if #prices % 2 == 1 then return prices[mid + 1] end
  return math.floor((prices[mid] + prices[mid + 1]) / 2)
end

-- "low", "high" or nil for a price each against the Usual Price.
function Usual.Compare(price, usual)
  if not usual or not price or price <= 0 then return nil end
  if price < usual * Usual.LOW then return "low" end
  if price > usual * Usual.HIGH then return "high" end
end
