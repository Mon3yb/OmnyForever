-- Smoke test: loads the Core and InstaYoink in TOC order against a stubbed WoW
-- API with a loot window and Blizzard's LootFrame, and loots: solo (all
-- Yoinked, last to first, the window never seen), Shift held, Fast Loot off,
-- LOOT_READY twice, a group with a BoP item (Left Behind, the window shows), a
-- quest item, an unknown bind type, master loot, full bags, a slot that lags
-- and one that never goes, a locked slot, an empty window that stays open,
-- the LootFrame already on screen, and a client whose loot API is missing or
-- errors. In every case the window must not stay hidden. Then the Module
-- Tab (Fast Loot, BoP), /yoink, /iy and /yoink debug.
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

local KNOWN_EVENTS = {}
for _, e in ipairs({ "PLAYER_LOGIN", "LOOT_READY", "LOOT_OPENED", "LOOT_CLOSED", "UI_ERROR_MESSAGE" }) do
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
_G.GameTooltip = { SetOwner = function() end, AddLine = function() end, Show = function() end, Hide = function() end }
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
_G.IsModifiedClick = function(action) return action == "AUTOLOOTTOGGLE" and modifier end
_G.GetModifiedClick = function(action) if action == "AUTOLOOTTOGGLE" then return "SHIFT" end end
local inGroup, method, threshold = false, "freeforall", 2
_G.IsInGroup = function() return inGroup end
_G.GetLootMethod = function() return method end
_G.GetLootThreshold = function() return threshold end
_G.ERR_INV_FULL = "Inventory is full."

-- Items: id -> { name, quality, bind } (bind nil: not cached yet).
local ITEMS = {
  [2589] = { "Linen Cloth", 1, 0 }, [6948] = { "Hearthstone", 1, 1 }, [12345] = { "Blade of Doom", 3, 1 },
  [4306] = { "Silk Cloth", 1, 0 }, [5000] = { "Quest Head", 1, 4 }, [7000] = { "Shiny Ring", 3, 2 },
  [8000] = { "Uncached Thing", 2, nil },
}
local function link(id) return "|cffffffff|Hitem:" .. id .. "::::::::60:::::|h[" .. ITEMS[id][1] .. "]|h|r" end
_G.GetItemInfo = function(l)
  local id = tonumber(tostring(l):match("item:(%d+)"))
  local it = id and ITEMS[id]
  if not it or it[3] == nil then return nil end
  return it[1], l, it[2], 60, 0, "", "", 20, "", 0, 100, 0, 0, it[3]
end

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

io.write("InstaYoink smoke\n")

loadAddOn("../OmnyForever/", "OmnyForever")
loadAddOn("", "OmnyForever_InstaYoink")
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

-- Fast Loot off.
InstaYoinkDB.fastLoot = false
open({ { id = 2589 } })
check(#looted == 0 and seen(), "Fast Loot off: the loot window as usual")
LootFrame:Hide()
InstaYoinkDB.fastLoot = true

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

-- The Module Tab ---------------------------------------------------------------------------

SlashCmdList.INSTAYOINK("")
check(OmnyForeverHub and OmnyForeverHub:IsShown(), "/yoink opens the Hub on the InstaYoink tab")
check(visibleText("Auto-loot is on: every loot window is Yoinked. Hold Shift while looting to open it as usual."),
  "the tab says what auto-loot and Shift do")
check(visibleText("Auctionator: detected") and visibleText("DustBuster: not loaded"), "the tab names Auctionator and DustBuster")
local switch
for _, w in ipairs(widgets) do if w.kind == "Button" and w.label and w.label.text == "Fast Loot" and w:IsVisible() then switch = w end end
check(switch and switch.on == true, "the Fast Loot switch is on")
click(switch)
check(InstaYoinkDB.fastLoot == false, "the switch turns Fast Loot off")
click(switch)
check(InstaYoinkDB.fastLoot == true, "... and on again")
click(button("Always"))
check(InstaYoinkDB.bop == "always", "the BoP choice 'Always' is saved")
click(button("In a group"))
check(InstaYoinkDB.bop == "group", "the BoP choice 'In a group' is saved")
OmnyForeverHub:Hide()
SlashCmdList.INSTAYOINK("")
check(OmnyForeverHub:IsShown(), "/iy is the same command")
check(_G.SLASH_INSTAYOINK1 == "/yoink" and _G.SLASH_INSTAYOINK2 == "/iy", "/yoink and /iy are registered")

-- /yoink debug ---------------------------------------------------------------------------

inGroup = true
open({ { id = 12345 }, { id = 2589 } })
chat = {}
SlashCmdList.INSTAYOINK("debug")
check(chatHas("auto-loot (autoLootDefault) = true, modifier = SHIFT (Shift)"), "/yoink debug: the auto-loot setting and its key")
check(chatHas("Fast Loot = true, BoP = group") and chatHas("in a group = true"), "/yoink debug: the settings and the group")
check(chatHas("Auctionator: detected, DustBuster: not loaded"), "/yoink debug: the other AddOns")
check(chatHas("events the client does not know = none"), "/yoink debug: the events")
check(chatHas("last window: LOOT_READY") and chatHas("-> Yoinked"), "/yoink debug: the last window")
check(chatHas("slot 1: item |cffffffff|Hitem:12345") and chatHas("-> BoP"), "/yoink debug: each slot and why it stayed")
LootFrame:Hide()
chat = {}
SlashCmdList.INSTAYOINK("help")
check(chatHas("/yoink debug"), "an unknown command lists the commands")

io.write("\nsmoke passed\n")
