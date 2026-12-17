-- InstaYoink: how a Toast writes money and prices (pure).
local _, ns = ...

local Format = {}
ns.Format = Format

-- Written for a price that is not known or that does not exist.
Format.NONE = "\226\128\147" -- an en dash

-- Copper as "1g 2s 3c" (rounded to whole copper, empty coins left out, "0c"
-- for none).
function Format.Money(copper)
  local c = math.max(0, math.floor(copper + 0.5))
  local parts = {}
  if c >= 10000 then parts[#parts + 1] = math.floor(c / 10000) .. "g" end
  if c % 10000 >= 100 then parts[#parts + 1] = math.floor(c % 10000 / 100) .. "s" end
  if c % 100 > 0 or #parts == 0 then parts[#parts + 1] = (c % 100) .. "c" end
  return table.concat(parts, " ")
end

-- A Toast's vendor price: "V " and what a vendor pays for the stack (`unit`
-- for one, times `count`); a dash when it is not known (yet) or the item
-- sells for nothing.
function Format.Vendor(unit, count)
  if type(unit) ~= "number" or unit <= 0 then return "V " .. Format.NONE end
  return "V " .. Format.Money(unit * (count or 1))
end

-- " x7" after an item's name for a stack of more than one, else "".
function Format.Count(count)
  if type(count) == "number" and count > 1 then return " x" .. count end
  return ""
end

-- An item's name out of its link ("[Linen Cloth]" -> "Linen Cloth"); "?"
-- for no text.
function Format.LinkName(link)
  if type(link) ~= "string" then return "?" end
  return link:match("|h%[(.-)%]|h") or link:match("^%[(.*)%]$") or link
end

-- A Toast's auction price: "AH " and Auctionator's price for the stack;
-- a dash when there is none (no Auctionator, no scan of the item, an item
-- that cannot be sold there).
function Format.AH(unit, count)
  if type(unit) ~= "number" or unit <= 0 then return "AH " .. Format.NONE end
  return "AH " .. Format.Money(unit * (count or 1))
end

-- The second line of an item Toast: its prices for the stack by the price
-- setting ("vendor", "ah", "both"; nil: both).
function Format.Prices(toast, mode)
  if mode == "vendor" then return Format.Vendor(toast.vendor, toast.count) end
  if mode == "ah" then return Format.AH(toast.ah, toast.count) end
  return Format.Vendor(toast.vendor, toast.count) .. "  " .. Format.AH(toast.ah, toast.count)
end

-- The Verdict chip's text for DustBuster's Verdict ("AH", "vendor", "DE");
-- nil for none. Plain "AH": the game's font has no triangle.
local CHIPS = { AH = "AH", vendor = "VND", DE = "DE" }
function Format.Chip(verdict)
  return CHIPS[verdict]
end
