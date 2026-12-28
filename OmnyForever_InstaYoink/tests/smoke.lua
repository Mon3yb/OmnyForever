-- Smoke test: loads the Core and InstaYoink in TOC order against a stubbed WoW
-- API with a loot window and Blizzard's LootFrame, and loots: solo (all
-- Yoinked, last to first, the window never seen), Shift held, Fast Loot off,
-- LOOT_READY twice, a group with a BoP item (Left Behind, the window shows), a
-- quest item, an unknown bind type, master loot, full bags, a slot that lags
-- and one that never goes, a locked slot, an empty window that stays open,
-- the LootFrame already on screen, and a client whose loot API is missing or
-- errors. In every case the window must not stay hidden. Then the Feed:
-- chat messages in, Toasts out (vendor price, Merge, money, minimum quality,
-- a price filled in later, hover), the BoP hint from taken to closed, the
-- auction price and DustBuster's Verdict chip (without them, both showing up
-- after login, prices filled in by a scan, the price setting, the chip off),
-- dragging and resetting its place, /yoink test, looted currency (the Real:
-- chat and update one Toast, an update outside looting none, Show currency),
-- a client without the item and tooltip API. Then the Module Tab and its
-- sub-tabs (no view over the page, no Back button): Loot (the header's
-- state, Fast Loot, BoP), Feed, Feed look (every setting applied live, the
-- strata, Reset look, samples only on Preview), Item lists (Always yoink in
-- looting, the BoP items recently Left Behind, the picker with the bags'
-- items, the x and a right-click, a dragged item, the page resized by the
-- Hub, /yoink always; Never yoink: the box and what it says, moving between
-- the lists, looting leaves its items, /yoink never; a client without the
-- item and bag API), /yoink, /iy and /yoink debug.
-- Run from the Module folder: luajit tests/smoke.lua
local chat = {}
local function say(line) chat[#chat + 1] = line end
_G.DEFAULT_CHAT_FRAME = { AddMessage = function(_, m) say(m) end }
_G.print = function(...)
  local parts = {}
  for i = 1, select("#", ...) do parts[i] = tostring((select(i, ...))) end
  say(table.concat(parts, " "))
end
_G.SlashCmdList = {}

local KNOWN_EVENTS = { DISPLAY_SIZE_CHANGED = true, UI_SCALE_CHANGED = true, PLAYER_REGEN_DISABLED = true, PLAYER_REGEN_ENABLED = true }
for _, e in ipairs({ "PLAYER_LOGIN", "LOOT_READY", "LOOT_OPENED", "LOOT_CLOSED", "UI_ERROR_MESSAGE", "CHAT_MSG_LOOT",
  "CHAT_MSG_MONEY", "LOOT_SLOT_CLEARED", "GET_ITEM_INFO_RECEIVED", "BAG_UPDATE_DELAYED", "CHAT_MSG_CURRENCY",
  "CURRENCY_DISPLAY_UPDATE", "MERCHANT_SHOW", "MERCHANT_CLOSED", "TRADE_SHOW", "TRADE_CLOSED", "MAIL_SHOW",
  "MAIL_CLOSED", "PLAYER_ENTERING_WORLD", "MAIL_INBOX_UPDATE", "LFG_LIST_AVAILABILITY_UPDATE", "QUEST_COMPLETE", "QUEST_FINISHED", "QUEST_TURNED_IN" }) do
  KNOWN_EVENTS[e] = true
end

-- Widgets ---------------------------------------------------------------------------

local widgets = {}
local Widget = {}
local function newWidget(kind, parent, name)
  local w = { kind = kind, parent = parent, name = name, shown = true, scripts = {}, events = {} }
  widgets[#widgets + 1] = w
  return setmetatable(w, { __index = function(_, k)
    if Widget[k] then return Widget[k] end
    if type(k) == "string" and k:match("^%u") then return function() end end
  end })
end
function Widget:RegisterEvent(event)
  if not KNOWN_EVENTS[event] then error("Attempt to register unknown event \"" .. event .. "\"") end
  self.events[event] = true
end
function Widget:SetScript(name, fn) self.scripts[name] = fn end
local function inside(w, root)
  repeat w = w.parent until w == nil or w == root
  return w == root
end
function Widget:Show()
  if self.shown then return end
  self.shown = true
  if self.scripts.OnShow then self.scripts.OnShow(self) end
  if not self:IsVisible() then return end
  for _, w in ipairs(widgets) do
    if w.scripts.OnShow and inside(w, self) and w:IsVisible() then w.scripts.OnShow(w) end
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
function Widget:SetParent(p)
  -- As in the client: a visible frame that becomes invisible runs its OnHide.
  local before = self:IsVisible()
  self.parent = p
  if before and not self:IsVisible() and self.scripts.OnHide then self.scripts.OnHide(self) end
end
function Widget:GetParent() return self.parent end
function Widget:SetText(text) self.text = text end
function Widget:GetText() return self.text end
function Widget:SetPoint(...) self.point = { ... } end
function Widget:ClearAllPoints() self.point = nil end
function Widget:GetPoint()
  local p = self.point or {}
  if type(p[2]) == "table" then return p[1], p[2], p[3], p[4], p[5] end
  return p[1], nil, p[1], p[2], p[3]
end
function Widget:SetAlpha(a) self.alpha = a end
function Widget:SetSize(w, h) self.w, self.h = w, h end
function Widget:SetWidth(w) self.w = w end
function Widget:SetHeight(h) self.h = h end
function Widget:SetScale(s) self.scale = s end
function Widget:SetFrameStrata(s) self.strata = s end
function Widget:SetVertexColor(r, g, b, a) self.color = { r, g, b, a } end
function Widget:GetFrameLevel() return self.level or 1 end
function Widget:SetFrameLevel(l) self.level = l end
function Widget:CreateTexture() return newWidget("Texture", self) end
function Widget:CreateFontString() return newWidget("FontString", self) end
_G.UIParent = newWidget("Frame")
_G.Minimap = newWidget("Frame")
_G.CreateFrame = function(kind, name, parent)
  local w = newWidget(kind, parent, name)
  if name then _G[name] = w end
  return w
end
_G.UISpecialFrames, _G.tinsert = {}, table.insert
local tooltipLink
_G.GameTooltip = { SetOwner = function() end, AddLine = function() end, Show = function() end,
  Hide = function() tooltipLink = nil end, SetHyperlink = function(_, l) tooltipLink = l end }
_G.C_Timer = { After = function() end }
_G.C_AddOns = {
  GetNumAddOns = function() return 0 end, GetAddOnInfo = function() end,
  IsAddOnLoaded = function(name) return name == "Auctionator" end, GetAddOnDependencies = function() end,
}
local function fireEvent(event, ...)
  for _, f in ipairs(widgets) do
    if f.events[event] and f.scripts.OnEvent then f.scripts.OnEvent(f, event, ...) end
  end
end
local clock = 1000
_G.GetTime = function() return clock end
-- `seconds` pass: every shown frame's OnUpdate runs, in steps of 0.05 s.
local function wait(seconds)
  for _ = 1, math.floor(seconds / 0.05 + 0.5) do
    clock = clock + 0.05
    local list = {}
    for i, w in ipairs(widgets) do list[i] = w end
    for _, w in ipairs(list) do
      if w.scripts.OnUpdate and w:IsVisible() then w.scripts.OnUpdate(w, 0.05) end
    end
  end
end

-- The game: settings, group, items, the loot window --------------------------------

local cvar, modifier = "1", false
_G.GetCVarBool = function(name) if name == "autoLootDefault" then return cvar == "1" end end
_G.SetCVar = function(name, v) if name == "autoLootDefault" then cvar = v end end
_G.IsModifiedClick = function(action) return action == "AUTOLOOTTOGGLE" and modifier end
_G.GetModifiedClick = function(action) if action == "AUTOLOOTTOGGLE" then return "SHIFT" end end
local inGroup, method, threshold = false, "freeforall", 2
_G.IsInGroup = function() return inGroup end
_G.GetLootMethod = function() return method end
_G.GetLootThreshold = function() return threshold end
_G.ERR_INV_FULL = "Inventory is full."

-- Items: id -> { name, quality, bind, vendor price } (bind nil: not cached yet).
local ITEMS = {
  [2589] = { "Linen Cloth", 1, 0, 13 }, [6948] = { "Hearthstone", 1, 1, 0 }, [12345] = { "Blade of Doom", 3, 1, 2500 },
  [4306] = { "Silk Cloth", 1, 0, 150 }, [5000] = { "Quest Head", 1, 4, 0 }, [7000] = { "Shiny Ring", 3, 2, 800 },
  [8000] = { "Uncached Thing", 2, nil, 100 }, [3300] = { "Rabbit's Foot", 0, 0, 5 },
  [1000013] = { "Mote of Unstable Magic", 2, 1, 0 },
}
local function link(id) return "|cffffffff|Hitem:" .. id .. "::::::::60:::::|h[" .. ITEMS[id][1] .. "]|h|r" end
_G.GetItemInfo = function(l)
  local id = type(l) == "number" and l or tonumber(tostring(l):match("item:(%d+)"))
  if not id then -- a name: only cached items
    for i, it in pairs(ITEMS) do if it[1] == l and it[3] ~= nil then id = i end end
  end
  if id and ITEMS[id] then l = link(id) end
  local it = id and ITEMS[id]
  if not it or it[3] == nil then return nil end
  return it[1], l, it[2], 60, 0, "", "", 20, "", 0, it[4], 0, 0, it[3]
end
_G.C_Item = { GetItemIconByID = function(id) return "icon" .. id end }

-- The open loot window: its slots ({ id } an item, { money = copper }, nil emptied).
local loot, lootOpen, looted = {}, false, {}
local lag = {} -- slot -> how many LootSlot calls it ignores (false: never goes)
local full = false -- the bags are full: LootSlot on an item says so
local function slot(i) return loot[i] end
_G.GetNumLootItems = function() return lootOpen and #loot or 0 end
_G.GetLootSlotType = function(i)
  local s = slot(i)
  if not s then return 0 end
  return s.money and 2 or 1
end
_G.GetLootSlotInfo = function(i)
  local s = slot(i)
  if not s or s.gone then return nil end
  if s.money then return "coin", s.money .. " Copper", 0, nil, 0, false end
  local it = ITEMS[s.id]
  return "icon", it[1], s.count or 1, nil, it[2], s.locked == true, s.quest == true, nil, false
end
_G.GetLootSlotLink = function(i)
  local s = slot(i)
  if s and not s.money and not s.gone then return link(s.id) end
end
local closeLoot
_G.LootSlot = function(i)
  looted[#looted + 1] = i
  local s = slot(i)
  if not s or s.gone then return end
  if lag[i] == false then return end
  if lag[i] and lag[i] > 0 then lag[i] = lag[i] - 1; return end
  if full and not s.money then
    fireEvent("UI_ERROR_MESSAGE", 3, "Inventory is full.")
    return
  end
  s.gone = true
  fireEvent("LOOT_SLOT_CLEARED", i)
  for _, other in ipairs(loot) do if not other.gone then return end end
  closeLoot() -- the last slot taken: the game closes the window
end
_G.CloseLoot = function() closeLoot() end

-- Blizzard's LootFrame: shown on LOOT_OPENED, hidden on LOOT_CLOSED; its OnHide closes the loot.
local LootFrame = CreateFrame("Frame", "LootFrame", UIParent)
LootFrame.shown = false
LootFrame:RegisterEvent("LOOT_OPENED")
LootFrame:RegisterEvent("LOOT_CLOSED")
LootFrame:SetScript("OnEvent", function(self, event)
  if event == "LOOT_OPENED" then self:Show() else self:Hide() end
end)
LootFrame:SetScript("OnHide", function() if lootOpen then closeLoot() end end)

closeLoot = function()
  if not lootOpen then return end
  lootOpen = false
  fireEvent("LOOT_CLOSED")
end

-- Opens a loot window with `slots` the way the client does.
local function open(slots, opts)
  opts = opts or {}
  clock = clock + 5
  loot, looted, lag, full = slots, {}, opts.lag or {}, opts.full or false
  lootOpen = true
  if not opts.noReady then fireEvent("LOOT_READY", cvar == "1") end
  if opts.readyTwice and lootOpen then fireEvent("LOOT_READY", cvar == "1") end
  if lootOpen then fireEvent("LOOT_OPENED", cvar == "1") end
end

-- Load ---------------------------------------------------------------------------------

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

-- The Core's layout editor (Edit layout): hidden while a test drives the
-- module's own mover (as with a Core without the editor), then back; or a
-- recording stand-in for the editor tests.
local savedEditor
local function withoutEditor()
  savedEditor = { OmnyForever.OpenEditor, OmnyForever.CloseEditor, OmnyForever.IsEditing }
  OmnyForever.OpenEditor, OmnyForever.CloseEditor, OmnyForever.IsEditing = nil, nil, nil
end
local function restoreEditor()
  OmnyForever.OpenEditor, OmnyForever.CloseEditor, OmnyForever.IsEditing = savedEditor[1], savedEditor[2], savedEditor[3]
end
local editorCalls = {}
local function stubEditor()
  savedEditor = { OmnyForever.OpenEditor, OmnyForever.CloseEditor, OmnyForever.IsEditing }
  local editing = false
  OmnyForever.OpenEditor = function(id) editorCalls[#editorCalls + 1] = "open " .. tostring(id); editing = true end
  OmnyForever.CloseEditor = function(save) editorCalls[#editorCalls + 1] = "close " .. tostring(save); editing = false end
  OmnyForever.IsEditing = function() return editing end
end
local function anchorOf(id)
  if not OmnyForever.GetAnchors then return nil end
  for _, d in ipairs(OmnyForever.GetAnchors()) do if d.id == id then return d end end
  return false
end
local function near(a, b) return type(a) == "number" and math.abs(a - b) < 1e-6 end
local function chatHas(text)
  for _, l in ipairs(chat) do if l:find(text, 1, true) then return true end end
end
local function seen() return LootFrame:IsVisible() end
local function list(t) return table.concat(t, ",") end
local function visibleText(text)
  for _, w in ipairs(widgets) do
    if w.kind == "FontString" and w:IsVisible() and w.text == text then return true end
  end
end
local function button(label)
  for _, w in ipairs(widgets) do
    if w.kind == "Button" and w:IsVisible() and w.label and w.label.text == label then return w end
  end
end
local function click(b) b.scripts.OnClick(b) end
-- A shown FontString whose text holds `text` (plain).
-- A text as it reads: coin icons as their letter, colour codes left out.
local function plain(text)
  return (text:gsub("|T[^|]-GoldIcon[^|]*|t", "g"):gsub("|T[^|]-SilverIcon[^|]*|t", "s")
    :gsub("|T[^|]-CopperIcon[^|]*|t", "c"):gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", ""))
end
local function shownText(text)
  text = plain(text)
  for _, w in ipairs(widgets) do
    if w.kind == "FontString" and w:IsVisible() and type(w.text) == "string" and plain(w.text):find(text, 1, true) then return w end
  end
end
local function shownCount(text)
  text = plain(text)
  local n = 0
  for _, w in ipairs(widgets) do
    if w.kind == "FontString" and w:IsVisible() and type(w.text) == "string" and plain(w.text):find(text, 1, true) then n = n + 1 end
  end
  return n
end
-- The Toast (its row, a Button) that shows `text`.
local function toastOf(text)
  local fs = shownText(text)
  local w = fs and fs.parent
  while w and w.kind ~= "Button" do w = w.parent end
  return w
end
_G.LOOT_ITEM_SELF, _G.LOOT_ITEM_SELF_MULTIPLE = "You receive loot: %s.", "You receive loot: %sx%d."
_G.LOOT_ITEM_PUSHED_SELF, _G.LOOT_ITEM_PUSHED_SELF_MULTIPLE = "You receive item: %s.", "You receive item: %sx%d."
_G.YOU_LOOT_MONEY, _G.LOOT_MONEY_SPLIT = "You loot %s", "Your share of the loot is %s."
_G.GOLD_AMOUNT, _G.SILVER_AMOUNT, _G.COPPER_AMOUNT = "%d Gold", "%d Silver", "%d Copper"
local function lootMsg(id, count)
  if count and count > 1 then fireEvent("CHAT_MSG_LOOT", "You receive loot: " .. link(id) .. "x" .. count .. ".")
  else fireEvent("CHAT_MSG_LOOT", "You receive loot: " .. link(id) .. ".") end
end
local function moneyMsg(text) fireEvent("CHAT_MSG_MONEY", text) end

io.write("InstaYoink smoke\n")

loadAddOn("../OmnyForever/", "OmnyForever")
-- The Debug Window's lines go to chat, so the checks below read them there.
OmnyForever.ShowDebugWindow = function(_, text) for line in text:gmatch("[^\n]+") do _G.print(line) end end
local ns = loadAddOn("", "OmnyForever_InstaYoink")
fireEvent("PLAYER_LOGIN")

local registered = OmnyForever.Modules()
check(#registered == 1 and registered[1].key == "InstaYoink" and math.abs(registered[1].accent[1] - 0.486) < 0.001
  and type(registered[1].tab) == "function", "InstaYoink registers with the Core: key, its periwinkle, a Module Tab")
check(InstaYoinkDB.fastLoot == true and InstaYoinkDB.bop == "group" and InstaYoinkDB.version == 1,
  "first start: Fast Loot on, BoP left behind in a group")

-- Solo -------------------------------------------------------------------------------

open({ { money = 523 }, { id = 2589, count = 4 }, { id = 6948 } })
check(list(looted) == "3,2,1", "solo with auto-loot: every slot looted at once, last to first (also the BoP)")
check(not lootOpen and not seen() and LootFrame:GetParent() == UIParent,
  "the window closed by itself, never seen; LootFrame is back under UIParent")

open({ { id = 2589 } }, { readyTwice = true })
check(list(looted) == "1", "LOOT_READY twice: one Yoink")

modifier = true
loot, looted, lag, full, lootOpen, clock = { { id = 2589 } }, {}, {}, false, true, clock + 5
fireEvent("LOOT_READY", true)
modifier = false -- Shift let go between LOOT_READY and LOOT_OPENED
fireEvent("LOOT_OPENED", true)
check(#looted == 0 and seen(), "Shift held with auto-loot on: nothing Yoinked, the loot window as usual (also if let go meanwhile)")
modifier = true
LootFrame:Hide()
cvar = "0"
open({ { id = 2589 } })
check(list(looted) == "1" and not lootOpen, "auto-loot off and Shift held: Yoinked")
modifier = false
open({ { id = 2589 } })
check(#looted == 0 and seen(), "auto-loot off, no Shift: the loot window as usual")
LootFrame:Hide()
cvar = "1"

-- Group: BoP Left Behind -------------------------------------------------------------

inGroup = true
open({ { id = 12345 }, { id = 2589 }, { id = 5000, quest = true } })
check(list(looted) == "3,2" and lootOpen and seen(), "in a group the BoP is Left Behind and the window shows; quest item looted")
wait(2)
check(list(looted) == "3,2" and seen(), "re-checks do not touch the BoP")
LootFrame:Hide()
check(not lootOpen and LootFrame:GetParent() == UIParent, "closing the window by hand ends the loot")

open({ { id = 8000 }, { id = 4306 } })
check(list(looted) == "2" and seen(), "an item whose bind type is not cached counts as BoP in a group")
ITEMS[8000][3] = 2
wait(0.3)
check(list(looted) == "2,1" and not lootOpen, "once its bind type arrives as BoE it is looted on the next re-check")
ITEMS[8000][3] = nil

-- Master loot -------------------------------------------------------------------------

method, threshold = "master", 2
InstaYoinkDB.bop = "off"
open({ { id = 7000 }, { id = 2589 } })
check(list(looted) == "2" and seen(), "master loot: the item at the threshold is never touched, the window shows")
LootFrame:Hide()
method = "freeforall"
inGroup = false

-- Full bags, lag, leftovers -------------------------------------------------------------

open({ { money = 10 }, { id = 2589 }, { id = 4306 } }, { full = true })
check(lootOpen, "bags full: the items stay")
wait(0.3)
check(seen() and loot[1].gone, "after the game's 'Inventory is full.' the window shows; the money was taken")
LootFrame:Hide()

open({ { id = 2589 }, { id = 4306 } }, { lag = { [1] = 1 } })
check(lootOpen and not seen(), "a slot that lags stays, the window still hidden")
wait(0.3)
check(not lootOpen and list(looted) == "2,1,1", "the re-check loots it again and the window closes by itself")

open({ { id = 2589 }, { id = 4306 } }, { lag = { [1] = false } })
wait(0.3)
check(not seen(), "a slot that does not go is tried again")
wait(1)
check(seen() and lootOpen, "after its tries it is a leftover: the window shows")
LootFrame:Hide()

open({ { id = 2589, locked = true } })
check(#looted == 0 and not seen(), "a locked slot waits, not looted")
wait(2)
check(seen(), "still locked when the re-checks end: the window shows")
LootFrame:Hide()

-- An empty window the game keeps open.
open({ { id = 2589 } }, { lag = { [1] = false } })
loot[1].gone = true
wait(2)
check(seen() and lootOpen, "an empty window that stays open shows when the re-checks end (never stuck hidden)")
LootFrame:Hide()

-- LOOT_OPENED first (no LOOT_READY): the LootFrame is already on screen, it is not hidden (its OnHide would close the loot).
open({ { id = 2589 }, { id = 4306 } }, { noReady = true })
check(list(looted) == "2,1" and not lootOpen and LootFrame:GetParent() == UIParent,
  "no LOOT_READY: Yoinked on LOOT_OPENED with the window left where it is")

-- A window whose LOOT_CLOSED never came does not block the next one.
open({ { id = 2589 } }, { lag = { [1] = false } })
wait(2)
lootOpen = false -- the client dropped the window without LOOT_CLOSED
LootFrame.shown = false
open({ { id = 4306 } })
check(list(looted) == "1" and not lootOpen, "a lost LOOT_CLOSED: the next window is Yoinked all the same")

-- Boss mail: in a dungeon that is on, a boss' blue items stay in the corpse.
do
  local place = { "Zul'Farrak", "party", 209 }
  _G.GetInstanceInfo = function() return place[1], place[2], 1, "", 5, 0, false, place[3] end
  _G.UnitGUID = function() return "Player-1-0001" end
  _G.time = function() return math.floor(clock) end
  _G.GetLootSourceInfo = function(i) return loot[i].from, 1 end
  local function boss(id, n) return "Creature-0-1-209-5-" .. id .. "-00000000" .. (n or "A") end
  local function ofBoss(id, n, npc) return { id = id, from = boss(npc or 7272, n) } end
  local function forMail() local l = {} for _, e in ipairs(OmnyForever_InstaYoink.LeftBehind()) do if e.reason == "mail" then l[#l + 1] = e.id end end return l end
  local db = InstaYoinkDB.mail
  fireEvent("PLAYER_ENTERING_WORLD", false, false)
  check(db.places[209] == "Zul'Farrak" and next(db.on) == nil, "Boss mail is off at first; the dungeon entered is known by its name")
  open({ ofBoss(12345), ofBoss(2589) })
  check(not lootOpen and #forMail() == 0, "off: a boss is looted empty")
  SlashCmdList.INSTAYOINK("mail")
  check(db.on[209] == true and chatHas("Boss mail is on in Zul'Farrak") and chatHas("It needs Fast Loot and Own auto-loot"),
    "/yoink mail turns the dungeon on and says what is missing")
  open({ ofBoss(12345, "B") })
  check(not lootOpen, "without Own auto-loot nothing stays")
  ns.App.SetOwnLoot(true)

  -- Zul'Farrak's mail is proven: the window closes by itself.
  open({ ofBoss(12345, "C"), ofBoss(2589, "C"), { money = 5, from = boss(7272, "C") } })
  check(list(looted) == "3,2" and lootOpen and not seen(), "the blue item stays, the rest is looted, the window is not shown")
  check(shownText("Will be mailed") and shownText("Theka the Martyr") and shownText("Blade of Doom"),
    "the Feed shows it at once: the item, that it will be mailed and whose it was")
  wait(0.3)
  check(not lootOpen and #db.items == 1 and db.items[1].state == "left" and db.items[1].boss == "Theka the Martyr",
    "then the window closes by itself; the item has its Receipt")
  check(#forMail() == 1, "other Modules are told it was left for the mail")
  open({ ofBoss(12345, "C") })
  check(#looted == 0 and seen() and #db.items == 1, "the same corpse opened again: the window shows")
  LootFrame:Hide()
  local info = _G.GetLootSlotInfo
  _G.GetLootSlotInfo = function(i) local s = loot[i] if s and s.gone then return "coin", "", 0, nil, 0, false end return info(i) end
  open({ { money = 5, from = boss(7272, "C2") }, ofBoss(12345, "C2") })
  wait(0.3)
  check(not lootOpen and not seen(), "an emptied slot that still says something does not keep it open")
  _G.GetLootSlotInfo = info
  local close, calls = _G.CloseLoot, 0
  _G.CloseLoot = function() calls = calls + 1 if calls == 2 then close() end end
  open({ ofBoss(12345, "C3") })
  wait(0.6)
  check(calls == 2 and not lootOpen and not seen(), "a close the client ignored is tried again")
  _G.CloseLoot = function() end
  open({ ofBoss(12345, "C4") })
  wait(2)
  check(lootOpen and seen(), "a window that will not close shows")
  _G.CloseLoot = close
  check(#db.log > 0 and table.concat(db.log[#db.log].steps, "|"):find("still open: shown", 1, true), "the log says what happened")
  LootFrame:Hide()
  open({ ofBoss(12345, "C4") }) -- the last item: the window closes before the game says its slot is empty
  loot[1].gone = true
  _G.CloseLoot()
  local n = #db.items
  fireEvent("LOOT_SLOT_CLEARED", 1)
  check(#db.items == n - 1, "the last item taken by hand, told after the window closed: no Receipt")
  open({ ofBoss(12345, "C3") })
  loot[1].gone = true
  _G.CloseLoot()
  fireEvent("CHAT_MSG_LOOT", "You receive loot: " .. link(12345) .. ".")
  check(#db.items == n - 2, "or told by the loot message alone")
  db.items[#db.items] = nil
  wait(15)
  modifier = true
  open({ ofBoss(12345, "C") })
  check(seen(), "with Shift held the window is the game's")
  LootSlot(1)
  modifier = false
  check(not lootOpen and #db.items == 0, "taken by hand: no Receipt")
  wait(1)
  check(not shownText("Will be mailed"), "and its Toast is gone")

  -- Not left: a rare's items, on Always yoink, in a group, with Shift.
  open({ ofBoss(12345, "R", 10081) })
  check(not lootOpen, "a rare is looted")
  InstaYoinkDB.always[12345] = true
  open({ ofBoss(12345, "D") })
  check(not lootOpen, "Always yoink wins")
  InstaYoinkDB.always[12345] = nil
  inGroup = true
  open({ ofBoss(7000, "E") })
  check(not lootOpen, "in a group everything is looted as usual")
  inGroup = false
  open({ { id = 7000, from = nil } })
  check(not lootOpen and #db.items == 0, "a hidden corpse is looted")

  -- A dungeon not tested yet: the window shows.
  place = { "Stratholme", "party", 329 }
  fireEvent("PLAYER_ENTERING_WORLD", false, false)
  chat = {}
  SlashCmdList.INSTAYOINK("mail")
  check(chatHas("Not tested there yet"), "/yoink mail says that the dungeon is not tested yet")
  open({ ofBoss(7000, "S", 10440), ofBoss(12345, "S", 10440) })
  wait(2)
  check(seen() and lootOpen and #db.items == 2, "not tested yet: the window stays open with the items")
  check(shownText("Will be mailed") and shownText("Baron Rivendare"), "while it is open the Feed shows them")
  LootFrame:Hide()
  chat = {}
  InstaYoinkDB.feed = false
  open({ ofBoss(7000, "T", 10440) })
  LootFrame:Hide()
  check(chatHas("Left for mail: ") and chatHas("Baron Rivendare"), "with the Feed off chat says it")
  InstaYoinkDB.feed = true
  table.remove(db.items)

  -- The mailbox, outside.
  place = { "Kalimdor", "none", 1 }
  fireEvent("PLAYER_ENTERING_WORLD", false, false)
  check(db.items[1].out ~= nil, "outside the mail can come")
  local mails = {}
  _G.GetInboxNumItems = function() return #mails, #mails end
  _G.GetInboxHeaderInfo = function(i)
    local m = mails[i]
    return nil, "icon", m.from, "Lost Item", 0, 0, m.days, #m.items, false, false, false, m.player == true, false
  end
  _G.GetInboxItem = function(i, j) local id = mails[i].items[j] if id then return "x", id, "icon", 1, 3 end end
  local function visit()
    fireEvent("MAIL_SHOW")
    fireEvent("MAIL_INBOX_UPDATE")
    fireEvent("MAIL_CLOSED")
  end
  mails = { { from = "Bob", player = true, days = 29.999, items = { 7000 } } }
  visit()
  check(db.items[1].state == "left", "a player's mail with the same item does not count")
  mails[2] = { from = "Steamwheedle Lost and Found", days = 30, items = { 7000, 12345 } }
  chat = {}
  visit()
  check(db.items[1].state == "arrived" and db.items[2].state == "arrived" and db.proof[329] == "ok"
    and shownText("Arrived") and shownText("Shiny Ring") and shownText("Blade of Doom") and chatHas("Stratholme confirmed"),
    "both arrived: each has its Toast, Stratholme is confirmed")
  wait(20)
  ns.App.SetLook("maxToasts", 3)
  local kept = db.items
  db.items = {}
  for i = 1, 5 do
    db.items[i] = { guid = "g" .. i, id = 7000, link = link(7000), boss = "Baron Rivendare", map = 329, who = kept[1].who, at = math.floor(clock), state = "left" }
  end
  local before = mails
  mails = { { from = "Steamwheedle Lost and Found", days = 30, items = { 7000, 7000, 7000, 7000, 7000 } } }
  visit()
  check(shownText("+ 3 more arrived") and shownText("Shiny Ring"), "more than the Feed holds: the rest in one Toast")
  mails, db.items = before, kept
  ns.App.SetLook("maxToasts", 6)
  wait(20)
  place = { "Stratholme", "party", 329 }
  open({ ofBoss(7000, "T", 10440) })
  wait(0.3)
  check(not lootOpen and #db.items == 3, "from now on its window closes by itself")
  place = { "Kalimdor", "none", 1 }
  fireEvent("PLAYER_ENTERING_WORLD", false, false)
  clock = clock + 700
  mails[2].days = 30 - 700 / 86400 -- the old mail still lies there
  visit()
  check(db.items[3].state == "left" and db.on[329], "not there at the first visit: still expected")
  chat = {}
  visit()
  check(db.items[3].state == "missing" and not db.on[329] and db.proof[329] == "bad" and chatHas("Boss mail: 1 item missing"),
    "nor at the second: missing, the dungeon goes off and chat says so")

  -- The sub-tab (the Toasts are gone by then).
  wait(20)
  ns.App.SetMail({ [329] = true })
  check(db.on[329] and ns.App.Mail():Proof(329) == nil, "turned on again it has to prove itself anew")
  SlashCmdList.INSTAYOINK("mail")
  check(ns.Tab.View() == "mail" and shownText("Boss mail receipts") and shownText("Choose dungeons (2 on)") and shownText("Outside a dungeon"),
    "/yoink mail outside a dungeon opens the sub-tab")
  check(shownCount("Baron Rivendare") >= 3 and shownText("Blade of Doom") and shownText("Missing"), "it lists the Receipts")
  click(button("Missing"))
  check(not shownText("Blade of Doom") and shownText("Shiny Ring"), "a click on Missing shows only those")
  local before = #db.items
  for _, w in ipairs(widgets) do
    if w.receipt and w.scripts.OnMouseUp and w:IsVisible() then w.scripts.OnMouseUp(w, "RightButton"); break end
  end
  check(#db.items == before - 1 and shownText("No item with this status."), "a right-click takes it off the list; none left with that status: it says so")
  click(button("All items"))
  click(button("Choose dungeons (2 on)"))
  check(shownText("2 of 28 selected") and shownText("Scholomance") and not shownText("Boss mail receipts"), "Choose dungeons lists every dungeon")
  local function box(name) local fs = shownText(name) return fs and fs.parent end
  click(box("Scholomance"))
  check(shownText("3 of 28 selected") and not db.on[289], "a tick changes nothing yet")
  click(button("Cancel"))
  check(shownText("Boss mail receipts") and not db.on[289], "Cancel: as it was")
  click(button("Choose dungeons (2 on)"))
  click(box("Scholomance"))
  click(box("Stratholme"))
  click(button("Save choices"))
  check(db.on[289] and not db.on[329] and db.on[209] and shownText("Choose dungeons (2 on)"), "Save choices: Scholomance on, Stratholme off")
  ns.App.SetOwnLoot(false)
  check(shownText("Needs Fast Loot and Own auto-loot"), "without Own auto-loot it says what it needs")
  click(button("Turn on"))
  check(InstaYoinkDB.ownLoot and not button("Turn on"), "and turns it on")
  chat = {}
  SlashCmdList.INSTAYOINK("debug")
  check(chatHas("Boss mail: on in 2 dungeons"), "/yoink debug: Boss mail")

  -- As it was for the checks below.
  ns.App.SetOwnLoot(false)
  SlashCmdList.INSTAYOINK("")
  if OmnyForeverHub then OmnyForeverHub:Hide() end
  InstaYoinkDB.mail.on = {}
  _G.GetInstanceInfo, _G.GetInboxNumItems, _G.GetInboxHeaderInfo, _G.GetInboxItem, _G.GetLootSourceInfo = nil, nil, nil, nil, nil
  wait(20)
  chat = {}
end

-- Fast Loot off.
InstaYoinkDB.fastLoot = false
open({ { id = 2589 } })
check(#looted == 0 and seen(), "Fast Loot off: the loot window as usual")
LootFrame:Hide()
InstaYoinkDB.fastLoot = true

-- Own auto-loot: the game's auto-loot off, InstaYoink loots by its rules.
ns.App.SetOwnLoot(true)
check(InstaYoinkDB.ownLoot == true and cvar == "0" and InstaYoinkDB.gameAutoLoot == true,
  "Own auto-loot turns the game's auto-loot off and remembers it was on")
ns.App.Settings():Add("never", 2589)
open({ { id = 2589 }, { id = 4306 } })
check(list(looted) == "2" and seen() and lootOpen,
  "Own auto-loot: the window is Yoinked with the game's auto-loot off, the Never yoink item stays and shows")
do
  local left = OmnyForever_InstaYoink.LeftBehind()
  check(#left == 1 and left[1].slot == 1 and left[1].id == 2589 and left[1].reason == "never",
    "other Modules can ask what the window Left Behind: its slot, item and reason")
end
LootFrame:Hide()
modifier = true
open({ { id = 4306 } })
check(#looted == 0, "Own auto-loot with Shift held: InstaYoink keeps out (the game loots by itself)")
modifier = false
LootFrame:Hide()
ns.App.SetFastLoot(false)
check(cvar == "1" and InstaYoinkDB.gameAutoLoot == nil, "Fast Loot off puts the game's auto-loot back")
ns.App.SetFastLoot(true)
check(cvar == "0" and InstaYoinkDB.gameAutoLoot == true, "... and Fast Loot on turns it off again")
ns.App.SetOwnLoot(false)
check(InstaYoinkDB.ownLoot == false and cvar == "1" and InstaYoinkDB.gameAutoLoot == nil,
  "Own auto-loot off: the game's auto-loot is back as it was")
ns.App.Settings():Remove("never", 2589)

-- A client whose loot API errors or is missing ----------------------------------------------

local realInfo = _G.GetLootSlotInfo
_G.GetLootSlotInfo = function() error("boom") end
open({ { id = 2589 } })
check(lootOpen and not seen(), "GetLootSlotInfo errors: nothing looted yet")
wait(2)
check(seen(), "... and the window shows when the re-checks end")
LootFrame:Hide()
_G.GetLootSlotInfo = realInfo

local realNum = _G.GetNumLootItems
_G.GetNumLootItems = "not a function"
open({ { id = 2589 } })
wait(2)
check(seen(), "GetNumLootItems missing: the window shows")
LootFrame:Hide()
_G.GetNumLootItems = realNum

local realType, realItem, realGroup = _G.GetLootSlotType, _G.GetItemInfo, _G.IsInGroup
_G.GetLootSlotType, _G.GetItemInfo, _G.IsInGroup, _G.GetLootMethod = nil, nil, nil, nil
open({ { money = 5 }, { id = 2589 } })
check(list(looted) == "2,1" and not lootOpen, "without GetLootSlotType, GetItemInfo, IsInGroup: solo, all looted")
_G.GetLootSlotType, _G.GetItemInfo, _G.IsInGroup, _G.GetLootMethod = realType, realItem, realGroup, function() return method end

local realLoot = _G.LootSlot
_G.LootSlot = function() error("LootSlot blew up") end
open({ { id = 2589 } })
wait(2)
check(seen() and lootOpen, "LootSlot errors: the slot is a leftover, the window shows when the re-checks end")
LootFrame:Hide()
_G.LootSlot = realLoot

_G.LootFrame = nil
open({ { id = 2589 } })
check(not lootOpen, "without Blizzard's LootFrame it still Yoinks")
_G.LootFrame = LootFrame

-- The Feed ---------------------------------------------------------------------------------

wait(12) -- Toasts of the windows above are gone
inGroup = false
chat = {}
check(not shownText("Linen Cloth"), "no Toast without a loot message")
lootMsg(2589, 2)
check(shownText("Linen Cloth|cff8a94a1 x2|r") and shownText("Vendor 26c"), "a looted stack: a Toast with its name, count and vendor price")
local feedFrame = _G.InstaYoinkFeed
check(feedFrame and feedFrame.point and feedFrame.point[1] == "BOTTOMRIGHT", "the Feed sits bottom right by default")
wait(7)
lootMsg(2589, 3)
check(shownText("Linen Cloth|cff8a94a1 x5|r") and shownText("Vendor 65c") and shownCount("Linen Cloth") == 1,
  "the same item again Merges: x5, the price of the stack")
wait(7)
check(shownText("Linen Cloth|cff8a94a1 x5|r"), "the Merge started its time over")
fireEvent("CHAT_MSG_LOOT", "Bonk receives loot: " .. link(4306) .. ".")
fireEvent("MERCHANT_SHOW")
fireEvent("CHAT_MSG_LOOT", "You receive item: " .. link(4306) .. "x2.")
fireEvent("MERCHANT_CLOSED")
fireEvent("CHAT_MSG_LOOT", "You receive item: " .. link(4306) .. "x2.")
check(not shownText("Silk Cloth"), "another player's loot and a bought item are not in the Feed")
moneyMsg("You loot 5 Silver, 23 Copper")
check(shownText("+ 5s 23c"), "looted money: a Toast with coin icons")
moneyMsg("Your share of the loot is 1 Silver.")
check(shownText("+ 6s 23c") and shownCount("+ ") == 1, "the share Merges into it")
wait(11)
check(not shownText("Linen Cloth") and not shownText("+ 6s"), "after 10 s and the fade the Toasts are gone")

-- Opened boxes (Forever's Real boxes): some of it is "You receive item".
lootMsg(4306, 2)
fireEvent("CHAT_MSG_LOOT", "You receive item: " .. link(4306) .. "x3.")
fireEvent("CHAT_MSG_LOOT", "You receive item: " .. link(2589) .. ".")
check(shownText("Silk Cloth|cff8a94a1 x5|r") and shownText("Linen Cloth"),
  "what a box pushes is in the Feed, and Merges with what was looted")
wait(11)

-- Hover.
lootMsg(4306)
local silk = toastOf("Silk Cloth")
silk.scripts.OnEnter(silk)
check(tooltipLink == link(4306), "hovering a Toast shows the item's tooltip")
wait(10)
check(shownText("Silk Cloth"), "... and holds it")
silk.scripts.OnLeave(silk)
check(tooltipLink == nil, "leaving hides the tooltip")
wait(11)
check(not shownText("Silk Cloth"), "... and lets it go")

-- A price the client does not know yet.
lootMsg(8000)
check(shownText("Uncached Thing") and shownText("no price"), "a vendor price not known yet: no price")
ITEMS[8000][3] = 2
fireEvent("GET_ITEM_INFO_RECEIVED", 8000, true)
check(shownText("Vendor 1s") and not shownText("no price"), "it is filled in when the client knows the item")
ITEMS[8000][3] = nil
wait(11)

-- The settings: minimum quality, money.
InstaYoinkDB.minQuality = 1
lootMsg(3300)
lootMsg(2589)
check(not shownText("Rabbit's Foot") and shownText("Linen Cloth"), "below the minimum quality: no Toast")
InstaYoinkDB.money = false
moneyMsg("You loot 7 Copper")
check(not shownText("+ 7c"), "money off: no money Toast")
InstaYoinkDB.minQuality, InstaYoinkDB.money = 0, true
wait(11)

-- The BoP hint.
inGroup, InstaYoinkDB.bop = true, "group"
open({ { id = 12345 }, { id = 2589 } })
check(shownText("BoP still here: ") and shownText("Blade of Doom"), "a BoP Left Behind: the hint Toast")
wait(10)
check(shownCount("BoP still here: ") == 1, "it does not fade, and the re-checks add no second one")
local hint = toastOf("BoP still here: ")
hint.scripts.OnEnter(hint)
check(tooltipLink == link(12345), "hovering the hint shows the item")
hint.scripts.OnLeave(hint)
_G.LootSlot(1) -- the player takes it from the loot window
check(not lootOpen, "the window closes when the BoP is taken")
lootMsg(12345)
wait(0.6)
check(not shownText("BoP still here: ") and shownText("Blade of Doom") and shownText("Vendor 25s"),
  "taken: the hint is gone, the item has its own Toast")
open({ { id = 12345 }, { id = 12345 } })
check(shownCount("BoP still here: ") == 2, "two BoP items: two hints, never Merged")
_G.LootSlot(2)
wait(0.6)
check(lootOpen and shownCount("BoP still here: ") == 1, "one of them taken: its hint goes, the other stays")
LootFrame:Hide()
wait(0.6)
check(not shownText("BoP still here: "), "the loot window closed: the hints are gone")
open({ { id = 12345 } })
wait(2)
lootOpen = false -- the client drops the window without LOOT_CLOSED
LootFrame.shown = false
open({ { id = 6948 } })
wait(0.6)
check(shownCount("BoP still here: ") == 1 and shownText("Hearthstone"), "a lost LOOT_CLOSED: the next window's hint replaces the old one")
LootFrame:Hide()
wait(0.6)
inGroup = false
wait(11)

-- The Feed off.
InstaYoinkDB.feed = false
lootMsg(2589)
inGroup = true
open({ { id = 12345 } })
check(not shownText("Linen Cloth") and not shownText("BoP still here: "), "the Feed off: no Toasts, no hint")
LootFrame:Hide()
inGroup = false
InstaYoinkDB.feed = true

-- /yoink test.
SlashCmdList.INSTAYOINK("test")
check(shownText("Linen Cloth") and shownText("BoP still here: ") and shownText("|cffffd100g|r"),
  "/yoink test shows sample Toasts: items, money and a BoP hint")
wait(15)
check(not shownText("BoP still here: "), "the sample hint goes by itself")

-- Looted currency: the Real (LootBoss's Log: CHAT_CURRENCY "You receive currency: [Tarnished Undermine
-- Real]{currency:3469}x1", then CURRENCY_UPDATE id=3469 qty=93 change=1 at the same time).
local reals = 92
_G.C_CurrencyInfo = {
  GetCurrencyInfo = function(id)
    if id == 3469 then return { name = "Tarnished Undermine Real", quantity = reals, quality = 2, iconFileID = 4567 } end
  end,
  GetCurrencyLink = function(id) if id == 3469 then return REAL_LINK end end,
}
REAL_LINK = "|cnIQ2:|Hcurrency:3469:0|h[Tarnished Undermine Real]|h|r"
local function realLooted(count, opts)
  opts = opts or {}
  if not opts.noChat then fireEvent("CHAT_MSG_CURRENCY", "You receive currency: " .. REAL_LINK .. "x" .. count) end
  reals = reals + count
  if not opts.noUpdate then fireEvent("CURRENCY_DISPLAY_UPDATE", 3469, reals, count, 9, 18) end
end
open({ { id = 2589 } })
realLooted(1)
check(shownCount("Tarnished Undermine Real") == 1 and shownText("you have 93"),
  "a Real looted: one Toast (chat and update are one arrival), with how much you have")
local realToast = toastOf("Tarnished Undermine Real")
realToast.scripts.OnEnter(realToast)
check(tooltipLink == REAL_LINK, "hovering it shows the currency's tooltip")
realToast.scripts.OnLeave(realToast)
realLooted(2)
check(shownCount("Tarnished Undermine Real") == 1 and shownText("Tarnished Undermine Real x3") and shownText("you have 95"),
  "another arrival Merges: x3, the newest total")
realLooted(1, { noChat = true })
check(shownText("Tarnished Undermine Real x4") and shownText("you have 96"),
  "only the update, while looting: still a Toast (no chat message read)")
LootFrame:Hide()
wait(11)
realLooted(1, { noChat = true })
check(not shownText("Tarnished Undermine Real"), "an update long after any loot window (bought, a quest): no Toast")
realLooted(1, { noUpdate = true })
check(shownText("Tarnished Undermine Real") and not shownText(" x"), "the chat alone: a Toast")
wait(11)
InstaYoinkDB.currency = false
open({ { id = 2589 } })
realLooted(1)
check(not shownText("Tarnished Undermine Real"), "Show currency off: no currency Toast")
LootFrame:Hide()
InstaYoinkDB.currency = true
wait(11)

-- Unlock, drag, Reset position (the Feed's own mover: a Core without the layout editor),
-- reached through /yoink unlock, lock and reset.
withoutEditor()
SlashCmdList.INSTAYOINK("unlock")
local mover = _G.InstaYoinkFeedMover
check(mover and mover:IsVisible(), "/yoink unlock shows the mover (no layout editor)")
mover.scripts.OnDragStart(mover)
feedFrame:SetPoint("BOTTOMRIGHT", UIParent, "BOTTOMRIGHT", -300, 400)
mover.scripts.OnDragStop(mover)
check(InstaYoinkDB.position and InstaYoinkDB.position.x == -300 and InstaYoinkDB.position.y == 400, "the dragged place is saved")
SlashCmdList.INSTAYOINK("lock")
check(not mover:IsVisible(), "/yoink lock hides the mover")
SlashCmdList.INSTAYOINK("reset")
check(InstaYoinkDB.position == nil and feedFrame.point[4] ~= -300, "/yoink reset: back to bottom right")
restoreEditor()

-- A client without the item and tooltip API.
local realInfo2, realItem2, realTooltip = _G.GetItemInfo, _G.C_Item, _G.GameTooltip
_G.GetItemInfo, _G.C_Item, _G.GameTooltip = nil, nil, nil
_G.LOOT_ITEM_SELF, _G.LOOT_ITEM_SELF_MULTIPLE, _G.YOU_LOOT_MONEY = nil, nil, nil
chat = {}
lootMsg(4306, 2)
moneyMsg("You loot 3 Copper")
local t2 = toastOf("Silk Cloth|cff8a94a1 x2|r")
check(t2 and shownText("no price"), "without GetItemInfo and the client's texts: a Toast all the same, its price a dash")
t2.scripts.OnEnter(t2)
t2.scripts.OnLeave(t2)
fireEvent("GET_ITEM_INFO_RECEIVED", 4306, true)
fireEvent("CHAT_MSG_LOOT", nil)
fireEvent("CHAT_MSG_MONEY", 42)
fireEvent("LOOT_SLOT_CLEARED", "x")
check(not chatHas("went wrong"), "missing APIs and odd messages never error")
_G.GetItemInfo, _G.C_Item, _G.GameTooltip = realInfo2, realItem2, realTooltip
_G.LOOT_ITEM_SELF, _G.LOOT_ITEM_SELF_MULTIPLE, _G.YOU_LOOT_MONEY = "You receive loot: %s.", "You receive loot: %sx%d.", "You loot %s"
wait(11)

-- The auction price and DustBuster's Verdict -------------------------------------------------

-- A Toast's chip: the visible FontString that says exactly `text` inside a Toast row.
local function chipOf(text)
  for _, w in ipairs(widgets) do
    if w.kind == "FontString" and w:IsVisible() and w.text == text then
      local row = w.parent
      while row and row.kind ~= "Button" do row = row.parent end
      if row and row.parent == _G.InstaYoinkFeed then return w end
    end
  end
end
local function anyChip() return chipOf("AH") or chipOf("VND") or chipOf("DE") end

check(_G.Auctionator == nil and _G.OmnyForever_DustBuster == nil, "so far without Auctionator's API and DustBuster")
lootMsg(4306, 2)
check(shownText("Vendor 3s") and not shownText("Vendor 3s" .. "  ·  AH") and not anyChip(), "without Auctionator: the auction price is a dash; without DustBuster no chip")
wait(11)

-- Auctionator (its real signatures) shows up after InstaYoink's login.
local AH_PRICES = { [4306] = 500, [12345] = 90000 }
local scanned -- what InstaYoink asked Auctionator to call after a scan
local ahCaller
_G.Auctionator = { API = { v1 = {
  GetAuctionPriceByItemID = function(caller, id)
    assert(type(caller) == "string" and type(id) == "number", "usage")
    ahCaller = caller
    return AH_PRICES[id]
  end,
  RegisterForDBUpdate = function(caller, fn) assert(type(fn) == "function"); scanned = fn end,
} } }
lootMsg(4306, 2)
check(shownText("Vendor 3s  ·  AH 10s") and ahCaller == "InstaYoink", "with Auctionator: V and AH of the stack, asked as InstaYoink")
lootMsg(12345)
check(shownText("Vendor 25s") and not shownText("Vendor 25s  ·  AH"), "a BoP item cannot be sold at the auction house: its AH is a dash")
lootMsg(2589, 3)
check(shownText("Vendor 39c") and not shownText("Vendor 39c  ·  AH"), "an item Auctionator has no price for: a dash")
check(type(scanned) == "function", "InstaYoink hears of Auctionator's scans (registered once it was there)")
AH_PRICES[2589] = 20
scanned()
check(shownText("Vendor 39c  ·  AH 60c"), "a scan fills in the price on the Toast")

-- DustBuster shows up later (its public VerdictFor).
local VERDICTS = { [4306] = "vendor", [2589] = "AH", [12345] = "DE" }
local asked
_G.OmnyForever_DustBuster = { VerdictFor = function(l, count)
  local id = tonumber(tostring(l):match("item:(%d+)"))
  asked = count
  return VERDICTS[id]
end }
check(not anyChip(), "DustBuster loaded after the Toasts: no chip yet")
fireEvent("GET_ITEM_INFO_RECEIVED", 2589, true)
check(chipOf("AH"), "... the chip comes as soon as InstaYoink asks again (the item loaded)")
scanned()
check(chipOf("VND") and chipOf("DE"), "... and on a scan: VND and DE")
lootMsg(4306, 1)
check(asked == 3 and chipOf("VND"), "a Merge asks DustBuster for the whole stack")
VERDICTS[4306] = nil
scanned()
check(not chipOf("VND") and chipOf("DE"), "DustBuster gives no Verdict (any more): no chip")
_G.OmnyForever_DustBuster.VerdictFor = function() error("DustBuster blew up") end
lootMsg(8000)
check(shownText("Uncached Thing") and not chatHas("stumbled"), "a DustBuster that errors: no chip, no error")
_G.OmnyForever_DustBuster.VerdictFor = function(l) return VERDICTS[tonumber(tostring(l):match("item:(%d+)"))] end
scanned()

-- The price setting and the chip switch.
ns.App.SetPrices("vendor")
check(shownText("Vendor 39c") and not shownText("AH 60c"), "prices 'Vendor': only Vendor")
ns.App.SetPrices("ah")
check(shownText("AH 60c") and not shownText("Vendor 39c"), "prices 'AH': only AH")
ns.App.SetPrices("both")
ns.App.SetChip(false)
check(not anyChip() and shownText("Vendor 39c  ·  AH 60c"), "the chip off: no chip")
ns.App.SetChip(true)
check(chipOf("AH"), "... on again")
SlashCmdList.INSTAYOINK("test")
check(shownText("BoP still here: "), "/yoink test with prices and chips: no error")
wait(15)

-- The Module Tab ---------------------------------------------------------------------------

-- The sub-tab labelled `label` ("Always yoink" also with its count): its button in the row.
local function subtab(label)
  for _, w in ipairs(widgets) do
    local text = w.kind == "Button" and w:IsVisible() and rawget(w, "label") and w.label.text
    if text and (text == label or text:sub(1, #label + 2) == label .. " (") and rawget(w, "mark")
      and rawget(w, "value") == nil and rawget(w, "SetOn") == nil then
      return w
    end
  end
end
local function chosen(label) return subtab(label).mark.shown end
local function anyEditBox()
  for _, w in ipairs(widgets) do if w.kind == "EditBox" and w:IsVisible() then return true end end
end

SlashCmdList.INSTAYOINK("")
check(OmnyForeverHub and OmnyForeverHub:IsShown(), "/yoink opens the Hub on the InstaYoink tab")
check(subtab("Loot") and subtab("Feed") and subtab("Feed look") and subtab("Item lists") and chosen("Loot")
  and not chosen("Feed") and not chosen("Feed look") and not chosen("Item lists"),
  "the tab has four sub-tabs: Loot (chosen), Feed, Feed look, Item lists")
check(not button("Back") and not anyEditBox(), "no Back button and no input on the Loot sub-tab")
local function hubStatus() return (OmnyForever.Modules()[1].status()) end
check(hubStatus() == "Yoinking every loot window" and shownCount("Yoinking every loot window") == 1,
  "the Hub's status says what InstaYoink does right now, once (not repeated on the page)")
check(visibleText("FAST LOOT") and visibleText("BOP ITEMS LEFT BEHIND") and visibleText("STATUS"),
  "the Loot sub-tab: Fast Loot, the BoP setting and the status as cards")
check(visibleText("Auto-loot is on: every loot window is Yoinked. Hold Shift while looting to open it as usual."),
  "the status says what auto-loot and Shift do")
check(visibleText("Auctionator: detected") and visibleText("DustBuster: not loaded"), "the status names Auctionator and DustBuster")
local function switchOf(label)
  for _, w in ipairs(widgets) do
    if w.kind == "Button" and w.label and w.label.text == label and w:IsVisible() and rawget(w, "SetOn") then return w end
  end
end
local switch = switchOf("Fast Loot")
check(switch and switch.on == true, "the Fast Loot switch is on")
click(switch)
check(InstaYoinkDB.fastLoot == false and visibleText("Fast Loot is off"), "the switch turns Fast Loot off, the header says so")
click(switch)
check(InstaYoinkDB.fastLoot == true and hubStatus() == "Yoinking every loot window", "... and on again")
cvar = "0"
ns.Tab.Refresh()
check(hubStatus() == "Yoinking while Shift is held", "auto-loot off: the Hub's status says Shift Yoinks")
cvar = "1"
click(button("Always"))
check(InstaYoinkDB.bop == "always" and button("Always").mark.shown and not button("In a group").mark.shown
  and visibleText("BoP items always stay in the loot window."), "the BoP choice 'Always' is saved, marked and explained")
click(button("In a group"))
check(InstaYoinkDB.bop == "group" and button("In a group").mark.shown, "the BoP choice 'In a group' is saved")
check(not switchOf("Feed") and not button("Test") and not button("Reset look"), "the Feed's settings are not on the Loot sub-tab")
click(subtab("Feed"))
check(chosen("Feed") and not chosen("Loot") and not visibleText("FAST LOOT") and visibleText("TOASTS")
  and visibleText("PRICES") and visibleText("PLACE"), "the Feed sub-tab: its cards instead of Loot's")
local feedSwitch, moneySwitch = switchOf("Feed"), switchOf("Show money")
check(feedSwitch and feedSwitch.on and moneySwitch and moneySwitch.on, "the Feed and Show money switches are on")
local currencySwitch = switchOf("Show currency")
check(currencySwitch and currencySwitch.on, "the Show currency switch is on")
click(currencySwitch)
check(InstaYoinkDB.currency == false, "the switch turns the currency Toasts off")
click(currencySwitch)
check(InstaYoinkDB.currency == true, "... and on again")
click(feedSwitch)
check(InstaYoinkDB.feed == false, "the switch turns the Feed off")
click(feedSwitch)
click(moneySwitch)
check(InstaYoinkDB.feed == true and InstaYoinkDB.money == false, "... on again; Show money off")
click(moneySwitch)
click(button("Rare"))
check(InstaYoinkDB.minQuality == 3 and button("Rare").mark.shown and not button("Poor").mark.shown,
  "the minimum quality 'Rare' is saved and marked")
click(button("Poor"))
check(InstaYoinkDB.minQuality == 0, "... back to Poor (everything)")
check(button("Test") and not button("Unlock") and not button("Lock") and not button("Reset position")
  and shownText("Move Feed... at the top moves the Feed"),
  "the Feed is moved with the Hub's Move Feed... (layout editor), not from the page")
click(button("Vendor"))
check(InstaYoinkDB.prices == "vendor" and button("Vendor").mark.shown and not button("Both").mark.shown,
  "the price choice 'Vendor' is saved and marked")
click(button("AH"))
check(InstaYoinkDB.prices == "ah", "the price choice 'AH' is saved")
click(button("Both"))
check(InstaYoinkDB.prices == "both", "... back to Both")
local chipSwitch = switchOf("Verdict chip")
check(chipSwitch and chipSwitch.on, "the Verdict chip switch is on")
click(chipSwitch)
check(InstaYoinkDB.chip == false, "the switch turns the chip off")
click(chipSwitch)
check(InstaYoinkDB.chip == true, "... and on again")
click(button("Test"))
check(shownText("BoP still here: ") and shownText("Rabbit's Foot"), "the Test button shows sample Toasts")
wait(15)
OmnyForeverHub:Hide()
SlashCmdList.INSTAYOINK("")
check(OmnyForeverHub:IsShown(), "/iy is the same command")
check(_G.SLASH_INSTAYOINK1 == "/yoink" and _G.SLASH_INSTAYOINK2 == "/iy", "/yoink and /iy are registered")

-- The Feed look ---------------------------------------------------------------------------

-- The shown Toast rows of the Feed.
local function feedRows()
  local out = {}
  for _, w in ipairs(widgets) do
    if w.kind == "Button" and w.parent == _G.InstaYoinkFeed and w:IsVisible() then out[#out + 1] = w end
  end
  return out
end
-- The "+" or "-" button of the stepper whose value says `text`.
local function stepOf(text, sign)
  local value
  for _, w in ipairs(widgets) do
    if w.kind == "FontString" and w:IsVisible() and w.text == text then value = w end
  end
  if not value then return nil end
  for _, w in ipairs(widgets) do
    if w.kind == "Button" and w:IsVisible() and w.label and w.label.text == sign then
      if sign == "+" and w.point and w.point[2] == value then return w end
      if sign == "-" and value.point and value.point[2] == w then return w end
    end
  end
end

wait(15)
check(#feedRows() == 0, "the Feed is empty before the Feed look sub-tab")
click(subtab("Feed look"))
check(chosen("Feed look") and not chosen("Loot") and visibleText("SIZE AND TIME") and visibleText("LAYOUT")
  and not visibleText("FAST LOOT") and #feedRows() == 0,
  "the Feed look sub-tab shows the look; no samples by themselves")
click(button("Preview"))
check(shownText("Rabbit's Foot") and shownText("Vendor") and shownText("Tarnished Undermine Real"),
  "Preview shows sample Toasts (a Real among them)")
check(visibleText("100%") and visibleText("97%") and visibleText("290 px") and visibleText("10 s") and visibleText("6")
  and visibleText("Dialog"), "it shows today's look: 100%, 97%, 290 px, 10 s, 6, Dialog")
check(feedFrame.strata == "DIALOG", "the Feed stands in the Dialog strata at first")
click(stepOf("Dialog", "-"))
check(InstaYoinkDB.look.strata == "HIGH" and feedFrame.strata == "HIGH" and visibleText("High"),
  "Strata -: High, saved, the Feed moves there at once")
for _ = 1, 5 do click(stepOf(ns.Format.Look("strata", InstaYoinkDB.look.strata), "+")) end
check(InstaYoinkDB.look.strata == "TOOLTIP" and feedFrame.strata == "TOOLTIP" and visibleText("Tooltip"),
  "Strata + up to Tooltip (no further)")
check(feedFrame.w == 290 and feedFrame.h == 6 * 41 - 3 and feedFrame.scale == 1, "the Feed's place: 290 px, 6 Toasts high, 100%")
click(stepOf("290 px", "+"))
check(InstaYoinkDB.look.width == 300 and feedFrame.w == 300 and feedRows()[1].w == 300 and visibleText("300 px"),
  "Width +: saved, the Feed and its Toasts are 300 px at once")
click(stepOf("100%", "+"))
check(InstaYoinkDB.look.scale == 1.05 and feedFrame.scale == 1.05, "Scale +: 105%, applied")
click(stepOf("97%", "-"))
local bgAlpha
for _, w in ipairs(widgets) do
  if w.parent == feedRows()[1] and w.kind == "Texture" and w.color and w.color[4] == 0.95 then bgAlpha = true end
end
check(InstaYoinkDB.look.opacity == 0.95 and bgAlpha, "Background -: 95%, the Toasts' background")
for _ = 1, 5 do click(stepOf(tostring(InstaYoinkDB.look.maxToasts or 6), "-")) end
check(InstaYoinkDB.look.maxToasts == 3 and feedFrame.h == 3 * 41 - 3 and #feedRows() <= 3,
  "Max Toasts down to 3 (no lower): the Feed's place and its Toasts")
local function lowest()
  local y
  for _, r in ipairs(feedRows()) do y = y or r.point end
  return y
end
check(lowest()[1] == "BOTTOMRIGHT", "growing up: the Toasts sit at the bottom of the place")
click(button("Down"))
check(InstaYoinkDB.look.grow == "down" and lowest()[1] == "TOPRIGHT" and button("Down").mark.shown,
  "Grow Down: saved, the Toasts sit at the top of the place")
local iconSwitch, priceSwitch = switchOf("Show icons"), switchOf("Show the price line")
check(iconSwitch.on and priceSwitch.on, "Show icons and Show the price line are on")
click(iconSwitch)
local anyIcon
for _, r in ipairs(feedRows()) do
  for _, w in ipairs(widgets) do if w.parent == r and w.icon and w:IsShown() then anyIcon = true end end
end
check(InstaYoinkDB.look.icons == false and not anyIcon, "Show icons off: no icon on a Toast")
SlashCmdList.INSTAYOINK("test")
click(priceSwitch)
local compactRow = toastOf("Aquamarine")
local priceShown
for _, r in ipairs(feedRows()) do
  for _, w in ipairs(widgets) do
    if w.parent == r and w.kind == "FontString" and w:IsVisible() and tostring(w.text):find("Vendor", 1, true) then priceShown = true end
  end
end
check(InstaYoinkDB.look.priceLine == false and not priceShown and compactRow and compactRow.h == 24,
  "Show the price line off: an item Toast is one compact line")
check(shownText("BoP still here: ") and toastOf("BoP still here: ").h == 38, "... a BoP hint keeps its two lines")
for _ = 1, 10 do click(stepOf(InstaYoinkDB.look.life and (InstaYoinkDB.look.life .. " s") or "10 s", "-")) end
check(InstaYoinkDB.look.life == 3 and visibleText("3 s"), "Toast time down to 3 s")
wait(12)
SlashCmdList.INSTAYOINK("test")
check(#feedRows() > 0, "sample Toasts")
wait(3.6)
check(#feedRows() == 0, "a Toast goes after the Toast time of 3 s and the fade")
click(button("Reset look"))
check(#feedRows() == 0, "a look change shows no samples by itself")
click(button("Preview"))
check(next(InstaYoinkDB.look) == nil and feedFrame.w == 290 and feedFrame.scale == 1 and feedFrame.h == 6 * 41 - 3
  and visibleText("290 px") and iconSwitch.on and priceSwitch.on and toastOf("Rabbit's Foot").h == 38
  and feedFrame.strata == "DIALOG" and visibleText("Dialog"),
  "Reset look: today's look again, applied; Preview shows the samples")
check(button("Preview") and not button("Unlock"), "Preview is on the Feed look sub-tab, no Unlock")
click(subtab("Loot"))
check(chosen("Loot") and not visibleText("SIZE AND TIME") and visibleText("FAST LOOT") and not button("Back"),
  "the Loot sub-tab leads away: no Back button")
wait(15)
SlashCmdList.INSTAYOINK("look")
check(chosen("Feed look") and visibleText("SIZE AND TIME") and #feedRows() == 0,
  "/yoink look opens the Feed look, without samples")
OmnyForeverHub:Hide()
wait(15)
SlashCmdList.INSTAYOINK("")
check(chosen("Loot") and visibleText("FAST LOOT") and #feedRows() == 0,
  "/yoink opens the Loot sub-tab: no samples from the Feed look left shown")
SlashCmdList.INSTAYOINK("feed")
check(chosen("Feed") and visibleText("TOASTS"), "/yoink feed opens the Feed sub-tab")
OmnyForeverHub:Hide()
ns.Tab.Show("always")
check(#feedRows() == 0, "choosing a sub-tab while the Hub is closed shows nothing")
wait(15)

-- Always Yoink ----------------------------------------------------------------------------

-- The shown row of the list that names `name`.
local function listRowOf(name)
  for _, w in ipairs(widgets) do
    if w.kind == "Button" and rawget(w, "remove") and w:IsVisible() and w.name.text == name then return w end
  end
end
-- The card headed `title` (shown), and the picker's icons shown in it, in order.
local function cardOf(title)
  for _, w in ipairs(widgets) do
    if w.kind == "FontString" and w.text == title and w:IsVisible() then return w.parent end
  end
end
local function pickCells(title)
  local cardFrame, out = cardOf(title), {}
  for _, w in ipairs(widgets) do
    if w.kind == "Button" and rawget(w, "holder") and w:IsVisible() and cardFrame and inside(w, cardFrame) then
      out[#out + 1] = w
    end
  end
  return out
end
local function ids(cells)
  local t = {}
  for i, c in ipairs(cells) do t[i] = c.id end
  return list(t)
end
local BAGS_CARD, RECENT_CARD = "ADD FROM YOUR BAGS", "RECENTLY LEFT BEHIND (BoP)"
-- The bags: Linen Cloth (twice), Hearthstone and Blade of Doom (BoP), Shiny Ring (BoE), an item not loaded yet.
local bags = { [0] = { 2589, 6948, 12345, 2589 }, [1] = { 7000, 8000 } }
_G.GetContainerNumSlots = function(bag) return bags[bag] and #bags[bag] or 0 end
_G.GetContainerItemID = function(bag, slot) return bags[bag] and bags[bag][slot] end
local MOTE, BLADE = 1000013, 12345
OmnyForeverHub:Hide()
check(InstaYoinkDB.always and next(InstaYoinkDB.always) == nil, "first start: the Always yoink list is empty")
inGroup = true
open({ { id = MOTE }, { id = BLADE }, { id = 2589 } })
check(list(looted) == "3" and seen() and shownText("Always yoink: /yoink tab."),
  "in a group the BoP items stay, the hint points to the tab")
LootFrame:Hide()
chat = {}
SlashCmdList.INSTAYOINK("always " .. link(MOTE))
check(InstaYoinkDB.always[MOTE] == true and chatHas("Mote of Unstable Magic") and chatHas("looted from now on"),
  "/yoink always + shift-click adds the item")
open({ { id = MOTE }, { id = BLADE }, { id = 2589 } })
check(list(looted) == "3,1" and seen(), "in a group the item on the list is Yoinked, the other BoP stays")
chat = {}
SlashCmdList.INSTAYOINK("debug")
check(chatHas("Always yoink = 1 items, recently left behind = "), "/yoink debug: the list size and the recent ones")
check(chatHas("slot 1: item [" .. ITEMS[1000013][1] .. "] (item:1000013") and chatHas("-> taken (always yoink)") and chatHas("-> BoP"),
  "/yoink debug: the slot taken because of the list says so")
LootFrame:Hide()
InstaYoinkDB.bop = "off"
method, threshold = "master", 2
open({ { id = MOTE } })
check(#looted == 0 and seen(), "master loot still wins over the list")
LootFrame:Hide()
method = "freeforall"
InstaYoinkDB.bop = "group"
open({ { id = MOTE } }, { full = true })
wait(0.3)
check(seen() and lootOpen, "full bags still leave it")
LootFrame:Hide()

-- The Item lists sub-tab.
chat = {}
SlashCmdList.INSTAYOINK("tab")
check(OmnyForeverHub:IsShown() and chosen("Item lists") and shownText("ALWAYS YOINK (1)")
  and button("Always yoink (1)") and button("Always yoink (1)").mark.shown and button("Never yoink")
  and not button("Back") and anyEditBox() and button("Add"),
  "/yoink tab opens the Item lists on Always yoink; the selector counts the list; the box and Add")
check(shownText("Priority: Never yoink first"), "the priorities are shown beside the selector")
check(listRowOf("Mote of Unstable Magic") and listRowOf("Mote of Unstable Magic").remove:IsVisible(),
  "the list shows the item with an x to remove it")
check(ids(pickCells(BAGS_CARD)) == "6948,12345" and button("BoP items").mark.shown,
  "the picker offers the BoP items in the bags, each once")
check(ids(pickCells(RECENT_CARD)) == "12345,6948,8000", "recently left behind: newest first, without the one on the list")
click(button("Everything"))
check(ids(pickCells(BAGS_CARD)) == "6948,12345,2589,7000,8000" and button("Everything").mark.shown,
  "Everything: every item in the bags, the BoP items first")
click(button("BoP items"))
local cell = pickCells(BAGS_CARD)[2]
cell.scripts.OnEnter(cell)
check(tostring(tooltipLink):find("item:12345", 1, true), "hovering an icon shows the item's tooltip")
cell.scripts.OnLeave(cell)
click(cell)
check(InstaYoinkDB.always[BLADE] and shownText("ALWAYS YOINK (2)") and listRowOf("Blade of Doom")
  and ids(pickCells(BAGS_CARD)) == "6948" and ids(pickCells(RECENT_CARD)) == "6948,8000"
  and button("Always yoink (2)") and shownText("Always yoink: ") and shownText("is looted from now on"),
  "a click on an icon adds the item: on the list, gone from the picker and the recent ones")
click(listRowOf("Blade of Doom").remove)
check(not InstaYoinkDB.always[BLADE] and not listRowOf("Blade of Doom") and ids(pickCells(RECENT_CARD)) == "12345,6948,8000",
  "the x takes it off the list, the picker offers it again")
click(pickCells(RECENT_CARD)[1])
check(InstaYoinkDB.always[BLADE], "a click on a recent one adds it")
local row = listRowOf("Mote of Unstable Magic")
row.scripts.OnEnter(row)
check(tostring(tooltipLink):find("item:1000013", 1, true), "hovering a row shows the item's tooltip")
row.scripts.OnLeave(row)
-- Who dropped it: from GoldDigger's public DroppedBy, when it is there.
check(_G.OmnyForever_GoldDigger == nil and not row.from:IsVisible(), "without GoldDigger a row names no mob")
local tipLines = {}
local realAddLine = GameTooltip.AddLine
GameTooltip.AddLine = function(_, text) tipLines[#tipLines + 1] = text end
GameTooltip.AddDoubleLine = function(_, left, right) tipLines[#tipLines + 1] = left .. " | " .. right end
_G.OmnyForever_GoldDigger = { DroppedBy = function(id)
  if id ~= MOTE then return {} end
  return { { npc = 7267, name = "Chief Ukorz Sandscalp", boss = true, zone = "Zul'Farrak", count = 3, rate = "12%" },
    { npc = 7797, name = "Ruuzlu", boss = true, zone = "Zul'Farrak", count = 1 } }
end }
ns.Tab.Refresh()
row = listRowOf("Mote of Unstable Magic")
check(row.from:IsVisible() and row.from.text == "Chief Ukorz Sandscalp +1" and not listRowOf("Blade of Doom").from:IsVisible(),
  "with GoldDigger a row names the mob that dropped the item and how many more; an item it never saw drop names none")
row.scripts.OnEnter(row)
local tip = table.concat(tipLines, "\n")
check(tostring(tooltipLink):find("item:1000013", 1, true) and tip:find("Dropped by (GoldDigger's Sessions)", 1, true)
  and tip:find("Chief Ukorz Sandscalp (Zul'Farrak) | 3 found, 12%", 1, true) and tip:find("Ruuzlu (Zul'Farrak) | 1 found", 1, true)
  and tip:find("Right-click to remove it.", 1, true), "its tooltip lists every mob with its zone, how many were found and the Drop Rate")
row.scripts.OnLeave(row)
tipLines = {}
row = listRowOf("Blade of Doom")
row.scripts.OnEnter(row)
check(#tipLines == 1 and tipLines[1] == "Right-click to remove it.", "a row without one has the tooltip as before")
row.scripts.OnLeave(row)
_G.OmnyForever_GoldDigger.DroppedBy = function() error("boom") end
ns.Droppers.Forget()
ns.Tab.Refresh()
check(listRowOf("Mote of Unstable Magic") and not listRowOf("Mote of Unstable Magic").from:IsVisible(),
  "a GoldDigger that errors: no mob, no error")
_G.OmnyForever_GoldDigger = nil
ns.Droppers.Forget()
GameTooltip.AddLine, GameTooltip.AddDoubleLine = realAddLine, nil
row = listRowOf("Mote of Unstable Magic")
row.scripts.OnClick(row, "LeftButton")
check(InstaYoinkDB.always[MOTE], "a left click on a row does nothing")
row = listRowOf("Blade of Doom")
row.scripts.OnClick(row, "RightButton")
check(not InstaYoinkDB.always[BLADE] and not listRowOf("Blade of Doom"), "a right-click on a row takes it off the list")
_G.GetCursorInfo, _G.ClearCursor = function() return "item", 2589 end, function() end
local view = cardOf(BAGS_CARD).parent.catcher -- what catches a drag below the cards
view.scripts.OnReceiveDrag(view)
check(InstaYoinkDB.always[2589], "an item dragged onto the sub-tab is added")
_G.GetCursorInfo = function() return "item", 4306 end
click(pickCells(BAGS_CARD)[1])
check(InstaYoinkDB.always[4306] and not InstaYoinkDB.always[6948], "a dragged item let go on an icon is added, not the icon's")
_G.GetCursorInfo = function() end
view.scripts.OnMouseUp(view)
check(not InstaYoinkDB.always[6948], "a click without an item on the cursor does nothing")
-- The bags change, an item loads: the picker follows at the next frame.
table.remove(bags[0], 2)
fireEvent("BAG_UPDATE_DELAYED")
check(ids(pickCells(BAGS_CARD)) == "6948,12345", "the bags changed: not shown anew in the same frame")
wait(0.05)
check(ids(pickCells(BAGS_CARD)) == "12345", "... but at the next one")
ITEMS[8000][3] = 1
fireEvent("GET_ITEM_INFO_RECEIVED", 8000, false)
wait(0.05)
check(ids(pickCells(BAGS_CARD)) == "12345", "an item the client could not load does not show the picker anew")
fireEvent("GET_ITEM_INFO_RECEIVED", 8000, true)
wait(0.05)
check(ids(pickCells(BAGS_CARD)) == "12345,8000", "an item the client loads shows once its bind type says BoP")
ITEMS[8000][3] = nil
-- A long list and full bags scroll.
for i = 1, 20 do InstaYoinkDB.always[50000 + i] = true end
ns.Tab.Refresh()
local rows = 0
for _, w in ipairs(widgets) do
  if w.kind == "Button" and rawget(w, "remove") and w:IsVisible() then rows = rows + 1 end
end
check(rows == 12 and shownText("ALWAYS YOINK (23)") and listRowOf("Linen Cloth"), "a long list shows 12 rows at a time")
row = listRowOf("item 50001")
row.scripts.OnMouseWheel(row, -1)
check(not listRowOf("Linen Cloth") and listRowOf("item 50002") and not listRowOf("item 50001"), "the mouse wheel scrolls the list")
-- A bigger page (the Hub's OmnyResize): more rows, a wider list.
local tabPage = cardOf(BAGS_CARD).parent.parent
check(type(tabPage.OmnyResize) == "function", "the tab hands the Hub its OmnyResize")
tabPage.OmnyResize(1200, 700)
rows = 0
for _, w in ipairs(widgets) do
  if w.kind == "Button" and rawget(w, "remove") and w:IsVisible() then rows = rows + 1 end
end
local listCard = cardOf("ALWAYS YOINK (23)")
check(rows == 21 and listCard.h == 700 - 80 - 12 and listCard.w == 524 and cardOf(BAGS_CARD).w == 1200 - 16 - 524 - 12 - 16,
  "1200 x 700: the list takes the height (21 rows) and part of the width (524 px), the picker the rest")
tabPage.OmnyResize(500, 300)
check(cardOf("ALWAYS YOINK (23)").w == 380 and cardOf("ALWAYS YOINK (23)").h == 489 - 80 - 12,
  "never below 838 x 489")
for i = 1, 20 do InstaYoinkDB.always[50000 + i] = nil end
bags[2] = {}
for i = 1, 70 do bags[2][i] = 60000 + i end
click(button("Everything"))
local shownCells = pickCells(BAGS_CARD)
check(#shownCells == 66 and shownCells[1].id == 12345 and shownText("more: scroll with the mouse wheel"),
  "full bags: the grid shows 6 rows of 11 and says there is more")
tabPage.OmnyResize(1200, 700)
check(#pickCells(BAGS_CARD) == 73 and not shownText("more: scroll with the mouse wheel"),
  "a bigger page: a bigger grid (everything fits)")
tabPage.OmnyResize(838, 489)
shownCells[1].scripts.OnMouseWheel(shownCells[1], -1)
check(pickCells(BAGS_CARD)[1].id ~= 12345 and #pickCells(BAGS_CARD) == 62, "the mouse wheel scrolls the grid by a row (to the last of 7)")
for _ = 1, 9 do shownCells[1].scripts.OnMouseWheel(shownCells[1], -1) end
check(#pickCells(BAGS_CARD) == 62, "... and stops at the last row")
bags[2] = nil
click(button("BoP items"))
check(ids(pickCells(BAGS_CARD)) == "12345", "BoP items again")
click(subtab("Loot"))
check(chosen("Loot") and not shownText("ALWAYS YOINK (") and visibleText("FAST LOOT"), "the Loot sub-tab again")
click(subtab("Item lists"))
check(shownText("ALWAYS YOINK (3)") and button("Always yoink (3)"), "the sub-tab opens the list, the selector counts it")
SlashCmdList.INSTAYOINK("")
check(not shownText("ALWAYS YOINK (") and visibleText("FAST LOOT"), "/yoink opens the Loot sub-tab")
OmnyForeverHub:Hide()

-- /yoink always.
chat = {}
SlashCmdList.INSTAYOINK("always")
check(chatHas("Always yoink (3):") and chatHas("Mote of Unstable Magic") and chatHas("(1000013)"), "/yoink always lists")
SlashCmdList.INSTAYOINK("always remove Mote of Unstable Magic")
check(not InstaYoinkDB.always[MOTE] and chatHas("off the Always yoink list"), "/yoink always remove <name>")
chat = {}
SlashCmdList.INSTAYOINK("always remove 1000013")
check(chatHas("not on the Always yoink list"), "removing one not on it says so")
SlashCmdList.INSTAYOINK("always 2589")
check(chatHas("already on the Always yoink list"), "adding one already on it says so")
SlashCmdList.INSTAYOINK("ALWAYS REMOVE")
check(chatHas("/yoink always remove <link|id|name>"), "remove without an item: how")
for id in pairs(InstaYoinkDB.always) do InstaYoinkDB.always[id] = nil end
chat = {}
SlashCmdList.INSTAYOINK("always")
check(chatHas("the list is empty"), "an empty list says so")

-- Never yoink: the same editor, the other list.
local function editBox()
  for _, w in ipairs(widgets) do if w.kind == "EditBox" and w:IsVisible() then return w end end
end
local function typeIn(text)
  local box = editBox()
  box:SetText(text)
  box.scripts.OnEnterPressed(box)
  return box
end
SlashCmdList.INSTAYOINK("tab never")
check(chosen("Item lists") and shownText("NEVER YOINK (0)") and button("Never yoink").mark.shown
  and not button("Always yoink").mark.shown and shownText("RECENTLY LOOTED") and visibleText("Nothing yet. Items here "
  .. "are never looted automatically: type one above, click one on the right, or drag one from your bags onto this page."),
  "/yoink tab never: the editor on Never yoink, its own recent card (the items looted)")
check(button("Everything").mark.shown, "Never yoink's picker shows everything in the bags at first")
check(#pickCells("RECENTLY LOOTED") > 0, "the items looted this session are offered")
chat = {}
typeIn("")
check(shownText("Type an item name or item ID, paste an item link, or drag an item here.") and not next(InstaYoinkDB.never),
  "an empty box: what to type, nothing added")
typeIn("0")
check(shownText("'0' is no item ID") and not next(InstaYoinkDB.never), "0 is no item ID")
typeIn("1.5")
check(shownText("'1.5' is no item ID"), "a fraction is no item ID")
typeIn(REAL_LINK)
check(shownText("That is a currency, not an item"), "a currency link is refused")
typeIn("|cff71d5ff|Hspell:133|h[Fireball]|h|r")
check(shownText("That link is not an item"), "a spell link is refused")
local box = typeIn("Scourgestone")
check(shownText("No item found for 'Scourgestone'") and box:GetText() == "Scourgestone",
  "an unknown name: not found, what to do, the text stays in the box")
box = typeIn("[Linen Cloth]")
check(InstaYoinkDB.never[2589] and box:GetText() == "" and shownText("NEVER YOINK (1)") and listRowOf("Linen Cloth")
  and shownText("is never looted automatically from now on"), "a name in brackets adds it; the box empties")
typeIn("2589")
check(shownText("already on the Never yoink list"), "an item already on it says so")
typeIn(link(7000))
check(InstaYoinkDB.never[7000] and listRowOf("Shiny Ring"), "a pasted item link adds it")
typeIn(" 777777 ")
check(InstaYoinkDB.never[777777] and shownText("The client does not know item 777777 yet: check the ID."),
  "an item ID the client does not know: added, with a warning")
click(listRowOf("item 777777").remove)
check(not InstaYoinkDB.never[777777] and not listRowOf("item 777777"), "the x takes it off")
InstaYoinkDB.always[BLADE] = true
typeIn("12345")
check(InstaYoinkDB.never[BLADE] and not InstaYoinkDB.always[BLADE] and shownText("(taken off Always yoink.)"),
  "an item on Always yoink moves to Never yoink: on one list at most")
check(button("Never yoink (3)") and button("Always yoink"), "the selector counts both lists")
click(button("Add"))
check(shownText("Type an item name"), "Add with an empty box: what to type")
_G.GetCursorInfo, _G.ClearCursor = function() return "item", 4306 end, function() end
box = editBox()
box.scripts.OnReceiveDrag(box)
check(InstaYoinkDB.never[4306] and not InstaYoinkDB.always[4306], "an item dragged onto the box goes on the list shown")
_G.GetCursorInfo = function() end
click(button("Always yoink"))
check(shownText("ALWAYS YOINK (0)") and not listRowOf("Linen Cloth") and shownText(RECENT_CARD),
  "the selector goes back to Always yoink: its own list and recent card")
check(not ids(pickCells(BAGS_CARD)):find("12345", 1, true), "an item on Never yoink is not offered for Always yoink")
click(button("Never yoink (4)"))
-- Looting: Never yoink leaves the item, the window shows; the rest is Yoinked; looting by hand works.
LootFrame:Hide()
inGroup = false
InstaYoinkDB.bop = "off"
open({ { id = 2589 }, { id = 3300 }, { id = 12345 } })
check(list(looted) == "2" and seen() and lootOpen, "Never yoink leaves its items (also BoP with BoP off), the rest is "
  .. "Yoinked, the window shows")
chat = {}
SlashCmdList.INSTAYOINK("debug")
check(chatHas("-> never yoink") and chatHas("Never yoink = 4 items"), "/yoink debug: the slot left by Never yoink says so")
_G.LootSlot(1)
_G.LootSlot(3)
check(not lootOpen, "the player loots them by hand")
open({ { id = 5000, quest = true } })
check(list(looted) == "1", "a quest item not on the list is looted")
InstaYoinkDB.never[5000] = true
open({ { id = 5000, quest = true } })
check(#looted == 0 and seen(), "Never yoink wins over a quest item too")
LootFrame:Hide()
InstaYoinkDB.never[5000] = nil
InstaYoinkDB.bop = "group"
-- /yoink never.
chat = {}
SlashCmdList.INSTAYOINK("never")
check(chatHas("Never yoink (4):") and chatHas("Linen Cloth"), "/yoink never lists")
SlashCmdList.INSTAYOINK("never remove " .. link(2589))
check(not InstaYoinkDB.never[2589] and chatHas("off the Never yoink list"), "/yoink never remove <link>")
SlashCmdList.INSTAYOINK("never Hearthstone")
check(InstaYoinkDB.never[6948] and chatHas("never looted automatically"), "/yoink never <name> adds it")
SlashCmdList.INSTAYOINK("always 6948")
check(InstaYoinkDB.always[6948] and not InstaYoinkDB.never[6948] and chatHas("(taken off Never yoink.)"),
  "/yoink always moves it back from Never yoink")
for id in pairs(InstaYoinkDB.never) do InstaYoinkDB.never[id] = nil end
for id in pairs(InstaYoinkDB.always) do InstaYoinkDB.always[id] = nil end
ns.Tab.ShowList("always")
OmnyForeverHub:Hide()

-- A client without the item API.
local realInfo3, realItem3 = _G.GetItemInfo, _G.C_Item
_G.GetItemInfo, _G.C_Item, _G.GetCursorInfo, _G.ClearCursor = nil, nil, nil, nil
chat = {}
SlashCmdList.INSTAYOINK("always 1000013")
check(InstaYoinkDB.always[MOTE] and chatHas("item 1000013"), "without GetItemInfo an item ID still adds")
SlashCmdList.INSTAYOINK("always Scourgestone")
check(chatHas("No item found for 'Scourgestone'") and chatHas("item ID"), "... a name cannot be looked up: what to do")
SlashCmdList.INSTAYOINK("tab")
check(listRowOf("item 1000013"), "... and the list shows it by its ID")
check(#pickCells(BAGS_CARD) == 0 and visibleText("No BoP items in your bags that are not on a list. Try Everything."),
  "... the picker has no BoP items (no bind type), and says so")
click(button("Everything"))
check(ids(pickCells(BAGS_CARD)) == "2589,12345,7000,8000", "... Everything still shows the bags")
local realSlots = _G.GetContainerNumSlots
_G.GetContainerNumSlots = nil
ns.Tab.Refresh()
check(#pickCells(BAGS_CARD) == 0 and visibleText("Nothing in your bags that is not on a list."),
  "... without the bag API the picker is empty")
_G.GetContainerNumSlots = realSlots
click(button("BoP items"))
view.scripts.OnReceiveDrag(view)
check(not chatHas("went wrong") and not chatHas("stumbled"), "... without errors")
open({ { id = MOTE } })
check(list(looted) == "1", "... and looting it in a group works (the bind type unknown, on the list)")
OmnyForeverHub:Hide()
_G.GetItemInfo, _G.C_Item = realInfo3, realItem3
InstaYoinkDB.always[MOTE] = nil
inGroup = false

-- /yoink debug ---------------------------------------------------------------------------

inGroup = true
open({ { id = 12345 }, { id = 2589 } })
chat = {}
SlashCmdList.INSTAYOINK("debug")
check(chatHas("auto-loot (autoLootDefault) = true, modifier = SHIFT (Shift)"), "/yoink debug: the auto-loot setting and its key")
check(chatHas("Fast Loot = true, own auto-loot = false") and chatHas("BoP = group") and chatHas("in a group = true"), "/yoink debug: the settings and the group")
check(chatHas("Feed = true, minimum quality = 0, money = true") and chatHas("place = default"), "/yoink debug: the Feed")
check(chatHas("Auctionator: detected, DustBuster: not loaded"), "/yoink debug: the other AddOns")
check(chatHas("Auctionator.API.v1 = present") and chatHas("OmnyForever_DustBuster.VerdictFor = present"),
  "/yoink debug: Auctionator's and DustBuster's API")
check(chatHas("prices = both, Verdict chip = true"), "/yoink debug: the price setting and the chip")
check(chatHas("look: scale 1.00, background 0.97, width 290, Toast time 10 s, max 6, grow up, icons true, "
  .. "price line true, strata DIALOG") and chatHas("sub-tab = always (list always, page 838x489), items in the bags = 5"),
  "/yoink debug: the Feed look, the sub-tab and the bags")
_G.Auctionator, _G.OmnyForever_DustBuster = nil, nil
chat = {}
SlashCmdList.INSTAYOINK("debug")
check(chatHas("Auctionator.API.v1 = missing") and chatHas("OmnyForever_DustBuster.VerdictFor = missing"),
  "/yoink debug: without them, missing")
check(chatHas("events the client does not know = none"), "/yoink debug: the events")
check(chatHas("last window: LOOT_READY") and chatHas("-> Yoinked"), "/yoink debug: the last window")
check(chatHas("slot 1: item [" .. ITEMS[12345][1] .. "] (item:12345") and chatHas("-> BoP"), "/yoink debug: each slot and why it stayed")
LootFrame:Hide()
chat = {}
SlashCmdList.INSTAYOINK("help")
check(chatHas("/yoink debug") and chatHas("/yoink test"), "an unknown command lists the commands")

-- Edit layout: the Feed as an anchor of the Core's layout editor.
local FeedUI = ns.FeedUI
local d = anchorOf(FeedUI.ANCHOR)
check(d ~= false and (d == nil or (d.module == "InstaYoink" and d.label == "Feed" and d.save == FeedUI.AnchorSave)),
  "the Feed is registered as anchor InstaYoink.Feed (when the Core has RegisterAnchor)")
InstaYoinkDB.position = nil
ns.App.SetLook("scale", 1.5)
local w, h = FeedUI.AnchorSize()
check(near(w, 290 * 1.5) and near(h, (6 * 41 - 3) * 1.5), "its size is the whole place of Max Toasts, in UIParent units (scale 1.5)")
local def = FeedUI.AnchorDefault()
check(FeedUI.AnchorRead() == nil and def.point == "BOTTOMRIGHT" and near(def.x, -24 * 1.5) and near(def.y, 96 * 1.5),
  "no saved place: read is nil, the default is above the bags in UIParent units")
FeedUI.AnchorSave({ point = "TOPLEFT", relPoint = "TOPLEFT", x = 300, y = -150 })
check(near(InstaYoinkDB.position.x, 200) and near(InstaYoinkDB.position.y, -100) and feedFrame.point[1] == "TOPLEFT"
  and near(feedFrame.point[4], 200), "save keeps the place in the Feed's own scale and moves it at once")
local r = FeedUI.AnchorRead()
check(r.point == "TOPLEFT" and r.relPoint == "TOPLEFT" and near(r.x, 300) and near(r.y, -150), "read gives it back in UIParent units")
FeedUI.AnchorSave(nil)
check(InstaYoinkDB.position == nil and feedFrame.point[1] == "BOTTOMRIGHT", "save nil: the default place")
ns.App.SetLook("scale", 1)
SlashCmdList.INSTAYOINK("look")
stubEditor()
ns.App.SetUnlocked(true)
check(editorCalls[#editorCalls] == "open InstaYoink.Feed" and not _G.InstaYoinkFeedMover:IsVisible() and ns.App.Unlocked(),
  "with the layout editor, unlocking opens it with the Feed selected (no own mover)")
ns.App.SetUnlocked(false)
check(editorCalls[#editorCalls] == "close true" and not ns.App.Unlocked(), "locking saves and closes the editor")
restoreEditor()

io.write("\nsmoke passed\n")
