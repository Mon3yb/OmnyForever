-- PennyPincher: wiring. PennyPincherDB, the game's Sell tab, Auctionator's Selling tab, /penny.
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
local Marks, Selling, Cell, Panel = ns.Marks, ns.Selling, ns.Cell, ns.Panel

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

-- Auctionator's Selling tab -------------------------------------------------------------------

local selling -- { watch, marks, sale }, once Auctionator has built it
local column, panel = false, false -- what shows there now: Settings.Selling as the auction house opened or a setting changed

local function refreshSelling()
  if not selling then return end
  local db = App.db
  local sale = (column or panel) and selling.watch:IsVisible() and Selling.Sale() or nil
  selling.sale = sale
  selling.marks:Dirty()
  Cell.Refresh()
  local r = sale and panel and Margin.Of(question(sale, sale.price))
  if not r then return Panel.Hide() end
  local common = usualPrice(sale.link)
  Panel.Show(r, sale.count, Margin.From(question(sale)), Text.Hint(Usual.Compare(sale.price, common), common))
end

function Cell.rate(price)
  local sale = selling and column and selling.sale
  return sale and Margin.Of(question(sale, price)) or nil
end

-- Auctionator tells nobody when the amount, the price or the duration changes: looked at ten times a second.
local function watch(self, elapsed)
  self.time = (self.time or 0) + elapsed
  if self.time < 0.1 then return end
  self.time = 0
  if panel then Panel.Dock() end
  local sale = (column or panel) and Selling.Sale() or nil
  local now = sale and table.concat({ sale.link, sale.count, sale.price, sale.vendor, sale.deposit }, "|")
  if now ~= self.last then
    self.last = now
    refreshSelling()
  end
end

-- Once a session, where the player has not been told yet: nothing has changed here.
local hinted = false
local function hint()
  local db = App.db
  if hinted or not db or not db.enabled or db.told or not (db.column or db.panel) then return end
  hinted = true
  App.Print("can show your margin here too, as a column in the place of Bid Price, as a side panel or both. Choose under /penny.")
end

-- Column, side panel, both or nothing, as the settings say.
local function placeSelling()
  if not selling then return end
  column, panel = Settings.Selling(App.db)
  Selling.SetColumn(column, App.db.enabled)
  refreshSelling()
end

local function attachSelling(again)
  if not selling then
    local list = Selling.Attach(function(on) App.Set("column", on) end)
    if not list then -- Auctionator builds it as the window opens, maybe later than this
      if not again and Selling.Available() then Game.After(1, function() attachSelling(true) end) end
      return
    end
    selling = { watch = CreateFrame("Frame", nil, Selling.Frame()) }
    selling.marks = Marks.New({ list = list, refresh = "UpdateTable", area = list.ScrollArea, icon = Marks.ICON.auctionator,
      price = Selling.RowPrice }, function(price)
      if not (selling.sale and App.db.marks) then return nil end
      local r = Margin.Of(question(selling.sale, price))
      return r and r.rating, column -- the column has the icon
    end)
    selling.watch:SetScript("OnUpdate", watch)
    selling.watch:SetScript("OnShow", function() hint(); refreshSelling() end)
    selling.watch:SetScript("OnHide", refreshSelling)
  end
  placeSelling()
end

-- Everything anew (a setting changed, a Usual Price came).
function App.Refresh()
  for _, view in ipairs(views or {}) do refresh(view) end
  refreshSelling()
end

local function attach()
  if views then return end
  local tabs = Game.SellTabs()
  if not tabs then return end
  views = {}
  for i, view in ipairs(tabs) do
    views[i] = view
    view.block = ns.Block.New(view.sell)
    view.marks = Marks.New({ list = view.list, refresh = "RefreshScrollFrame", area = view.list,
      icon = view.items and Marks.ICON.items or Marks.ICON.stack, price = Game.RowPrice }, function(price)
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
  if key == "column" or key == "panel" then App.db.told = true end
  if key == "column" or key == "panel" or key == "enabled" then placeSelling() end
  App.Refresh()
  ns.Tab.Refresh()
  if OmnyForever.RefreshHubContext then OmnyForever.RefreshHubContext() end
end

-- The switch in the news: whether anything shows on Auctionator's Selling tab.
function App.OnSelling() return App.db ~= nil and (App.db.column or App.db.panel) end

function App.SetOnSelling(on)
  App.Set("panel", on and App.db ~= nil and App.db.panel)
  App.Set("column", on)
end

-- The player has the news in front of them. What it tells comes with the next visit.
function App.Told()
  if App.db then App.db.told = true end
end

local frame = CreateFrame("Frame")
frame:RegisterEvent("PLAYER_LOGIN")
frame:RegisterEvent("PLAYER_LOGOUT")
frame:RegisterEvent("AUCTION_HOUSE_SHOW")
frame:SetScript("OnEvent", function(_, event)
  if event == "PLAYER_LOGIN" then
    PennyPincherDB = Settings.Open(PennyPincherDB)
    App.db = PennyPincherDB
    Selling.Install()
  elseif event == "PLAYER_LOGOUT" then
    Selling.Lend()
  else
    usual = {} -- a scan may have come since
    Game.After(0, function() -- the game loads its window on this event too, maybe after us
      attach()
      attachSelling()
    end)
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
  Selling.DebugLines(print)
  local sale = selling and selling.sale
  print("    shows: column " .. tostring(column) .. ", side panel " .. tostring(panel) .. ", " .. (sale and string.format("%s, count %s, price %s, vendor %s, deposit %s", sale.link,
    tostring(sale.count), tostring(sale.price), tostring(sale.vendor), tostring(sale.deposit)) or "nothing up for sale"))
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
