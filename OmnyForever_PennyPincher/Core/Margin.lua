-- PennyPincher: what selling at the auction house leaves over the vendor, and
-- whether that is worth the Deposit. Pure.
local _, ns = ...

local Margin = {}
ns.Margin = Margin

-- The auction house keeps 5 % of a sale.
Margin.CUT = 5

-- How many Deposits the Margin must reach to be good, by the setting Caution.
Margin.CAUTION = { off = 0, normal = 1, high = 2 }

-- What the Margin must reach at least: something at all, and the Deposit by the Caution.
local function needed(a)
  return math.max(1, (Margin.CAUTION[a.caution] or Margin.CAUTION.normal) * (a.deposit or 0))
end

-- a = { price (each), count, vendor (the vendor price each, nil = 0), deposit
-- (for all of them, as the game says), caution }, all in copper. Returns
-- { net (after the Cut), vendor, margin, deposit (all for the whole count),
-- each (the Margin of one), rating = "loss" (the vendor pays as much or more)
-- | "thin" (less than the Deposit at stake) | "good" }; nil without a price or a count.
function Margin.Of(a)
  if (a.price or 0) <= 0 or (a.count or 0) <= 0 then return nil end
  local r = {
    net = math.floor(a.price * a.count * (100 - Margin.CUT) / 100),
    vendor = (a.vendor or 0) * a.count, deposit = a.deposit or 0,
  }
  r.margin = r.net - r.vendor
  r.each = r.margin / a.count
  r.rating = r.margin <= 0 and "loss" or r.margin < needed(a) and "thin" or "good"
  return r
end

-- The lowest price each that is rated good (a without its price); nil without a count.
function Margin.From(a)
  if (a.count or 0) <= 0 then return nil end
  local net = (a.vendor or 0) * a.count + needed(a)
  return math.ceil(net * 100 / ((100 - Margin.CUT) * a.count))
end
