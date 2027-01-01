-- YardSale: the Marks shown in the bags: "SELL" or "KEEP" on the item, or every
-- sign of the Tab, or nothing (Settings.SIGNS). Like
-- DustBuster's Badges it uses EllesmereUIBags' overlay API and hooks Blizzard's
-- bags; Baganator gets a corner widget. Marking itself happens in the Tab: in
-- the bags every click with a key is taken by another AddOn. The bags' buttons
-- are secure: nothing is kept on them.
local _, ns = ...

local Style = ns.Style

local Bags = {}
ns.Bags = Bags

local shown = setmetatable({}, { __mode = "k" }) -- [button] = { host, id, bag, slot }
local texts = setmetatable({}, { __mode = "k" }) -- [button] = its text, made when first needed
local baganator -- its API, once the corner widget is registered

-- The sign for item `id`; bag, slot: where it lies, when it lies in the bags.
local function signOf(id, bag, slot)
  local db = ns.App.db
  if not (id and db) or db.signs == "off" then return nil end
  if db.signs == "all" and ns.Game.InBags(bag) and slot then return ns.App.Sign(id, bag, slot) end
  return db.marks[id]
end

local function update(btn)
  local s = shown[btn]
  local mark = signOf(s.id, s.bag, s.slot)
  if mark and not texts[btn] then texts[btn] = Style.MarkText(s.host) end
  if texts[btn] then Style.PaintMark(texts[btn], mark) end
end

local function paint(btn, host, bag, slot, id)
  local s = shown[btn] or {}
  s.host, s.id, s.bag, s.slot = host, ns.Game.InBags(bag) and id or nil, bag, slot
  shown[btn] = s
  update(btn)
end

function Bags.Repaint()
  for btn in pairs(shown) do update(btn) end
  if baganator and type(baganator.RequestItemButtonsRefresh) == "function" then
    local reasons = Baganator.Constants and Baganator.Constants.RefreshReason
    pcall(baganator.RequestItemButtonsRefresh, reasons and reasons.ItemWidgets and { reasons.ItemWidgets } or nil)
  end
end

local function paintFrame(frame)
  if not frame.EnumerateValidItems then return end
  for _, btn in frame:EnumerateValidItems() do
    local ok, bag = pcall(btn.GetBagID, btn)
    local slot = btn:GetID()
    local item = ok and ns.Game.Slot(bag, slot)
    paint(btn, btn, ok and bag or nil, slot, item and item.id)
  end
end

local function hookBlizzard()
  local found = false
  local frames, i = { ContainerFrameCombinedBags }, 1
  while _G["ContainerFrame" .. i] do
    frames[#frames + 1] = _G["ContainerFrame" .. i]
    i = i + 1
  end
  for _, frame in pairs(frames) do
    if frame.UpdateItems then
      hooksecurefunc(frame, "UpdateItems", function(f) pcall(paintFrame, f) end)
      found = true
    end
  end
  return found
end

local function hookEllesmere()
  if not (type(EUI_Bags) == "table" and type(EUI_Bags.RegisterItemOverlayIcon) == "function") then return false end
  EUI_Bags.RegisterItemOverlayIcon("YardSale", function(btn, data)
    if type(data) ~= "table" then return end
    local item = ns.Game.InBags(data.bag) and ns.Game.Slot(data.bag, data.slot)
    paint(btn, btn._textOverlay or btn, data.bag, data.slot, item and item.id)
  end)
  return true
end

-- Baganator: a widget in the corner of each item. Top right at first; in
-- Baganator's settings (Icon Corners) the player can move or remove it.
local function hookBaganator()
  local api = type(Baganator) == "table" and Baganator.API
  if not (type(api) == "table" and type(api.RegisterCornerWidget) == "function") then return false end
  api.RegisterCornerWidget("YardSale: Sell or Keep", "omny_yardsale_mark", function(text, details)
    local at = type(details.itemLocation) == "table" and details.itemLocation or {}
    local mark = signOf(ns.Game.Number(details.itemID), ns.Game.Number(at.bagID), ns.Game.Number(at.slotIndex))
    if mark then Style.PaintMark(text, mark) end
    return mark ~= nil
  end, function(itemButton)
    local text = Style.MarkText(itemButton)
    text.sizeFont = true -- as large as Baganator's other texts
    return text
  end, { corner = "top_right", priority = 1 }, true)
  baganator = api
  return true
end

-- Hooks the bags (at login, when every AddOn is loaded); which ones, for /yard debug.
function Bags.Hook()
  local ok1, blizzard = pcall(hookBlizzard)
  local ok2, ellesmere = pcall(hookEllesmere)
  local ok3, other = pcall(hookBaganator)
  Bags.hooked = { blizzard = ok1 and blizzard, ellesmere = ok2 and ellesmere, baganator = ok3 and other }
end
