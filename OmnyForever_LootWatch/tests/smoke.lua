-- Smoke test: loads the Core and LootWatch in TOC order against a stubbed WoW
-- API and plays a group evening: the stand-alone LootWatch's settings kept,
-- joining a group (the Join Popup), Need Before Greed (the Change Popup with
-- the Alarm), master loot whose looter is read a moment later, a secret loot
-- method, back to Group Loot (no Alarm), leaving and joining anew, every /lw
-- command, the Module Tab and the Minimap Button tooltip, and the stand-alone
-- AddOn loaded too (quiet), and the settings of 0.2.3 (Join Popup, Sound,
-- Chat lines, the Reactions). Catches wiring errors the pure tests cannot see.
-- Run from the Module folder: luajit tests/smoke.lua
local chat = {}
_G.DEFAULT_CHAT_FRAME = { AddMessage = function(_, m) chat[#chat + 1] = m end }
_G.print = function(...) chat[#chat + 1] = table.concat({ ... }, " ") end
_G.SlashCmdList = {}

-- Secret values: reading them as a string or comparing them errors.
local SECRET = setmetatable({}, {
  __tostring = function() error("attempt to read a secret value") end,
  __concat = function() error("attempt to concatenate a secret value") end,
  __eq = function() error("attempt to compare a secret value") end,
  __index = function() error("attempt to index a secret value") end,
})
_G.issecretvalue = function(v) return rawequal(v, SECRET) end

-- Events this client knows: GROUP_LEFT is missing on purpose (C_EventUtils
-- says so, as the real client would for an event it does not have).
local KNOWN_EVENTS = {}
for _, e in ipairs({ "PLAYER_LOGIN", "PLAYER_ENTERING_WORLD", "GROUP_ROSTER_UPDATE", "PARTY_LOOT_METHOD_CHANGED",
  "GROUP_JOINED", "PLAYER_REGEN_DISABLED", "PLAYER_REGEN_ENABLED", "DISPLAY_SIZE_CHANGED", "UI_SCALE_CHANGED" }) do
  KNOWN_EVENTS[e] = true
end
_G.C_EventUtils = { IsEventValid = function(e) return KNOWN_EVENTS[e] == true end }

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
-- Showing a frame shows its shown children too: their OnShow runs as in the client.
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
function Widget:SetSize(w, h) self.sizeW, self.sizeH = w, h end
function Widget:SetText(text) self.text = text end
function Widget:GetText() return self.text end
function Widget:SetPoint(...) self.point = { ... } end
function Widget:ClearAllPoints() self.point = nil end
function Widget:GetPoint() if self.point then return unpack(self.point) end end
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
local tooltip = {}
_G.GameTooltip = {
  SetOwner = function() tooltip = {} end, AddLine = function(_, text) tooltip[#tooltip + 1] = text end,
  Show = function() end, Hide = function() end,
}
-- Timers run when the test lets time pass (runTimers).
local timers = {}
_G.C_Timer = { After = function(_, f) timers[#timers + 1] = f end }
local function runTimers()
  for _ = 1, 20 do
    if #timers == 0 then return end
    local due = timers
    timers = {}
    for _, f in ipairs(due) do f() end
  end
end
_G.C_AddOns = {
  GetNumAddOns = function() return 0 end,
  GetAddOnInfo = function() end, IsAddOnLoaded = function() end, GetAddOnDependencies = function() end,
}
local function fireEvent(event, ...)
  for _, f in ipairs(widgets) do
    if f.events[event] and f.scripts.OnEvent then f.scripts.OnEvent(f, event, ...) end
  end
end

-- The group -------------------------------------------------------------------------------

_G.Enum = { LootMethod = { Freeforall = 0, Roundrobin = 1, Masterlooter = 2, Group = 3, Needbeforegreed = 4, Personal = 5 } }
_G.ITEM_QUALITY2_DESC, _G.ITEM_QUALITY3_DESC = "Uncommon", "Rare"
_G.ITEM_QUALITY_COLORS = { [2] = { hex = "|cff1eff00" }, [3] = { hex = "|cff0070dd" } }
_G.SOUNDKIT = { RAID_WARNING = 8959, IG_MAINMENU_OPTION_CHECKBOX_ON = 856 }
local sounds = {}
_G.PlaySound = function(id) sounds[#sounds + 1] = id end

local inGroup, method, partyID, threshold = false, 3, nil, 2
local names = { player = "Omny" }
_G.IsInGroup = function() return inGroup end
_G.IsInRaid = function() return false end
_G.UnitName = function(unit) return names[unit] end
_G.C_PartyInfo = { GetLootMethod = function() return method, partyID, nil end }
_G.GetLootThreshold = function() return threshold end
local standAlone = false
_G.C_AddOns = {
  GetNumAddOns = function() return 0 end,
  GetAddOnInfo = function() end, GetAddOnDependencies = function() end,
  IsAddOnLoaded = function(name) return name == "LootWatch" and standAlone end,
}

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
local function login()
  for _, w in ipairs(widgets) do if w ~= UIParent and w ~= Minimap then w.shown = false end end
  widgets, timers = {}, {}
  loadAddOn("../OmnyForever/", "OmnyForever")
  -- The Debug Window's lines (Core 0.4.1, fork) go to chat, so the checks below read them there.
  OmnyForever.ShowDebugWindow = function(_, text) for line in text:gmatch("[^\n]+") do _G.print(line) end end
  loadAddOn("", "OmnyForever_LootWatch")
  fireEvent("PLAYER_LOGIN")
  fireEvent("PLAYER_ENTERING_WORLD", true, false)
  runTimers()
end

local function check(cond, msg) if not cond then error(msg, 2) end; io.write("  ok   ", msg, "\n") end
local function chatHas(text)
  for _, l in ipairs(chat) do if l:find(text, 1, true) then return true end end
end
local function visibleText(text)
  for _, w in ipairs(widgets) do
    if w.kind == "FontString" and w:IsVisible() and w.text == text then return true end
  end
end
local function popup() return OmnyLootWatchPopup end
local function popupTitle() return popup().shown and select(1, (function()
  for _, w in ipairs(widgets) do
    if w.parent == popup() and w.kind == "FontString" and w.point and w.point[1] == "TOP" and w.point[2] == 0 then return w.text end
  end
end)()) end
-- An event, then the 0.3 s of coalescing (and any retries) pass.
local function event(name)
  chat, sounds = {}, {}
  popup():Hide()
  fireEvent(name)
  runTimers()
end
local function minimapTooltip()
  OmnyForeverMinimapButton.scripts.OnEnter(OmnyForeverMinimapButton)
  return table.concat(tooltip, " | ")
end

-- The evening ------------------------------------------------------------------------------

-- The stand-alone LootWatch 0.1.1 saved this (same SavedVariables name).
LootWatchDB = { enabled = true, point = "CENTER", relPoint = "CENTER", x = 10, y = 50 }
login()
check(LootWatchDB.point == "CENTER" and LootWatchDB.y == 50 and popup().point[1] == "CENTER",
  "the stand-alone LootWatch's Popup place is kept")
check(not popup():IsShown() and #chat == 0, "alone, nothing shows")
check(OmnyForever.Modules()[1].key == "LootWatch", "registered as a Module")

inGroup = true
event("GROUP_JOINED")
check(popup():IsShown() and popupTitle() == "Group loot rules" and sounds[1] == 856,
  "joining a group: the Join Popup with the soft click")
check(chatHas("Loot: |cffffffffGroup Loot|r, Threshold: |cff1eff00Uncommon|r"), "and the rules in chat")

event("GROUP_ROSTER_UPDATE")
check(not popup():IsShown() and #chat == 0, "someone else joins: nothing new")

method = 4
event("PARTY_LOOT_METHOD_CHANGED")
check(popup():IsShown() and popupTitle() == "|cffff3333Loot rules changed!|r" and sounds[1] == 8959,
  "Need Before Greed: the red Change Popup with the raid warning sound")
check(chatHas("Loot: |cffaaaaaaGroup Loot|r |cffffd100->|r |cffffffffNeed Before Greed|r") and not chatHas("Threshold"),
  "only what changed")

-- Master loot: the looter's name comes a moment later.
method, partyID = 2, 1
event("PARTY_LOOT_METHOD_CHANGED")
check(chatHas("Master looter: |cffffff00?|r"), "a looter who stays unknown is shown as ? after the tries")
method, partyID = 4, nil
event("PARTY_LOOT_METHOD_CHANGED")
names.party1 = SECRET
method, partyID = 2, 1
chat, sounds = {}, {}
fireEvent("PARTY_LOOT_METHOD_CHANGED")
table.remove(timers, 1)() -- the 0.3 s pass: the name is secret, a retry waits
check(#chat == 0 and #timers == 1, "a secret looter name: read again in a second")
names.party1 = "Bonk"
runTimers()
check(chatHas("Master looter: |cffffff00Bonk|r") and sounds[1] == 8959, "then the change with the looter's name")

method = SECRET
event("PARTY_LOOT_METHOD_CHANGED")
check(not popup():IsShown() and #chat == 0, "a secret loot method: nothing, no error")

method, partyID = 3, nil
event("PARTY_LOOT_METHOD_CHANGED")
check(popup():IsShown() and popupTitle() == "Loot rules changed" and sounds[1] == 856,
  "back to Group Loot: the change without the Alarm")

threshold = 3
event("PARTY_LOOT_METHOD_CHANGED")
check(chatHas("Threshold: |cff1eff00Uncommon|r |cffffd100->|r |cff0070ddRare|r"), "a new threshold")

inGroup = false
event("GROUP_ROSTER_UPDATE")
check(not popup():IsShown(), "leaving: nothing")
inGroup = true
event("GROUP_ROSTER_UPDATE")
check(popupTitle() == "Group loot rules", "the next group is joined anew")

-- The settings (0.2.3) -----------------------------------------------------------------------------

LootWatchDB.joinPopup = false
inGroup = false
event("GROUP_ROSTER_UPDATE")
inGroup = true
event("GROUP_ROSTER_UPDATE")
check(not popup():IsShown() and #sounds == 0 and chatHas("Loot: |cffffffffGroup Loot|r"),
  "Join Popup off: joining shows no Popup, the chat line stays")
LootWatchDB.chat = false
method = 4
event("PARTY_LOOT_METHOD_CHANGED")
check(popupTitle() == "|cffff3333Loot rules changed!|r" and #chat == 0, "Chat lines off: the Popup alone")
LootWatchDB.sound = false
method = 3
event("PARTY_LOOT_METHOD_CHANGED")
check(popupTitle() == "Loot rules changed" and #sounds == 0, "Sound off: no sound")
LootWatchDB.react.method.needbeforegreed = "off"
LootWatchDB.chat = true
method = 4
event("PARTY_LOOT_METHOD_CHANGED")
check(not popup():IsShown() and #chat == 0, "To Need Before Greed set Off: nothing")
LootWatchDB.react.method.group = "alarm"
LootWatchDB.sound = true
method = 3
event("PARTY_LOOT_METHOD_CHANGED")
check(popupTitle() == "|cffff3333Loot rules changed!|r" and sounds[1] == 8959, "To Group Loot set Alarm: the Alarm")
threshold = 2
event("PARTY_LOOT_METHOD_CHANGED")
check(popupTitle() == "Loot rules changed" and sounds[1] == 856, "the threshold falls: a quiet Popup by default")
threshold = 3
event("PARTY_LOOT_METHOD_CHANGED")
check(popupTitle() == "|cffff3333Loot rules changed!|r", "the threshold rises: the Alarm by default")
LootWatchDB.joinPopup = true
LootWatchDB.react.method.needbeforegreed, LootWatchDB.react.method.group = "alarm", "popup"

-- Slash commands ---------------------------------------------------------------------------------

chat = {}
SlashCmdList.OMNYLOOTWATCH("status")
check(chatHas("Loot: |cffffffffGroup Loot|r, Threshold: |cff0070ddRare|r"), "/lw status")
popup():Hide()
SlashCmdList.OMNYLOOTWATCH("test")
check(popupTitle() == "Group loot rules", "/lw test")
SlashCmdList.OMNYLOOTWATCH("testwarn")
check(popupTitle() == "|cffff3333Loot rules changed!|r", "/lw testwarn")
popup().scripts.OnDragStop(popup())
SlashCmdList.OMNYLOOTWATCH("reset")
check(LootWatchDB.point == "TOP" and LootWatchDB.y == -160 and chatHas("Popup position reset."), "/lw reset")
chat = {}
SlashCmdList.OMNYLOOTWATCH("debug")
check(chatHas("raw: 3, <none>, <none>") and chatHas("events the client does not know = GROUP_LEFT"),
  "/lw debug: the raw answer and the events the client lacks")
SlashCmdList.OMNYLOOTWATCH("toggle")
check(LootWatchDB.enabled == false and chatHas("disabled."), "/lw toggle: off")
method = 4
event("PARTY_LOOT_METHOD_CHANGED")
check(not popup():IsShown() and #chat == 0, "off: no Popups")
check(minimapTooltip():find("Off", 1, true), "the Minimap Button tooltip says Off")
SlashCmdList.OMNYLOOTWATCH("toggle")
runTimers()
check(LootWatchDB.enabled and popupTitle() == "Group loot rules", "on again: the rules as for a new group")
chat = {}
SlashCmdList.OMNYLOOTWATCH("nonsense")
check(chatHas("/lw test"), "an unknown command prints the help")

-- The Module Tab and the tooltip -----------------------------------------------------------------

SlashCmdList.OMNYLOOTWATCH("")
check(OmnyForeverHub and OmnyForeverHub:IsShown() and visibleText("Watching the loot rules.")
  and visibleText("Loot: |cffffffffNeed Before Greed|r\nThreshold: |cff0070ddRare|r"), "/lw opens the tab with the rules now")
check(visibleText("ON A CHANGE") and visibleText("To Master Looter") and visibleText("Threshold falls")
  and visibleText("Chat lines"), "the tab shows the settings")
local function hoverTooltip(first)
  for _, w in ipairs(widgets) do
    if w.scripts.OnEnter and w:IsVisible() then
      w.scripts.OnEnter(w)
      if tooltip[1] == first then return table.concat(tooltip, " | ") end
    end
  end
end
local rowTip = hoverTooltip("To Master Looter")
check(rowTip and rowTip:find("hands out the items", 1, true) and rowTip:find("Now: |cffff5555Alarm|r", 1, true),
  "a row's tooltip: what it reacts to and its Reaction now")
LootWatchDB.react.method.masterlooter = "off"
check(hoverTooltip("To Master Looter"):find("Now: |cff8a94a1Off|r", 1, true), "the row's tooltip follows the setting")
LootWatchDB.react.method.masterlooter = "alarm"
local segTip = hoverTooltip("Off - Threshold falls")
check(segTip and segTip:find("no chat line", 1, true), "a button's tooltip: what the Reaction does")
check(minimapTooltip():find("Need Before Greed", 1, true), "the Minimap Button tooltip shows the rules")
inGroup = false
event("GROUP_ROSTER_UPDATE")
check(visibleText("Not in a group"), "the tab follows the group")

-- The stand-alone AddOn loaded too ---------------------------------------------------------------

standAlone = true
chat = {}
login()
check(chatHas("stand-alone LootWatch AddOn is loaded too"), "the stand-alone AddOn loaded too: said once")
inGroup = true
event("GROUP_JOINED")
check(not popup():IsShown() and #chat == 0, "and this Module stays quiet")

io.write("\nsmoke passed\n")
