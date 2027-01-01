-- PennyPincher: its Margin column among the columns of Auctionator's Selling
-- tab. Auctionator keeps which columns are hidden in a table of its own, by
-- header text (the menu of a right click on a header writes it); the Margin
-- takes the place of Bid Price by writing there too, and gives it back. Pure.
local _, ns = ...

local Columns = {}
ns.Columns = Columns

Columns.MARGIN = "Margin" -- the header, and with it the key in Auctionator's table

-- Our note in the same table, so that it goes with Auctionator's settings (they
-- can be kept per character). nil: the Margin column is not in use.
--   "bid"    it is, and Bid Price is hidden for it
--   "lent"   it is, and Bid Price is back while the player is logged out, so
--            that nothing stays hidden should PennyPincher be gone next time
--   "kept"   it is, and Bid Price is as the player has it
local NOTE = "OmnyPennyPincher"

local function entryOf(layout, key)
  for i, c in ipairs(layout) do
    if type(c.headerParameters) == "table" and c.headerParameters[1] == key then return i, c end
  end
end

-- Auctionator's columns with `column` (an entry like theirs) right after Bid
-- Price and with its kind of header, in a new list; nil when they are not the
-- ones we know. A header Auctionator does not have would break its whole list.
function Columns.Layout(layout, column)
  local at, bid = entryOf(layout, "bidPrice")
  if not at or not bid.headerTemplate or not entryOf(layout, "price") then return nil end
  local out, ours = {}, { headerTemplate = bid.headerTemplate }
  for k, v in pairs(column) do ours[k] = v end
  for i, c in ipairs(layout) do
    out[#out + 1] = c
    if i == at then out[#out + 1] = ours end
  end
  return out
end

-- The same without the Margin.
function Columns.Without(layout)
  local out = {}
  for _, c in ipairs(layout) do if c.headerText ~= Columns.MARGIN then out[#out + 1] = c end end
  return out
end

-- The header of Bid Price in a list that has the Margin, else nil.
function Columns.Bid(layout)
  local has
  for _, c in ipairs(layout) do has = has or c.headerText == Columns.MARGIN end
  local _, bid = entryOf(layout, "bidPrice")
  return has and bid and bid.headerText or nil
end

-- Auctionator fails with every column hidden: shows the first when none of its own is.
local function keepOne(hide, layout)
  local first
  for _, c in ipairs(layout) do
    if c.headerText ~= Columns.MARGIN then
      if not hide[c.headerText] then return end
      first = first or c.headerText
    end
  end
  if first then hide[first] = false end
end

-- Puts the Margin in the place of Bid Price (on) or Bid Price back. A Bid Price
-- the player brings back by a right click stays. Returns whether `hide` changed.
function Columns.Apply(hide, layout, on)
  local bid, note = Columns.Bid(layout), hide[NOTE]
  if not bid then return false end
  if on then
    local hidden = hide[Columns.MARGIN]
    hide[Columns.MARGIN] = false
    if note == "lent" then
      hide[bid], hide[NOTE] = true, "bid"
      return true
    elseif note then return hidden == true end
    hide[NOTE] = hide[bid] and "kept" or "bid"
    hide[bid] = true
    return true
  end
  if not note and hide[Columns.MARGIN] then return false end
  hide[Columns.MARGIN] = true
  if note == "bid" then hide[bid] = false end
  hide[NOTE] = nil
  keepOne(hide, layout)
  return true
end

-- Whether the Margin shows by Auctionator's table.
function Columns.Shown(hide) return hide[Columns.MARGIN] == false end

-- As the player logs out: see "lent" above.
function Columns.Lend(hide, layout)
  local bid = Columns.Bid(layout)
  if not bid or hide[NOTE] == nil then return end
  if hide[NOTE] == "bid" then
    hide[NOTE] = hide[bid] and "lent" or "kept" -- kept: the player has brought it back
    hide[bid] = false
  end
  keepOne(hide, layout)
end
