-- YardSale: one Batch: at most ten items sold in a row. The vendor's Buyback
-- keeps the last twelve sales, so a whole Batch can be bought back. The server
-- may drop a sale, so what is still there is asked again. Pure: the caller
-- looks into the bags and sells.
local _, ns = ...

local Batch = {}
Batch.__index = Batch
ns.Batch = Batch

Batch.LIMIT = 10
Batch.BUYBACK = 12
Batch.ROUNDS = 3 -- how often an item is tried
Batch.WAITS = 8  -- looks to wait for the server before the next round

-- A Batch of the first LIMIT of `picks` (Pick.List).
function Batch.New(picks)
  local self = setmetatable({ entries = {}, round = 1, waited = 0 }, Batch)
  for i = 1, math.min(#picks, Batch.LIMIT) do self.entries[i] = { item = picks[i], tries = 0 } end
  return self
end

-- What to do now: "sell" and the item, "wait", or "done". peek(item) says how
-- its slot is: "there" (still it and for sale), "locked", "gone" (empty or
-- something else in it) or "kept" (still it, no longer for sale).
function Batch:Next(peek)
  local open = false
  for _, e in ipairs(self.entries) do
    if not e.ended then
      local state = peek(e.item)
      if state == "gone" then e.ended = e.tries > 0 and "sold" or "moved"
      elseif state == "kept" then e.ended = "kept"
      elseif state == "there" and e.tries < self.round then
        e.tries = e.tries + 1
        self.waited = 0
        return "sell", e.item
      else open = true end
    end
  end
  if not open then return "done" end
  self.waited = self.waited + 1
  if self.waited < Batch.WAITS then return "wait" end
  if self.round >= Batch.ROUNDS then return "done" end
  self.round, self.waited = self.round + 1, 0
  return "wait"
end

-- Whether the server still owes an answer for an item it was asked to buy.
function Batch:Pending()
  for _, e in ipairs(self.entries) do if e.tries > 0 and not e.ended then return true end end
  return false
end

-- How many items the server was asked to buy, whatever it answered.
function Batch:Tried()
  local n = 0
  for _, e in ipairs(self.entries) do if e.tries > 0 then n = n + 1 end end
  return n
end

-- What came of it: how many slots were sold, their worth, how many are left unsold.
function Batch:Result()
  local sold, worth, unsold = 0, 0, 0
  for _, e in ipairs(self.entries) do
    if e.ended == "sold" then
      sold, worth = sold + 1, worth + e.item.vendor * (e.item.count or 1)
    elseif not e.ended then unsold = unsold + 1 end
  end
  return sold, worth, unsold
end
