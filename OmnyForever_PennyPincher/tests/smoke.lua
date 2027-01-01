-- Smoke test: loads the Core and PennyPincher in TOC order against a stubbed
-- WoW API and an auction house window like the game's: goods that stack and
-- single items, the rows under the button, the Marks, the settings, /penny;
-- and Auctionator's Selling tab, its columns as in Auctionator 361.
-- Run from the Module folder: luajit tests/smoke.lua
local chat = {}
_G.DEFAULT_CHAT_FRAME = { AddMessage = function(_, m) chat[#chat + 1] = m end }
_G.print = function(...) chat[#chat + 1] = table.concat({ ... }, " ") end
_G.SlashCmdList = {}
local SECRET = {}
_G.issecretvalue = function(v) return rawequal(v, SECRET) end

-- Widgets ---------------------------------------------------------------------------

local widgets, Widget = {}, {}
local function newWidget(kind, parent, name)
  local w = { kind = kind, parent = parent, name = name, shown = true, scripts = {}, events = {} }
  widgets[#widgets + 1] = w
  return setmetatable(w, { __index = function(_, k)
    if Widget[k] then return Widget[k] end
    if type(k) == "string" and k:match("^%u") and k ~= "BuyoutModeCheckButton" then return function() end end
  end })
end
function Widget:RegisterEvent(event) self.events[event] = true end
function Widget:SetScript(name, fn) self.scripts[name] = fn end
function Widget:HookScript(name, fn)
  local old = self.scripts[name]
  self.scripts[name] = function(...) if old then old(...) end; fn(...) end
end
local function inside(w, root)
  repeat w = w.parent until w == nil or w == root
  return w == root
end
function Widget:Show()
  if self.shown then return end
  self.shown = true
  if not self:IsVisible() then return end
  for _, w in ipairs(widgets) do
    if w.scripts.OnShow and (w == self or inside(w, self)) and w:IsVisible() then w.scripts.OnShow(w) end
  end
end
function Widget:Hide()
  if not self.shown then return end
  self.shown = false
  if self.scripts.OnHide then self.scripts.OnHide(self) end
end
function Widget:SetShown(shown) if shown then self:Show() else self:Hide() end end
function Widget:IsShown() return self.shown end
function Widget:IsVisible() return self.shown and (self.parent == nil or self.parent:IsVisible()) end
function Widget:SetSize(w, h) self.sizeW, self.sizeH = w, h end
function Widget:SetHeight(h) self.sizeH = h end
function Widget:SetText(text) self.text = text end
function Widget:GetText() return self.text end
function Widget:SetTextColor(r) self.red = r end
function Widget:SetTexture(t) self.texture = t end
function Widget:SetPoint(...) self.point = { ... } end
function Widget:GetPoint() if self.point then return unpack(self.point) end end
function Widget:GetStringHeight() return 12 end
function Widget:GetBottom() return self.bottom end
function Widget:GetTop() return self.top end
function Widget:CreateTexture() return newWidget("Texture", self) end
function Widget:CreateFontString() return newWidget("FontString", self) end
_G.UIParent = newWidget("Frame")
_G.Minimap = newWidget("Frame")
_G.CreateFrame = function(kind, name, parent)
  local w = newWidget(kind, parent, name)
  if name then _G[name] = w end
  return w
end
_G.hooksecurefunc = function(t, name, fn)
  local old = t[name]
  t[name] = function(...) old(...); fn(...) end
end
_G.UISpecialFrames, _G.tinsert = {}, table.insert
local tooltip = {}
_G.GameTooltip = {
  SetOwner = function() tooltip = {} end, AddLine = function(_, text) tooltip[#tooltip + 1] = text end,
  Show = function() end, Hide = function() end,
}
local timers = {}
_G.C_Timer = { After = function(_, f) timers[#timers + 1] = f end }
local function runTimers()
  local due = timers
  timers = {}
  for _, f in ipairs(due) do f() end
end
_G.C_AddOns = {
  GetNumAddOns = function() return 0 end,
  GetAddOnInfo = function() end, IsAddOnLoaded = function() end, GetAddOnDependencies = function() end,
}
local function fireEvent(event)
  for _, f in ipairs(widgets) do if f.events[event] and f.scripts.OnEvent then f.scripts.OnEvent(f, event) end end
end
-- The next frame: OnUpdate of our frames that show.
local function frame()
  for _, w in ipairs(widgets) do
    if w.kind == "Frame" and w.scripts.OnUpdate and w.parent == AuctionHouseFrame and w:IsVisible() then w.scripts.OnUpdate(w, 0.02) end
  end
end

-- The game ------------------------------------------------------------------------------

local VENDOR = { potion = 250, chest = 5000, junk = 0 }
_G.C_Item = {
  GetItemLink = function(location) return location.item end,
  GetItemInfo = function(link) return link, nil, nil, nil, nil, nil, nil, nil, nil, nil, VENDOR[link] end,
}
local EACH = { potion = 2, chest = 0.05, junk = 0.1 } -- the deposit rate at the duration chosen
local function sellFrame()
  local f = newWidget("Frame", AuctionHouseFrame)
  f.count, f.price, f.shown, f.bottom = 1, 0, false, 0
  f.PostButton = newWidget("Button", f)
  f.PostButton.bottom = 82
  f.PriceInput = { SetAmount = function(_, copper) f.price = copper; f:UpdateTotalPrice() end }
  function f:GetItem() return self.item and { item = self.item, IsValid = function() return true end } end
  function f:GetQuantity() return self.count end
  function f:GetTotalPrice() return self.price * self.count end
  function f:GetDepositAmount() return self.deposit or EACH[self.item] * VENDOR[self.item] * self.count end
  function f:UpdateTotalPrice() end
  function f:Put(item, count, price)
    self.item, self.count, self.price = item, count, price
    self:UpdateTotalPrice()
  end
  return f
end
local function sellList(rows)
  local l = newWidget("Frame", AuctionHouseFrame)
  l.rows = {}
  for i, data in ipairs(rows) do
    l.rows[i] = newWidget("Button", l)
    l.rows[i].rowData = data
  end
  l.ScrollBox = {
    HasView = function() return true end,
    ForEachFrame = function(_, fn) for _, r in ipairs(l.rows) do fn(r) end end,
    RegisterCallback = function(_, _, fn) l.onScroll = fn end,
  }
  function l:RefreshScrollFrame() end
  return l
end
_G.ScrollBoxListMixin = { Event = { OnScroll = "OnScroll" } }

local HISTORY = {}
for day = 1, 5 do HISTORY[day] = { rawDay = 100 - day, minSeen = 2000 } end
_G.time = function() return 100 * 86400 + 5 end
local pending
_G.Auctionator = {
  Constants = { SCAN_DAY_0 = 0 },
  Utilities = { DBKeyFromLink = function(link, f) if link == "chest" then pending = f else f({ link }) end end },
  Database = { GetPriceHistory = function(_, key) return key == "potion" and HISTORY or {} end },
}

local function loadAddOn(dir, addonName)
  local ns = {}
  for line in io.lines(dir .. addonName .. ".toc") do
    if line:match("%.lua%s*$") then
      assert(loadfile(dir .. (line:gsub("\\", "/"):gsub("%s+$", ""))))(addonName, ns)
    end
  end
  return ns
end
local function check(cond, msg) if not cond then error(msg, 2) end; io.write("  ok   ", msg, "\n") end
local function visibleText(text)
  for _, w in ipairs(widgets) do
    if w.kind == "FontString" and w:IsVisible() and type(w.text) == "string" and w.text:find(text, 1, true) then return w end
  end
end
local function chatHas(text)
  for _, l in ipairs(chat) do if l:find(text, 1, true) then return true end end
end

loadAddOn("../OmnyForever/", "OmnyForever")
OmnyForever.ShowDebugWindow = function(_, text) for line in text:gmatch("[^\n]+") do _G.print(line) end end
local ns = loadAddOn("", "OmnyForever_PennyPincher")
fireEvent("PLAYER_LOGIN")
local def = OmnyForever.Modules()[1]
check(def.key == "PennyPincher" and def.group == "Economy" and def.status() == "On", "registered in Economy, on")
fireEvent("AUCTION_HOUSE_SHOW")
runTimers()
check(#chat == 0, "an auction house without the game's window: nothing, no error")

_G.AuctionHouseFrame = newWidget("Frame")
local goods, gear = sellFrame(), sellFrame()
AuctionHouseFrame.CommoditiesSellFrame, AuctionHouseFrame.ItemSellFrame = goods, gear
local goodsList = sellList({ { unitPrice = 250 }, { unitPrice = 300 }, { unitPrice = 3898 }, { unitPrice = SECRET }, {} })
local gearList = sellList({ { buyoutAmount = 5100 }, { bidAmount = 10 } })
AuctionHouseFrame.CommoditiesSellList, AuctionHouseFrame.ItemSellList = goodsList, gearList
fireEvent("AUCTION_HOUSE_SHOW")
runTimers()
fireEvent("AUCTION_HOUSE_SHOW")
runTimers()
goods:Show()
check(not visibleText("Margin"), "nothing up for sale: no rows")

-- Goods that stack ---------------------------------------------------------------------------

goods:Put("potion", 5, 3898)
local potion = visibleText("Vendor pays")
check(potion and visibleText("After 5% cut") and visibleText("each)"), "a potion for sale: the three rows")
check(not visibleText("Fine from") and visibleText("Usually only"), "a good price, but far above the usual one")
goods:Put("potion", 5, 250)
local line = visibleText("Fine from")
check(line and visibleText("Price dip"), "the vendor price: from which price on it is fine, and the usual price")
local block = line.parent
frame()
local function mark(list, i)
  for _, w in ipairs(widgets) do
    if w.kind == "Texture" and w.parent == list.rows[i] and w.shown and w.texture and w.texture:find("^Interface\\[RD]") then return w.texture end
  end
end
check(mark(goodsList, 1) == ns.Text.ICONS.loss and mark(goodsList, 2) == ns.Text.ICONS.thin, "the list: loss and thin are marked")
check(not mark(goodsList, 3) and not mark(goodsList, 4) and not mark(goodsList, 5), "a good, a secret and no price are not")
block.scripts.OnEnter(block)
check(table.concat(tooltip, " "):find("deposit is lost", 1, true) ~= nil, "the tooltip names the deposit")
block.scripts.OnClick(block)
check(goods.price > 250 and not visibleText("Fine from"), "a click takes the price that is fine")

goodsList.rows[1].rowData = { unitPrice = 3898 } -- scrolled: the row shows another price
goodsList.onScroll()
frame()
check(not mark(goodsList, 1), "a row used again loses its Mark")
goodsList.rows[1].rowData = { unitPrice = 250 }
goodsList:RefreshScrollFrame()
frame()
check(mark(goodsList, 1) ~= nil, "a refreshed list is marked anew")

goods.deposit = SECRET
goods:UpdateTotalPrice()
check(not visibleText("Margin"), "a secret deposit: nothing, no error")
goods.deposit = nil
goods:Put("potion", 5, 0)
frame()
check(not visibleText("Margin") and mark(goodsList, 1) ~= nil, "no price yet: no rows, the list is marked")
goods:Put(nil, 1, 0)
frame()
check(not block:IsShown() and not mark(goodsList, 1), "posted: all gone")

-- Single items -------------------------------------------------------------------------------

goods:Hide()
gear:Show()
gear:Put("chest", 1, 5100)
frame()
check(visibleText("Fine from") and mark(gearList, 1) and not mark(gearList, 2), "armor: the line, and only a buyout is marked")
check(not visibleText("usual"), "its usual price has not come yet")
HISTORY[1].minSeen = 2000
Auctionator.Database.GetPriceHistory = function() return HISTORY end
pending({ "chest" })
check(visibleText("Usually only"), "it comes later: shown at once")
gear.BuyoutModeCheckButton = newWidget("CheckButton", gear)
gear.BuyoutModeCheckButton.top = 40
gear:UpdateTotalPrice()
check(visibleText("Margin") and not visibleText("Vendor pays") and visibleText("Fine from"), "little room: the Margin and the line")
gear:Put("junk", 1, 5)
check(visibleText("Margin") and not visibleText("Fine from"), "a vendor takes none of it: any price is a Margin")
gear:Put("chest", 1, 5100)

-- Settings and commands --------------------------------------------------------------------------

frame()
ns.App.Set("marks", false)
frame()
check(not mark(gearList, 1) and visibleText("Margin"), "Marks off: the rows stay")
ns.App.Set("marks", true)
ns.App.Set("rows", false)
frame()
check(mark(gearList, 1) and not visibleText("Margin"), "rows off: the Marks stay")
ns.App.Set("rows", true)
ns.App.Set("usual", false)
check(visibleText("Margin") and not visibleText("Usually only"), "Usual Price off")
ns.App.Set("usual", true)
SlashCmdList.OMNYPENNYPINCHER("toggle")
frame()
check(chatHas("off.") and def.status() == "Off" and not visibleText("Margin") and not mark(gearList, 1), "/penny toggle: all off")
SlashCmdList.OMNYPENNYPINCHER("toggle")
check(visibleText("Margin") ~= nil, "and on again")
chat = {}
SlashCmdList.OMNYPENNYPINCHER("debug")
check(chatHas("single items: chest") and chatHas("list: 2 rows, 1 with a price"), "/penny debug")
SlashCmdList.OMNYPENNYPINCHER("nonsense")
check(chatHas("/penny debug"), "an unknown command prints the help")
SlashCmdList.OMNYPENNYPINCHER("")
check(OmnyForeverHub:IsShown() and visibleText("Marks in the price list") and visibleText("Caution about the deposit"),
  "/penny opens the tab")
gear:Hide()
check(not block:IsShown() and not visibleText("Fine from"), "the Sell tab left: gone")

-- Auctionator's Selling tab -------------------------------------------------------------------------

check(not ns.Selling.Available() and visibleText("Needs the AddOn Auctionator") and not PennyPincherDB.told,
  "an Auctionator without that tab: the setting says so")
OmnyForever.ToggleHub()

local function column(text, key, hidden) return { headerTemplate = "Header", headerText = text, headerParameters = { key }, defaultHide = hidden } end
local THEIRS = { column("Buyout Price", "price"), column("Bid Price", "bidPrice"), column("Available", "quantity"), column("Time Left", "timeLeft", true) }
_G.AuctionatorSearchDataProviderMixin = { GetTableLayout = function() return THEIRS end }
local hide = { ["Time Left"] = true }
local menu, laidOut -- the columns a right click offers; how often the list was laid out anew
-- A login; then the first visit builds the tab from the mixin.
local function login()
  _G.AuctionatorSearchDataProviderMixin = { GetTableLayout = function() return THEIRS end }
  _G.AuctionatorSellingFrame, laidOut, chat = nil, 0, {}
  ns = loadAddOn("", "OmnyForever_PennyPincher")
  fireEvent("PLAYER_LOGIN")
end
local item
local function build()
  local tab = newWidget("Frame", AuctionHouseFrame, "AuctionatorSellingFrame")
  tab.shown = false
  local list = newWidget("Frame", tab)
  list.dataProvider = { GetColumnHideStates = function() return hide end }
  list.columnSpecification = AuctionatorSearchDataProviderMixin:GetTableLayout()
  for _, c in ipairs(list.columnSpecification) do if hide[c.headerText] == nil then hide[c.headerText] = c.defaultHide or false end end
  function list:UpdateDimensionsForHiding() laidOut = laidOut + 1 end
  function list:ApplyHiding() end
  function list:UpdateTable() end
  function list:CustomiseColumns()
    menu = {}
    for _, c in ipairs(self.columnSpecification) do menu[#menu + 1] = c.headerText end
  end
  list.ScrollArea = sellList({ { price = 250 }, { price = 300 }, { price = 3898 }, { bidPrice = 5 } })
  item = newWidget("Frame", tab)
  item.count, item.price = 5, 3898
  item.Quantity = { GetNumber = function() return item.count end }
  item.Price = { GetAmount = function() return item.price end }
  function item:GetDeposit() return 2 * 250 * self.count end
  function item:UpdateSalesPrice(copper) self.price = copper end
  tab.SaleItemFrame, tab.CurrentPricesListing = item, list
  _G.AuctionatorSellingFrame = tab
end
local function visit()
  fireEvent("AUCTION_HOUSE_SHOW")
  if not AuctionatorSellingFrame then build() end
  runTimers()
  AuctionatorSellingFrame:Show()
end
local function columns()
  local out = {}
  for _, c in ipairs(AuctionatorSellingFrame.CurrentPricesListing.columnSpecification) do
    if not hide[c.headerText] then out[#out + 1] = c.headerText end
  end
  return table.concat(out, ", ")
end
local function rightClick()
  local list = AuctionatorSellingFrame.CurrentPricesListing
  list:CustomiseColumns()
  return table.concat(menu, ", ")
end
local function tick()
  for _, w in ipairs(widgets) do if w.parent == AuctionatorSellingFrame and w.scripts.OnUpdate and w:IsVisible() then w.scripts.OnUpdate(w, 0.2) end end
  frame()
end
-- Cells of the Margin column, as Auctionator makes them from Cell.xml.
local function cellFor(price)
  local c = newWidget("Frame", AuctionatorSellingFrame)
  for k, v in pairs(OmnyPennyPincherCellMixin) do c[k] = v end
  c.text, c.icon = c:CreateFontString(), c:CreateTexture()
  rawget(c, "Init")(c) -- without a check whether the cell has one
  c:Populate({ price = price })
  return c
end

-- Each login starts as a new client: the slash command, Hub and window of before are gone.
for _, w in ipairs(widgets) do w.events = {} end
loadAddOn("../OmnyForever/", "OmnyForever")
OmnyForever.ShowDebugWindow = function(_, text) for line in text:gmatch("[^\n]+") do _G.print(line) end end
_G.PennyPincherDB = nil
AuctionHouseFrame.CommoditiesSellFrame, AuctionHouseFrame.ItemSellFrame = false, false
login()
visit()
AuctionatorSellingFrame.SaleItemFrame.itemInfo = { itemLink = "potion" }
tick()
check(columns() == "Buyout Price, Bid Price, Available" and not visibleText("Vendor pays") and not mark(AuctionatorSellingFrame.CurrentPricesListing.ScrollArea, 1),
  "before the player was told nothing of Auctionator's tab changes")
check(chatHas("can show your margin here too"), "a line in chat says what there is")
check(rightClick() == "Buyout Price, Bid Price, Margin, Available, Time Left", "only a right click offers the Margin already")

local known = AuctionatorSellingFrame.CurrentPricesListing
local update = known.UpdateTable
known.UpdateTable = false
check(ns.Selling.Attach() == nil, "a list without the method we follow: left alone")
known.UpdateTable = update

ns.App.Told() -- the news was read while the auction house is open
ns.App.Refresh()
check(columns() == "Buyout Price, Bid Price, Available", "told: not under the player's hands")
visit()
tick()
check(columns() == "Buyout Price, Margin, Available" and laidOut > 0, "but with the next visit: the Margin in the place of Bid Price")
check(rightClick() == "Buyout Price, Bid Price, Margin, Available, Time Left", "a right click still offers it")
local list = AuctionatorSellingFrame.CurrentPricesListing.ScrollArea
local bad, thin, good, bid = cellFor(250), cellFor(300), cellFor(3898), cellFor(nil)
check(bad.text.text:find("^%-13") and bad.icon.shown and bad.icon.texture == ns.Text.ICONS.loss, "a cell: the Margin of one, red with its icon")
check(thin.text.text:find("^%+35") and thin.icon.texture == ns.Text.ICONS.thin and good.text.text:find("^%+") and not good.icon.shown,
  "thin in yellow, good without an icon")
check(bid.text.text == "" and not bid.icon.shown, "only a bid: empty")
local function icons(i)
  for _, w in ipairs(widgets) do if w.parent == list.rows[i] and w.shown and w.texture and w.texture:find("^Interface\\[RD]") then return true end end
end
local function stripes(i)
  for _, w in ipairs(widgets) do if w.parent == list.rows[i] and w.shown and w.texture then return true end end
end
check(stripes(1) and stripes(2) and not stripes(3) and not icons(1), "the rows are marked, the icon stands in the column")
ns.App.Set("caution", "off")
check(not thin.icon.shown, "a setting changes the cells at once")
ns.App.Set("caution", "normal")
AuctionatorSellingFrame.SaleItemFrame.itemInfo = nil
tick()
check(good.text.text == "" and not stripes(1), "posted: empty")
AuctionatorSellingFrame.SaleItemFrame.itemInfo = { itemLink = "potion" }
tick()
check(good.text.text ~= "", "the next item: noticed by itself")

ns.App.Set("panel", true)
tick()
check(columns() == "Buyout Price, Margin, Available" and visibleText("Vendor pays") and good.text.text ~= "" and stripes(1) and not icons(1),
  "column and side panel at the same time, the icons in the column")
ns.App.Set("column", false)
tick()
check(columns() == "Buyout Price, Bid Price, Available" and visibleText("Vendor pays") and good.text.text == "" and icons(1),
  "side panel alone: Bid Price is back, the panel shows, the icons are on the rows")
item.price = 250
tick()
local fine = visibleText("Fine from")
check(fine, "another price is noticed, the panel says from which on it is fine")
fine.parent.scripts.OnEnter(fine.parent)
check(table.concat(tooltip, " "):find("deposit is lost", 1, true), "with the same tooltip")
fine.parent.scripts.OnClick(fine.parent)
tick()
check(item.price > 250 and not visibleText("Fine from"), "a click takes that price")
AuctionatorSellingFrame:Hide()
for _, w in ipairs(widgets) do if w.parent == AuctionatorSellingFrame and w.scripts.OnHide then w.scripts.OnHide(w) end end
check(not visibleText("Vendor pays"), "another tab: the panel goes")
AuctionatorSellingFrame:Show()
check(visibleText("Vendor pays"), "and comes back")
ns.App.Set("panel", false)
tick()
check(not visibleText("Vendor pays") and not stripes(1) and columns() == "Buyout Price, Bid Price, Available", "off: nothing of ours")
ns.App.Set("column", true)
check(columns() == "Buyout Price, Margin, Available", "column again, at once: the player chose it")
-- A column picked in the menu, as Auctionator does it.
local function pick(header)
  local l = AuctionatorSellingFrame.CurrentPricesListing
  hide[header] = not hide[header]
  l:UpdateDimensionsForHiding()
  l:ApplyHiding()
end
pick("Margin")
check(columns() == "Buyout Price, Bid Price, Available" and not PennyPincherDB.column, "hidden by a right click: the setting is off, Bid Price back")
pick("Margin")
check(columns() == "Buyout Price, Margin, Available" and PennyPincherDB.column, "shown by a right click: the setting is on")
pick("Bid Price")
check(columns() == "Buyout Price, Bid Price, Margin, Available" and PennyPincherDB.column, "Bid Price beside it by a right click")
pick("Bid Price")
PennyPincherDB.told = false
ns.App.Set("enabled", true)
check(columns() == "Buyout Price, Bid Price, Available", "not told again: nothing of ours")
pick("Margin")
check(columns() == "Buyout Price, Margin, Available" and PennyPincherDB.told, "picked before the news was read: it shows, the player chose it")
SlashCmdList.OMNYPENNYPINCHER("toggle")
check(columns() == "Buyout Price, Bid Price, Available" and rightClick() == "Buyout Price, Bid Price, Available, Time Left",
  "/penny toggle gives Bid Price back, and a right click offers only Auctionator's own")
SlashCmdList.OMNYPENNYPINCHER("toggle")
chat = {}
SlashCmdList.OMNYPENNYPINCHER("debug")
check(chatHas("column Bid Price (hidden)") and chatHas("shows: column true, side panel false, potion"), "/penny debug tells of it")
fireEvent("PLAYER_LOGOUT")
check(hide["Bid Price"] == false, "logged out, Bid Price is not left hidden")

-- The news: a section for players with Auctionator only, with its switch.
local function notice()
  for _, e in ipairs(OmnyForever.News("PennyPincher").entries) do
    for i = 2, #e do if e[i].notice then return e[i] end end
  end
end
if notice() then
  local line = notice()
  PennyPincherDB.told = false
  check(line.when() and line.notice.get(), "the news: for players with Auctionator, its switch on")
  line.notice.shown()
  check(PennyPincherDB.told, "shown once, the player has been told")
  line.notice.set(false)
  check(not PennyPincherDB.column and not PennyPincherDB.panel and not line.notice.get(), "switched off there: nothing changes")
  line.notice.set(true)
  check(PennyPincherDB.column and not PennyPincherDB.panel, "and on again")
  local Auctionator_ = Auctionator
  _G.Auctionator = nil
  check(not line.when(), "without Auctionator the section is not there")
  _G.Auctionator = Auctionator_
end
PennyPincherDB.told = false
SlashCmdList.OMNYPENNYPINCHER("")
check(visibleText("Margin column in Auctionator") and visibleText("right-click any column header") and PennyPincherDB.told,
  "the setting stands in the tab, which tells of it as well")

io.write("\nsmoke passed\n")
