-- InstaYoink: how a Toast writes money and prices (pure).
local _, ns = ...

local Format = {}
ns.Format = Format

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

-- Coin icons the game ships (sized to the font).
local ICON = {
  g = "|TInterface\\MoneyFrame\\UI-GoldIcon:0:0:1:0|t",
  s = "|TInterface\\MoneyFrame\\UI-SilverIcon:0:0:1:0|t",
  c = "|TInterface\\MoneyFrame\\UI-CopperIcon:0:0:1:0|t",
}

-- Copper as digits with coin icons ("1<gold> 2<silver> 3<copper>"), the
-- coins left out as in Format.Money.
function Format.Coins(copper)
  return (Format.Money(copper):gsub("(%d+)([gsc])", function(n, coin) return n .. ICON[coin] end))
end

-- The price of a stack: `unit` for one times `count`; nil when it is not
-- known (yet) or the item sells for nothing.
function Format.Stack(unit, count)
  if type(unit) ~= "number" or unit <= 0 then return nil end
  return unit * (count or 1)
end

-- An item Toast's known prices for the stack by the price setting
-- ("vendor", "ah", "both"; nil: both): a list of { label, copper }, in the
-- order Vendor, AH; a price not known is left out.
function Format.Prices(toast, mode)
  local list = {}
  if mode ~= "ah" then
    local v = Format.Stack(toast.vendor, toast.count)
    if v then list[#list + 1] = { label = "Vendor", copper = v } end
  end
  if mode ~= "vendor" then
    local a = Format.Stack(toast.ah, toast.count)
    if a then list[#list + 1] = { label = "AH", copper = a } end
  end
  return list
end

-- What the stack is worth at best (the highest known price shown); nil
-- when no price is known.
function Format.Best(toast, mode)
  local best
  for _, p in ipairs(Format.Prices(toast, mode)) do
    if not best or p.copper > best then best = p.copper end
  end
  return best
end

-- The second line of an item Toast: "Vendor 12s  ·  AH 5s 85c" with coin
-- icons, labels and the dot in the colour code `faint` ("" for none);
-- "no price" when none is known.
function Format.Detail(toast, mode, faint)
  faint = faint or ""
  local close = faint ~= "" and "|r" or ""
  local parts = {}
  for _, p in ipairs(Format.Prices(toast, mode)) do
    parts[#parts + 1] = faint .. p.label .. close .. " " .. Format.Coins(p.copper)
  end
  if #parts == 0 then return faint .. "no price" .. close end
  return table.concat(parts, "  " .. faint .. "\194\183" .. close .. "  ")
end

-- The Verdict chip's text for DustBuster's Verdict ("AH", "vendor", "DE");
-- nil for none. Plain "AH": the game's font has no triangle.
local CHIPS = { AH = "AH", vendor = "VND", DE = "DE" }
function Format.Chip(verdict)
  return CHIPS[verdict]
end

-- A number of the Feed look as the tab shows it: the scale and the
-- background in percent, the width in px, the Toast time in seconds; the
-- strata by its name ("FULLSCREEN_DIALOG": "Fullscreen dialog").
function Format.Look(key, value)
  if key == "strata" then
    local text = tostring(value):lower():gsub("_", " ")
    return (text:gsub("^%l", string.upper))
  end
  if key == "scale" or key == "opacity" then return math.floor(value * 100 + 0.5) .. "%" end
  if key == "width" then return value .. " px" end
  if key == "life" then return value .. " s" end
  return tostring(value)
end
