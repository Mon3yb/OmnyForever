-- PennyPincher: everything it reads from the client and from the game's Sell
-- tab. Every call is guarded: a function may be missing on WoW Forever, it may
-- error, a value may be secret.
local _, ns = ...

local Game = {}
ns.Game = Game

function Game.IsSecret(v)
  if type(issecretvalue) ~= "function" then return false end
  local ok, secret = pcall(issecretvalue, v)
  return ok and secret == true
end

-- The first result of f(...) when it is a readable number, else nil.
local function number(f, ...)
  if type(f) ~= "function" then return nil end
  local ok, v = pcall(f, ...)
  if not ok or Game.IsSecret(v) or type(v) ~= "number" then return nil end
  return v
end

-- obj:method(...) as a number, or nil.
function Game.Number(obj, method, ...)
  return type(obj) == "table" and number(obj[method], obj, ...) or nil
end

-- What a vendor pays for one of the item `link` (0: none takes it); nil when it cannot be read.
function Game.Vendor(link)
  local ok, vendor = pcall(function() return (select(11, C_Item.GetItemInfo(link))) end)
  if not ok or Game.IsSecret(vendor) or type(vendor) ~= "number" then return nil end
  return vendor
end

-- What is up for sale in one of the game's sell frames: { link, count, price
-- (each; the buyout, else the bid), vendor (each; 0: no vendor takes it),
-- deposit (for all, as the game says) }; nil without an item or when it
-- cannot be read.
function Game.Sale(sell)
  local ok, location = pcall(sell.GetItem, sell)
  if not ok or type(location) ~= "table" then return nil end
  local okValid, valid = pcall(location.IsValid, location)
  if not okValid or not valid then return nil end
  local okLink, link = pcall(C_Item.GetItemLink, location)
  if not okLink or Game.IsSecret(link) or type(link) ~= "string" then return nil end
  local vendor = Game.Vendor(link)
  if not vendor then return nil end
  local count, total = Game.Number(sell, "GetQuantity"), Game.Number(sell, "GetTotalPrice")
  local deposit = Game.Number(sell, "GetDepositAmount")
  if not count or not total or not deposit then return nil end
  return { link = link, count = count, price = count > 0 and total / count or 0, vendor = vendor, deposit = deposit }
end

-- Writes `copper` into the sell frame's price, as a click on a price in the list does.
function Game.SetPrice(sell, copper)
  pcall(function() sell.PriceInput:SetAmount(copper) end)
end

-- The price each of a row of the price list; nil when it has none (only a bid).
function Game.RowPrice(row)
  local data = type(row) == "table" and row.rowData
  if type(data) ~= "table" then return nil end
  local price = data.unitPrice
  if price == nil then price = data.buyoutAmount end
  if Game.IsSecret(price) or type(price) ~= "number" or price <= 0 then return nil end
  return price
end

-- fn(row) for every row of a price list now on screen.
function Game.EachRow(list, fn)
  pcall(function()
    if list.ScrollBox:HasView() then list.ScrollBox:ForEachFrame(function(row) fn(row) end) end
  end)
end

-- The game's Sell tab, once its window is loaded: { { sell, list, items }, ... }
-- for goods that stack and for single items (items = true).
function Game.SellTabs()
  local ah = AuctionHouseFrame
  if type(ah) ~= "table" then return nil end
  local out = {}
  if ah.CommoditiesSellFrame and ah.CommoditiesSellList then
    out[#out + 1] = { sell = ah.CommoditiesSellFrame, list = ah.CommoditiesSellList }
  end
  if ah.ItemSellFrame and ah.ItemSellList then
    out[#out + 1] = { sell = ah.ItemSellFrame, list = ah.ItemSellList, items = true }
  end
  return #out > 0 and out or nil
end

-- Runs f after `seconds`.
function Game.After(seconds, f)
  if C_Timer and C_Timer.After then C_Timer.After(seconds, f) else f() end
end
