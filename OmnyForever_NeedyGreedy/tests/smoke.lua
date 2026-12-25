-- Smoke test: loads the Core and NeedyGreedy in TOC order against a stubbed
-- WoW API with a fake loot history (C_LootHistory, shaped as EllesmereUI's
-- Loot Rolls and ForeverDungeonJournal's RunLog read it on Forever) and drives
-- /ng, /ng debug, the Board from the first Pick of a Drop to its Winner, the
-- History across a /reload and the Module Tab (History list, close delay,
-- Preview, the Board look sub-tab, Clear History). Catches wiring errors the pure tests cannot see.
-- Run from the Module folder: luajit tests/smoke.lua
local THUNDERFURY = "|cffff8000|Hitem:19019::::::::60:::::|h[Thunderfury]|h|r"
local BINDINGS = "|cffff8000|Hitem:18563::::::::60:::::|h[Bindings of the Windseeker]|h|r"

-- WoW API ----------------------------------------------------------------------

local chat = {}
-- The item tooltip: who owns it and which link it shows.
_G.GameTooltip = {
  SetOwner = function(self, owner) self.owner, self.link = owner, nil end,
  SetHyperlink = function(self, link) self.link = link end,
  SetText = function(self, text) self.text = text end,
  AddLine = function() end,
  Show = function(self) self.shown = true end,
  Hide = function(self) self.shown = false end,
  IsOwned = function(self, frame) return self.shown == true and self.owner == frame end,
}
-- The game's clock (GetTime), moved on by the test, and the wall clock (time()).
local clock = 1000
_G.GetTime = function() return clock end
local wallClock = 1764964440 -- 2025-12-05 21:14 UTC
_G.time = function() return wallClock end
_G.date = os.date
-- Shift held (the close delay steps by 5).
local shift = false
_G.IsShiftKeyDown = function() return shift end
-- The player's character: Forever gives the surname as the second result and has no realms.
_G.UnitName = function() return "Omny", "Bonk" end
_G.UnitClass = function() return "Paladin", "PALADIN", 2 end
-- NeedyGreedy only shows: rolling for the player would be a bug.
_G.RollOnLoot = function() error("NeedyGreedy must never roll") end
_G.DEFAULT_CHAT_FRAME = { AddMessage = function(_, m) chat[#chat + 1] = m end }
_G.print = function(...) chat[#chat + 1] = table.concat({ ... }, " ") end
_G.SlashCmdList = {}
_G.C_Timer = { After = function() end }

-- Events this client knows; registering any other one errors, as in WoW.
local KNOWN_EVENTS = { DISPLAY_SIZE_CHANGED = true, UI_SCALE_CHANGED = true, PLAYER_REGEN_DISABLED = true, PLAYER_REGEN_ENABLED = true, PLAYER_LOGIN = true, PLAYER_ENTERING_WORLD = true, ADDON_LOADED = true, LOOT_HISTORY_UPDATE_DROP = true,
  START_LOOT_ROLL = true, CANCEL_LOOT_ROLL = true, CANCEL_ALL_LOOT_ROLLS = true, LOOT_HISTORY_FULL_UPDATE = true,
  CHAT_MSG_SYSTEM = true, CHAT_MSG_RAID = true, GROUP_ROSTER_UPDATE = true, LOOT_OPENED = true, ADDON_ACTION_BLOCKED = true }

-- Frames, textures and font strings: every widget remembers its parent, shown
-- state, text and scripts; unknown methods (layout, colours) do nothing.
local widgets = {}
local Widget = {}
local function newWidget(kind, parent)
  local w = { kind = kind, parent = parent, shown = true, scripts = {}, events = {} }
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
function Widget:UnregisterEvent(event) self.events[event] = nil end
function Widget:SetScript(name, fn) self.scripts[name] = fn end
function Widget:GetScript(name) return self.scripts[name] end
function Widget:Show()
  if self.shown then return end
  self.shown = true
  if self.scripts.OnShow then self.scripts.OnShow(self) end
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
function Widget:SetWidth(w) self.sizeW = w end
function Widget:SetScale(s) self.scale = s end
function Widget:SetFrameStrata(s) self.strata = s end
function Widget:SetVertexColor(r, g, b, a) self.color = { r, g, b, a } end
function Widget:SetText(text) self.text = text end
function Widget:GetText() return self.text end
function Widget:CreateTexture() return newWidget("Texture", self) end
-- Layout the Board reads back: points, height, scroll offset, the mouse.
function Widget:SetPoint(...) self.points = self.points or {}; self.points[#self.points + 1] = { ... } end
function Widget:ClearAllPoints() self.points = {} end
function Widget:GetPoint(i) return unpack((self.points or {})[i or 1] or {}) end
function Widget:SetHeight(h) self.height = h end
function Widget:GetHeight() return self.height end
function Widget:SetVerticalScroll(offset) self.scrollOffset = offset end
function Widget:GetVerticalScroll() return self.scrollOffset or 0 end
function Widget:IsMouseOver() return self.mouseOver == true end
function Widget:SetTexture(texture) self.texture = texture end
function Widget:CreateFontString() return newWidget("FontString", self) end
function Widget:Click(button) if self.scripts.OnClick then self.scripts.OnClick(self, button or "LeftButton") end end
_G.UIParent = newWidget("Frame")
UIParent:SetHeight(768)
_G.Minimap = newWidget("Frame")
_G.CreateFrame = function(kind, name, parent)
  local w = newWidget(kind, parent)
  if name then _G[name] = w end
  return w
end
_G.UISpecialFrames, _G.tinsert = {}, table.insert
-- The Hub's Overview reads the AddOn list; this test only needs it to work.
_G.C_AddOns = {
  GetNumAddOns = function() return 0 end,
  GetAddOnInfo = function() end, IsAddOnLoaded = function() end, GetAddOnDependencies = function() end,
}
local function fireEvent(event, ...)
  for _, f in ipairs(widgets) do
    if f.events[event] and f.scripts.OnEvent then f.scripts.OnEvent(f, event, ...) end
  end
end

local function isInside(w, root)
  while w do if w == root then return true end; w = w.parent end
  return false
end
local function visibleTexts(root)
  local texts = {}
  for _, w in ipairs(widgets) do
    if w.kind == "FontString" and w.text and w:IsVisible() and isInside(w, root) then texts[#texts + 1] = w.text end
  end
  return texts
end

-- Class colours and item icons.
_G.RAID_CLASS_COLORS = { WARRIOR = { colorStr = "ffc69b6d" }, MAGE = { colorStr = "ff3fc7eb" },
  ROGUE = { colorStr = "fffff468" }, PALADIN = { colorStr = "fff48cba" }, PRIEST = { colorStr = "ffffffff" } }
_G.C_Item = { GetItemIconByID = function(itemID) return "icon:" .. itemID end }
-- Roll toast art: this client has only the Need atlas, so Greed and Pass use the classic files.
_G.C_Texture = { GetAtlasInfo = function(atlas)
  if atlas == "lootroll-toast-icon-need-up" then return { width = 32, height = 32 } end
end }
function Widget:SetAtlas(atlas) self.atlas, self.texture = atlas, nil end
function Widget:SetTexture(texture) self.texture, self.atlas = texture, nil end

-- Where the player is (moved by the test).
local instance, zoneText = "Molten Core", "Molten Core"
_G.GetInstanceInfo = function()
  if instance then return instance, "raid", 9, "40 Player", 40, 0, false, 409 end
  return "Kalimdor", "none", 0, "", 0, 0, false, 1
end
_G.GetRealZoneText = function() return zoneText end

-- Secret values: the client hides them from AddOns; reading them as a string
-- or comparing them errors, so only issecretvalue may look at them.
local SECRET = setmetatable({}, {
  __tostring = function() error("attempt to read a secret value") end,
  __concat = function() error("attempt to concatenate a secret value") end,
  __eq = function() error("attempt to compare a secret value") end,
})
_G.issecretvalue = function(v) return rawequal(v, SECRET) end

-- The loot history. Enum values as on retail; Forever names the loot list
-- entry lootListKey on some drops (EllesmereUI reads lootListID or lootListKey).
_G.Enum = { EncounterLootDropRollState = { NeedMainSpec = 0, NeedOffSpec = 1, Transmog = 2, Greed = 3, NoRoll = 4,
  Pass = 5 } }
local S = Enum.EncounterLootDropRollState
local function roller(name, class, state, roll, isWinner)
  return { playerName = name, playerClass = class, state = state, roll = roll, isWinner = isWinner, isSelf = false }
end
-- What the loot history reports; the Board scenarios below replace both.
local ENCOUNTERS = {
  { encounterID = 672, encounterName = "Garr", startTime = 100, duration = 0 },
  { encounterID = 663, encounterName = "Lucifron" },
}
local DROPS = {
  [672] = {
    { lootListID = 1, itemHyperlink = BINDINGS, allPassed = false,
      winner = roller("Bonk", "WARRIOR", S.NeedMainSpec, 87, true),
      rollInfos = { roller("Ann", "MAGE", S.Greed, 99), roller("Bonk", "WARRIOR", S.NeedMainSpec, 87, true),
        roller("Cid", "ROGUE", S.Pass) } },
    { lootListKey = 1, itemHyperlink = BINDINGS, allPassed = false,
      rollInfos = { roller("Ann", "MAGE", S.NeedOffSpec, 12), roller("Dee", "PRIEST", S.NoRoll) } },
  },
  [663] = {
    { lootListID = 2, itemHyperlink = THUNDERFURY, allPassed = true,
      rollInfos = { roller("Ann", "MAGE", S.Pass), roller(SECRET, "ROGUE", SECRET, SECRET) } },
  },
}
_G.C_LootHistory = {
  GetAllEncounterInfos = function() return ENCOUNTERS end,
  GetSortedDropsForEncounter = function(encounterID) return DROPS[encounterID] end,
  GetSortedInfoForDrop = function(encounterID, lootListID)
    for _, d in ipairs(DROPS[encounterID] or {}) do if d.lootListID == lootListID then return d end end
  end,
}
_G.C_EventUtils = { IsEventValid = function(event) return KNOWN_EVENTS[event] == true end }

-- The player's own rolls.
local ROLLS = { [41] = { link = THUNDERFURY, ms = 45500 } }
_G.GetLootRollItemLink = function(rollID) return ROLLS[rollID] and ROLLS[rollID].link end
_G.GetLootRollTimeLeft = function(rollID) return ROLLS[rollID] and ROLLS[rollID].ms or 0 end

-- Load the Core, then the Module ---------------------------------------------------

local function loadAddOn(dir, addonName)
  local ns = {}
  for line in io.lines(dir .. addonName .. ".toc") do
    if line:match("%.lua%s*$") then
      assert(loadfile(dir .. (line:gsub("\\", "/"):gsub("%s+$", ""))))(addonName, ns)
    end
  end
  return ns
end
local ngNs -- NeedyGreedy's addon namespace, of the last login
local function login(isInitialLogin)
  loadAddOn("../OmnyForever/", "OmnyForever") -- the Core first (## Dependencies)
  -- The Debug Window's lines go to chat, so the checks below read them there.
  OmnyForever.ShowDebugWindow = function(_, text) for line in text:gmatch("[^\n]+") do _G.print(line) end end
  ngNs = loadAddOn("", "OmnyForever_NeedyGreedy")
  fireEvent("PLAYER_LOGIN")
  fireEvent("PLAYER_ENTERING_WORLD", isInitialLogin, not isInitialLogin)
end
login(true)
local function boardShown() return NeedyGreedyBoard ~= nil and NeedyGreedyBoard:IsShown() end

local function ng(msg)
  chat = {}
  SlashCmdList.NEEDYGREEDY(msg)
  return chat
end
local function has(lines, text)
  for _, l in ipairs(lines) do if l:find(text, 1, true) then return true end end
  return false
end
local function check(cond, msg) if not cond then error(msg, 2) end; io.write("  ok   ", msg, "\n") end

-- An anchor of the Core's layout editor: nil for a Core without RegisterAnchor, false when missing.
local function anchorOf(id)
  if not OmnyForever.GetAnchors then return nil end
  for _, d in ipairs(OmnyForever.GetAnchors()) do if d.id == id then return d end end
  return false
end
local function near(a, b) return type(a) == "number" and math.abs(a - b) < 1e-6 end

io.write("Smoke\n")

local registered = OmnyForever.Modules()
check(#registered == 1 and registered[1].key == "NeedyGreedy" and registered[1].name == "NeedyGreedy"
  and registered[1].accent[1] == 1 and registered[1].accent[2] == 0.82 and registered[1].accent[3] == 0.29
  and registered[1].tab and not registered[1].tooltip,
  "NeedyGreedy registers with the Core: gold accent, a Module Tab, no Minimap Button tooltip section")
check(type(NeedyGreedyDB) == "table", "NeedyGreedyDB exists after login")
check(not boardShown(), "the Drops already in the loot history at login (one still running) do not open the Board")

-- The History: the finished Drops in NeedyGreedyDB.
local function stored(key)
  for _, d in ipairs(NeedyGreedyDB.history or {}) do if d.key == key then return d end end
end
local function storedCount(key)
  local n = 0
  for _, d in ipairs(NeedyGreedyDB.history or {}) do if not key or d.key == key then n = n + 1 end end
  return n
end
local bindings = stored("672:1:18563")
check(NeedyGreedyDB.version == 1 and storedCount() == 2 and bindings and not stored("672:1:18563#2"),
  "at login the finished Drops of the loot history go into the History (versioned), the running one not")
check(bindings.itemLink == BINDINGS and bindings.itemID == 18563 and bindings.time == wallClock
  and bindings.zone == "Molten Core" and bindings.boss == "Garr" and bindings.character == "Omny Bonk"
  and bindings.encounterID == 672 and bindings.encounterStart == 100
  and bindings.winner.name == "Bonk" and bindings.winner.class == "WARRIOR" and not bindings.allPassed
  and #bindings.players == 3 and bindings.players[1].name == "Bonk" and bindings.players[1].class == "WARRIOR"
  and bindings.players[1].pick == "Need" and bindings.players[1].roll == 87 and bindings.players[1].isWinner
  and bindings.players[2].name == "Ann" and bindings.players[2].pick == "Greed" and bindings.players[2].roll == 99,
  "a stored Drop has its item, time, zone, boss kill, character, players with class, Pick and Roll, and the Winner")
local thunderfury = stored("663:2:19019")
local hidden = thunderfury and thunderfury.players[2]
check(thunderfury.allPassed and thunderfury.winner == nil and hidden and hidden.class == "ROGUE"
  and hidden.name == nil and hidden.pick == nil and hidden.roll == nil,
  "an All Passed Drop is stored without a Winner; the name, Pick and Roll the game hides are not stored")

ng("")
local hub = _G.OmnyForeverHub
check(hub and hub:IsShown() and has(visibleTexts(hub), "Close the Board") and has(visibleTexts(hub), "History")
  and has(visibleTexts(hub), "Stats") and has(visibleTexts(hub), "Board look"),
  "/ng opens the Hub on the NeedyGreedy tab, with the History | Stats | Board look switch")
-- The page size: the tab fills its 838x489 page in the 1016x560 Hub: the top
-- row 16 px below the tab row, the History list 806x407 (16 px from the edges).
local centred, historyScroll, closeLabel
for _, w in ipairs(widgets) do
  if w.sizeW == 598 and w.sizeH == 333 then centred = w end
  if w.kind == "ScrollFrame" and w.scripts.OnMouseWheel and isInside(w, OmnyForeverHub) then historyScroll = w end
  if w.kind == "FontString" and w.text == "Close the Board" then closeLabel = w end
end
local _, listX, listY = historyScroll:GetPoint()
local _, labelX, labelY = closeLabel:GetPoint()
check(OmnyForeverHub.sizeW == 1016 and OmnyForeverHub.sizeH == 560 and not centred and historyScroll.sizeW == 806
  and historyScroll.sizeH == 407 and listX == 16 and listY == -74 and labelX == 16 and labelY == -19,
  "the 1016x560 Hub: the tab fills the page, the top row at its top edge, the History list 806x407")

local out = ng("debug")
check(has(out, "C_LootHistory.GetAllEncounterInfos = yes") and has(out, "GetLootRollTimeLeft = yes")
  and has(out, "C_LootHistory.GetNumItems = MISSING") and has(out, "C_EventUtils.IsEventValid = yes")
  and has(out, "issecretvalue = yes") and has(out, "Greed=3") and has(out, "NeedMainSpec=0"),
  "/ng debug lists the loot history functions and Pick states the client has")
check(has(out, "LOOT_HISTORY_UPDATE_DROP = registered, not seen yet")
  and has(out, "LOOT_HISTORY_ROLL_CHANGED = NOT REGISTERED"),
  "/ng debug lists which events took; an event the client does not know is skipped without an error")
check(has(out, "Encounter fields = duration, encounterID, encounterName, startTime")
  and has(out, "Drop fields = allPassed, itemHyperlink, lootListID, rollInfos, winner")
  and has(out, "Roll info fields = isSelf, playerClass, playerName, roll, state"),
  "/ng debug names the fields the game sends for an encounter, a drop and a roll info")
check(has(out, "Zone = Molten Core"), "/ng debug names the zone")
check(has(out, "Drops = 3"), "/ng debug counts every Drop the loot history reports")
check(has(out, "672:1:18563 " .. OmnyForever.DebugPlain(BINDINGS) .. " - boss Garr, zone Molten Core - Winner Bonk (finished)")
  and has(out, "Need: Bonk/WARRIOR 87* | Greed: Ann/MAGE 99 | Pass: Cid/ROGUE"),
  "a finished Drop prints its key, item, boss, zone, Winner and Picks")
check(has(out, "672:1:18563#2 " .. OmnyForever.DebugPlain(BINDINGS) .. " - boss Garr, zone Molten Core - running")
  and has(out, "Need: Ann/MAGE 12 | Waiting: Dee/PRIEST"),
  "a second copy of the item under the same loot list entry (lootListKey) is its own running Drop")
check(has(out, "663:2:19019 " .. OmnyForever.DebugPlain(THUNDERFURY) .. " - boss Lucifron, zone Molten Core - All Passed (finished)")
  and has(out, "Pass: Ann/MAGE | ?: ?/ROGUE ?"),
  "an All Passed Drop prints so; secret names, Picks and Rolls print as \"?\"")
check(has(out, "Drops you may roll on = none"), "/ng debug before any roll says there is no Drop the player may roll on")
check(has(out, "History = 2 Drops stored (last: 663:2:19019 " .. OmnyForever.DebugPlain(THUNDERFURY) .. ", zone Molten Core, Omny Bonk)"),
  "/ng debug counts the stored Drops and names the last one")

fireEvent("START_LOOT_ROLL", 41, 60000)
fireEvent("LOOT_HISTORY_UPDATE_DROP", 672, 1)
fireEvent("LOOT_HISTORY_UPDATE_DROP", SECRET, 1)
out = ng("debug")
check(has(out, "Drops you may roll on = 1") and has(out, "rollID 41: " .. OmnyForever.DebugPlain(THUNDERFURY) .. ", 45 s left"),
  "a Drop the player may roll on shows with its item and the time left to pick")
check(has(out, "LOOT_HISTORY_UPDATE_DROP = registered, seen 2x (last: ?, 1)")
  and has(out, "START_LOOT_ROLL = registered, seen 1x (last: 41, 60000)"),
  "/ng debug counts the events seen and their last arguments, a secret one as \"?\"")
fireEvent("CANCEL_LOOT_ROLL", 41)
check(has(ng("debug"), "Drops you may roll on = none"), "a cancelled roll takes the Drop off that list")

-- A client without the loot history, the Enum or issecretvalue: nothing errors.
local saved = { C_LootHistory, Enum, issecretvalue, GetLootRollItemLink }
_G.C_LootHistory, _G.Enum, _G.issecretvalue, _G.GetLootRollItemLink = nil, nil, nil, nil
fireEvent("START_LOOT_ROLL", 42, 60000)
out = ng("debug")
check(has(out, "C_LootHistory.GetAllEncounterInfos = MISSING") and has(out, "Drops = none")
  and has(out, "Enum.EncounterLootDropRollState = MISSING") and has(out, "Encounter fields = none")
  and has(out, "rollID 42: nil, 0 s left"),
  "without the loot history /ng debug says what is missing instead of erroring")
_G.C_LootHistory, _G.Enum, _G.issecretvalue, _G.GetLootRollItemLink = saved[1], saved[2], saved[3], saved[4]

-- C_LootHistory functions that error (e.g. called with a bad encounter): guarded.
local savedDrops = C_LootHistory.GetSortedDropsForEncounter
C_LootHistory.GetSortedDropsForEncounter = function() error("bad encounter") end
check(has(ng("debug"), "Drops = none"), "a loot history call that errors reads as no drops")
C_LootHistory.GetSortedDropsForEncounter = savedDrops

check(has(ng("nonsense"), "/ng debug"), "/ng with an unknown argument prints the usage")
local PREFIX = "|cffffd24aNeedyGreedy|r: "
check(ng("nonsense")[1]:sub(1, #PREFIX) == PREFIX, "chat lines carry NeedyGreedy's gold prefix (Core Printer)")

-- Board ---------------------------------------------------------------------------

local SULFURAS = "|cffff8000|Hitem:17182::::::::60:::::|h[Sulfuras, Hand of Ragnaros]|h|r"
local PANTS = "|cffa335ee|Hitem:16922::::::::60:::::|h[Leggings of Transcendence]|h|r"
local HELM = "|cffa335ee|Hitem:16921::::::::60:::::|h[Halo of Transcendence]|h|r"
local STAR = "UI-RaidTargetingIcon_1"

-- The Board after the debug checks above: closed, nothing running, a new boss.
fireEvent("CANCEL_ALL_LOOT_ROLLS")
if boardShown() then NeedyGreedyBoard.close:Click() end
ENCOUNTERS = { { encounterID = 700, encounterName = "Ragnaros" } }
DROPS = { [700] = {} }
ROLLS = {}
fireEvent("LOOT_HISTORY_FULL_UPDATE")

-- Lets the Board's OnUpdate run (it checks the mouse and the close delay).
local function at(t)
  clock = t
  NeedyGreedyBoard.scripts.OnUpdate(NeedyGreedyBoard, 1)
end
local function boardTexts() return visibleTexts(NeedyGreedyBoard) end
local function boardHas(text) return has(boardTexts(), text) end
-- The Pick labels on the Board, top to bottom.
local function pickLabels()
  local labels = {}
  for _, t in ipairs(boardTexts()) do
    if t == "Need" or t == "Greed" or t == "Pass" or t == "Waiting" or t == "?" then labels[#labels + 1] = t end
  end
  return table.concat(labels, " ")
end
-- The art next to each visible Pick label on the Board: label -> atlas or file.
local function pickIcons()
  local icons, art = {}, nil
  for _, w in ipairs(widgets) do
    if w:IsVisible() and isInside(w, NeedyGreedyBoard) then
      local look = w.kind == "Texture" and (w.atlas or w.texture)
      if type(look) == "string" and (look:find("GroupLoot", 1, true) or look:find("lootroll", 1, true)
        or look:find("ReadyCheck", 1, true)) then
        art = look
      elseif w.kind == "FontString" and art and (w.text == "Need" or w.text == "Greed" or w.text == "Pass"
        or w.text == "Waiting") then
        icons[w.text], art = art, nil
      end
    end
  end
  return icons
end
-- The rows of the players who rolled on the Board, top to bottom: name, Roll
-- text and the Roll column's x (every Roll of a card shares one column).
local function rolledRows()
  local rows = {}
  for i, w in ipairs(widgets) do
    if w.kind == "FontString" and type(w.text) == "string" and w.text:match("^|cffffffff%d")
      and w:IsVisible() and isInside(w, NeedyGreedyBoard) then
      local _, x = w:GetPoint(1)
      rows[#rows + 1] = { name = widgets[i - 1].text, roll = w.text, x = x }
    end
  end
  return rows
end
local function update(encounterID, listID)
  fireEvent("LOOT_HISTORY_UPDATE_DROP", encounterID, listID)
end

-- A whole Drop: Sulfuras drops, the player may roll on it.
clock = 2000
local sulfuras = { lootListID = 1, itemHyperlink = SULFURAS, allPassed = false, rollInfos = {
  roller("Bonk", "WARRIOR", S.NoRoll), roller("Ann", "MAGE", S.NoRoll), roller("Cid", "ROGUE", S.NoRoll),
  roller("Omny Bonk", "PALADIN", S.NoRoll) } }
DROPS[700] = { sulfuras }
update(700, 1)
check(not boardShown(), "a Drop shows up in the loot history: no Board before the game lets the player roll on it")
ROLLS[50] = { link = SULFURAS, ms = 60000 }
fireEvent("START_LOOT_ROLL", 50, 60000)
check(boardShown(), "the player may roll on a new Drop: the Board opens by itself")
check(boardHas("|cffff8000Sulfuras, Hand of Ragnaros|r") and boardHas("60 s") and pickLabels() == "Waiting"
  and boardHas("|cffc69b6dBonk|r"),
  "its card: the item's name in quality colour, the time left, everyone Waiting in class colour")
local card
for _, w in ipairs(widgets) do if w.texture == "icon:17182" then card = w end end
check(card and card:IsVisible(), "the card shows the item's icon")
local itemButton
for _, w in ipairs(widgets) do
  if w.scripts.OnEnter and w.link == SULFURAS then itemButton = w end
end
itemButton.scripts.OnEnter(itemButton)
check(GameTooltip.owner == itemButton and GameTooltip.link == SULFURAS and GameTooltip.shown,
  "hovering the item shows its item tooltip")
itemButton.scripts.OnLeave(itemButton)

clock = 2005
sulfuras.rollInfos[1] = roller("Bonk", "WARRIOR", S.NeedMainSpec, 87)
update(700, 1)
local rows = rolledRows()
check(pickLabels() == "Need Waiting" and #rows == 1 and rows[1].name == "|cffc69b6dBonk|r"
  and rows[1].roll == "|cffffffff87|r",
  "a Pick comes in: the card updates, the player on a row of their own with the Roll in white")
clock = 2010
sulfuras.rollInfos[2] = roller("Ann", "MAGE", S.Greed, 99)
sulfuras.rollInfos[3] = roller("Cid", "ROGUE", S.Pass)
sulfuras.rollInfos[4] = roller("Omny Bonk", "PALADIN", S.NeedOffSpec, 91)
ROLLS[50] = nil
fireEvent("CANCEL_LOOT_ROLL", 50)
update(700, 1)
rows = rolledRows()
check(pickLabels() == "Need Greed Pass" and #rows == 3
  and rows[1].name == "|cfff48cbaOmny Bonk|r" and rows[1].roll == "|cffffffff91|r"
  and rows[2].name == "|cffc69b6dBonk|r" and rows[2].roll == "|cffffffff87|r"
  and rows[3].name == "|cff3fc7ebAnn|r" and rows[3].roll == "|cffffffff99|r"
  and boardHas("|cfffff468Cid|r"),
  "groups in the order Need, Greed, Pass; within one the highest Roll first, one row per player who rolled")
check(rows[1].x == rows[2].x and rows[2].x == rows[3].x, "all Rolls of a card stand in one column")
local icons = pickIcons()
check(icons["Need"] == "lootroll-toast-icon-need-up" and icons["Greed"] == "Interface\\Buttons\\UI-GroupLoot-Coin-Up"
  and icons["Pass"] == "Interface\\Buttons\\UI-GroupLoot-Pass-Up",
  "each Pick line shows its roll-button art (the atlas where the client has it, else the classic file)")
check(boardShown() and boardHas("50 s"), "after the player picked the Board stays open with the time left")
clock = 2020
sulfuras.winner = roller("Omny Bonk", "PALADIN", S.NeedOffSpec, 91, true)
sulfuras.rollInfos[4].isWinner = true
update(700, 1)
check(boardHas(STAR) and rolledRows()[1].roll:find("|cffffffff91|r |T", 1, true) == 1 and not boardHas("40 s"),
  "the Winner: starred on the card instead of the time left")
-- Every text on the Board holding `text`: how many, and the first one's y.
local function boardCount(text)
  local n, y = 0, nil
  for _, w in ipairs(widgets) do
    if w.kind == "FontString" and type(w.text) == "string" and w.text:find(text, 1, true) and w:IsVisible()
      and isInside(w, NeedyGreedyBoard) then
      n = n + 1
      y = y or select(3, w:GetPoint(1))
    end
  end
  return n, y
end
check(boardCount("Omny Bonk|r") == 1 and boardCount(STAR) == 1, "the Winner's name and star stand on the card once, in the Picks")
sulfuras.rollInfos[4].roll = nil
update(700, 1)
local _, omnyY = boardCount("Omny Bonk|r")
local _, bonkY = boardCount("|cffc69b6dBonk|r")
check(omnyY > bonkY and boardCount(STAR) == 1, "a Winner without a Roll stands above the players who rolled, starred")
sulfuras.rollInfos[4] = nil
update(700, 1)
check(boardCount(STAR .. ":0|t |cfff48cbaOmny Bonk|r") == 1, "a Winner missing among the players is named top right")
sulfuras.rollInfos[4] = roller("Omny Bonk", "PALADIN", S.NeedOffSpec, 91, true)
update(700, 1)
at(2029)
check(boardShown(), "the Board stays open after the last Winner")
at(2030)
check(not boardShown(), "and closes by itself 10 s after it")

-- Hover: two Drops, one All Passed; the mouse holds the Board open.
clock = 3000
local pants = { lootListID = 2, itemHyperlink = PANTS, allPassed = false,
  rollInfos = { roller("Ann", "MAGE", S.NoRoll), roller("Dee", "PRIEST", S.NoRoll) } }
local helm = { lootListID = 3, itemHyperlink = HELM, allPassed = false,
  rollInfos = { roller("Ann", "MAGE", S.NoRoll), roller("Dee", "PRIEST", S.NoRoll) } }
DROPS[700] = { sulfuras, pants, helm }
ROLLS[51] = { link = PANTS, ms = 60000 }
fireEvent("START_LOOT_ROLL", 51, 60000)
check(boardShown() and not boardHas("Sulfuras"), "the next Drop the player may roll on opens the Board, without the Drop that ended before")
pants.rollInfos = { roller("Ann", "MAGE", S.Pass), roller("Dee", "PRIEST", S.Pass) }
pants.allPassed = true
update(700, 2)
check(boardHas("All Passed") and boardShown(), "a Drop everyone passed on says All Passed; the other one still runs")
helm.rollInfos = { roller("Ann", "MAGE", S.Greed, 40, true), roller("Dee", "PRIEST", S.Pass) }
helm.winner = roller("Ann", "MAGE", S.Greed, 40, true)
clock = 3010
update(700, 3)
NeedyGreedyBoard.mouseOver = true
at(3011)
at(3060)
check(boardShown(), "the mouse on the Board holds it open past the delay")
NeedyGreedyBoard.mouseOver = false
at(3070)
at(3079.5)
check(boardShown(), "leaving it starts the delay again")
at(3080)
check(not boardShown(), "and it closes the delay after the mouse left")

-- A Drop the player may not roll on never opens the Board.
clock = 4000
local ring = { lootListID = 4, itemHyperlink = HELM, allPassed = false,
  rollInfos = { roller("Ann", "MAGE", S.NoRoll) } }
DROPS[700] = { sulfuras, pants, helm, ring }
update(700, 4)
ring.rollInfos = { roller("Ann", "MAGE", S.Greed, 3, true) }
ring.winner = roller("Ann", "MAGE", S.Greed, 3, true)
update(700, 4)
check(not boardShown(), "a Drop the player may not roll on does not open the Board")
check(storedCount("700:4:16921") == 1 and stored("700:4:16921").winner.name == "Ann",
  "but it is stored in the History")
check(storedCount("700:1:17182") == 1 and storedCount("700:2:16922") == 1 and stored("700:2:16922").allPassed
  and storedCount("700:3:16921") == 1 and storedCount() == 6,
  "every Drop that finished on the Board is stored once, however many updates it got")

-- The X closes at once until the next new Drop the player may roll on.
clock = 5000
local boots = { lootListID = 5, itemHyperlink = PANTS, allPassed = false, rollInfos = { roller("Ann", "MAGE", S.NoRoll) } }
DROPS[700] = { sulfuras, pants, helm, ring, boots }
ROLLS[52] = { link = PANTS, ms = 60000 }
fireEvent("START_LOOT_ROLL", 52, 60000)
check(boardShown() and NeedyGreedyBoard.points[1][1] == "RIGHT" and NeedyGreedyBoard.points[1][2] == UIParent,
  "the Board starts on the right side of the screen, vertically centred")
NeedyGreedyBoard.close:Click()
check(not boardShown(), "the X closes the Board at once, while the Drop still runs")
boots.rollInfos = { roller("Ann", "MAGE", S.Greed, 30) }
update(700, 5)
check(not boardShown(), "further Picks keep it closed")

-- Position: dragged by the title bar, kept in NeedyGreedyDB.
local title
for _, w in ipairs(widgets) do if w.scripts.OnDragStop and isInside(w, NeedyGreedyBoard) then title = w end end
NeedyGreedyBoard.points = { { "TOPLEFT", UIParent, "TOPLEFT", 120, -200 } }
title.scripts.OnDragStop(title)
check(NeedyGreedyDB.board and NeedyGreedyDB.board.point == "TOPLEFT" and NeedyGreedyDB.board.x == 120
  and NeedyGreedyDB.board.y == -200, "dragging the title bar saves the position in NeedyGreedyDB")
NeedyGreedyDB.board = { point = "LEFT", relPoint = "LEFT", x = 30, y = 40 } -- as loaded after a reload
local many = {}
for i = 1, 12 do
  many[i] = { lootListID = 10 + i, itemHyperlink = HELM, allPassed = false,
    rollInfos = { roller("Ann", "MAGE", S.NoRoll), roller("Dee", "PRIEST", S.Greed, i) } }
end
DROPS[700] = many
ROLLS[53] = { link = HELM, ms = 60000 }
fireEvent("START_LOOT_ROLL", 53, 60000)
local p = NeedyGreedyBoard.points[1]
check(boardShown() and p[1] == "LEFT" and p[2] == UIParent and p[3] == "LEFT" and p[4] == 30 and p[5] == 40,
  "the next new Drop opens the Board again, at the saved position")

-- Many Drops: the Board grows to 60 % of the screen, then scrolls.
check(math.abs(NeedyGreedyBoard:GetHeight() - 768 * 0.6) < 0.01, "12 Drops: the Board is 60 % of the screen high")
local scroller
for _, w in ipairs(widgets) do if w.scripts.OnMouseWheel and isInside(w, NeedyGreedyBoard) then scroller = w end end
scroller.scripts.OnMouseWheel(scroller, -1)
check(scroller:GetVerticalScroll() > 0, "the mouse wheel scrolls it")
for _ = 1, 50 do scroller.scripts.OnMouseWheel(scroller, -1) end
local bottom = scroller:GetVerticalScroll()
scroller.scripts.OnMouseWheel(scroller, -1)
check(scroller:GetVerticalScroll() == bottom, "not past the last card")
for _ = 1, 51 do scroller.scripts.OnMouseWheel(scroller, 1) end
check(scroller:GetVerticalScroll() == 0, "nor above the first")

-- Secret values on a card: "?" instead of an error.
local secretDrop = { lootListID = 30, itemHyperlink = SECRET, allPassed = false,
  rollInfos = { roller(SECRET, SECRET, SECRET, SECRET) } }
DROPS[700] = { secretDrop }
update(700, 30)
check(boardShown() and table.concat(boardTexts(), "|"):find("|?|?|?|", 1, true) and boardHas("|cffffffff?|r"),
  "a Drop with secret values shows \"?\" for its item, the Pick, the name and the Roll")

-- Item name colours: the newer "|cnIQ4:" quality tag is kept; a link without a
-- colour takes the colour of the item's quality.
C_Item.GetItemQualityByID = function(itemID) if itemID == 2 then return 3 end end
_G.ITEM_QUALITY_COLORS = { [3] = { hex = "|cff0070dd", r = 0, g = 0.44, b = 0.87 } }
DROPS[700] = {
  { lootListID = 31, itemHyperlink = "|cnIQ4:|Hitem:1::::::::60:::::|h[Epic Thing]|h|r", allPassed = false, rollInfos = {} },
  { lootListID = 32, itemHyperlink = "|Hitem:2::::::::60:::::|h[Plain Thing]|h", allPassed = false, rollInfos = {} },
}
update(700, 31)
update(700, 32)
check(boardHas("|cnIQ4:Epic Thing|r") and boardHas("|cff0070ddPlain Thing|r"),
  "item names keep their quality colour, also with the newer link format or none in the link")
DROPS[700] = { secretDrop }
update(700, 30)

-- A client with item icons only as the global GetItemIcon.
local savedItem = C_Item
_G.C_Item, _G.GetItemIcon = nil, function(itemID) return "global:" .. itemID end
secretDrop.itemHyperlink = PANTS
update(700, 30)
local globalIcon = false
for _, w in ipairs(widgets) do if w.texture == "global:16922" and w:IsVisible() then globalIcon = true end end
check(globalIcon, "without C_Item the card takes the item's icon from GetItemIcon")
_G.C_Item, _G.GetItemIcon = savedItem, nil

-- History across a /reload ----------------------------------------------------------

-- /reload: NeedyGreedyDB comes back as saved, the AddOns load again.
local function copy(v)
  if type(v) ~= "table" then return v end
  local t = {}
  for k, x in pairs(v) do t[k] = copy(x) end
  return t
end
local function reload(isInitialLogin)
  for _, w in ipairs(widgets) do w.events = {} end -- the old UI is gone
  NeedyGreedyDB = copy(NeedyGreedyDB)
  login(isInitialLogin == true)
end

instance, zoneText = "Molten Core", "Molten Core"
local before = storedCount()
ENCOUNTERS = { { encounterID = 800, encounterName = "Majordomo Executus" } }
local cloak = { lootListID = 1, itemHyperlink = SULFURAS, allPassed = false,
  winner = roller("Dee", "PRIEST", S.Greed, 70, true), rollInfos = { roller("Dee", "PRIEST", S.Greed, 70, true) } }
local helm2 = { lootListID = 2, itemHyperlink = HELM, allPassed = false, rollInfos = { roller("Dee", "PRIEST", S.NoRoll) } }
DROPS = { [800] = { cloak, helm2 } }
update(800, 1)
update(800, 1)
update(800, 2)
check(storedCount() == before + 1 and storedCount("800:1:17182") == 1, "repeated updates store a Drop only once")
-- The helm's Drop finishes during the reload, and the player is in Orgrimmar afterwards.
helm2.rollInfos = { roller("Dee", "PRIEST", S.Pass) }
helm2.allPassed = true
instance, zoneText = nil, "Orgrimmar"
wallClock = wallClock + 60
reload()
check(storedCount() == before + 2 and storedCount("800:1:17182") == 1 and storedCount("800:2:16921") == 1,
  "after a /reload the History is still there and the Drop that finished during it is added, nothing twice")
check(stored("800:2:16921").zone == "Molten Core" and stored("800:2:16921").time == wallClock,
  "the Drop caught up after the reload keeps its boss kill's zone, and the time it was stored at")
reload()
check(storedCount() == before + 2, "another /reload adds nothing")

-- The next week (the player in Orgrimmar): a fresh login with an empty loot history, the same boss drops the same item first.
ENCOUNTERS, DROPS = {}, {}
wallClock = wallClock + 7 * 86400
reload(true)
ENCOUNTERS = { { encounterID = 800, encounterName = "Majordomo Executus" } }
DROPS = { [800] = { cloak } }
update(800, 1)
check(storedCount("800:1:17182") == 2, "after a fresh login the same Drop key from a new kill is a new Drop")

-- Module Tab ----------------------------------------------------------------------

ng("")
hub = OmnyForeverHub
local function tabTexts() return visibleTexts(OmnyForeverHub) end
local function tabHas(text) return has(tabTexts(), text) end
-- The close delay the tab shows (the text between - and +).
local function delayShown()
  local texts = tabTexts()
  for i, t in ipairs(texts) do if t == "-" then return texts[i + 1] end end
end
-- The visible button of the Hub labelled text.
local function button(text)
  for _, w in ipairs(widgets) do
    if w.kind == "Button" and w.label and w.label.text == text and w:IsVisible() and isInside(w, OmnyForeverHub) then
      return w
    end
  end
end
-- The History's header lines on the tab (they hold " · "), top first.
local function headers()
  local list = {}
  for _, t in ipairs(tabTexts()) do if t:find(" · ", 1, true) then list[#list + 1] = t end end
  return list
end
local function historyList()
  for _, w in ipairs(widgets) do
    if w.kind == "ScrollFrame" and w.scripts.OnMouseWheel and isInside(w, OmnyForeverHub) then return w end
  end
end
local function wheel(delta, times)
  local list = historyList()
  for _ = 1, times or 1 do list.scripts.OnMouseWheel(list, delta) end
end

local majordomo = "Majordomo Executus · Orgrimmar · " .. os.date("%d.%m. %H:%M", wallClock) .. " · Omny Bonk"
check(headers()[1] == majordomo and tabHas("|cffff8000Sulfuras, Hand of Ragnaros|r"),
  "the History in the tab: the newest boss kill first, its header \"Boss · Zone · date time · character\", its Drops as cards")
check(tabHas(storedCount() .. " Drops  -  scroll for more") and not tabHas("No Drops yet"),
  "the tab counts the stored Drops and says the list scrolls")
local cardWidths = {}
for _, w in ipairs(widgets) do
  if w.look and w.width and w:IsVisible() and isInside(w, OmnyForeverHub) then cardWidths[w.width] = true end
end
check(cardWidths[806] and next(cardWidths, next(cardWidths)) == nil, "the History's cards are as wide as the list (806)")
local function dragBar(parent, afterDrag)
  local bar
  for _, w in ipairs(widgets) do
    if w.parent == parent and w.thumb and w.scripts.OnMouseDown and w:IsVisible() then bar = w end
  end
  check(bar ~= nil, "overflowing list has a draggable scrollbar")
  local saved, y = GetCursorPosition, 800
  bar.GetTop = function() return 400 end
  bar.GetEffectiveScale = function() return 2 end
  _G.GetCursorPosition = function() return 0, y end
  bar.scripts.OnMouseDown(bar, "LeftButton")
  y = 0
  bar.scripts.OnUpdate(bar)
  afterDrag()
  y = 800
  bar.scripts.OnUpdate(bar)
  bar.scripts.OnMouseUp(bar)
  check(not bar.scripts.OnUpdate, "release ends scrollbar tracking")
  _G.GetCursorPosition = saved
end
dragBar(historyList().parent, function() check(headers()[1] ~= majordomo, "drag moves the History") end)
local top = table.concat(tabTexts(), "|")
wheel(1)
check(table.concat(tabTexts(), "|") == top, "the mouse wheel does not scroll above the newest kill")
wheel(-1, 60)
local bottomTexts = table.concat(tabTexts(), "|")
wheel(-1)
check(table.concat(tabTexts(), "|") == bottomTexts, "nor past the oldest one")
local seenHeaders = table.concat(headers(), "|")
check(seenHeaders:find("Lucifron · Molten Core", 1, true) and tabHas("|cfffff468?|r"),
  "scrolled down: the oldest kills; a name the game hid shows as \"?\"")
wheel(1, 60)
check(headers()[1] == majordomo, "and back up to the newest kill")

-- The History search: live, by item name, item ID or player; x clears it.
local function searchBox()
  for _, w in ipairs(widgets) do
    if w.kind == "EditBox" and w:IsVisible() and isInside(w, OmnyForeverHub) then return w end
  end
end
local function typeSearch(text)
  local box = searchBox()
  box:SetText(text)
  box.scripts.OnTextChanged(box, true)
end
local function cardsShown()
  local n = 0
  for _, w in ipairs(widgets) do
    if w.look and w.width and w:IsVisible() and isInside(w, historyList()) then n = n + 1 end
  end
  return n
end
local total, sulfurasCount, annCount = storedCount(), 0, 0
for _, d in ipairs(NeedyGreedyDB.history) do
  if d.itemID == 17182 then sulfurasCount = sulfurasCount + 1 end
  for _, p in ipairs(d.players) do
    if p.name and p.name:lower():find("ann", 1, true) then annCount = annCount + 1; break end
  end
end
check(searchBox() and tabHas("Search item or item ID") and sulfurasCount > 1 and sulfurasCount < total,
  "the History has a search box")
typeSearch("sulfuras")
check(tabHas(sulfurasCount .. " of " .. total .. " Drops") and cardsShown() == sulfurasCount and headers()[1] == majordomo
  and not tabHas("Search item or item ID") and button("x"),
  "typing searches at once: the Drops of that item, under their kills' headers, counted of all stored")
typeSearch("17182")
check(tabHas(sulfurasCount .. " of " .. total .. " Drops") and cardsShown() == sulfurasCount, "an item ID finds the same Drops")
do
  local cleared = false
  _G.GetCursorInfo = function() return "spell", 16922 end
  _G.ClearCursor = function() cleared = true end
  searchBox().scripts.OnReceiveDrag(searchBox())
  check(not cleared and searchBox().text == "17182", "dragging a spell leaves the search alone")
  _G.GetCursorInfo = function() return "item", 16922 end
  searchBox().scripts.OnReceiveDrag(searchBox())
  check(cleared and searchBox().text == "16922" and cardsShown() > 0, "an item dropped on the search filters by ID")
  _G.GetCursorInfo, _G.ClearCursor = nil, nil
end
typeSearch("Ann")
check(tabHas("No Drops match \"Ann\".") and cardsShown() == 0 and #headers() == 0 and tabHas("0 of " .. total .. " Drops"),
  "a player's name finds nothing while Players is off")
button("Players"):Click()
check(NeedyGreedyDB.searchPlayers == true and annCount > 0 and tabHas(annCount .. " of " .. total .. " Drops")
  and not tabHas("No Drops match \"Ann\"."), "with Players on, the Drops Ann was in")
local viewBefore = NeedyGreedyDB.view
button("Stats"):Click()
button("History"):Click()
check(searchBox().text == "Ann" and tabHas(annCount .. " of " .. total .. " Drops"), "the search stays across the views")
NeedyGreedyDB.view = viewBefore -- as before the two clicks (the Board look below checks it is not touched)
button("Players"):Click()
check(NeedyGreedyDB.searchPlayers == nil, "Players off again (not stored when off)")
button("x"):Click()
check(searchBox().text == "" and tabHas(total .. " Drops  -  scroll for more") and headers()[1] == majordomo
  and tabHas("Search item or item ID") and not button("x"), "x clears the search: the whole History again")

-- The Hub's page resized (the Hub calls page.OmnyResize(w, h), set by Tab.Build):
-- the History list fills the new size and shows more; never below 838x489.
local tabPage = historyList().parent.parent
local fewer = cardsShown()
check(type(tabPage.OmnyResize) == "function", "Tab.Build gives the page its OmnyResize")
local searchKills = ngNs.History.SearchKills
ngNs.History.SearchKills = function() error("resize searched History again") end
local fillCard = ngNs.Card.Fill
ngNs.Card.Fill = function() error("unchanged wrapping should reuse card content") end
tabPage.OmnyResize(839, 489)
ngNs.Card.Fill = fillCard
tabPage.OmnyResize(1200, 789)
local wideCards = {}
for _, w in ipairs(widgets) do
  if w.look and w.width and w:IsVisible() and isInside(w, historyList()) then wideCards[w.width] = true end
end
check(historyList().sizeW == 1168 and historyList().sizeH == 707 and cardsShown() > fewer and wideCards[1168]
  and next(wideCards, next(wideCards)) == nil, "a bigger page: the list 1168x707, its cards 1168 wide, more of them")
tabPage.OmnyResize(400, 300)
ngNs.History.SearchKills = searchKills
check(historyList().sizeW == 806 and historyList().sizeH == 407 and cardsShown() == fewer,
  "never smaller than the 838x489 page: back to 806x407")

-- The close delay: -/+ (Shift: 5), 0 to 60, saved per account, read by the Board at once.
check(tabHas("Close the Board") and tabHas("s after the last Winner") and delayShown() == "10", "the close delay shows 10 s by default")
for _ = 1, 7 do button("-"):Click() end
check(NeedyGreedyDB.closeDelay == 3 and delayShown() == "3", "- lowers it a second at a time")
shift = true
button("+"):Click()
shift = false
check(NeedyGreedyDB.closeDelay == 8, "Shift-click on + raises it by 5")
for _ = 1, 20 do button("-"):Click() end
check(NeedyGreedyDB.closeDelay == 0, "not below 0")
for _ = 1, 70 do button("+"):Click() end
check(NeedyGreedyDB.closeDelay == 60, "not above 60")
shift = true
for _ = 1, 11 do button("-"):Click() end
shift = false
for _ = 1, 2 do button("-"):Click() end
check(NeedyGreedyDB.closeDelay == 3 and delayShown() == "3", "set to 3 s")

-- A real Drop with the delay at 3 s; the open tab lists it once it is finished.
clock = 9000
local GOLEMAGG = "|cffa335ee|Hitem:17203::::::::60:::::|h[Sulfuron Ingot]|h|r"
ENCOUNTERS = { { encounterID = 900, encounterName = "Golemagg the Incinerator", startTime = 8990 } }
local ingot = { lootListID = 1, itemHyperlink = GOLEMAGG, allPassed = false, rollInfos = { roller("Ann", "MAGE", S.NoRoll) } }
DROPS = { [900] = { ingot } }
ROLLS = { [60] = { link = GOLEMAGG, ms = 60000 } }
fireEvent("START_LOOT_ROLL", 60, 60000)
check(boardShown(), "a new Drop opens the Board")
ingot.rollInfos = { roller("Ann", "MAGE", S.Greed, 55, true) }
ingot.winner = roller("Ann", "MAGE", S.Greed, 55, true)
ROLLS = {}
fireEvent("CANCEL_LOOT_ROLL", 60)
update(900, 1)
at(9002.9)
check(boardShown(), "with the delay at 3 s the Board is still open 2.9 s after the Winner")
at(9003)
check(not boardShown(), "and closes 3 s after it")
check(headers()[1]:find("^Golemagg the Incinerator · ") ~= nil and tabHas("|cffa335eeSulfuron Ingot|r"),
  "the open tab lists the new Drop at the top by itself")

-- Preview: sample Drops solo; a real Drop replaces them.
button("Preview"):Click()
check(boardShown() and boardHas("Leggings of Transcendence") and boardHas("42 s") and pickLabels():find("Waiting", 1, true)
  and boardHas("Bindings of the Windseeker") and boardHas(STAR) and boardHas("All Passed"),
  "Preview opens the Board with samples: one running with Picks and Waiting, one with a Winner, one All Passed")
at(9100)
check(boardShown() and boardHas("Arcanist Belt"), "the Preview stays open past the close delay")
check(button("End preview") and not button("Preview"), "while the samples show, the button says End preview")
button("End preview"):Click()
check(not boardShown() and button("Preview"), "a second click ends the samples and closes the Board")
button("Preview"):Click()
check(boardShown() and boardHas("Arcanist Belt") and button("End preview"), "a third click shows them again")
local zg = { lootListID = 2, itemHyperlink = HELM, allPassed = false, rollInfos = { roller("Ann", "MAGE", S.NoRoll) } }
DROPS[900] = { ingot, zg }
ROLLS = { [61] = { link = HELM, ms = 60000 } }
fireEvent("START_LOOT_ROLL", 61, 60000)
check(boardShown() and boardHas("Halo of Transcendence") and not boardHas("Arcanist Belt")
  and not boardHas("Leggings of Transcendence"), "a real Drop replaces the samples")
check(button("Preview") and not button("End preview"), "the button says Preview again once a real Drop replaced the samples")
button("Preview"):Click()
button("Preview"):Click()
check(boardShown() and boardHas("Halo of Transcendence") and not boardHas("Arcanist Belt"),
  "Preview clicks during a live roll keep the real Drop on the Board, no samples, never hidden")
NeedyGreedyBoard.close:Click()
ROLLS = {}
fireEvent("CANCEL_ALL_LOOT_ROLLS")

-- The close delay survives a /reload.
reload()
ng("")
check(NeedyGreedyDB.closeDelay == 3 and delayShown() == "3", "the close delay survives a /reload")

-- The Board look: its Preview opens the Board, every change shows at once.
-- The "+" or "-" of the stepper whose value says `text`.
local function stepOf(text, sign)
  local value
  for _, w in ipairs(widgets) do
    if w.kind == "FontString" and w.text == text and w:IsVisible() and isInside(w, OmnyForeverHub) then value = w end
  end
  if not value then return nil end
  if sign == "-" then return value.points[1][2] end
  for _, w in ipairs(widgets) do
    if w.kind == "Button" and w:IsVisible() and w.points and w.points[1] and w.points[1][2] == value then return w end
  end
end
-- The cards on the Board.
local function boardCards()
  local list = {}
  for _, w in ipairs(widgets) do
    if w.look and w.width and w:IsVisible() and isInside(w, NeedyGreedyBoard) then list[#list + 1] = w end
  end
  return list
end
-- The sub-tab `view` of the switch is the chosen one (its line shows).
local function chosen(view) return button(view).mark:IsShown() end
local function lookShown() return tabHas("How the Board looks, for the whole account.") end
check(not boardShown() and not lookShown() and chosen("History"), "the Board is closed before the Board look, the History is shown")
button("Board look"):Click()
check(lookShown() and chosen("Board look") and not chosen("History") and not boardShown(),
  "the Board look sub-tab shows its view; the Board opens only by Preview")
button("Preview"):Click()
check(boardShown() and #boardCards() > 0 and boardHas("Halo of Transcendence") and not boardHas("Arcanist Belt"),
  "its Preview opens the Board (a real Drop still runs, so it shows that, no samples)")
check(not button("Back") and tabHas("Close the Board") and button("Preview") and button("Clear History")
  and NeedyGreedyDB.view == nil, "no Back button: the top row and the switch stay, the stored view is untouched")
check(tabHas("100%") and tabHas("97%") and tabHas("300 px") and tabHas("60%") and not button("Compact cards").on,
  "the view shows today's look: 100%, 97%, 300 px, 60%, full cards")
check(NeedyGreedyBoard.sizeW == 300 and NeedyGreedyBoard.scale == 1 and boardCards()[1].width == 284,
  "the Board: 300 px, 100%, its cards 284 px")
stepOf("300 px", "+"):Click()
check(NeedyGreedyDB.look.width == 310 and NeedyGreedyBoard.sizeW == 310 and boardCards()[1].width == 294
  and tabHas("310 px"), "Width +: saved, the open Board and its cards follow at once")
stepOf("100%", "+"):Click()
check(NeedyGreedyDB.look.scale == 1.05 and NeedyGreedyBoard.scale == 1.05, "Scale +: 105%, applied")
stepOf("97%", "-"):Click()
check(NeedyGreedyDB.look.opacity == 0.95 and NeedyGreedyBoard.bg.color[4] == 0.95 and boardCards()[1].bg.color[4] == 0.95,
  "Background -: 95%, the Board and its cards")
for _ = 1, 8 do stepOf((math.floor((NeedyGreedyDB.look.maxHeight or 0.6) * 100 + 0.5) .. "%"), "-"):Click() end
check(NeedyGreedyDB.look.maxHeight == 0.3 and NeedyGreedyBoard:GetHeight() <= 768 * 0.3 / 1.05 + 0.01,
  "Max height down to 30% (no lower): the Board scrolls past it (in its own scale)")
check(tabHas("High") and NeedyGreedyBoard.strata == "HIGH", "the Board stands in the High strata at first")
stepOf("High", "+"):Click()
check(NeedyGreedyDB.look.strata == "DIALOG" and NeedyGreedyBoard.strata == "DIALOG" and tabHas("Dialog"),
  "Strata +: Dialog, saved, the open Board moves there at once")
button("Compact cards"):Click()
check(NeedyGreedyDB.look.compact == true and boardCards()[1].look.icon == 18 and #boardCards() > 0,
  "Compact cards: the Board's cards are made anew, compact")
button("Reset look"):Click()
check(next(NeedyGreedyDB.look) == nil and NeedyGreedyBoard.sizeW == 300 and NeedyGreedyBoard.scale == 1
  and boardCards()[1].width == 284 and boardCards()[1].look.icon == 28 and tabHas("300 px")
  and not button("Compact cards").on and NeedyGreedyBoard.strata == "HIGH" and tabHas("High"),
  "Reset look: today's look again, on the open Board")
button("Stats"):Click()
check(not lookShown() and chosen("Stats") and NeedyGreedyDB.view == "Stats" and boardShown(),
  "the Stats sub-tab: the Stats, the Board stays open")
button("Board look"):Click()
button("History"):Click()
check(not lookShown() and chosen("History") and NeedyGreedyDB.view == "History", "the History sub-tab: the History again")
NeedyGreedyBoard.close:Click()
ng("look")
check(lookShown() and chosen("Board look") and not boardShown(), "/ng look opens the Board look, not the Board")
OmnyForeverHub:Hide()
ng("")
check(not lookShown() and chosen("History") and not boardShown(),
  "/ng with the Hub closed on the Board look opens the History, and not the Board")
ng("look")
ng("")
check(not lookShown() and chosen("History"), "/ng opens the History again")
NeedyGreedyBoard.close:Click()
check(has(ng("debug"), "Board look: scale 1.00, background 0.97, width 300, max height 0.60, compact false, strata HIGH"),
  "/ng debug: the Board look")

-- Clear History: asks first.
local count = storedCount()
button("Clear History"):Click()
check(tabHas("Clear the whole History?") and button("Clear") and button("Cancel"), "Clear History asks first")
button("Cancel"):Click()
check(not tabHas("Clear the whole History?") and storedCount() == count and #headers() > 0, "Cancel keeps the History")
button("Clear History"):Click()
button("Clear"):Click()
check(storedCount() == 0 and #headers() == 0 and not tabHas("Clear the whole History?"),
  "Clear empties the History and the list")
check(tabHas("No Drops yet. The Board opens by itself when your group rolls on loot."),
  "the empty History says the Board opens by itself")
update(900, 1)
check(storedCount() == 0, "the Drops the loot history still reports do not come back")

-- Stats ----------------------------------------------------------------------------

-- The tab's texts without colour codes.
local function plain(t) return (t:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")) end
local function tabShows(text)
  for _, t in ipairs(tabTexts()) do if plain(t):find(text, 1, true) then return true end end
  return false
end

check(NeedyGreedyDB.view == "History" and tabHas("No Drops yet. The Board opens by itself") and not tabShows("YOU"),
  "the tab shows the History until the Stats are chosen")
button("Stats"):Click()
check(NeedyGreedyDB.view == "Stats" and tabShows("YOU") and not tabHas("No Drops yet. The Board opens by itself"),
  "the switch shows the Stats instead of the History and keeps the choice")
check(tabHas("Close the Board") and button("Preview") and button("Clear History") and button("History"),
  "the settings row and the switch stay above the Stats")
check(tabHas("|cfff48cbaOmny Bonk|r") and tabShows("No Drops yet for Omny Bonk") and not tabShows("Need Win Rate"),
  "the You card of a character without Drops: the name in class colour and \"No Drops yet for Omny Bonk\"")
reload()
ng("")
check(tabShows("YOU") and tabShows("No Drops yet for Omny Bonk"), "after a /reload the tab opens on the Stats again")

-- Four Drops of one boss kill; the open Stats follow each one.
clock, wallClock = 9500, wallClock + 3600
ENCOUNTERS = { { encounterID = 950, encounterName = "Ragnaros", startTime = 9490 } }
local function finished(listID, rollInfos, winner)
  return { lootListID = listID, itemHyperlink = HELM, allPassed = winner == nil, winner = winner, rollInfos = rollInfos }
end
local function won(name, class, state, roll) return roller(name, class, state, roll, true) end
DROPS = { [950] = {
  finished(1, { won("Omny Bonk", "PALADIN", S.NeedMainSpec, 91), roller("Ann", "MAGE", S.Greed, 40) },
    won("Omny Bonk", "PALADIN", S.NeedMainSpec, 91)),
} }
update(950, 1)
check(tabShows("Drops 1") and tabShows("Wins 1") and not tabShows("No Drops yet for Omny Bonk"),
  "a new Drop shows in the open You card at once")
table.insert(DROPS[950], finished(2, { won("Ann", "MAGE", S.NeedMainSpec, 80), roller("Omny Bonk", "PALADIN", S.NeedOffSpec, 12) },
  won("Ann", "MAGE", S.NeedMainSpec, 80)))
table.insert(DROPS[950], finished(3, { won("Ann", "MAGE", S.Greed, 55), roller("Omny Bonk", "PALADIN", S.Pass) },
  won("Ann", "MAGE", S.Greed, 55)))
table.insert(DROPS[950], finished(4, { won("Dee", "PRIEST", S.NeedMainSpec, 70), roller("Omny Bonk", "PALADIN", S.NeedMainSpec, 30) },
  won("Dee", "PRIEST", S.NeedMainSpec, 70)))
update(950, 4)
check(tabShows("Drops 4") and tabShows("Wins 1") and tabShows("Need 75%") and tabShows("Greed 0%") and tabShows("Pass 25%"),
  "the You card: Drops, Wins and the Need, Greed and Pass Rate")
check(tabShows("Need Win Rate 33%") and tabShows("Average Roll 44.3 (fair 50.5)") and tabShows("Dry Streak 2 (longest 2)"),
  "the You card: Need Win Rate, Average Roll next to the fair 50.5, the Dry Streak now and the longest")

-- The player table: its rows top first, each "name|Drops|Wins|Fair share|Difference|Need %|Need Win %|Ø Roll" (raw text).
local function tableRows()
  local list = {}
  for _, w in ipairs(widgets) do
    if w.cells and w:IsVisible() and isInside(w, OmnyForeverHub) then list[#list + 1] = w end
  end
  table.sort(list, function(a, b) return a.points[1][3] > b.points[1][3] end)
  for i, r in ipairs(list) do
    local texts = {}
    for c, fs in ipairs(r.cells) do texts[c] = fs.text end
    list[i] = table.concat(texts, "|")
  end
  return list
end
-- The names of the table's rows, top first, without colour codes.
local function tableNames()
  local list = {}
  for i, r in ipairs(tableRows()) do list[i] = plain(r):match("^[^|]*") end
  return table.concat(list, " ")
end
-- The table's header labelled title (with or without the sort arrow).
local function columnHeader(title)
  for _, w in ipairs(widgets) do
    if w.kind == "Button" and w.label and type(w.label.text) == "string" and w:IsVisible() and isInside(w, OmnyForeverHub)
      and (w.label.text == title or w.label.text:sub(1, #title + 3) == title .. " |T") then
      return w
    end
  end
end
local GREY = "|cff5c6370" -- the Style's faint colour
-- The visible row of the table showing player name.
local function rowOf(name)
  for _, w in ipairs(widgets) do
    if w.cells and w:IsVisible() and isInside(w, OmnyForeverHub) and plain(w.cells[1].text) == name then return w end
  end
end
local tableFrame = columnHeader("Player").parent
local rollHeader = columnHeader("Ø Roll")
local _, rollX = rollHeader:GetPoint()
check(tableFrame.sizeW == 806 and tableFrame.sizeH == 341 and rollX + rollHeader.sizeW > 780
  and rollX + rollHeader.sizeW <= 806, "the Stats table fills the page: 806x341, its columns spread to the right edge")
do
  local page = tableFrame.parent.parent
  local players = ngNs.Stats.Players
  ngNs.Stats.Players = function() error("resize aggregated Stats again") end
  page.OmnyResize(1200, 789)
  ngNs.Stats.Players = players
  local _, wideX = rollHeader:GetPoint()
  check(tableFrame.sizeW == 1168 and tableFrame.sizeH == 641 and wideX + rollHeader.sizeW > 1130
    and wideX + rollHeader.sizeW <= 1168 and tableNames() == "Omny Bonk Ann Dee",
    "a bigger page: the Stats table 1168x641, its columns spread to the new right edge, the same rows")
  page.OmnyResize(838, 489)
  local _, backX = rollHeader:GetPoint()
  check(tableFrame.sizeW == 806 and backX == rollX, "and back")
end

-- Pinned Players: the logged-in character was pinned by itself at login.
check(NeedyGreedyDB.pins.pinned["Omny Bonk"] == true and tableNames() == "Omny Bonk Ann Dee" and rowOf("Omny Bonk").pin.pinned
  and not rowOf("Ann").pin.pinned, "the own character is pinned by itself and stands on top of the table")
check(tableFrame.pinnedLine:IsVisible() and tableFrame.pinnedLine.points[1][3] == rowOf("Ann").points[1][3],
  "a thin line separates the Pinned Players from the rest")
rowOf("Omny Bonk").pin.scripts.OnEnter(rowOf("Omny Bonk").pin)
check(GameTooltip.shown and GameTooltip.text == "Unpin Omny Bonk", "hovering a pin says what a click does")
rowOf("Omny Bonk").pin.scripts.OnLeave(rowOf("Omny Bonk").pin)
rowOf("Omny Bonk").pin:Click()
check(NeedyGreedyDB.pins.pinned["Omny Bonk"] == nil and not rowOf("Omny Bonk").pin.pinned and not tableFrame.pinnedLine:IsVisible(),
  "a click on the pin unpins the own character; without Pinned Players there is no line")

check(tableNames() == "Ann Dee Omny Bonk",
  "the table lists every player of the History, the highest Difference first, ties by name")
check(tableRows()[1] == "|cff3fc7ebAnn|r|3|2|1.5|" .. GREY .. "+0.5|r|" .. GREY .. "33%|r|" .. GREY .. "100%|r|58.3",
  "a row: the name in class colour, Drops, Wins, Fair share, Difference (grey under 20 Drops rolled for), Need %, "
  .. "Need Win % (grey under 5 Drops) and Ø Roll")
check(columnHeader("Difference").label.text:find("Arrow-Down", 1, true) ~= nil and columnHeader("Wins").label.text == "Wins",
  "the Difference header carries the sort arrow")

-- Cid only passes: no Need Win % and no Ø Roll.
table.insert(DROPS[950], finished(5, { won("Omny Bonk", "PALADIN", S.Greed, 61), roller("Cid", "ROGUE", S.Pass) },
  won("Omny Bonk", "PALADIN", S.Greed, 61)))
update(950, 5)
check(tableNames() == "Ann Dee Omny Bonk Cid" and tableRows()[4] == "|cfffff468Cid|r|1|0|0.0|" .. GREY .. "–|r|" .. GREY .. "0%|r|" .. GREY .. "–|r|–",
  "the open table follows a new Drop; a player who never rolled shows \"–\" as Difference and Ø Roll")
check(tableRows()[3] == "|cfff48cbaOmny Bonk|r|5|2|3.0|" .. GREY .. "-1.0|r|60%|33%|48.5", "from 5 Drops on the percentages are not grey")

columnHeader("Drops"):Click()
check(tableNames() == "Omny Bonk Ann Cid Dee" and columnHeader("Drops").label.text:find("Arrow-Down", 1, true)
  and columnHeader("Difference").label.text == "Difference", "a click on a header sorts by that column, most first")
columnHeader("Drops"):Click()
check(tableNames() == "Cid Dee Ann Omny Bonk" and columnHeader("Drops").label.text:find("Arrow-Up", 1, true),
  "a second click reverses it")
columnHeader("Ø Roll"):Click()
check(tableNames() == "Dee Ann Omny Bonk Cid", "by Ø Roll: the highest first, a player without a Roll last")
columnHeader("Player"):Click()
check(tableNames() == "Ann Cid Dee Omny Bonk", "by Player: A to Z")

-- Many players: the table scrolls with the mouse wheel.
local crowd = {}
for i = 1, 24 do crowd[i] = roller(string.format("Zed%02d", i), "WARRIOR", S.Pass) end
table.insert(DROPS[950], finished(6, crowd))
update(950, 6)
dragBar(tableFrame, function() check(tableNames():find("Zed24$"), "drag reaches the last player") end)
local rowsShown = #tableRows()
check(rowsShown == 21 and tableNames():find("^Ann Cid Dee Omny Bonk Zed01"),
  "28 players: the table shows the first 21, as many as fit")
tableFrame.scripts.OnMouseWheel(tableFrame, -1)
check(tableNames():find("^Cid Dee Omny Bonk Zed01") and #tableRows() == rowsShown, "the mouse wheel scrolls it a row at a time")
for _ = 1, 30 do tableFrame.scripts.OnMouseWheel(tableFrame, -1) end
check(tableNames():find("Zed24$") and #tableRows() == rowsShown, "down to the last player, not past it")
for _ = 1, 30 do tableFrame.scripts.OnMouseWheel(tableFrame, 1) end
check(tableNames():find("^Ann Cid"), "and back up to the first")

-- Pinning friends by hand; the All | Regulars | Pinned filter.
local function filterIs(name)
  local on
  for _, f in ipairs({ "All", "Regulars", "Pinned" }) do
    local b = button(f)
    if b and b.mark:IsShown() then on = on and "several" or f end
  end
  return on == name
end
rowOf("Zed03").pin:Click()
rowOf("Dee").pin:Click()
check(tableNames():find("^Dee Zed03 Ann Cid Omny Bonk Zed01 Zed02 Zed04") and NeedyGreedyDB.pins.pinned.Dee
  and tableFrame.pinnedLine.points[1][3] == rowOf("Ann").points[1][3],
  "pinned by hand: Dee and Zed03 on top, sorted by Player within the pinned block and within the rest")
check(filterIs("All") and not button("Pinned only"), "the filter is All at first; \"Pinned only\" is gone")
button("Pinned"):Click()
check(filterIs("Pinned") and tableNames() == "Dee Zed03" and NeedyGreedyDB.pins.filter == "Pinned"
  and not tableFrame.pinnedLine:IsVisible(), "Pinned hides everybody else")
button("Regulars"):Click()
check(filterIs("Regulars") and tableNames() == "Dee Zed03 Omny Bonk" and tableFrame.pinnedLine:IsVisible(),
  "Regulars after one day: the Pinned Players on top and the own character, unpinned as it is")

-- After a /reload: the pins and the filter are still there; the unpinned own character is not pinned again.
reload()
ng("")
tableFrame = columnHeader("Player").parent
check(filterIs("Regulars") and tableNames() == "Dee Zed03 Omny Bonk" and NeedyGreedyDB.pins.pinned["Omny Bonk"] == nil,
  "after a /reload the pins and the filter stay, the own character the player unpinned stays unpinned")
-- "Pinned only" as versions up to 0.5.1 stored it.
NeedyGreedyDB.pins.filter, NeedyGreedyDB.pins.pinnedOnly = nil, true
reload()
ng("")
tableFrame = columnHeader("Player").parent
check(filterIs("Pinned") and tableNames() == "Dee Zed03" and NeedyGreedyDB.pins.pinnedOnly == nil,
  "a stored \"Pinned only\" is taken over as Pinned")
button("All"):Click()
check(filterIs("All") and tableNames():find("^Dee Zed03 Ann Omny Bonk Cid") and NeedyGreedyDB.pins.filter == nil,
  "All shows everybody again, sorted by the Difference after the reload")

-- Side by side: a click on a player's row, and Back.
rowOf("Dee").pin:Click()
rowOf("Zed03").pin:Click()
columnHeader("Player"):Click()
-- The tooltip follows the row under the mouse while the table scrolls: the row's and its pin's.
do
  local row = rowOf("Ann")
  row.scripts.OnEnter(row)
  local before = GameTooltip.text
  tableFrame.scripts.OnMouseWheel(tableFrame, -1)
  check(before == "Click: you and Ann side by side" and GameTooltip.shown and row.player.name ~= "Ann"
    and GameTooltip.text == "Click: you and " .. row.player.name .. " side by side", "scrolled, the row's tooltip names its new player")
  row.pin.scripts.OnEnter(row.pin)
  tableFrame.scripts.OnMouseWheel(tableFrame, -1)
  check(GameTooltip.shown and GameTooltip.text == "Pin " .. row.player.name, "and so does its pin's")
  GameTooltip:Hide()
end
local leftAt = tableNames()
rowOf("Dee"):Click()
check(tabShows("You and Dee") and tabShows("1 day · 1 kill · 1 Shared Drop") and not tableFrame:IsVisible()
  and not button("Regulars") and tabShows("YOU"), "a click on a player shows you side by side in the table's place, below the You card")
check(tabShows("Higher Roll (same Pick)") and tabHas(GREY .. "30.0|r") and tabHas(GREY .. "70.0|r") and tabHas(GREY .. "0 ties|r")
  and tabShows("Both rolled Need: 1 time (too few to compare)"), "few Rolls for the same Pick: the numbers are grey, too few Needs to compare")
table.insert(DROPS[950], finished(7, { won("Omny Bonk", "PALADIN", S.Greed, 44), roller("Dee", "PRIEST", S.Greed, 44) },
  won("Omny Bonk", "PALADIN", S.Greed, 44)))
update(950, 7)
check(tabShows("2 Shared Drops") and tabHas(GREY .. "1 tie|r") and tabHas(GREY .. "37.0|r"), "it follows a new Drop")
button("< Back"):Click()
check(tableFrame:IsVisible() and tableNames() == leftAt and filterIs("All") and not tabShows("You and Dee"),
  "Back: the table where it was left, scrolled and sorted as before")
rowOf("Omny Bonk"):Click()
check(tableFrame:IsVisible(), "a click on the own row does nothing")
for _ = 1, 2 do tableFrame.scripts.OnMouseWheel(tableFrame, 1) end

button("Pinned"):Click()
check(tableNames() == "" and tabHas("No Pinned Players yet. Pin one with the pin in front of the name."),
  "Pinned without Pinned Players says how to pin one")
button("All"):Click()

button("Clear History"):Click()
button("Clear"):Click()
check(tabShows("No Drops yet for Omny Bonk") and not tabShows("Drops 4") and #tableRows() == 0 and tabHas("No players yet."),
  "Clear History clears the Stats at once: the You card and the table")
button("History"):Click()
check(NeedyGreedyDB.view == "History" and tabHas("No Drops yet. The Board opens by itself") and not tabShows("YOU"),
  "the switch goes back to the History")

-- Drops of versions up to 0.3.2: the character is the first name alone, the same for both characters.
do
  local function old(encounterID, name)
    return { key = tostring(encounterID), boss = "Garr", zone = "Molten Core", encounterID = encounterID, encounterStart = 1,
      time = wallClock, character = "Omny", itemLink = BINDINGS, itemID = 18563,
      players = { { name = name, class = "PALADIN", pick = "Need", roll = 50, isWinner = true } } }
  end
  ENCOUNTERS = {}
  NeedyGreedyDB.history = { old(1, "Omny Bonk"), old(2, "Omny Snack"), old(3, "Ann") }
  NeedyGreedyDB.pins = nil
  reload()
  ng("")
  check(NeedyGreedyDB.history[1].character == "Omny Bonk" and NeedyGreedyDB.history[2].character == "Omny Snack"
    and NeedyGreedyDB.history[3].character == "Omny" and tabShows("Molten Core") and tabShows("· Omny Snack"),
    "at login old Drops get their character's full name, one that names none stays")
  check(NeedyGreedyDB.pins.pinned["Omny Bonk"] and NeedyGreedyDB.pins.pinned["Omny Snack"],
    "both own characters are pinned by their full names")
  button("Stats"):Click()
  check(tabShows("Drops 1") and tabShows("Wins 1") and not tabShows("No Drops yet"),
    "the You card has the Drops of the logged-in character")
end

-- Three evenings with Ann, two with Bob: who is a Regular, and enough Rolls to compare.
do
  local saved = NeedyGreedyDB
  local history = {}
  for i = 1, 24 do
    local evening = i % 3
    local mine, hers = i <= 20 and 80 or 10, i <= 20 and 20 or 60
    local players = { { name = "Omny Bonk", class = "PALADIN", pick = "Need", roll = mine, isWinner = mine > hers or nil },
      { name = "Ann Lee", class = "MAGE", pick = "Need", roll = hers, isWinner = hers > mine or nil } }
    if evening < 2 then players[3] = { name = "Bob", class = "ROGUE", pick = "Pass" } end
    history[i] = { key = tostring(i), boss = "Garr", encounterID = 1, encounterStart = evening + 1, time = 1766404800 + evening * 86400,
      character = "Omny Bonk", itemLink = BINDINGS, itemID = 18563, players = players }
  end
  NeedyGreedyDB = { version = 1, history = history, seen = {}, view = "Stats", pins = { filter = "Regulars" } }
  reload()
  ng("")
  check(tableNames() == "Omny Bonk Ann Lee", "Regulars: Ann, met on three days, but not Bob, met on two")
  check(tableRows()[1]:find("|24|20|12.0|+8.0|", 1, true) and tableRows()[2]:find("|24|4|12.0|-8.0|", 1, true),
    "from 20 Drops rolled for on the Difference is not grey")
  -- An own character that is not logged in: shown, but nothing to compare with.
  table.insert(NeedyGreedyDB.history, { key = "alt", time = 1766404800, character = "Omny Snack", itemLink = BINDINGS, itemID = 18563,
    players = { { name = "Omny Snack", class = "MAGE", pick = "Pass" } } })
  columnHeader("Player"):Click()
  check(tableNames() == "Omny Bonk Ann Lee Omny Snack", "Regulars shows the other own character too")
  rowOf("Omny Snack"):Click()
  check(not tabShows("You and Omny Snack") and rowOf("Omny Snack"), "a click on it does nothing")
  local row = rowOf("Ann Lee")
  row.scripts.OnEnter(row)
  columnHeader("Player"):Click()
  check(row.player.name == "Omny Snack" and not GameTooltip.shown, "sorted, the tooltip goes when its row gets an own character")
  table.remove(NeedyGreedyDB.history)
  columnHeader("Difference"):Click()
  rowOf("Ann Lee"):Click()
  check(tabShows("You and Ann Lee") and tabHas("|cff3fc7ebAnn|r") and tabHas("3 days · 3 kills · 24 Shared Drops")
    and tabHas("68.3") and tabHas("26.7") and not tabHas(GREY .. "68.3") and tabHas("0 ties")
    and tabHas("Both rolled Need: 24 times, you won 20, Ann won 4"), "from 20 Rolls on: the numbers in white, and who won with Need")
  button("Clear History"):Click()
  button("Clear"):Click()
  check(tabShows("0 days · 0 kills · 0 Shared Drops"), "Clear History empties the side by side too")
  button("< Back"):Click()
  check(tabHas("No Regulars yet"), "Regulars without anybody says what a Regular is")
  NeedyGreedyDB = saved
  reload()
  ng("")
end

-- Edit layout: the Board as an anchor of the Core's layout editor.
do
  local Board = ngNs.Board
  local d = anchorOf(Board.ANCHOR)
  check(d ~= false and (d == nil or (d.module == "NeedyGreedy" and d.label == "Roll board" and d.save == Board.AnchorSave)),
    "the Board is registered as anchor NeedyGreedy.Board (when the Core has RegisterAnchor)")
  Board.Preview() -- the Board's frame of this login (made when it first shows)
  NeedyGreedyBoard.close:Click()
  ngNs.App.SetLook("scale", 1.5)
  local w, h = Board.AnchorSize()
  check(near(w, 300 * 1.5) and near(h, (24 + 260) * 1.5) and not boardShown() and not Board.IsShown(),
    "closed, its size is a Board with several rolls in UIParent units (scale 1.5); no Preview opens")
  NeedyGreedyDB.board = nil
  local def = Board.AnchorDefault()
  check(Board.AnchorRead() == nil and def.point == "RIGHT" and near(def.x, -60) and near(def.y, 0),
    "no saved place: read is nil, the default at the right in UIParent units")
  Board.AnchorSave({ point = "TOPLEFT", relPoint = "TOPLEFT", x = 150, y = -300 })
  local point, _, _, x, y = NeedyGreedyBoard:GetPoint(1)
  check(near(NeedyGreedyDB.board.x, 100) and near(NeedyGreedyDB.board.y, -200) and point == "TOPLEFT" and near(x, 100)
    and near(y, -200), "save keeps the place in the Board's own scale and moves it at once")
  local r = Board.AnchorRead()
  check(r.point == "TOPLEFT" and near(r.x, 150) and near(r.y, -300), "read gives it back in UIParent units")
  Board.AnchorSave(nil)
  check(NeedyGreedyDB.board == nil and NeedyGreedyBoard:GetPoint(1) == "RIGHT", "save nil: the default place")
  ngNs.App.SetLook("scale", 1)
end

-- Roll effects: the sub-tab, and a real Drop from its offer to the effect.
do
  ENCOUNTERS, DROPS, ROLLS = {}, {}, {}
  reload(true)
  local sounds = {}
  _G.PlaySoundFile = function(file) sounds[#sounds + 1] = file end
  _G.STANDARD_TEXT_FONT = "font"
  local function screenHas(text)
    for _, w in ipairs(widgets) do
      if w.kind == "FontString" and type(w.text) == "string" and w.text:find(text, 1, true) and w:IsVisible()
        and not (_G.OmnyForeverHub and isInside(w, OmnyForeverHub)) and not isInside(w, NeedyGreedyBoard) then return true end
    end
    return false
  end
  -- Lets the frames without a parent run (the effects' one among them).
  local function frames(n)
    for _ = 1, n do
      for _, w in ipairs(widgets) do
        if w.kind == "Frame" and not w.parent and w ~= UIParent and w.scripts.OnUpdate then w.scripts.OnUpdate(w, 0.05) end
      end
    end
  end
  -- A Drop I roll `mine` on and Ann wins with `theirs`; lootListID and rollID id.
  local function lose(id, mine, theirs)
    ENCOUNTERS = { { encounterID = 900, encounterName = "Onyxia", startTime = 900 } }
    local d = { lootListID = id, itemHyperlink = PANTS, allPassed = false,
      rollInfos = { roller("Ann Oak", "MAGE", S.NoRoll), roller("Omny Bonk", "PALADIN", S.NoRoll) } }
    DROPS[900] = DROPS[900] or {}
    table.insert(DROPS[900], d)
    ROLLS[id] = { link = PANTS, ms = 60000 }
    fireEvent("START_LOOT_ROLL", id, 60000)
    update(900, id)
    ROLLS[id] = nil
    fireEvent("CANCEL_LOOT_ROLL", id)
    d.rollInfos = { roller("Ann Oak", "MAGE", S.Greed, theirs, true), roller("Omny Bonk", "PALADIN", S.Greed, mine) }
    d.winner = roller("Ann Oak", "MAGE", S.Greed, theirs, true)
    update(900, id)
    frames(2)
  end

  lose(90, 99, 100)
  check(not screenHas("So close") and #sounds == 0, "Roll effects are off at first: losing 99 to 100 shows nothing")

  ng("effects")
  hub = OmnyForeverHub
  check(chosen("Roll effects") and not chosen("Board look") and tabHas("A short effect when one of your Rolls")
    and not lookShown() and tabHas("You lose by 3 or less.") and button("Both").mark:IsShown() and button("Medium").mark:IsShown(),
    "/ng effects opens the Roll effects sub-tab: what shows, the candle's size, each kind with its rule")
  button("Show Roll effects"):Click()
  button("Item flight"):Click()
  check(NeedyGreedyDB.effects.on == true and NeedyGreedyDB.effects.mode == "flight" and button("Item flight").mark:IsShown()
    and not button("Both").mark:IsShown(), "switched on and set to the item flight, kept per account")

  lose(91, 99, 100)
  check(screenHas("So close") and screenHas("99 to Ann's 100") and #sounds == 1 and sounds[1]:find("close.ogg", 1, true),
    "losing 99 to 100 plays the effect as soon as the Winner is known, with its sound")
  frames(200)
  check(not screenHas("So close"), "and it goes by itself")
  update(900, 91)
  frames(2)
  check(#sounds == 1, "a further update of the finished Drop plays nothing again")
  lose(92, 50, 80)
  check(#sounds == 1, "an ordinary loss plays nothing")
  button("So close"):Click()
  lose(93, 99, 100)
  check(#sounds == 1 and NeedyGreedyDB.effects.skip.close == true, "a kind switched off plays nothing")
  button("So close"):Click()

  check(has(ng("debug"), "Roll effects: on, show flight, candle medium, sound true") and has(chat, "Bag button = not to be seen"),
    "/ng debug: the Roll effects' settings and where the item flies")

  reload()
  frames(2)
  check(#sounds == 1 and NeedyGreedyDB.effects.on == true, "a /reload keeps the settings and replays no finished Drop")
  ng("effects")
  button("Try"):Click()
  check(#sounds == 2 and screenHas("Jackpot!"), "Try plays a kind with a made-up result")
  button("Show Roll effects"):Click()
  check(not screenHas("Jackpot!"), "switching the effects off ends what plays")
  button("History"):Click()
  check(chosen("History") and not tabHas("You lose by 3 or less."), "the History again")
  check(anchorOf(ngNs.Effects.ANCHOR) and anchorOf(ngNs.Effects.ANCHOR).label == "Roll effect candle",
    "the candle's place is an anchor of the layout editor")
end

-- Roll Sessions (/roll in chat) --------------------------------------------------------------

do
  local said, typed, blocked, locked = {}, {}, false, false
  local raid = { { "Omny", "Bonk", "PALADIN" }, { "Ann", "Stone", "MAGE" }, { "Bob", "Rock", "WARRIOR" } }
  local oldName, oldClass = UnitName, UnitClass
  _G.RANDOM_ROLL_RESULT = "%s rolls %d (%d-%d)"
  _G.IsInRaid, _G.IsInGroup = function() return true end, function() return true end
  _G.UnitIsGroupLeader = function() return true end
  _G.GetNumGroupMembers = function() return #raid end
  _G.UnitName = function(unit)
    local m = raid[tonumber(unit:match("^raid(%d+)$")) or 1]
    return m[1], m[2]
  end
  _G.UnitClass = function(unit) return "", raid[tonumber(unit:match("^raid(%d+)$")) or 1][3] end
  _G.C_ChatInfo = {
    InChatMessagingLockdown = function() return locked end,
    SendChatMessage = function(line, kind)
      if blocked then fireEvent("ADDON_ACTION_BLOCKED", "OmnyForever_NeedyGreedy", "SendChatMessage()") return end
      said[#said + 1] = kind .. ": " .. line
    end,
  }
  _G.ChatFrameUtil = { OpenChat = function(line) typed[#typed + 1] = line end }
  -- A /reload ends what ran before it: no old frame hears or ticks any more.
  local function reload()
    for _, w in ipairs(widgets) do w.events, w.scripts.OnUpdate = {}, nil end
    login(false)
  end
  reload()
  local function shows(text) return has(visibleTexts(NeedyGreedyRolls), text) end
  local function click(label)
    for _, w in ipairs(widgets) do
      if w.kind == "Button" and w.label and w.label.text == label and w:IsVisible() and isInside(w, NeedyGreedyRolls) then w:Click() return end
    end
    error("no button " .. label, 2)
  end
  local function roll(line) fireEvent("CHAT_MSG_SYSTEM", line) end
  local function row(text)
    for _, w in ipairs(widgets) do
      if w.kind == "Button" and rawget(w, "roll") and w:IsVisible() and w.reason.text == text then return w end
    end
  end

  ng("roll " .. BINDINGS)
  check(NeedyGreedyRolls:IsShown() and shows("Bindings of the Windseeker") and shows("Only watch"), "/ng roll [link] opens the Roll session window on the item")
  roll("Bob Rock rolls 50 (1-100)") -- just before the start
  click("Start and announce")
  check(#said == 1 and said[1] == "RAID_WARNING: Roll for " .. BINDINGS .. ": /roll 100 main, /roll 99 off - 30 s",
    "Start and announce says the item and the rules as a raid warning")
  roll("Ann Stone rolls 87 (1-100)"); roll("Ann Stone rolls 99 (1-100)"); roll("Omny Bonk rolls 87 (1-100)")
  roll("Omny Bonk rolls 800 (1-1000)"); roll("Zed Far rolls 100 (1-100)"); roll("Ann Stone has come online.")
  check(shows("2 TIED") and shows("2 of 3 rolled") and shows("before the start") and shows("rolled again")
    and shows("wrong range 1-1000") and shows("not in your group"), "rolls show as they come, with every Issue")
  fireEvent("CHAT_MSG_SYSTEM", SECRET)
  check(shows("The game hid chat lines"), "a system line the game hides gives a warning, not an error")
  row("before the start"):Click("RightButton")
  check(#ngNs.Rolls.Session():Standing("Main") == 3, "a right-click counts a roll by hand")

  reload()
  check(NeedyGreedyRolls:IsShown() and shows("2 TIED") and #ngNs.Rolls.Session():Standing("Main") == 3,
    "a running session is there again after a /reload")
  clock = clock + 31
  roll("Bob Rock rolls 100 (1-100)")
  check(shows("too late") and shows("Tie-break"), "after its time a roll is too late; the tie offers a Tie-break")
  click("Tie-break")
  check(said[2] and said[2]:find("Ann Stone, Omny Bonk: tied with 87", 1, true), "the Tie-break names the tied in chat")
  roll("Bob Rock rolls 100 (1-100)"); roll("Ann Stone rolls 5 (1-100)"); roll("Omny Bonk rolls 6 (1-100)")
  click("Stop with 3, 2, 1")
  local ticks = 0
  local function second()
    clock, ticks = clock + 1, ticks + 1
    for _, w in ipairs(widgets) do if w.kind == "Frame" and w.scripts.OnUpdate and not w.parent then w.scripts.OnUpdate(w, 1) end end
  end
  second(); second(); second()
  check(said[#said - 2] == "RAID_WARNING: 3" and said[#said - 1] == "RAID_WARNING: 2" and said[#said] == "RAID_WARNING: 1"
    and shows("WINNER - TIE-BREAK AFTER 87"), "Stop counts 3, 2, 1 in chat, then the session ends")
  local saidBefore = #said
  blocked = true
  click("Announce winner")
  check(#said == saidBefore and typed[#typed] == "/raid Omny Bonk wins " .. BINDINGS .. " with 6" and shows("Press Enter"),
    "when the client refuses the line it goes into the chat box")
  local typedBefore = #typed
  click("New item")
  locked = true
  click("Start and announce")
  check(shows("Not announced: Chat is closed") and #typed == typedBefore, "during a boss fight nothing is said, and the window says why")
  click("Stop with 3, 2, 1"); click("Stop now"); click("New item"); click("Only watch")
  check(#said == saidBefore and #typed == typedBefore, "Only watch says nothing")
  ngNs.Rolls.Clear()
  check(has(ng("debug"), "Chat Rolls read = "), "/ng debug tells about the Chat Rolls")

  -- The loot list: a whole corpse, kept when its window closes.
  ngNs.Rolls.Clear()
  local corpse = {}
  local function item(id, name) return "|cffa335ee|Hitem:" .. id .. "::::::::60:::::|h[" .. name .. "]|h|r" end
  _G.GetNumLootItems = function() return #corpse end
  _G.GetLootSlotLink = function(i) return corpse[i] end
  _G.GetLootSourceInfo = function() return "Creature-0-10184" end
  corpse = { item(1, "Alpha"), item(2, "Beta"), item(2, "Beta") }
  fireEvent("LOOT_OPENED")
  corpse = {}
  ng("roll")
  local function lootRows()
    local n = 0
    for _, w in ipairs(widgets) do if w.kind == "Button" and rawget(w, "edge") and rawget(w, "link") and w:IsVisible() then n = n + 1 end end
    return n
  end
  local many = lootRows()
  check(shows("Alpha") and shows("Beta") and many >= 3, "the loot of an opened corpse is listed, also after its window closed")
  for i = 1, 20 do corpse[i] = item(100 + i, "Item " .. i) end
  fireEvent("LOOT_OPENED")
  local rowsNow, _, left = lootRows(), ngNs.Rolls.LootRows()
  check(rowsNow < left and rowsNow >= 5 and shows("Item 1"), "a long list shows a part and scrolls")
  ngNs.RollWindow.Open(ngNs.Rolls.Pick(item(1, "Alpha")).id)
  click("Only watch")
  roll("Ann Stone rolls 40 (1-100)")
  click("Stop with 3, 2, 1"); click("Stop now")
  check(shows("Next item (" .. (left - 1) .. ")"), "after a Winner the button counts the items left")
  click("Next item (" .. (left - 1) .. ")")
  local list = ngNs.Rolls.LootRows()
  check(list[#list].link:find("Alpha", 1, true) and list[#list].done.name == "Ann Stone" and shows("Item 1"),
    "the item stands at the end of the list with its Winner, the next one is chosen")

  ng("roll demo")
  check(shows("Head of Onyxia") and shows("13 of 14 TO ROLL FOR"), "/ng roll demo shows a made-up loot list")
  saidBefore = #said
  click("Start and announce")
  check(shows("name fits several") and #said == saidBefore, "a session started there gets made-up rolls and says nothing")
  ng("roll demo 40")
  click("Only watch")
  local all, large = 0, 0
  for _, w in ipairs(widgets) do
    if w.kind == "Button" and rawget(w, "roll") and w:IsVisible() and isInside(w, NeedyGreedyRolls) then
      all = all + 1
      if rawget(w, "edge") then large = large + 1 end
    end
  end
  check(shows("40 of 40 rolled") and all == 44 and large == 3 and shows("Hal Ravenwood"),
    "40 players: every roll has its row, only the best three a large one")
  ng("roll")
  check(not shows("Head of Onyxia") and shows("Item 1"), "/ng roll ends the demo and shows the real list")
  _G.UnitName, _G.UnitClass = oldName, oldClass
end

io.write("\nsmoke passed\n")
