-- PennyPincher: the Marks in a price list, of the game's Sell tab or of Auctionator's
-- Selling tab: a coloured stripe, a faint wash and an icon on every price that is
-- not good. They are textures of ours on the rows; the rows are read, never changed.
local _, ns = ...

local Style, Text, Game = ns.Style, ns.Text, ns.Game

local Marks = {}
ns.Marks = Marks

-- The icon's centre: { the row's end it is counted from, x }. Goods that stack: in the gap
-- between the amount and the seller (a column of 120, a gap of 80 before it);
-- single items: in the gap after the buyout price, left of what follows it
-- (the amount, or for gear the sockets and the item level: 84 wide).
-- Auctionator: at the end of its first column, the buyout price (15 + 145 wide).
Marks.ICON = { stack = { "RIGHT", -160 }, items = { "RIGHT", -115 }, auctionator = { "LEFT", 147 } }

local function create(row, at)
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
  m.icon:SetPoint("CENTER", row, at[1], at[2], 0)
  return m
end

local function paint(m, rating, noIcon)
  local c = rating and Style.RATING[rating]
  for _, t in pairs(m) do t:SetShown(c ~= nil) end
  if not c then return end
  m.stripe:SetVertexColor(c[1], c[2], c[3], 1)
  m.wash:SetVertexColor(c[1], c[2], c[3], 0.07)
  m.icon:SetTexture(Text.ICONS[rating])
  m.icon:SetShown(not noIcon)
end

-- Marks for a price list: a = { list, refresh (the name of its method that fills
-- it), area (what holds its ScrollBox), icon (one of Marks.ICON), price(row) }.
-- rate(price) gives the rating of a price each, or nil when there is nothing to
-- rate, and true for no icon; Marks:Dirty() paints anew on the next frame.
function Marks.New(a, rate)
  local marks = setmetatable({ area = a.area, icon = a.icon, price = a.price, rate = rate,
    byRow = setmetatable({}, { __mode = "k" }) }, { __index = Marks })
  -- Painted a frame later: the game fills its rows after it has told of a change.
  local f = CreateFrame("Frame", nil, AuctionHouseFrame)
  f:SetScript("OnUpdate", function(self)
    self:Hide()
    marks:Paint()
  end)
  f:Hide()
  marks.frame = f
  hooksecurefunc(a.list, a.refresh, function() marks:Dirty() end)
  pcall(function()
    a.area.ScrollBox:RegisterCallback(ScrollBoxListMixin.Event.OnScroll, function() marks:Dirty() end, marks)
  end)
  return marks
end

function Marks:Dirty()
  self.frame:Show()
end

function Marks:Paint()
  Game.EachRow(self.area, function(row)
    local price = self.price(row)
    local rating, noIcon
    if price then rating, noIcon = self.rate(price) end
    if rating == "good" then rating = nil end
    local m = self.byRow[row]
    if not m then
      if not rating then return end
      m = create(row, self.icon)
      self.byRow[row] = m
    end
    paint(m, rating, noIcon)
  end)
end
