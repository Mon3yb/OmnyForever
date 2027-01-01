-- PennyPincher: Auctionator's Selling tab (an optional dependency). None of it
-- is Auctionator's stable API, so every access is guarded: anything unexpected
-- and nothing of ours shows there. Read in Auctionator 361.
--
-- The Margin column is always among the columns Auctionator builds, hidden until
-- it is wanted: that is Auctionator's own way to show and hide one, and the only
-- moment to add one is before it builds the tab, at the first visit.
local _, ns = ...

local Columns, Game = ns.Columns, ns.Game

local Selling = {}
ns.Selling = Selling

local inUse = false -- the Margin column
local offered = false -- the menu of a right click has it, in use or not
local installed = false

-- Whether this Auctionator has the Selling tab we know.
function Selling.Available()
  local mixin = AuctionatorSearchDataProviderMixin
  return type(Auctionator) == "table" and type(mixin) == "table" and type(mixin.GetTableLayout) == "function"
end

-- Adds the Margin to the columns; at login, before the first visit to the auction house.
function Selling.Install()
  if installed or not Selling.Available() then return end
  installed = true
  local theirs = AuctionatorSearchDataProviderMixin.GetTableLayout
  local column = {
    headerTemplate = "AuctionatorStringColumnHeaderTemplate",
    -- Sorted by the price: the Margin of one rises and falls with it.
    headerParameters = { "price", "PennyPincher: what one of them leaves over the vendor, after the 5% cut. "
      .. "Right-click a column header to choose which columns show." },
    headerText = Columns.MARGIN, cellTemplate = "OmnyPennyPincherCellTemplate", width = 145, defaultHide = true,
  }
  local source, layout
  AuctionatorSearchDataProviderMixin.GetTableLayout = function(...)
    local now = theirs(...)
    if now ~= source then
      local ok, with = pcall(Columns.Layout, now, column)
      source, layout = now, ok and with or now
    end
    return layout
  end
end

function Selling.Frame()
  local f = AuctionatorSellingFrame
  return type(f) == "table" and type(f.SaleItemFrame) == "table" and type(f.CurrentPricesListing) == "table" and f or nil
end

-- The price list, its columns and Auctionator's table of hidden ones; nil when one is missing.
local function parts()
  local frame = Selling.Frame()
  local list = frame and frame.CurrentPricesListing
  local ok, hide = pcall(function() return list.dataProvider:GetColumnHideStates() end)
  if not ok or type(hide) ~= "table" or type(list.columnSpecification) ~= "table" then return nil end
  return list, list.columnSpecification, hide
end

-- The menu of a right click offers the Margin unless PennyPincher is off.
local function trimMenu(list)
  local theirs = list.CustomiseColumns
  if type(theirs) ~= "function" then return end
  list.CustomiseColumns = function(self, ...)
    if offered then return theirs(self, ...) end
    local all = self.columnSpecification
    self.columnSpecification = Columns.Without(all)
    local ok, err = pcall(theirs, self, ...)
    self.columnSpecification = all
    if not ok then error(err, 0) end
  end
end

-- Once the tab is built, at the first visit: its price list for the Marks, or nil.
-- picked(on) is called when the player shows or hides the Margin in that menu.
function Selling.Attach(picked)
  local list = parts()
  if not list or type(list.ScrollArea) ~= "table" or type(list.UpdateTable) ~= "function" then return nil end
  trimMenu(list)
  -- The menu writes Auctionator's table and lays the list out; no one is told which column it was.
  if type(list.UpdateDimensionsForHiding) == "function" then
    hooksecurefunc(list, "UpdateDimensionsForHiding", function()
      local _, layout, hide = parts()
      if not (offered and hide and Columns.Bid(layout)) then return end
      local shown = Columns.Shown(hide)
      if shown ~= inUse then picked(shown) end
    end)
  end
  return list
end

-- Shows the Margin column in the place of Bid Price, or Bid Price again.
-- offer: whether the menu of a right click has it.
function Selling.SetColumn(on, offer)
  local list, layout, hide = parts()
  if not list then return end
  inUse, offered = on and Columns.Bid(layout) ~= nil, offer
  local ok, changed = pcall(Columns.Apply, hide, layout, on)
  if ok and changed and list:IsVisible() then -- hidden, it lays itself out when it shows
    pcall(function()
      list:UpdateDimensionsForHiding()
      list:ApplyHiding()
    end)
  end
end

-- As the player logs out.
function Selling.Lend()
  local list, layout, hide = parts()
  if list then pcall(Columns.Lend, hide, layout) end
end

-- What is up for sale there, as Game.Sale tells it for the game's own tab.
-- A favourite the player has none of counts as one, without a deposit.
function Selling.Sale()
  local frame = Selling.Frame()
  local item = frame and frame.SaleItemFrame
  local info = item and item.itemInfo
  local link = type(info) == "table" and info.itemLink
  if Game.IsSecret(link) or type(link) ~= "string" then return nil end
  local vendor, count, price = Game.Vendor(link), Game.Number(item.Quantity, "GetNumber"), Game.Number(item.Price, "GetAmount")
  if not vendor or not count or not price then return nil end
  if count <= 0 then return { link = link, count = 1, price = price, vendor = vendor, deposit = 0 } end
  local deposit = Game.Number(item, "GetDeposit")
  return deposit and { link = link, count = count, price = price, vendor = vendor, deposit = deposit } or nil
end

-- Writes `copper` into Auctionator's price.
function Selling.SetPrice(copper)
  pcall(function() Selling.Frame().SaleItemFrame:UpdateSalesPrice(copper) end)
end

-- The price each of a row of its price list; nil when it has none (only a bid).
function Selling.RowPrice(row)
  local data = type(row) == "table" and row.rowData
  local price = type(data) == "table" and data.price
  if Game.IsSecret(price) or type(price) ~= "number" or price <= 0 then return nil end
  return price
end

-- For /penny debug.
function Selling.DebugLines(print)
  print("  Auctionator's Selling tab = " .. (Selling.Available() and "known" or "no")
    .. (Selling.Frame() and ", built" or ", not built yet (open the auction house)"))
  local list, layout, hide = parts()
  if not list then return end
  for _, c in ipairs(layout) do print("    column " .. tostring(c.headerText) .. (hide[c.headerText] and " (hidden)" or "")) end
end
