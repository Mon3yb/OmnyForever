-- PennyPincher: the Marks in the price list of the game's Sell tab: a coloured
-- stripe, a faint wash and an icon on every price that is not good. They are
-- textures of ours on the game's rows; the rows are read, never changed.
local _, ns = ...

local Style, Text, Game = ns.Style, ns.Text, ns.Game

local Marks = {}
ns.Marks = Marks

-- The icon's centre from the row's right end. Goods that stack: in the gap
-- between the amount and the seller (a column of 120, a gap of 80 before it);
-- single items: in the gap after the buyout price, left of what follows it
-- (the amount, or for gear the sockets and the item level: 84 wide).
local ICON_X = { stack = -160, items = -115 }

local function create(row, items)
  local m = {}
  m.wash = row:CreateTexture(nil, "ARTWORK")
  m.wash:SetTexture("Interface\\Buttons\\WHITE8X8")
  m.wash:SetAllPoints()
  m.stripe = row:CreateTexture(nil, "OVERLAY")
  m.stripe:SetTexture("Interface\\Buttons\\WHITE8X8")
  m.stripe:SetPoint("TOPLEFT")
  m.stripe:SetPoint("BOTTOMLEFT")
  m.stripe:SetWidth(3)
  m.icon = row:CreateTexture(nil, "OVERLAY")
  m.icon:SetSize(13, 13)
  m.icon:SetPoint("CENTER", row, "RIGHT", items and ICON_X.items or ICON_X.stack, 0)
  return m
end

local function paint(m, rating)
  local c = rating and Style.RATING[rating]
  for _, t in pairs(m) do t:SetShown(c ~= nil) end
  if not c then return end
  m.stripe:SetVertexColor(c[1], c[2], c[3], 1)
  m.wash:SetVertexColor(c[1], c[2], c[3], 0.07)
  m.icon:SetTexture(Text.ICONS[rating])
end

-- Marks for a price list. rate(price) gives the rating of a price each, or
-- nil when there is nothing to rate; Marks:Dirty() paints anew on the next frame.
function Marks.New(list, items, rate)
  local marks = setmetatable({ list = list, items = items, rate = rate, byRow = setmetatable({}, { __mode = "k" }) }, { __index = Marks })
  -- Painted a frame later: the game fills its rows after it has told of a change.
  local f = CreateFrame("Frame", nil, AuctionHouseFrame)
  f:SetScript("OnUpdate", function(self)
    self:Hide()
    marks:Paint()
  end)
  f:Hide()
  marks.frame = f
  hooksecurefunc(list, "RefreshScrollFrame", function() marks:Dirty() end)
  pcall(function()
    list.ScrollBox:RegisterCallback(ScrollBoxListMixin.Event.OnScroll, function() marks:Dirty() end, marks)
  end)
  return marks
end

function Marks:Dirty()
  self.frame:Show()
end

function Marks:Paint()
  Game.EachRow(self.list, function(row)
    local price = Game.RowPrice(row)
    local rating = price and self.rate(price)
    if rating == "good" then rating = nil end
    local m = self.byRow[row]
    if not m then
      if not rating then return end
      m = create(row, self.items)
      self.byRow[row] = m
    end
    paint(m, rating)
  end)
end
