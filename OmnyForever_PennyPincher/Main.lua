-- PennyPincher: wiring. PennyPincherDB, the game's Sell tab, /penny.
local _, ns = ...

local App = {}
ns.App = App

App.Print = OmnyForever.Printer("PennyPincher", "d08770")

OmnyForever.RegisterModule({
  key = "PennyPincher", name = "PennyPincher", group = "Economy", accent = ns.Style.COLOR.accent, tab = ns.Tab.Build,
  status = function()
    local C = ns.Style.COLOR
    if App.db and App.db.enabled then return "On", C.text end
    return "Off", C.dim
  end,
})

local Margin, Usual, Text, Settings, Game, Auction = ns.Margin, ns.Usual, ns.Text, ns.Settings, ns.Game, ns.Auction

local views -- the two halves of the Sell tab ({ sell, list, block, marks, sale }), once the game has loaded it
local usual = {} -- the Usual Price by item link while the auction house is open (false: none)

-- What Margin.Of and Margin.From take, for a price each.
local function question(sale, price)
  return { price = price, count = sale.count, vendor = sale.vendor, deposit = sale.deposit, caution = App.db.caution }
end

local refresh

local function usualPrice(link)
  if not App.db.usual then return nil end
  if usual[link] == nil then
    usual[link] = false
    local inside = true
    Auction.Usual(link, function(price)
      usual[link] = price
      if not inside then App.Refresh() end -- it came later
    end)
    inside = false
  end
  return usual[link] or nil
end

function refresh(view)
  local db = App.db
  local shown = db ~= nil and db.enabled and view.sell:IsVisible()
  view.sale = shown and Game.Sale(view.sell) or nil
  view.marks:Dirty()
  local sale = view.sale
  local r = sale and db.rows and Margin.Of(question(sale, sale.price))
  if not r then return view.block:Hide() end
  local common = usualPrice(sale.link)
  view.block:Show(r, sale.count, Margin.From(question(sale)), Text.Hint(Usual.Compare(sale.price, common), common))
end

-- The Sell tab anew (a setting changed, a Usual Price came).
function App.Refresh()
  for _, view in ipairs(views or {}) do refresh(view) end
end

local function attach()
  if views then return end
  local tabs = Game.SellTabs()
  if not tabs then return end
  views = {}
  for i, view in ipairs(tabs) do
    views[i] = view
    view.block = ns.Block.New(view.sell)
    view.marks = ns.Marks.New(view.list, view.items, function(price)
      if not (view.sale and App.db.marks) then return nil end
      local r = Margin.Of(question(view.sale, price))
      return r and r.rating
    end)
    -- The game calls it after every change of item, amount, price and duration.
    hooksecurefunc(view.sell, "UpdateTotalPrice", function() refresh(view) end)
    view.sell:HookScript("OnShow", function() refresh(view) end)
    view.sell:HookScript("OnHide", function() refresh(view) end)
  end
  App.Refresh()
end

-- A setting from the tab or /penny.
function App.Set(key, value)
  if not App.db then return end
  App.db[key] = value
  App.Refresh()
  ns.Tab.Refresh()
  if OmnyForever.RefreshHubContext then OmnyForever.RefreshHubContext() end
end

local frame = CreateFrame("Frame")
frame:RegisterEvent("PLAYER_LOGIN")
frame:RegisterEvent("AUCTION_HOUSE_SHOW")
frame:SetScript("OnEvent", function(_, event)
  if event == "PLAYER_LOGIN" then
    PennyPincherDB = Settings.Open(PennyPincherDB)
    App.db = PennyPincherDB
  else
    usual = {} -- a scan may have come since
    Game.After(0, attach) -- the game loads its window on this event too, maybe after us
  end
end)

-- /penny debug ------------------------------------------------------------------------------

local function debugLines(print)
  for key in pairs(Settings.DEFAULTS) do print("  " .. key .. " = " .. tostring(App.db and App.db[key])) end
  print("  Auctionator = " .. tostring(type(Auctionator) == "table"))
  print("  Sell tab = " .. (views and #views .. " halves" or "not seen yet (open the auction house)"))
  for _, view in ipairs(views or {}) do
    local name = view.items and "single items" or "goods that stack"
    local sale = view.sale
    if sale then
      local r = Margin.Of(question(sale, sale.price))
      print(string.format("  %s: %s, count %s, price %s, vendor %s, deposit %s, rating %s, usual %s", name, sale.link,
        tostring(sale.count), tostring(sale.price), tostring(sale.vendor), tostring(sale.deposit), r and r.rating or "none",
        tostring(usual[sale.link])))
    else
      print("  " .. name .. ": nothing up for sale")
    end
    local rows, priced = 0, 0
    Game.EachRow(view.list, function(row)
      rows = rows + 1
      if Game.RowPrice(row) then priced = priced + 1 end
    end)
    print("    list: " .. rows .. " rows, " .. priced .. " with a price")
  end
end

local function debugDump()
  if OmnyForever.Debug then return OmnyForever.Debug("PennyPincher", "OmnyForever_PennyPincher", App.Print, debugLines) end
  App.Print("debug")
  debugLines(print)
end

-- Slash command -----------------------------------------------------------------------------

SLASH_OMNYPENNYPINCHER1 = "/penny"
SLASH_OMNYPENNYPINCHER2 = "/pennypincher"
SlashCmdList.OMNYPENNYPINCHER = function(msg)
  local cmd = (msg or ""):lower():match("^%s*(%S*)")
  if cmd == "" then OmnyForever.OpenHub("PennyPincher")
  elseif cmd == "toggle" then
    App.Set("enabled", not (App.db and App.db.enabled))
    App.Print(App.db and App.db.enabled and "on." or "off.")
  elseif cmd == "debug" then debugDump()
  else App.Print("/penny - open the PennyPincher tab, /penny toggle - on or off, /penny debug - what it reads") end
end
