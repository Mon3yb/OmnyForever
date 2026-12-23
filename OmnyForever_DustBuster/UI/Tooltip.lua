-- DustBuster: the Verdict in every item tooltip (Core/Lines.lua), hooked
-- through TooltipDataProcessor (WoW Forever has no OnTooltipSetItem script,
-- verified by UwUnravelator). The bars are inline textures at the start of
-- the line, all as wide, so they line up in any font and need no frames on
-- the game's tooltip. With Shift held when it opens it also says what the
-- values are based on.
local _, ns = ...

local COLORS = ns.Style.VERDICT
local WHITE = { 1, 1, 1 }
local LABEL = { 0.8, 0.8, 0.8 }
local VALUE = { 0.73, 0.73, 0.73 }
local TRACK = { 0.15, 0.165, 0.2 }

local BAR_W, BAR_H = 60, 8
local MARK_W, MARK_H = 3, 11
-- The bar of a value that is not the Verdict's own is this much darker.
local FAINT = 0.45

-- A rectangle of `width` pixels inside a text; "" when it has none.
local function rect(width, height, c, shade)
  if width <= 0 then return "" end
  shade = 255 * (shade or 1)
  return string.format("|TInterface\\Buttons\\WHITE8X8:%d:%d:0:0:8:8:0:8:0:8:%d:%d:%d|t", height, width, c[1] * shade,
    c[2] * shade, c[3] * shade)
end

-- A value's line starts with its bar, or without bars with a mark on the Verdict's own.
local function prefix(line, bars)
  if not bars then
    return rect(MARK_W, MARK_H, line.win and COLORS[line.color] or TRACK) .. (line.color == "risk" and "    " or "  ")
  end
  local s = ns.Lines.Segments(line.bar, BAR_W)
  return rect(s.from, BAR_H, TRACK) .. rect(s.fill, BAR_H, COLORS[line.color], line.win and 1 or FAINT)
    .. rect(s.risk, BAR_H, COLORS.risk) .. rect(s.rest, BAR_H, TRACK) .. "  "
end

local COINS = { g = "Gold", s = "Silver", c = "Copper" }
-- Money text with coin icons for its letters ("7g 17s"); other text stays.
local function coins(text)
  return (text:gsub("(%d)([gsc])%f[%A]", function(digit, letter)
    return digit .. "|TInterface\\MoneyFrame\\UI-" .. COINS[letter] .. "Icon:0:0:1:0|t"
  end))
end

-- One line of Core/Lines.lua as the tooltip's left text, right text (or nil) and their colours.
local function render(line, bars)
  if not line.bar then
    return line.left, line.right and coins(line.right), COLORS[line.color], line.rightColor and COLORS[line.rightColor] or WHITE
  end
  local risk = line.color == "risk" and COLORS.risk
  return prefix(line, bars) .. line.left, coins(line.right), risk or line.win and COLORS[line.color] or LABEL,
    risk or line.win and WHITE or VALUE
end

-- The item in the bag slot a tooltip belongs to, and whether it is bound
-- (Game.Slot), for a tooltip owned by a bag item button (its ID the slot,
-- its parent's ID the bag); nil for any other tooltip.
local function slotItem(tooltip)
  local ok, owner = pcall(tooltip.GetOwner, tooltip)
  if not (ok and type(owner) == "table" and owner.GetID and owner.GetParent) then return nil end
  local okSlot, slot = pcall(owner.GetID, owner)
  local okParent, parent = pcall(owner.GetParent, owner)
  if not (okSlot and okParent and type(slot) == "number" and slot > 0 and type(parent) == "table" and parent.GetID) then
    return nil
  end
  local okBag, bag = pcall(parent.GetID, parent)
  if okBag and type(bag) == "number" and bag >= 0 and bag <= 4 then return ns.Game.Slot(bag, slot) end
end

local function onItemTooltip(tooltip, data)
  if tooltip.IsForbidden and tooltip:IsForbidden() then return end
  local id = type(data) == "table" and data.id
  if type(id) ~= "number" or ns.Game.IsSecret(id) then return end
  local bound, source = ns.Game.TooltipBound(data, slotItem(tooltip))
  local lines, outcome = ns.App.TooltipLines(id, bound, IsShiftKeyDown and IsShiftKeyDown() or false)
  ns.App.lastTooltip = { id = id, bound = bound, source = source, outcome = outcome }
  if not lines then return end
  local bars = ns.App.Settings().bars
  for _, line in ipairs(lines) do
    local left, right, c, rc = render(line, bars)
    if right then
      tooltip:AddDoubleLine(left, right, c[1], c[2], c[3], rc[1], rc[2], rc[3])
    else
      tooltip:AddLine(left, c[1], c[2], c[3])
    end
  end
end

if TooltipDataProcessor and TooltipDataProcessor.AddTooltipPostCall and Enum and Enum.TooltipDataType then
  TooltipDataProcessor.AddTooltipPostCall(Enum.TooltipDataType.Item, onItemTooltip)
end
