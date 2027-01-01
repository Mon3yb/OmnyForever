-- PennyPincher: a cell of the Margin column in Auctionator's price list: the
-- Margin of one at that row's price in the colour of its Rating, with the icon
-- of a Mark before it. Auctionator makes the cells from the template in Cell.xml.
local _, ns = ...

local Style, Text, Selling = ns.Style, ns.Text, ns.Selling

local Cell = { rate = function() end } -- rate(price): a result of Margin.Of, or nil
ns.Cell = Cell

local cells = setmetatable({}, { __mode = "k" })

OmnyPennyPincherCellMixin = {}

-- The client's table builder calls it on every new cell.
function OmnyPennyPincherCellMixin:Init() end

function OmnyPennyPincherCellMixin:Populate(rowData)
  self.rowData = rowData
  cells[self] = true
  self:Paint()
end

-- Auctionator's rows call these on every cell.
function OmnyPennyPincherCellMixin:OnLineEnter() end
function OmnyPennyPincherCellMixin:OnLineLeave() end

function OmnyPennyPincherCellMixin:Paint()
  local price = Selling.RowPrice(self)
  local r = price and Cell.rate(price)
  self.text:SetText(r and Text.Signed(r.each) or "")
  local c = r and Style.RATING[r.rating]
  if c then self.text:SetTextColor(c[1], c[2], c[3]) end
  local icon = r and Text.ICONS[r.rating]
  if icon then self.icon:SetTexture(icon) end
  self.icon:SetShown(icon ~= nil)
end

-- All anew: the item, its amount or a setting changed.
function Cell.Refresh()
  for cell in pairs(cells) do cell:Paint() end
end
