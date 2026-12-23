-- DustBuster: the Verdict of one item. What disenchanting it is expected to
-- earn (Disenchant Value), what selling it as it is at the auction house
-- earns (Auction Value), and which of these and the vendor price is the most;
-- the auction house only when it earns enough more for the Deposit at stake.
local _, ns = ...

local Verdict = {}
ns.Verdict = Verdict

-- The auction house keeps 5 % of a sale.
Verdict.CUT = 0.05

-- A Material at least this likely must have a price, or the Verdict is
-- Unknown; a less likely one without a price counts as nothing.
Verdict.NEEDED_CHANCE = 0.10

-- The Deposit in % of the vendor price by the auction's length in hours. Read
-- in game 2026-12-23 (C_AuctionHouse.CalculateItemDeposit: 80s 47c → 402,
-- 1609, 4828 copper). It comes back when the item sells and is lost when it
-- does not. The Materials' is about 1 copper (their vendor price is 1
-- copper), so it counts nowhere.
Verdict.DEPOSIT = { [2] = 5, [8] = 20, [24] = 60 }

-- How many Deposits the auction house must earn more than the next best
-- option to be the Verdict, by the setting "Auction caution".
Verdict.CAUTION = { off = 0, normal = 1, high = 2 }

Verdict.DEFAULT_HOURS, Verdict.DEFAULT_CAUTION = 8, "normal"

-- The Deposit in copper of one item with this vendor price for an auction of `hours`.
function Verdict.Deposit(vendor, hours)
  return math.max(1, math.floor(vendor * Verdict.DEPOSIT[hours] / 100))
end

-- The Disenchant Value of a Yield (a Material's amount: its mean `avg` when
-- measured, else the middle of its range) with price(id) → copper or nil:
-- value (whole copper, rounded down) or nil, the ids of the needed Materials
-- without a price, the ids of the unneeded ones without a price.
function Verdict.DisenchantValue(yield, price)
  local sum, missing, ignored = 0, {}, {}
  for _, m in ipairs(yield.materials) do
    local p = price(m.id)
    if type(p) == "number" then
      sum = sum + m.chance * (m.avg or (m.min + m.max) / 2) * p
    elseif m.chance >= Verdict.NEEDED_CHANCE then
      missing[#missing + 1] = m.id
    else
      ignored[#ignored + 1] = m.id
    end
  end
  if #missing > 0 then return nil, missing, ignored end
  return math.floor(sum * (1 - Verdict.CUT)), missing, ignored
end

-- The best of `options` ({ name, value }; a missing value is no option; the
-- first wins a tie) and the second best.
local function best(options)
  local first, second
  for _, o in ipairs(options) do
    if o[2] then
      if not first or o[2] > first[2] then first, second = o, first
      elseif not second or o[2] > second[2] then second = o end
    end
  end
  return first, second
end

-- The Verdict of one item. args = { yield, price = function(id), vendor
-- (copper, nil = 0), auction (the item's own price; nil when it is bound or
-- has none), disenchant (whether someone can disenchant it), hours, caution
-- (keys of DEPOSIT and CAUTION; nil: the defaults) }.
-- Returns { verdict = "disenchant" | "vendor" | "auction" | "unknown",
-- disenchant, vendor, auction (values in copper, nil when not an option),
-- deposit (only when the auction house earns the most: what is lost when the
-- item does not sell), risky (true: it earns the most, but not enough more
-- for its Deposit, so it is not the Verdict), margin (the winner over the
-- runner-up; nil when Unknown or risky), missing, ignored }.
function Verdict.Of(args)
  local r = { vendor = args.vendor or 0, missing = {}, ignored = {} }
  if type(args.auction) == "number" then r.auction = math.floor(args.auction * (1 - Verdict.CUT)) end
  if args.disenchant then
    r.disenchant, r.missing, r.ignored = Verdict.DisenchantValue(args.yield, args.price)
    if not r.disenchant then
      r.verdict = "unknown"
      return r
    end
  end
  -- In tie order: the vendor first, then the auction house, then disenchanting.
  local first, second = best({ { "vendor", r.vendor }, { "auction", r.auction }, { "disenchant", r.disenchant } })
  if first[1] == "auction" then
    r.deposit = Verdict.Deposit(r.vendor, args.hours or Verdict.DEFAULT_HOURS)
    if first[2] - second[2] < Verdict.CAUTION[args.caution or Verdict.DEFAULT_CAUTION] * r.deposit then
      r.verdict, r.risky = second[1], true
      return r
    end
  end
  r.verdict = first[1]
  r.margin = second and first[2] - second[2] or nil
  return r
end

-- The Verdict as other Modules get it (OmnyForever_DustBuster.VerdictFor):
-- "AH", "vendor" or "DE"; nil for Unknown (a price that matters is missing)
-- and for no Verdict.
local PUBLIC = { auction = "AH", vendor = "vendor", disenchant = "DE" }
function Verdict.Public(verdict)
  return PUBLIC[verdict]
end
