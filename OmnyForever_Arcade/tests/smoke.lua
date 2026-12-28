-- Smoke test: loads the Core and Arcade in TOC order against a stubbed WoW
-- API and drives them like a player would: the Module Tab, Practice vs Bot to
-- the end, Play again and Surrender, then real Duels over (fake) whispers
-- against "Bob", a second client running Arcade's pure Session with the
-- Practice driver: Bob's Challenge with the popup, /oa duel, declining,
-- Do not disturb, the lobby (party PING/PONG), /oa ping to oneself, /oa debug
-- and a logout during a Duel. Catches wiring errors the pure tests cannot see.
-- Run from the Module folder: luajit tests/smoke.lua

-- WoW API ----------------------------------------------------------------------

local chat = {}
local clock = 1000
_G.GetTime = function() return clock end
_G.time = function() return 1764964440 + math.floor(clock) end
_G.date = os.date
-- WoW Forever: UnitName gives the first name and the surname; whispers and
-- AddOn message senders use "First Surname" (no realms).
_G.UnitName = function(unit)
  if unit == "player" then return "Omny", "Bonk" end
  if unit == "party1" or unit == "target" then return "Bob", "Stone" end
end
_G.UnitNameUnmodified = UnitName
_G.UnitClass = function(unit)
  if unit == "player" then return "Paladin", "PALADIN", 2 end
  return "Mage", "MAGE", 8
end
local inGroup = false
_G.UnitExists = function(unit) return unit == "player" or unit == "target" or (unit == "party1" and inGroup) end
_G.UnitIsUnit = function(a, b) return a == b end
_G.UnitIsPlayer = function() return true end
_G.IsInGroup = function() return inGroup end
_G.IsInRaid = function() return false end
_G.GetNumGroupMembers = function() return inGroup and 2 or 0 end
local inCombat = false
_G.InCombatLockdown = function() return inCombat end
_G.UnitAffectingCombat = function() return inCombat end
_G.IsInInstance = function() return false, "none" end
_G.Ambiguate = function(name) return name end
_G.DEFAULT_CHAT_FRAME = { AddMessage = function(_, m) chat[#chat + 1] = m end }
_G.print = function(...) chat[#chat + 1] = table.concat({ ... }, " ") end
_G.SlashCmdList = {}
_G.GameFontHighlightSmall = {}
local emotes, sounds = {}, {}
_G.DoEmote = function(token) emotes[#emotes + 1] = token end
_G.SOUNDKIT = { READY_CHECK = 8960, IG_ABILITY_PAGE_TURN = 836, RAID_WARNING = 8959, IG_QUEST_LIST_COMPLETE = 878,
  IG_QUEST_FAILED = 847, IG_MAINMENU_OPTION_CHECKBOX_ON = 856 }
_G.PlaySound = function(id) sounds[#sounds + 1] = id end
_G.RAID_CLASS_COLORS = { WARRIOR = { colorStr = "ffc69b6d" }, MAGE = { colorStr = "ff3fc7eb" },
  ROGUE = { colorStr = "fffff468" }, PALADIN = { colorStr = "fff48cba" } }
_G.CLASS_ICON_TCOORDS = { WARRIOR = { 0, 0.25, 0, 0.25 }, MAGE = { 0.25, 0.5, 0, 0.25 }, ROGUE = { 0.5, 0.75, 0, 0.25 },
  PALADIN = { 0, 0.25, 0.5, 0.75 } }
local cursorX, cursorY = 0, 0
_G.GetCursorPosition = function() return cursorX, cursorY end
local onLink -- a click on a link in the chat (Blizzard's SetItemRef)
_G.EventRegistry = { RegisterCallback = function(_, event, fn, owner) if event == "SetItemRef" then onLink = function(link) fn(owner, link) end end end }
_G.GameTooltip = setmetatable({}, { __index = function() return function() end end })

-- Timers (C_Timer.After), run by run(). Timers falling due together fire
-- newest first: the client does not keep their order either.
local timers = {}
_G.C_Timer = { After = function(seconds, fn) timers[#timers + 1] = { at = clock + seconds, fn = fn } end }

-- Events this client knows; registering any other one errors, as in WoW.
local KNOWN_EVENTS = { DISPLAY_SIZE_CHANGED = true, UI_SCALE_CHANGED = true, PLAYER_REGEN_DISABLED = true, PLAYER_REGEN_ENABLED = true, PLAYER_LOGIN = true, PLAYER_LOGOUT = true, PLAYER_ENTERING_WORLD = true, ADDON_LOADED = true,
  GROUP_ROSTER_UPDATE = true, CHAT_MSG_ADDON = true }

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
function Widget:SetText(text) self.text = text end
function Widget:GetText() return self.text end
function Widget:CreateTexture() return newWidget("Texture", self) end
function Widget:CreateLine() return newWidget("Line", self) end
function Widget:CreateMaskTexture() return newWidget("Mask", self) end
function Widget:SetVertexColor(red, green, blue, alpha) self.color = { red, green, blue, alpha } end
function Widget:CreateFontString() return newWidget("FontString", self) end
function Widget:SetPoint(...) self.points = self.points or {}; self.points[#self.points + 1] = { ... } end
function Widget:ClearAllPoints() self.points = {} end
function Widget:GetPoint(i) return unpack((self.points or {})[i or 1] or {}) end
function Widget:SetHeight(h) self.height = h end
function Widget:GetHeight() return self.height end
function Widget:AddMessage(m) self.messages = self.messages or {}; self.messages[#self.messages + 1] = m end
function Widget:Clear() self.messages = {} end
function Widget:Click(button) if self.scripts.OnClick then self.scripts.OnClick(self, button or "LeftButton") end end
_G.UIParent = newWidget("Frame")
_G.Minimap = newWidget("Frame")
_G.CreateFrame = function(kind, name, parent)
  local w = newWidget(kind, parent)
  if name then _G[name] = w end
  return w
end
_G.UISpecialFrames, _G.tinsert = {}, table.insert
_G.C_AddOns = {
  GetNumAddOns = function() return 0 end,
  GetAddOnInfo = function() end, IsAddOnLoaded = function() end, GetAddOnDependencies = function() end,
}
local function fireEvent(event, ...)
  for _, f in ipairs(widgets) do
    if f.events[event] and f.scripts.OnEvent then f.scripts.OnEvent(f, event, ...) end
  end
end

-- Bob: a second client (Arcade's pure core in its own namespace) ------------------------

local function rng(seed)
  return function()
    seed = (seed * 1103515245 + 12345) % 2147483648
    return seed / 2147483648
  end
end
local bobNs = {}
for line in io.lines("OmnyForever_Arcade.toc") do
  local file = line:match("^Core\\(%w+%.lua)%s*$")
  if file then assert(loadfile("Core/" .. file))("OmnyForever_Arcade", bobNs) end
end
local mail = {} -- messages on their way: { at, fn }
local function deliver(fn) mail[#mail + 1] = { at = clock + 0.1, fn = fn } end
local bobOutbox = {}
local Bob = bobNs.Session.New({
  me = "Bob Stone", now = function() return clock end, random = rng(42), defaultClass = "MAGE",
  send = function(to, text)
    bobOutbox[#bobOutbox + 1] = text
    if to == "Omny Bonk" then deliver(function() fireEvent("CHAT_MSG_ADDON", "OmnyArcade", text, "WHISPER", "Bob Stone") end) end
  end,
})
local bobSays = {} -- { text, whether only by whisper }
local bobKnows = false -- Omny Bonk is a friend of his
local BobTables = bobNs.Tables.New({
  me = "Bob Stone", now = function() return clock end, random = rng(43), member = function() return inGroup end, friend = function() return bobKnows end,
  say = function(_, text, names, public, all)
    local named = false
    for _, name in ipairs(names) do named = named or name == "Omny Bonk" end
    if inGroup and public and all then bobSays[#bobSays + 1] = { text } elseif named then bobSays[#bobSays + 1] = { text, true } end
  end,
})
local bobTells = {} -- the invitations he hears of
local BobInvites = bobNs.Invites.New({ me = "Bob Stone", now = function() return clock end, notify = function(kind, i) bobTells[#bobTells + 1] = { kind, i } end,
  send = function(_, _, text) bobSays[#bobSays + 1] = { text, true } end })
local bobSide -- his side games, once there are some
local bobDriver = bobNs.Practice.New(Bob, rng(7))
local bobDrives = true

-- The client's AddOn messages.
local sent, prefixes = {}, {}
local deaf = false -- what I whisper gets lost
local throttled = 0 -- so many sends are refused (AddonMessageThrottle)
_G.C_ChatInfo = {
  RegisterAddonMessagePrefix = function(prefix) prefixes[prefix] = true; return true end,
  SendAddonMessage = function(prefix, text, channel, target)
    assert(prefixes[prefix], "prefix not registered")
    assert(#text <= 255, "message too long")
    assert(channel ~= "GUILD", "Arcade must never use GUILD")
    if throttled > 0 then
      throttled = throttled - 1
      return 3
    end
    sent[#sent + 1] = { text = text, channel = channel, target = target }
    if channel == "WHISPER" and target == "Bob Stone" then
      local side = bobSide and text:match("^%d+|SG|(.*)$")
      if side then
        if not deaf then deliver(function() bobSide:Receive("Omny Bonk", bobNs.Protocol.Decode(text).fields) end) end
      elseif not deaf then
        local msg = bobNs.Protocol.Decode(text)
        if msg and bobNs.Tables.TYPES[msg.type] then deliver(function() BobTables:Receive("Omny Bonk", msg.type, msg.fields) end)
        elseif msg and bobNs.Invites.TYPES[msg.type] then deliver(function() BobInvites:Receive("Omny Bonk", msg.type, msg.fields) end)
        else deliver(function() Bob:Receive("Omny Bonk", text) end) end
      end
    elseif channel == "WHISPER" and target == "Omny Bonk" then
      deliver(function() fireEvent("CHAT_MSG_ADDON", prefix, text, "WHISPER", "Omny Bonk") end)
    elseif channel == "PARTY" then
      deliver(function() fireEvent("CHAT_MSG_ADDON", prefix, text, "PARTY", "Omny Bonk") end)
      local msg = bobNs.Protocol.Decode(text)
      if msg and bobNs.Tables.TYPES[msg.type] then deliver(function() BobTables:Receive("Omny Bonk", msg.type, msg.fields) end) end
      if text:find("|PING") then
        deliver(function() fireEvent("CHAT_MSG_ADDON", prefix, bobNs.Protocol.VERSION .. "|PONG|" .. (Bob:InDuel() and "busy" or "ready"), "WHISPER", "Bob Stone") end)
      end
    end
    return 0
  end,
}

-- Time: moves the clock in 0.1 s steps; runs timers, mail, OnUpdate scripts and Bob.
local function run(seconds)
  local stop = clock + seconds
  while clock < stop - 1e-9 do
    clock = clock + 0.1
    for _, list in ipairs({ timers, mail }) do
      local due = {}
      for i = #list, 1, -1 do if list[i].at <= clock then table.insert(due, 1, table.remove(list, i)) end end
      if list == timers then
        for i = #due, 1, -1 do due[i].fn() end
      else
        for _, t in ipairs(due) do t.fn() end
      end
    end
    for _, w in ipairs(widgets) do
      if w.scripts.OnUpdate and w:IsVisible() then w.scripts.OnUpdate(w, 0.1) end
    end
    Bob:Tick()
    if bobDrives then bobDriver:Tick(clock) end
    BobTables:Tick()
    if bobSide then bobSide:Tick() end
    local T = BobTables:Table()
    BobInvites:Tick(T and T.mine and T or nil)
    for _, m in ipairs(bobSays) do deliver(function() fireEvent("CHAT_MSG_ADDON", "OmnyArcade", m[1], m[2] and "WHISPER" or "PARTY", "Bob Stone") end) end
    bobSays = {}
  end
end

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
loadAddOn("../OmnyForever/", "OmnyForever")
-- The Debug Window's lines go to chat, so the checks below read them there.
OmnyForever.ShowDebugWindow = function(_, text) for line in text:gmatch("[^\n]+") do _G.print(line) end end
local ns = loadAddOn("", "OmnyForever_Arcade")
local App = ns.App
-- A part of its own, wired in as the files of Wire/ are.
local part = { got = {}, ticks = 0, refreshed = 0 }
ns.Protocol.FIELDS.ZZZ = 1
App.OnMessage("ZZZ", function(from, f, channel) part.got[#part.got + 1] = from .. " " .. f[1] .. " " .. channel end, { via = "WHISPER" })
App.On("login", function() part.login = App.session ~= nil and App.tables ~= nil end)
App.On("tick", function(now) part.ticks, part.now = part.ticks + 1, now end)
App.On("logout", function() part.logout = true end)
App.AddSetting({ key = "zzz", name = "A new switch", text = "What it does.", default = true })
App.Commands.zzz = function(rest) part.said = rest end
ns.Tab.AddView({ key = "zzz", name = "A new view", view = {
  Build = function(p) part.frame = CreateFrame("Frame", nil, p) return part.frame end,
  Refresh = function() part.refreshed = part.refreshed + 1 end, Resize = function(w, h) part.w, part.h = w, h end } })
fireEvent("PLAYER_LOGIN")

local function isInside(w, root)
  while w do if w == root then return true end; w = w.parent end
  return false
end
local function visibleTexts(root)
  local texts = {}
  for _, w in ipairs(widgets) do
    if w.kind == "FontString" and w.text and w:IsVisible() and (not root or isInside(w, root)) then texts[#texts + 1] = w.text end
  end
  return texts
end
local function shows(root, text)
  for _, t in ipairs(visibleTexts(root)) do if tostring(t):find(text, 1, true) then return true end end
  return false
end
local function button(root, label)
  for _, w in ipairs(widgets) do
    if w.kind == "Button" and w.label and w.label.text == label and w:IsVisible() and isInside(w, root) then return w end
  end
end
local function check(cond, msg)
  if not cond then
    local said = {}
    for _, l in ipairs(chat) do said[#said + 1] = tostring(l) end
    error(msg .. "\n    visible: " .. table.concat(visibleTexts(nil), " | ") .. "\n    chat: " .. table.concat(said, " | "), 2)
  end
  io.write("  ok   ", msg, "\n")
end
local function said(text)
  for _, l in ipairs(chat) do if tostring(l):find(text, 1, true) then return true end end
  return false
end
local function oa(msg) chat = {}; SlashCmdList.OMNYARCADE(msg) end
local function window() return OmnyArcadeDuelWindow end
local function popup() return OmnyArcadeChallengePopup end

-- Plays the player's side through the Duel window: Ready, then the first
-- playable card of the hand whenever a Pick is due, until the Duel is over.
local function playThrough(maxSeconds)
  local s = App.session
  local spent = 0
  while s.phase ~= "over" and spent < maxSeconds do
    if s.phase == "class" and not s.mine.lock then
      local ready = button(window(), "Ready")
      if ready then ready:Click() end
    elseif s:CanPick() then
      for _, w in ipairs(widgets) do
        if w.playable and w:IsVisible() and isInside(w, window()) then w:Click(); break end
      end
    end
    run(0.5)
    spent = spent + 0.5
  end
end

io.write("Smoke\n")

local registered = OmnyForever.Modules()
check(#registered == 1 and registered[1].key == "Arcade" and registered[1].tab and not registered[1].tooltip,
  "Arcade registers with the Core: a Module Tab, no Minimap Button tooltip section")
check(type(OmnyArcadeDB) == "table" and App.session and App.session.me == "Omny Bonk" and App.session.myClass == "PALADIN",
  "OmnyArcadeDB exists after login; the Session is the player's (full name with surname), the own class preselected")
check(prefixes.OmnyArcade, "the AddOn message prefix is registered")

-- The Module Tab: sub-tabs, in each posters on the left and the panel with one big button on the right ----

local at = "Night" -- what is looked at: the views "Challenge" and "Solo", or "Night", the window of the game night
local function go(name) at = name end
local function panel()
  if at ~= "Night" then return ns[at].panel end
  local window = ns.NightWindow
  return window.frame and { frame = window.frame, button = window.call.frame:IsVisible() and window.call.stop or window.foot.big, note = window.foot.text }
end
local function tile(key) -- a poster of the view looked at
  if at == "Night" then return ns.NightWindow.games.stack:Find("game", function(item) return item.key == key end) end
  for _, w in ipairs(widgets) do if w.key == key and w.sprite and isInside(w, ns[at].panel.frame.parent) then return w end end
end
local function big() return panel().button:IsShown() and panel().button.label.text or nil end
local function bigNote() return panel().note.text end
local function seen(text) return shows(panel().frame, text) end -- in the panel
local function inPanel(label) return button(panel().frame, label) end
local function press() panel().button:Click() end
local function whoRow(name)
  for _, w in ipairs(widgets) do
    if w.left and w.index and w:IsVisible() and isInside(w, ns.Challenge.who) and tostring(w.left.text):find(name, 1, true) then return w end
  end
end
local function choose(name)
  local box = ns.Challenge.who.box
  box:SetText(name)
  box.scripts.OnEnterPressed(box)
end

oa("")
check(button(OmnyForeverHub, "Game night") and shows(ns.Night.card, "Play together") and shows(ns.Night.list, "Nobody has started one yet") and App.GameChosen() == "shove",
  "a fresh account starts on Game night, the door to its window; /oa duel without a game means Shove Off")
check(button(OmnyForeverHub, "Start a Game Night") and not App.tables:Table() and #sent == 0, "nothing is started or said before a click")
button(OmnyForeverHub, "Challenge"):Click()
go("Challenge")
check(tile("shove").badge:IsShown() and seen("Shove Off") and seen("EXPERIMENTAL") and not ns.Night.card:IsVisible(), "Challenge: Shove Off is marked as experimental")
tile("cards"):Click()
check(OmnyArcadeDB.game == "cards" and tile("cards").badge:IsShown() and not tile("shove").badge:IsShown()
  and seen("Class Duel") and seen("Join a party or raid to see players here."),
  "a click on a poster chooses its game: check mark, its panel; no group yet")
check(big() == "Challenge" and panel().button.look == "off" and bigNote() == "Type a name below the list, or join a group." and not whoRow("Training Dummy"),
  "nobody chosen: the big button waits and says for what")

do -- the page at the smallest, a middle and a large size
  local page = panel().frame.parent.parent
  local nameWidth = function(text, font) return #text * (font == "large" and 9 or font == "small" and 5.7 or 7) end -- generous for the client's font
  local rows = {}
  for _, size in ipairs({ { 838, 489 }, { 1000, 600 }, { 1370, 748 }, { 838, 489 } }) do
    page.OmnyResize(size[1], size[2])
    local w, h = size[1] - 32, size[2] - 66
    local texts = {}
    for _, view in ipairs({ "Challenge", "Solo" }) do
      at = view
      local fits, n, top = true, 0, 0
      for _, p in ipairs(widgets) do
        if p.sprite and p.key and isInside(p, panel().frame.parent) then
          n = n + 1
          local x, y = p.points[1][2], p.points[1][3]
          local font = p.line.text == "" and "small" or p.sizeW >= 230 and "large" or "normal"
          local zoom = p.sprite.sizeH / 24
          fits = fits and x >= 0 and x + p.sizeW <= w - 14 - panel().w and p.sizeH - y <= h - top
            and nameWidth(p.name.text, font) <= p.sizeW - (font == "small" and 14 or 20) and zoom >= 1 and p.sprite.sizeW <= p.sizeW * 0.85
        end
      end
      check(fits and n == ({ Challenge = 7, Solo = 10 })[view] and panel().w >= 286 and panel().h == h - top,
        size[1] .. "x" .. size[2] .. ", " .. view .. ": " .. n .. " posters inside the page with room for their names")
      texts[#texts + 1] = panel().w
    end
    at = "Challenge"
    check(texts[1] == texts[2], "  the panel is equally wide everywhere: " .. texts[1])
    rows[#rows + 1] = ns.Challenge.who.list.fits
  end
  check(rows[1] >= 8 and rows[2] > rows[1] and rows[3] > rows[2] and rows[4] == rows[1], "more rows for the group in a higher page: " .. table.concat(rows, ", "))
  local before = #widgets
  for _ = 1, 20 do run(0.5) end
  check(#widgets == before, "refreshing makes no frames or textures")
end

do -- Challenge: every state of the big button
  local s, lobby, now = App.session, App.lobby, function() return clock end
  local group, real = {}, ns.Game.GroupMembers
  ns.Game.GroupMembers = function() return { unpack(group) } end
  local function join(...)
    group = { ... }
    fireEvent("GROUP_ROSTER_UPDATE")
  end
  local version = ns.Protocol.VERSION
  tile("boom"):Click()
  join({ name = "Ada Reed", class = "MAGE" }, { name = "Cid Moss", class = "ROGUE" }, { name = "Dora Lane", class = "WARRIOR" })
  lobby:Heard("Dora Lane", "ready", version, now())
  App.GroupChanged()
  local ada, dora = whoRow("Ada Reed"), whoRow("Dora Lane")
  check(dora.index == 1 and ada.index == 2 and dora.right.text == "Ready" and ada.right.text == "No Omny Arcade"
    and dora.left.text == "|cffc69b6dDora Lane|r" and bigNote() == "Click who you want to play against.", "ready players come first, names in class colours")
  dora:Click()
  check(big() == "Challenge Dora Lane" and bigNote():find("half a minute") and whoRow("Dora Lane").chosen,
    "a ready player chosen: Challenge")
  for status, words in pairs({ busy = "is playing right now", dnd = "does not want to be disturbed" }) do
    lobby:Heard("Dora Lane", status, version, now())
    ns.Tab.Refresh()
    press()
    check(big() == "Challenge Dora Lane" and panel().button.look == "off" and bigNote():find(words) and s.phase == "idle",
      status .. ": the button is dead and says why")
  end
  lobby:Heard("Dora Lane", "ready", version + 1, now())
  ns.Tab.Refresh()
  check(panel().button.look == "off" and bigNote():find("another Omny Arcade version"), "another version: dead, with the reason")
  whoRow("Ada Reed"):Click()
  check(big() == "Challenge Ada Reed" and panel().button.look == "go" and bigNote():find("No answer from Ada Reed"), "no answer: one can still try")
  lobby.askedAt = now()
  ns.Tab.Refresh()
  check(panel().button.look == "off" and bigNote() == "Asking Ada Reed...", "just asked: it says so")
  lobby.askedAt = nil
  whoRow("Dora Lane"):Click()
  lobby:Heard("Dora Lane", "ready", version, now())
  ns.Tab.Refresh()
  press()
  check(s.phase == "idle" and seen("SET UP THE GAME") and seen("Against Dora Lane.") and seen("Turns at most")
    and not ns.Challenge.who:IsVisible() and big() == "Send the Challenge", "a click first asks how to play")
  inPanel("Cancel"):Click()
  check(ns.Challenge.who:IsVisible() and big() == "Challenge Dora Lane" and not inPanel("Cancel"), "Cancel goes back")
  press()
  inPanel("150"):Click()
  inPanel("30 s"):Click()
  check(inPanel("150").chosen and not inPanel("100").chosen and seen("usually 100"), "a choice for each option")
  press()
  check(s.phase == "challenging" and s.game == "boom;h150;t30" and bigNote() == "Challenge to Boomtown Brawl (150 health, 30 s per turn) sent to Dora Lane.",
    "the Challenge goes out with them")
  press()
  s.lastChallenge = {}
  press()
  check(inPanel("150").chosen and inPanel("30 s").chosen, "the next time they are chosen already")
  inPanel("100"):Click()
  inPanel("60 s"):Click()
  press()
  check(s.phase == "challenging" and s.opponent == "Dora Lane" and s.game == "boom" and big() == "Cancel (35 s)" and panel().button.look == "stop"
    and bigNote() == "Challenge to Boomtown Brawl sent to Dora Lane.", "a click challenges to the chosen game; the button cancels and counts down")
  run(7.5)
  check(big() == "Cancel (28 s)" and App.Status() == "Challenge to Boomtown Brawl sent to Dora Lane", "28 seconds left")
  press()
  check(s.phase == "idle" and big() == "Challenge Dora Lane", "cancelled; she stays chosen")

  join({ name = "Ada Reed", class = "MAGE" })
  check(big() == "Challenge Dora Lane", "gone from the group for a moment: still chosen")
  run(6)
  check(big() == "Challenge" and panel().button.look == "off", "she has left: nobody is chosen")
  choose("zoe  FLINT")
  check(big() == "Challenge Zoe FLINT" and bigNote():find("Not in your group") and whoRow("Zoe FLINT").index == 1, "the box takes any name, Enter chooses it")
  run(20)
  check(big() == "Challenge Zoe FLINT", "and keeps it")
  choose("ada reed")
  check(whoRow("Ada Reed").chosen and not whoRow("Zoe"), "a member's name typed in any case chooses the member")
  choose("omny bonk")
  check(whoRow("Ada Reed").chosen and said("cannot challenge yourself"), "not oneself")

  App.ChooseOpponent(nil)
  local raid = {}
  for i = 1, 39 do raid[i] = { name = string.format("Raider %02d", i), class = "MAGE" } end
  lobby:Heard("Raider 39", "ready", version, now())
  join(unpack(raid))
  local list = ns.Challenge.who.list
  check(#list.rows < 39 and whoRow("Raider 39").index == 1 and not whoRow("Raider 38"), "a raid: ready ones on top, the rest waits below")
  for _ = 1, 40 do list.frame.scripts.OnMouseWheel(list.frame, -1) end
  check(whoRow("Raider 38").index == 39 and not whoRow("Raider 39"), "the mouse wheel scrolls to the last one")
  check(App.Status() == "1 player ready in your group", "the Hub says how many are ready")
  button(OmnyForeverHub, "Game night"):Click()
  go("Night")
  button(OmnyForeverHub, "Start a Game Night"):Click()
  local Players = ns.NightPlayers
  local rows = Players.there.stack.pools.person
  check(App.tables:Table() and App.tables:Table().key == "murlocs" and not OmnyForeverHub:IsShown() and Players.frame:IsVisible(), "Start a Game Night: it opens in place of the Hub, on the tab Players, with Crazy Murlocs picked")
  check(#rows >= 8 and rows[1].item.name == "Raider 39" and rows[1].word.text == "Has Omny Arcade" and rows[2].word.text == "No Omny Arcade seen"
    and button(Players.frame, "Invite all 39"), "it lists the group: who of them has the AddOn stands first")
  for _ = 1, 40 do Players.there.stack.frame.scripts.OnMouseWheel(Players.there.stack.frame, -1) end
  check(Players.there.stack:Find("person", function(item) return item.name == "Raider 38" end), "the mouse wheel scrolls to the last one")
  App.NightTab("play")
  local window = ns.NightWindow
  for i = 1, 9 do App.tables:AddDummy() end
  UIParent.GetWidth, UIParent.GetHeight = function() return 1920 end, function() return 1200 end
  for _, size in ipairs({ { 880, 640 }, { 620, 480 }, { 1400, 900 }, { 880, 640 } }) do
    OmnyArcadeDB.sizes = { nightWindow = { width = size[1], height = size[2] } }
    fireEvent("UI_SCALE_CHANGED")
    local fits, n = true, 0
    for _, row in ipairs(window.games.stack.pools.game) do
      if row.item then
        n = n + 1
        fits = fits and row.pic.sprite.sizeH >= 16 and #row.name.text * 5.7 <= row.sizeW - row.pic.sizeW - 12
      end
    end
    fits = fits and window.opts.frame.points[1][2] + window.opts.frame.sizeW <= size[1] - 8 and window.opts.step.rowH >= 40
    check(fits and n >= 5 and tile("murlocs").item.on and shows(window.frame, "10 players") and big() == "Start Crazy Murlocs with 10" and not shows(window.frame, "look on and play"),
      size[1] .. "x" .. size[2] .. ": all of it fits")
  end
  App.PickGame("demon")
  check(big() == "Start Racing Demon with 5" and shows(window.frame, "The other 5 look on and play the round after."), "a game with room for five: the others look on")
  App.PickGame("murlocs")
  UIParent.GetWidth, UIParent.GetHeight, OmnyArcadeDB.sizes = nil, nil, nil
  App.LeaveNight()
  check(not App.tables:Table() and not window.IsShown(), "Leave, with nobody else there: it is over, the window goes")
  OmnyForever.OpenHub("Arcade")
  join()

  -- Practice is under Solo.
  button(OmnyForeverHub, "Solo"):Click()
  go("Solo")
  tile("boom"):Click()
  check(big() == "Start" and seen("PRACTICE") and seen("Turns at most") and bigNote():find("Training Dummy"), "Solo: Practice with its options")
  press()
  check(s.opponent == ns.Practice.BOT and s.game == "boom", "starts with one click")
  run(1)
  check(big() == "Show the game" and bigNote() == "Boomtown Brawl with the Training Dummy is running.", "a running Duel: Show the game")
  OmnyArcadeGameWindow:Hide()
  press()
  check(OmnyArcadeGameWindow:IsShown(), "and it does")
  s:Surrender()
  s:Close()
  button(OmnyForeverHub, "Challenge"):Click()
  go("Challenge")
  bobDrives = false
  Bob:Challenge("Omny Bonk", "shove")
  run(0.5)
  check(big() == "Accept Bob Stone" and bigNote():find("Challenges you to Shove Off"), "a Challenge to me: the button accepts it")
  ns.Challenge.SetUp({ key = "boom", label = "Start", text = "" })
  check(big() == "Accept Bob Stone", "it goes before what is being set up")
  Bob:CancelChallenge()
  run(0.5)
  check(big() == "Challenge", "withdrawn")
  bobDrives = true
  s.lastChallenge = {}
  for i = #sent, 1, -1 do sent[i] = nil end
  ns.Game.GroupMembers = real
  App.GroupChanged()
  OmnyArcadeGameWindow:Hide()
end

do -- Solo: Solitaire
  local Book, window, realMembers = ns.Book, ns.SolitaireWindow, ns.Game.GroupMembers
  local calls = {}
  local realShow, realNew, realShare = window.Show, window.New, window.Share
  window.Show = function(kind) calls[#calls + 1] = "show " .. tostring(kind) end
  window.New = function(key) calls[#calls + 1] = "new " .. tostring(key) end
  window.Share = function() calls[#calls + 1] = "share" end
  local function click() press() return calls[#calls] end
  local function row(name)
    for _, w in ipairs(widgets) do if w.variant and w.left.text == name and w:IsVisible() then return w end end
  end
  button(OmnyForeverHub, "Solo"):Click()
  go("Solo")
  tile("klondike"):Click()
  check(OmnyArcadeDB.solo == "klondike" and tile("klondike").badge:IsShown() and row("Klondike, draw 1").chosen and not row("Spider, 2 suits") and big() == "Play",
    "Klondike: its variants, nobody else needed")
  check(click() == nil and big() == "Deal" and seen("Which deals") and inPanel("Can be solved").chosen, "Play asks which deals")
  check(click() == "new k1", "and Deal opens the window on one")
  tile("spider"):Click()
  row("Spider, 2 suits"):Click()
  check(Book.Variant() == "s2" and row("Spider, 2 suits").chosen and not row("Klondike, draw 1") and bigNote():find("Not every Spider deal"), "Spider: a click chooses the variant")
  check(click() == "new k1" and big() == "Deal" and seen("Moving cards") and inPanel("Click or drag").chosen and not seen("Which deals"), "Play asks how the cards are moved")
  inPanel("Drag only"):Click()
  check(inPanel("Drag only").chosen and ns.Setup.Chosen("spider").move == 1 and ns.Setup.Chosen("klondike").move == 0, "chosen for Spider alone")
  ns.Setup.Choose("spider", "move", 0)
  check(click() == "new s2", "and Deal deals")

  local st = ns.Solitaire.Deal(1, 3)
  ns.Solitaire.Draw(st)
  Book.Put("klondike", { variant = "k3", game = ns.Solitaire.Save(st), secs = 5 })
  tile("klondike"):Click()
  check(row("Klondike, draw 3").chosen and big() == "Continue: 1 move, 0 of 52 home" and click() == "show klondike" and inPanel("New deal"),
    "a saved game: its variant, Continue, and New deal above it")
  inPanel("New deal"):Click()
  check(big() == "Deal" and bigNote() == "Replaces your Klondike, draw 3 game. You will be asked first.", "New deal: the step, with what it replaces")
  check(click() == "new k3", "and the window asks")
  Book.SetVariant("k1")
  ns.Tab.Refresh()
  check(big() == "New deal" and bigNote() == "Replaces your Klondike, draw 3 game (1 move). You will be asked first. Pick its row to continue it." and row("Klondike, draw 3").right.text == "0 of 52 home",
    "the other variant's game is in the way: it says so")
  Book.Put("klondike", nil)

  -- The daily.
  local number = ns.Solo.Today()
  local _, par = ns.Deals.Daily(number)
  ns.Game.GroupMembers = function() return { { name = "Bob Stone", class = "MAGE" }, { name = "Cid Moss", class = "ROGUE" } } end
  App.GroupChanged()
  App.lobby:HeardDaily("Bob Stone", number, 101, 200)
  App.lobby:HeardDaily("Cid Moss", number + 1, 90, 100)
  tile("daily"):Click()
  check(seen("DAILY #" .. number) and seen("Not played yet") and seen("par " .. par)
    and seen("next in ") and big() == "Play today's deal" and not seen("101 moves") and not inPanel("Share in chat"),
    "the ticket before: number, par, time to the next; no results of others")
  click()
  check(calls[#calls] ~= "show daily" and big() == "Deal" and seen("Moving cards") and not seen("Not played yet") and bigNote() == "Your first solution counts.", "the daily: first how the cards are moved")
  inPanel("Cancel"):Click()
  check(big() == "Play today's deal" and seen("Not played yet"), "Cancel goes back")
  click()
  check(click() == "show daily" and big() == "Play today's deal", "and Deal opens today's")
  st = ns.Solitaire.Deal((ns.Deals.Daily(number)))
  ns.Solitaire.Draw(st)
  Book.Put("daily", { game = ns.Solitaire.Save(st), secs = 9, number = number })
  ns.Tab.Refresh()
  check(seen("Under way") and big() == "Continue: 1 move, 0 of 52 home" and click() == "show daily", "under way: goes on at once")
  Book.Put("daily", { game = ns.Solitaire.Save(st), secs = 9, number = number + 6 })
  ns.Tab.Refresh()
  check(big() == "Play today's deal" and bigNote() == "Opening it drops your unfinished Daily #" .. number + 6 .. ".", "another day's unfinished daily: the button says what becomes of it")
  Book.Put("daily", nil)
  Book.DailySolved(number, 120, 252)
  ns.Tab.Refresh()
  check(seen("Solved") and seen("120 moves, 4:12") and big() == "Play it again" and bigNote():find("Practice"),
    "solved: my moves and time")
  check(seen("1  |cff3fc7ebBob Stone|r") and seen("2  You") and not seen("Cid Moss"),
    "now the group's results of the same number show, the best first")
  inPanel("Share in chat"):Click()
  check(calls[#calls] == "share", "Share")
  check(ns.Solo.Left(5 * 3600 + 11 * 60 + 5) == "5 h 12 m" and ns.Solo.Left(59 * 60) == "59 m", "the time left in h and m")
  local realTime = ns.Game.ServerTime
  ns.Game.ServerTime = function() return realTime() + 400 * 86400 end
  run(0.6)
  check(seen("DAILY #" .. ns.Solo.Today()) and seen("Not played yet")
    and big() == "Play today's deal" and bigNote() == "Your first solution counts.", "midnight: the next ticket by itself, with its button")
  ns.Game.ServerTime = realTime

  -- The race: a game for two like the others.
  button(OmnyForeverHub, "Challenge"):Click()
  go("Challenge")
  tile("race"):Click()
  check(ns.Challenge.who:IsVisible() and big() == "Challenge" and App.GameChosen() == "race", "the race is under Challenge, and /oa duel means it too")
  whoRow("Bob Stone"):Click()
  check(big() == "Challenge Bob Stone", "the same button as in the other games")
  App.ChooseOpponent(nil)

  -- Scores.
  local empty = App.stats
  App.stats = ns.Stats.Open({})
  button(OmnyForeverHub, "Scores"):Click()
  check(not panel().frame:IsVisible() and shows(OmnyForeverHub, "Overview") and shows(OmnyForeverHub, "No results yet"), "Scores, empty")
  App.stats:Record({ result = "win", game = "race", opponent = "Bob Stone", rounds = 0, home = 52, theirHome = 31, secs = 252 })
  App.stats:Record({ result = "loss", game = "boom", opponent = "Bob Stone", rounds = 9 })
  App.stats:Record({ result = "draw", game = "cards", opponent = "Cid Moss", rounds = 7, myClass = "MAGE", theirClass = "ROGUE" })
  ns.Tab.Refresh()
  local function navRow(name) -- a line of the list on the left, or a player of the list beside it
    local lists = {}
    local function find()
      for _, w in ipairs(widgets) do
        if w.SetChosen and w.index and w.left and w:IsVisible() then
          if tostring(w.left.text):find(name, 1, true) then return w end
          if w.parent and w.parent.scripts and w.parent.scripts.OnMouseWheel then lists[w.parent] = true end
        end
      end
    end
    local row = find()
    if row then return row end
    -- With seven games for two the list is longer than the smallest page: it scrolls.
    for list in pairs(lists) do
      for _, delta in ipairs({ -1, 1 }) do
        for _ = 1, 40 do
          list.scripts.OnMouseWheel(list, delta)
          row = find()
          if row then return row end
        end
      end
    end
  end
  local function tableRow(name) -- a line of a table
    for _, w in ipairs(widgets) do
      if w.cells and w.index and w:IsVisible() and w.cells[1] and tostring(w.cells[1].text):find(name, 1, true) then return w end
    end
  end
  check(shows(OmnyForeverHub, "1 of 3") and shows(OmnyForeverHub, "Won for two  ·  33%") and tableRow("Solitaire Race, 1v1").cells[5].text == "100%"
    and tableRow("Boomtown Brawl").cells[3].text == "1" and not tableRow("Shove Off"), "Overview: all in all, and a line per game played, the race as well")
  check(tableRow("Bob Stone").cells[5].text == "50%" and tableRow("Cid Moss").cells[4].text == "1", "and the opponents")
  tableRow("Solitaire Race, 1v1"):Click()
  check(shows(OmnyForeverHub, "you 52, they 31 home  ·  4:12"), "a click on a game leads to it: how the last ones went")
  navRow("Boomtown Brawl"):Click()
  check(shows(OmnyForeverHub, "9 turns") and tableRow("You").cells[3].text == "0" and shows(OmnyForeverHub, "Fewest turns"), "Boomtown Brawl: my numbers and my last results")
  navRow("Class Duel"):Click()
  check(shows(OmnyForeverHub, "Mage vs Rogue  ·  Round 7"), "Class Duel tells the classes")
  button(OmnyForeverHub, "Your classes"):Click()
  check(shows(OmnyForeverHub, "Mage|r"), "and has a line for each of mine")
  navRow("Shove Off"):Click()
  check(shows(OmnyForeverHub, "Not played yet. Challenge somebody") and not button(OmnyForeverHub, "Your classes"), "a game not played yet")
  Book.Played("s2"); Book.Solved("s2", 98, 252)
  navRow("Spider, 2 suits"):Click()
  check(shows(OmnyForeverHub, "98") and shows(OmnyForeverHub, "4:12") and navRow("Spider, 2 suits").right.text == "1 / 1" and not shows(OmnyForeverHub, "YOUR LAST RESULTS"), "Solitaire: per variant")
  navRow("Daily"):Click()
  local diff = 120 - par == 0 and "par" or string.format("%+d", 120 - par)
  check(shows(OmnyForeverHub, "DAILY #" .. number .. "  ·  PAR " .. par) and tableRow("1.").cells[3].text == "120" and tableRow("1.").cells[4].text == diff, "the Daily: today's results")

  -- The scores of others: Bob's come by themselves while I look at mine.
  local bobDb = {}
  local bobStats = bobNs.Stats.Open({})
  bobStats:Record({ result = "win", game = "boom", opponent = "Somebody", rounds = 7, time = 5, detail = { turns = 7 } })
  local bobOthers = bobNs.Others.New({ db = bobDb, now = function() return clock end, time = function() return 1764964440 + clock end, today = function() return number end,
    mine = function() return { class = "MAGE", games = { boom = bobStats:Of("boom") }, solo = {}, dailies = { [number] = { moves = 111, secs = 60 } } } end,
    share = function() return true end,
    send = function(_, _, text) deliver(function() fireEvent("CHAT_MSG_ADDON", "OmnyArcade", text, "WHISPER", "Bob Stone") end) end })
  local function bobReads(from) -- what I whispered to Bob since
    for i = from, #sent do
      local msg = bobNs.Protocol.Decode(sent[i].text)
      if sent[i].target == "Bob Stone" and msg.type == "ASK" then bobOthers:Receive("Omny Bonk", msg.type, msg.fields) end
    end
  end
  fireEvent("CHAT_MSG_ADDON", "OmnyArcade", ns.Protocol.VERSION .. "|PONG|ready", "WHISPER", "Bob Stone")
  bobOthers:SendVersion("Omny Bonk", "0.6.0")
  local from = #sent + 1
  run(12)
  bobReads(from)
  run(1)
  check(App.lobby:Version("Bob Stone") == "0.6.0" and App.others:Get("Bob Stone").games.boom.turns == 7, "Bob's version and scores arrive")
  check(tableRow("1.") and shows(OmnyForeverHub, "Bob Stone") and tableRow("1.").cells[3].text == "111", "Bob's daily stands before mine")
  navRow("Boomtown Brawl"):Click()
  check(tableRow("Bob Stone").index == 1 and tableRow("Bob Stone").cells[8].text == "7" and tableRow("Bob Stone").cells[2].text == "~1", "compared, the most wins first")
  tableRow("Bob Stone"):Click()
  check(navRow("Players").chosen and navRow("Bob Stone").chosen and shows(OmnyForeverHub, "your games for two against each other: 1 won, 1 lost") and tableRow("Boomtown Brawl").cells[4].text == "1 of 1  ·  100%",
    "a click on Bob: his numbers beside mine")
  from = #sent + 1
  ns.ScorePlayers.box:SetText("dee  fox")
  ns.ScorePlayers.box.scripts.OnEnterPressed(ns.ScorePlayers.box)
  run(3)
  check(shows(OmnyForeverHub, "Asking Dee Fox...") and navRow("Dee Fox").chosen and sent[from] and sent[from].target == "Dee Fox" and sent[from].text:find("PING", 1, true), "looking somebody up asks them")
  run(9)
  check(shows(OmnyForeverHub, "No answer from Dee Fox"), "and says when there is no answer")
  oa("stats")
  check(navRow("Overview").chosen, "/oa stats")
  oa("stats bob stone")
  check(navRow("Bob Stone").chosen, "/oa stats with a name")

  -- My own scores go out only when they may, and never before the PONG.
  from = #sent + 1
  fireEvent("CHAT_MSG_ADDON", "OmnyArcade", ns.Protocol.VERSION .. "|PING", "PARTY", "Cid Moss")
  check(sent[from].text:find("|PONG|", 1, true), "a PING is answered at once")
  run(8)
  local ver
  for i = from, #sent do ver = ver or sent[i].target == "Cid Moss" and sent[i].text:match("|VER|[^|]+|(%d+)$") end
  check(ver, "then the version and the number of my scores")
  from = #sent + 1
  fireEvent("CHAT_MSG_ADDON", "OmnyArcade", ns.Protocol.VERSION .. "|ASK|0", "WHISPER", "Cid Moss")
  check(#sent == from - 1, "an answer waits for its turn")
  run(20)
  check(sent[from].text:find("|STA|" .. ver .. "|1|", 1, true) and sent[#sent].text:find("|DYS|", 1, true), "ASK: my scores and my dailies")
  App.SetSetting("share", false)
  from = #sent + 1
  fireEvent("CHAT_MSG_ADDON", "OmnyArcade", ns.Protocol.VERSION .. "|PING", "PARTY", "Cid Moss")
  fireEvent("CHAT_MSG_ADDON", "OmnyArcade", ns.Protocol.VERSION .. "|ASK|0", "WHISPER", "Cid Moss")
  run(20)
  for i = from, #sent do check(sent[i].target ~= "Cid Moss" or sent[i].text:find("|PONG|", 1, true) or sent[i].text:find("|VER|[^|]+|%-$"), "Share my scores off: " .. sent[i].text) end
  App.SetSetting("share", true)
  -- A flood of questions: one answer for Cid of the group, one for all the strangers.
  run(11)
  from = #sent + 1
  for i = 1, 40 do
    fireEvent("CHAT_MSG_ADDON", "OmnyArcade", ns.Protocol.VERSION .. "|PING", "WHISPER", "Cid Moss")
    fireEvent("CHAT_MSG_ADDON", "OmnyArcade", ns.Protocol.VERSION .. "|PING", "WHISPER", "Fake " .. string.char(64 + i))
  end
  local pongs = 0
  for i = from, #sent do if sent[i].text:find("|PONG|", 1, true) then pongs = pongs + 1 end end
  check(pongs == 2, "80 questions at once: two answers, not " .. pongs)
  App.stats = empty

  -- Settings.
  button(OmnyForeverHub, "Settings"):Click()
  check(shows(OmnyForeverHub, "A new switch") and App.Setting("zzz") and shows(OmnyForeverHub, "Do not disturb") and shows(OmnyForeverHub, "Declines every Challenge") and shows(OmnyForeverHub, "Auto-emotes") and shows(OmnyForeverHub, "Share my scores") and shows(OmnyForeverHub, "Show moves and time") and not shows(OmnyForeverHub, "Only solvable deals")
    and not shows(OmnyForeverHub, "Solitaire Race"), "Settings: every switch with its explanation")
  button(OmnyForeverHub, "Challenge"):Click()
  oa("zzz some words")
  button(OmnyForeverHub, "A new view"):Click()
  fireEvent("CHAT_MSG_ADDON", "OmnyArcade", ns.Protocol.VERSION .. "|ZZZ|7", "WHISPER", "Cid Moss")
  fireEvent("CHAT_MSG_ADDON", "OmnyArcade", ns.Protocol.VERSION .. "|ZZZ|8", "PARTY", "Cid Moss")
  fireEvent("CHAT_MSG_ADDON", "OmnyArcade", "9|ZZZ|9", "WHISPER", "Cid Moss")
  fireEvent("CHAT_MSG_ADDON", "OmnyArcade", ns.Protocol.VERSION .. "|ZZZ|6", "WHISPER", "Omny Bonk")
  local ticks, refreshed = part.ticks, part.refreshed
  run(1)
  check(part.login and part.ticks >= ticks + 9 and part.now == clock and part.refreshed > refreshed and part.said == "some words" and part.frame:IsVisible() and part.w > 0
    and #part.got == 1 and part.got[1] == "Cid Moss 7 WHISPER" and not pcall(App.OnMessage, "ZZZ", print) and not pcall(App.AddSetting, { key = "dnd" }),
    "a part of its own: login, tick, a message, a command, a switch, a sub-tab")
  button(OmnyForeverHub, "Challenge"):Click()
  window.Show, window.New, window.Share = realShow, realNew, realShare
  ns.Game.GroupMembers = realMembers
  App.GroupChanged()
  OmnyArcadeDB.solitaire = nil
  tile("cards"):Click()
end

do -- broken saved data: the tab opens, a PING is answered, the first real solution counts
  run(11) -- the same player is answered every ten seconds at most
  OmnyArcadeDB.solitaire = { v = 2, daily = { { moves = 123 }, true, old = { moves = 1, secs = 1 } }, results = { k1 = { played = "7" } }, saves = { daily = 3 } }
  fireEvent("CHAT_MSG_ADDON", "OmnyArcade", ns.Protocol.VERSION .. "|PING", "PARTY", "Cid Moss")
  button(OmnyForeverHub, "Solo"):Click()
  go("Solo")
  OmnyArcadeDB.solo = "nonsense"
  ns.Tab.Refresh()
  check(tile("klondike").badge:IsShown() and seen("0 of 7") and sent[#sent].text:find("PONG") and ns.Book.DailySolved(1, 111, 12), "broken saved data does no harm")
  OmnyArcadeDB.solitaire = nil
  button(OmnyForeverHub, "Challenge"):Click()
  go("Challenge")
  tile("cards"):Click()
  run(10) -- the version follows the PONG once the line is free
  for i = #sent, 1, -1 do sent[i] = nil end
end

-- Practice vs Bot ------------------------------------------------------------------------

oa("practice")
run(1)
check(window() and window():IsShown() and shows(window(), "Choose your class") and shows(window(), "Training Dummy"),
  "/oa practice opens the Duel window on the class pick against the Training Dummy")
playThrough(600)
local s = App.session
check(s.phase == "over" and (shows(window(), "VICTORY") or shows(window(), "DEFEAT") or shows(window(), "DRAW")),
  "a Practice Duel runs through the window to its end: " .. tostring(s.result) .. " after " .. tostring(s.duel and s.duel.round - 1) .. " Rounds")
local logBox
for _, w in ipairs(widgets) do if w.kind == "ScrollingMessageFrame" then logBox = w end end
local function logHas(text)
  for _, m in ipairs(logBox and logBox.messages or {}) do if m:find(text, 1, true) then return true end end
  return false
end
check(logHas("Both pick in secret") and logHas("Round 1 - ") and (logHas("hits you for") or logHas("Your ")),
  "the log explains the game and tells every Round in plain words")
check(shows(window(), "LAST ROUND"), "my panel shows the Last Round")
check(App.stats:Totals().games == 0 and #emotes == 0, "Practice does not count in the Stats and does no emotes")
button(window(), "Play again"):Click()
run(1)
check(s.phase == "class" and s.opponent == ns.Practice.BOT, "Play again starts a new Practice")
playThrough(0.5)
run(0.5)
check(shows(window(), "YOUR TURN") and shows(window(), "beats Control"),
  "a Round starts with YOUR TURN in the middle; every card says what it beats")
run(3.5)
check(shows(window(), "LOCKED IN") and shows(window(), "has locked in. Your move."), "the Dummy's hidden Pick shows as LOCKED IN")
button(window(), "Surrender"):Click()
check(shows(window(), "SURRENDER?"), "Surrender asks first")
button(window(), "Yes, surrender"):Click()
check(s.phase == "over" and s.result == "loss" and shows(window(), "DEFEAT") and shows(window(), "surrendered"),
  "Yes gives up: DEFEAT, the window stays to show it")
button(window(), "Close"):Click()
check(not window():IsShown() and s.phase == "idle", "Close closes the window")

-- A real Duel: Bob challenges ------------------------------------------------------------

bobDrives = false
Bob:Challenge("Omny Bonk")
run(0.5)
check(popup() and popup():IsShown() and shows(popup(), "challenges you to a Class Duel"), "Bob's Challenge opens the popup")
check(#sounds > 0, "with a sound")
button(popup(), "Accept"):Click()
run(0.5)
check(not popup():IsShown() and window():IsShown() and s.phase == "class" and s.seat == 2, "Accept: the Duel window, seat 2")
bobDrives = true
playThrough(900)
check(s.phase == "over" and Bob.phase == "over" and ns.Rules.Serialize(s.duel) == bobNs.Rules.Serialize(Bob.duel),
  "the Duel against Bob runs to the end over whispers; both clients agree: " .. tostring(s.result))
check(App.stats:Totals().games == 1 and OmnyArcadeDB.stats.recent[1].opponent == "Bob Stone", "the result goes into the Stats")
local wired = true
for _, m in ipairs(sent) do if m.channel == "WHISPER" and m.target ~= "Bob Stone" then wired = false end end
check(wired, "every Duel message is a whisper to Bob Stone")
button(window(), "Close"):Click()

-- /oa duel, then Surrender -----------------------------------------------------------------

run(Bob.SPAM_WINDOW or 0)
oa("duel bob  stone")
check(said("Challenge to Class Duel sent to Bob Stone."), "/oa duel bob  stone challenges Bob Stone (name written as the game does)")
run(1)
check(window():IsShown() and s.phase == "class" and s.seat == 1, "Bob accepts: the Duel starts, seat 1")
playThrough(3)
button(window(), "Surrender"):Click()
button(window(), "Yes, surrender"):Click()
run(0.5)
check(s.result == "loss" and Bob.result == "win" and App.stats:Totals().games == 2, "Surrender: Bob wins, counted")
button(window(), "Close"):Click()

-- Declining and Do not disturb ----------------------------------------------------------------

bobDrives = false
Bob:Close()
run(ns.Session.REMATCH_WINDOW) -- a fresh Challenge, not a rematch
Bob:Challenge("Omny Bonk")
run(0.5)
button(popup(), "Decline"):Click()
run(0.5)
check(not popup():IsShown() and Bob.phase == "idle", "Decline answers Bob, the popup closes")
run(61)
App.SetSetting("dnd", true)
Bob:Challenge("Omny Bonk")
run(0.5)
check(not popup():IsShown() and Bob.phase == "idle" and bobOutbox[#bobOutbox]:find("CHAL"), "Do not disturb declines at once")
App.SetSetting("dnd", false)

-- Lobby, ping, debug ------------------------------------------------------------------------

inGroup = true
fireEvent("GROUP_ROSTER_UPDATE")
oa("")
run(1)
App.AskGroup()
run(4)
check(whoRow("Bob Stone") and whoRow("Bob Stone").right.text == "Ready", "the Arcade tab lists Bob Stone from the party as Ready (PING/PONG)")
oa("ping")
run(1)
check(said("Pong from Omny Bonk"), "/oa ping whispers oneself (full name) and hears the pong")
oa("debug")
check(said("registered = true") and said("last messages"), "/oa debug lists the prefix and the last messages")

-- The board games -------------------------------------------------------------------------

local function gameWindow() return OmnyArcadeGameWindow end
-- The canvas: the frame in the window that takes the mouse and has a stage.
local function canvas()
  for _, w in ipairs(widgets) do if rawget(w, "stage") and isInside(w, gameWindow()) then return w end end
end
local function drag(x1, y1, x2, y2)
  local c = canvas()
  cursorX, cursorY = x1, -y1
  c.scripts.OnMouseDown(c, "LeftButton")
  run(0.1)
  cursorX, cursorY = x2, -y2
  run(0.1)
  c.scripts.OnMouseUp(c, "LeftButton")
end
-- Aims in the board's own px, as a player would.
local AIM = {
  shove = function(duel, seat)
    local tool = button(gameWindow(), ns.Shove.TOOLS[duel.tools[seat][1] or "keg"].name)
    if tool and tool.shown then
      tool:Click()
      for _, p in ipairs(duel.pieces) do
        if p.alive then drag(320 + p.x, 235 + p.y, 320 + p.x, 235 + p.y) end
      end
      if tool.wash.shown and button(gameWindow(), "Lock in") then drag(320, 235, 320, 235) end
    end
    for _, p in ipairs(duel.pieces) do
      if p.alive and p.team == seat then drag(320 + p.x, 235 + p.y, 320 - p.x * 0.8, 235 - p.y * 0.8) end
    end
  end,
  boom = function(duel, seat)
    local x, y = ns.Boom.Muzzle(duel.h, duel.guns[seat].col)
    drag(x, y, x + (seat == 1 and 95 or -95), y - 100)
  end,
  hockey = function(duel, seat)
    local p, c = duel.p[seat == 1 and 1 or 4], duel.c
    drag(p[1], p[2], p[1] + (c[1] - p[1]) * 1.6, p[2] + (c[2] - p[2]) * 1.6)
  end,
  -- Buys what the Gold allows, onto free fields of the own half while the army has room, else to the Bench.
  hooligans = function(duel, seat)
    local p = duel.players[seat]
    local gold, board, used = p.gold, 0, {}
    for _, u in ipairs(p.units) do
      if u.at then board, used[u.at] = board + 1, true end
    end
    local bench = #p.units - board
    for i = 1, 5 do
      local cost = p.shop[i] and ns.Battle.KIND[p.shop[i]].cost
      local x, y = 88 + (i - 1) * 93 + 45, 418 + 30
      if cost and cost <= gold and board < ns.Hooligans.Cap(duel.round) then
        local at = 27
        while used[at] do at = at - 1 end
        local col = math.floor(at / 7)
        drag(x, y, 144 + (seat == 1 and col or 7 - col) * 44 + 22, 42 + at % 7 * 44 + 22)
        gold, board, used[at] = gold - cost, board + 1, true
      elseif cost and cost <= gold and bench < 5 then
        drag(x, y, x, y)
        gold, bench = gold - cost, bench + 1
      end
    end
  end,
}
local function playGame(key, maxSeconds)
  local stop = clock + maxSeconds
  local plan
  while s.phase ~= "over" and clock < stop do
    if s:CanPick() and s.duel ~= plan and not button(gameWindow(), "Got it") then
      plan = s.duel
      AIM[key](s.duel, s.seat)
      local lock = button(gameWindow(), "Lock in")
      if lock and lock.shown then lock:Click() end
    end
    run(0.3)
  end
end

inGroup = false
bobDrives = false
Bob:Close()
for _, key in ipairs({ "shove", "boom", "hockey", "hooligans" }) do
  local name = ns.Games.Get(key).name
  local before = App.stats:Totals().games
  oa("practice " .. key)
  run(1)
  check(gameWindow():IsShown() and not window():IsShown() and shows(gameWindow(), name) and shows(gameWindow(), "Got it") and s.phase == "round",
    "/oa practice " .. key .. " opens " .. name .. " with its rules")
  button(gameWindow(), "Got it"):Click()
  check(not shows(gameWindow(), "Got it") and OmnyArcadeDB.knows[key] and button(gameWindow(), "Lock in"), "Got it closes them for good")
  playGame(key, 3000)
  check(s.phase == "over" and s.endReason == nil and (shows(gameWindow(), "VICTORY") or shows(gameWindow(), "DEFEAT") or shows(gameWindow(), "DRAW")),
    "a match against the bot runs to its end: " .. tostring(s.result) .. " after " .. (s.duel.round - 1) .. " turns")
  button(gameWindow(), "Replay"):Click()
  run(0.5)
  check(not shows(gameWindow(), "VICTORY") and not shows(gameWindow(), "DEFEAT"), "Replay shows the last turn again")
  run(30)
  button(gameWindow(), "Play again"):Click()
  run(1)
  check(s.game == key and s.phase == "round" and s.duel.round == 1, "Play again starts the same game")
  button(gameWindow(), "Surrender"):Click()
  check(shows(gameWindow(), "SURRENDER?"), "Surrender asks first")
  button(gameWindow(), "Yes, surrender"):Click()
  check(s.result == "loss" and shows(gameWindow(), "DEFEAT"), "and then gives up")
  button(gameWindow(), "Close"):Click()
  check(not gameWindow():IsShown() and s.phase == "idle" and App.stats:Totals().games == before, "Close closes; Practice does not count")
end

do -- Hogger's Hooligans by mouse: buy, place, bench, reserve, reroll, sell, lock in, the Battle and what it costs
  oa("practice hooligans")
  run(1)
  local seat = s.seat
  local function runUntil(cond, seconds) -- how long the dummy thinks and a Battle lasts is not fixed
    local stop = clock + seconds
    while not cond() and clock < stop - 1e-9 do run(0.1) end
  end
  local function field(col, row) return 144 + (seat == 1 and col or 7 - col) * 44 + 22, 42 + row * 44 + 22 end
  local function card(i) return 88 + (i - 1) * 93 + 45, 418 + 30 end
  local BX, BY = 188 + 22, 360 + 22 -- the first place of the Bench
  local function onto(x1, y1, x2, y2) drag(x1, y1, x2, y2) run(0.1) return s.draft end
  local function click(x, y) return onto(x, y, x, y) end
  local function point(x, y) cursorX, cursorY = x, -y run(0.1) end
  local function gold() return ns.Hooligans.Read(s.duel, seat, s.draft).gold end
  local reroll, lock = button(gameWindow(), "Reroll"), button(gameWindow(), "Lock in")
  check(shows(gameWindow(), "Round 1 of 15") and shows(gameWindow(), "Army 0 of 2") and shows(gameWindow(), "Reserves: 3") and lock.sub.text == "2 places free" and s.draft == nil,
    "Hogger's Hooligans: the Round, the army limit, the Reroll button and the free places on Lock in")
  local x, y = card(1)
  local fx, fy = field(3, 3)
  check(onto(x, y, fx, fy) == "1/y" and lock.sub.text == "1 place free", "dragging an offer onto my half buys it and puts it there")
  check(onto(x, y, field(3, 4)) == "1/y", "a sold offer cannot be bought again")
  local ex, ey = field(4, 3)
  check(onto(fx, fy, ex, ey) == "1/y" and shows(gameWindow(), "That is not your half."), "nobody is placed on the other half")
  check(onto(fx, fy, BX, BY) == "1/-", "onto the Bench")
  check(onto(BX, BY, field(2, 0)) == "1/o", "and back onto another field")
  local x2 = card(2)
  check(click(x2, 418 + 102) == "1B/o" and shows(gameWindow(), "1 Reserve") and shows(gameWindow(), "RESERVED"),
    "a click on an offer's lower edge reserves it; the Reroll button warns that a reroll costs a Reserve")
  local c = canvas()
  local function rightClick(x, y) cursorX, cursorY = x, -y c.scripts.OnMouseDown(c, "RightButton") c.scripts.OnMouseUp(c, "RightButton") run(0.1) return s.draft end
  check(rightClick(x2, 418 + 30) == "1BB/o" and not shows(gameWindow(), "RESERVED"), "a right-click on a reserved offer takes the Reserve off")
  check(rightClick(card(3)) == "1BBC/o" and rightClick(x2, 418 + 30) == "1BBCB/o" and shows(gameWindow(), "RESERVED"), "a right-click on an offer reserves it, wherever on it")
  check(rightClick(x, 418 + 30) == "1BBCB/o" and rightClick(fx, fy) == "1BBCB/o", "a right-click on a sold offer or on the board does nothing")
  local kept = ns.Hooligans.Read(s.duel, seat, s.draft).shop[2]
  reroll:Click()
  run(0.1)
  local d = ns.Hooligans.Read(s.duel, seat, s.draft)
  check(s.draft == "1BBCBr/o" and d.shop[2] == kept and d.res == 2 and shows(gameWindow(), "1 Reserve"), "the reroll keeps the reserved offer and uses a Reserve")
  -- One place for each kind of text: what I point at stands on the right, and no Gangs give way for it.
  local sx, sy = field(2, 0)
  local mine = ns.Battle.KIND[d.units[1].k]
  point(5, 300)
  check(shows(gameWindow(), "Point at a Hooligan") and shows(gameWindow(), "YOUR GANGS") and shows(gameWindow(), "THEIR ARMY"), "nobody pointed at: how to read about one")
  point(sx, sy)
  check(shows(gameWindow(), mine.name) and shows(gameWindow(), "Click it to keep this") and shows(gameWindow(), "YOUR GANGS") and shows(gameWindow(), "THEIR ARMY"),
    "pointed at: its text on the right, and both Gangs stay on the left")
  local pick = s.draft
  local function sell() return button(gameWindow(), "Sell for " .. mine.cost .. " Gold") end
  check(click(sx, sy) == pick and sell().shown, "a click on a Hooligan buys, moves and sells nothing; it brings a button to sell it")
  point(5, 300)
  check(shows(gameWindow(), mine.name) and not shows(gameWindow(), "Point at a Hooligan"), "and holds its text")
  click(sx, sy)
  check(not sell(), "a second click lets go of it")
  check(onto(sx, sy, 600, 490) == pick, "let go over the Lock in button it is not sold")
  local before = gold()
  click(sx, sy)
  sell():Click()
  run(0.1)
  check(s.draft == "1BBCBra/" and gold() == before + mine.cost and not sell(), "the button sells it for what it cost")
  local at = ns.Hooligans.Spot(ns.Hooligans.Read(s.duel, seat, s.draft), kept)
  check(click(x2, 418 + 30) == "1BBCBra2/" .. (at == 24 and "y" or "k"), "a click on an offer buys it onto a field that suits it")
  local hx, hy = field(math.floor(at / 7), at % 7)
  check(onto(hx, hy, 300, 450) == "1BBCBra2a/", "dragged onto the Shop it is sold as well")
  check(onto(card(3), 418 + 30, fx, fy) == "1BBCBra2a3/y" and shows(gameWindow(), "Army 1 of 2") and lock.sub.text == "1 place free", "the army limit stands over the board")
  lock:Click()
  check(s.mine.lock and lock.label.text == "Locked", "Lock in locks, also with a place free")
  runUntil(function() return s.phase == "reveal" end, 20)
  check(s.phase == "reveal" and s.last.picks[seat] == "1BBCBra2a3/y" and #s.last.battle.snaps > 1, "locked in: the Battle is shown")
  check(shows(gameWindow(), "Damage done") and shows(gameWindow(), "YOUR GANGS") and shows(gameWindow(), "THEIR GANGS") and not lock.shown, "with who does how much damage below it")
  local units, snap = s.last.battle.units, s.last.battle.snaps[1]
  point(144 + snap[1] * 44 + 22, 42 + snap[2] * 44 + 22) -- the first Hooligan, before it has moved
  check(shows(gameWindow(), snap[3] .. " / " .. units[1].max), "pointed at in the Battle: the health it has left")
  button(gameWindow(), "Skip"):Click()
  run(0.2)
  check(s.phase == "reveal" and (shows(gameWindow(), "still standing.") or shows(gameWindow(), "a draw.")), "against the dummy Skip goes to the end: what the Life was lost for")
  button(gameWindow(), "Next Round"):Click()
  run(0.5)
  local a, b = s.duel.players[1].life, s.duel.players[2].life
  check(s.phase == "round" and s.duel.round == 2 and a + b < 40 and shows(gameWindow(), tostring(a)) and shows(gameWindow(), tostring(b)) and shows(gameWindow(), "Round 2 of 15"),
    "the Battle cost Life: " .. a .. " to " .. b)
  check(#s.duel.players[seat].units == 1 and s.duel.armies[seat][1].at == 24 and button(gameWindow(), "Replay").shown, "my Hooligan is still mine in Round 2")
  button(gameWindow(), "Last Battle"):Click()
  run(0.1)
  check((shows(gameWindow(), "still standing.") or shows(gameWindow(), "a draw.")) and not lock.shown and not button(gameWindow(), "Reroll") and not button(gameWindow(), "Replay"),
    "Last Battle shows its report again, over the Shop and its buttons")
  local was = s.draft
  check(click(card(1)) == was and lock.shown and not shows(gameWindow(), "still standing."), "a click closes it and buys nothing")
  button(gameWindow(), "Replay"):Click()
  run(0.5)
  check(not button(gameWindow(), "Lock in") or not button(gameWindow(), "Lock in").shown, "Replay shows the Battle again")
  button(gameWindow(), "Close replay"):Click()
  run(0.1)
  check(button(gameWindow(), "Lock in").shown and s.phase == "round", "Close replay: the buy phase is back")
  button(gameWindow(), "Surrender"):Click()
  button(gameWindow(), "Yes, surrender"):Click()
  button(gameWindow(), "Close"):Click()
  -- The rules hold the timer, and a Mok'gora has no last Round.
  OmnyArcadeDB.knows.hooligans = nil
  App.Practice("hooligans;r0")
  run(1)
  check(shows(gameWindow(), "Got it") and shows(gameWindow(), "Mok'gora: there is no last Round.") and s.phase == "round", "a Mok'gora says so in its rules")
  run(40)
  local left = s.deadline - clock
  check(s.phase == "round" and not s.mine.lock and s.duel.round == 1 and left > 29 and left < 31, "while the rules are open the timer of the Round stands still: " .. math.floor(left + 0.5) .. " s left after 40")
  button(gameWindow(), "Got it"):Click()
  check(shows(gameWindow(), "Round 1, Mok'gora") and not shows(gameWindow(), "Round 1 of"), "the board names the Round without a last one")
  run(10)
  left = s.deadline - clock
  check(left > 19 and left < 21, "and runs once they are closed")
  runUntil(function() return s.duel.round == 2 and s.phase == "round" end, 90)
  check(s.duel.round == 2 and shows(gameWindow(), "Round 2, Mok'gora"), "the time ran out: the Round was played without me")
  button(gameWindow(), "Surrender"):Click()
  button(gameWindow(), "Yes, surrender"):Click()
  button(gameWindow(), "Close"):Click()
end

do -- Gadget Gauntlet: in the tab, then the board while a Round is planned and while its Waves are shown.
  local B, G = ns.Boards.gauntlet, ns.Gauntlet
  local function click(x, y) drag(x, y, x, y) end
  local function untilRound(n, maxSeconds)
    local stop = clock + maxSeconds
    while not (s.phase == "round" and s.duel.round == n) and s.phase ~= "over" and clock < stop do run(0.5) end
    return s.phase == "round" and s.duel.round == n
  end
  -- The board is tried against a Dummy that builds nothing and sends three Runners every Round; the real
  -- bot comes after it.
  local realBot = G.NewBot
  local kept -- what the Dummy's bot was handed to keep through the match
  G.NewBot = function(_, _, _, keep)
    kept = keep
    return { Step = function() end, Done = function() return true end, Choice = function() return "/rrr" end }
  end

  -- Under Challenge it is a poster like the others; its options are the two that travel, not the Dummy's.
  local game, solo = App.GameChosen(), OmnyArcadeDB.solo
  tile("gauntlet"):Click()
  check(App.GameChosen() == "gauntlet" and tile("gauntlet").badge:IsShown() and seen("Gadget Gauntlet") and seen("TOWER DEFENCE") and seen("EXPERIMENTAL"),
    "Challenge: Gadget Gauntlet has its poster and its panel")
  ns.Challenge.SetUp({ key = "gauntlet", label = "Send the Challenge", text = "" })
  check(seen("Wave speed") and seen("Time to plan") and inPanel("x4") and not seen("Difficulty"), "its options before a Challenge: Wave speed and the time to plan")
  inPanel("Cancel"):Click()
  tile(game):Click()
  -- Under Solo the Training Dummy's difficulty can be set as well; it is the Dummy's for the whole match.
  button(OmnyForeverHub, "Solo"):Click()
  go("Solo")
  tile("gauntlet"):Click()
  check(big() == "Start" and seen("PRACTICE") and seen("Wave speed") and seen("Time to plan") and seen("Difficulty") and inPanel("Normal").chosen
    and not seen("usually"), "Solo: Practice with its options and the Dummy's difficulty, Normal at first")
  inPanel("Hard"):Click()
  check(inPanel("Hard").chosen and not inPanel("Normal").chosen and seen("usually Normal") and ns.Setup.Next("gauntlet") == "gauntlet",
    "Hard chosen: it is kept, and is no part of the game as it is sent")
  press()
  run(1)
  check(gameWindow():IsShown() and shows(gameWindow(), "Gadget Gauntlet") and shows(gameWindow(), "Got it") and s.phase == "round" and s.game == "gauntlet",
    "Start opens Gadget Gauntlet with its rules")
  inPanel("Easy"):Click()
  run(3)
  check(kept and kept.difficulty == "hard", "the Dummy plays on Hard, also when another difficulty is chosen meanwhile")
  ns.Setup.Choose("gauntlet", "difficulty", 2)
  ns.Solo.Choose(solo)
  button(OmnyForeverHub, "Challenge"):Click()
  go("Challenge")
  button(gameWindow(), "Got it"):Click()
  run(0.2)
  check(shows(gameWindow(), "Round 1") and shows(gameWindow(), "Your Lane") and shows(gameWindow(), "'s Lane") and shows(gameWindow(), "+72 next Round")
    and shows(gameWindow(), "0 of 6"), "both Lanes with gold and the next Round's, and a Send limit of 6")
  click(B.Spot(1, 1))
  run(0.2)
  check(shows(gameWindow(), "Spot 1: build a Tower") and shows(gameWindow(), "Cannon") and s.draft == nil, "a click on a Spot of mine offers the four Towers")
  click(B.Row(1))
  run(0.2)
  check(s.draft == "1a/" and shows(gameWindow(), "Arrow, level 1") and shows(gameWindow(), "Upgrade to level 2"), "a click builds an Arrow; the Spot now offers upgrade and sell")
  click(B.Row(2))
  check(s.draft == "1a1u/", "upgraded to level 2")
  click(B.Row(2))
  check(s.draft == "1a1u/", "level 3 costs more than the 40 gold left: greyed, a click does nothing")
  click(B.Row(3))
  run(0.2)
  check(s.draft == nil and shows(gameWindow(), "Spot 1: build a Tower"), "selling a Tower built this Round takes it out of the plan, no sale in the Pick")
  click(B.Row(2))
  click(B.Send(1))
  click(B.Send(2))
  run(0.2)
  check(s.draft == "1c/rs" and shows(gameWindow(), "2 of 6"), "a Cannon, then a Runner and a Swarm in the queue")
  click(B.Chip(1))
  check(s.draft == "1c/s", "a click on a queued Creep takes it back")
  for _ = 1, 5 do click(B.Send(1)) end
  check(s.draft == "1c/srrrrr", "five Runners more")
  click(B.Send(1))
  check(s.draft == "1c/srrrrr", "the queue is at the Send limit: the send buttons are greyed")
  click(B.Send(3))
  check(s.draft == "1c/srrrrr", "and a Brute costs more than the gold left")
  button(gameWindow(), "Reset plan"):Click()
  run(0.2)
  check(s.draft == nil and shows(gameWindow(), "0 of 6") and shows(gameWindow(), "Click one of the nine round Spots"), "Reset plan puts the Round back to its start")
  click(B.Spot(1, 3))
  click(B.Row(1))
  click(B.Send(1))
  check(s.draft == "3a/r" and not s.mine.lock, "planned again; nothing is locked before Lock in")
  button(gameWindow(), "Lock in"):Click()
  check(s.mine.lock ~= nil and s.mine.choice == "3a/r", "Lock in sends the Pick")
  click(B.Send(1))
  check(s.mine.choice == "3a/r", "a locked plan cannot be changed")
  check(button(gameWindow(), "x1") and button(gameWindow(), "x2") and button(gameWindow(), "x4") and not button(gameWindow(), "Reset plan"),
    "against the Training Dummy the speed buttons stay while I wait locked in")
  -- Both Waves: my Runner on the Dummy's empty Lane, its three on mine.
  local function waitFor(text, maxSeconds)
    local stop = clock + maxSeconds
    while not shows(gameWindow(), text) and clock < stop do run(0.1) end
    return shows(gameWindow(), text)
  end
  check(waitFor("Both Waves run at once.", 20) and s.phase == "reveal" and shows(gameWindow(), "Speed x2") and shows(gameWindow(), "Round 1: the Waves are running.")
    and not shows(gameWindow(), "Round 1: You lost"), "both Picks are in: the Waves run at the speed set, what they cost is not said yet")
  check(button(gameWindow(), "x4") and not button(gameWindow(), "Lock in") and not button(gameWindow(), "Replay"), "the speed buttons are there during the Wave")
  local agreed = s.revealUntil
  button(gameWindow(), "x4"):Click()
  run(0.2)
  local quick = s.revealUntil
  check(quick < agreed - 1 and shows(gameWindow(), "Speed x4"), "x4: the Round ends sooner than agreed")
  button(gameWindow(), "x1"):Click()
  run(0.2)
  check(s.revealUntil > agreed + 1 and shows(gameWindow(), "Speed x1"), "x1: later")
  button(gameWindow(), "x4"):Click()
  run(0.2)
  check(math.abs(s.revealUntil - quick) < 1, "and x4 again")
  check(waitFor("Both Waves are over.", 20) and s.phase == "reveal" and shows(gameWindow(), "Round 1: You lost") and shows(gameWindow(), "-1 Life"),
    "the Waves end before the Round does; then the board says what they cost")
  check(untilRound(2, 60) and s.duel.p[s.seat].towers[3].type == "arrow" and s.duel.p[3 - s.seat].lives == 19, "both Picks are resolved: the Arrow stands, my Runner got through")
  run(0.3)
  check(shows(gameWindow(), "Round 1: You lost") and shows(gameWindow(), "Round 2") and shows(gameWindow(), "Sent to you last Round:"),
    "a line says what each side lost in Round 1")
  check(not shows(gameWindow(), "Turn 2") and shows(gameWindow(), "Round 2   ") and not shows(gameWindow(), "Creeps walk here"),
    "the title bar counts Rounds, not turns; the line over a Lane is short")
  click(B.Spot(1, 3))
  click(B.Row(3))
  check(s.draft == "3s/", "a Tower of an earlier Round is sold by the Pick")
  check(button(gameWindow(), "Replay") ~= nil, "Replay is there once a Round has been shown")
  button(gameWindow(), "Replay"):Click()
  run(0.3)
  check(s.phase == "round" and shows(gameWindow(), "Both Waves run at once.") and shows(gameWindow(), "Replay") and not button(gameWindow(), "Lock in"),
    "Replay runs the Waves of Round 1 again while Round 2 waits")
  local before = s.deadline
  check(waitFor("Sent to you last Round:", 20) and s.phase == "round" and s.deadline == before and s.draft == "3s/" and button(gameWindow(), "Lock in") ~= nil,
    "then the plan is as it was; the Pick time was not held up")
  check(untilRound(3, 90) and s.duel.p[s.seat].towers[3] == nil and s.missed == 0, "the Pick time runs out: the plan so far is the Pick")
  check(untilRound(4, 90) and s.missed == 1, "no plan at all counts as a missed Round")
  button(gameWindow(), "Lock in"):Click()
  check(s.mine.choice == "/" and s.missed == 0, "an empty plan can be locked in by hand")
  button(gameWindow(), "Surrender"):Click()
  button(gameWindow(), "Yes, surrender"):Click()
  run(0.3)
  check(s.result == "loss" and shows(gameWindow(), "DEFEAT") and shows(gameWindow(), "3 rounds"), "surrendered; the card counts Rounds")
  button(gameWindow(), "Close"):Click()
  check(not gameWindow():IsShown() and s.phase == "idle", "closed")
  G.NewBot = realBot

  -- /oa practice gauntlet: the Training Dummy plans with the game's bot. A frame is one step of its planning
  -- here, so a step is made the whole of it.
  do
    local chunk, before = G.Bot.CHUNK, App.stats:Totals().games
    G.Bot.CHUNK = 1e9
    oa("practice gauntlet")
    run(1)
    check(gameWindow():IsShown() and shows(gameWindow(), "Gadget Gauntlet") and s.phase == "round" and s.opponent == ns.Practice.BOT,
      "/oa practice gauntlet starts a match against the Training Dummy")
    click(B.Spot(1, 3))
    click(B.Row(1))
    button(gameWindow(), "Lock in"):Click()
    local first = s.duel
    check(untilRound(2, 60), "the Dummy locks in by itself: Round 1 is played")
    local pick = s.last and s.last.picks and s.last.picks[3 - s.seat]
    check(pick and pick ~= "/" and G.CanPlay(first, 3 - s.seat, pick) == true and s.last.auto[3 - s.seat] == false,
      "its Pick is the bot's and a legal one: " .. tostring(pick))
    button(gameWindow(), "Lock in"):Click()
    check(untilRound(3, 60) and s.last.picks[3 - s.seat] ~= "/", "and so in Round 2: " .. tostring(s.last.picks[3 - s.seat]))
    check(App.DummyNote() == nil and not shows(gameWindow(), "Tactic"), "the Dummy's Tactic is not said while the match runs")
    button(gameWindow(), "Surrender"):Click()
    button(gameWindow(), "Yes, surrender"):Click()
    run(0.3)
    local note = App.DummyNote()
    check(note and note:find("^The Training Dummy's Tactic: %a[%a ]+%.$") and shows(gameWindow(), note), "the result names its Tactic: " .. tostring(note))
    button(gameWindow(), "Close"):Click()
    check(not gameWindow():IsShown() and s.phase == "idle" and App.stats:Totals().games == before, "closed; Practice does not count")
    G.Bot.CHUNK = chunk
  end

  -- Drawn for somebody who only watches, while a Round is shown and once the match is over. The pen counts
  -- what is drawn, by kind, and keeps the texts.
  local drawn, texts = {}, {}
  local pen = setmetatable({}, { __index = function(_, kind)
    return function(_, a)
      drawn[kind] = (drawn[kind] or 0) + 1
      if kind == "Text" then texts[#texts + 1] = a end
    end
  end })
  local said = {}
  local view = { seat = 2, names = { "Ann", "Bob" }, plan = {}, Colors = function() return {}, {} end,
    Whose = function(_, what) return "Ann's " .. what end, Name = function() return "Ann" end, Say = function(text) said[#said + 1] = text end }
  local function draw()
    drawn, texts = {}, {}
    B.Draw(view, pen)
    return table.concat(texts, " | ")
  end
  -- Plays last on the board in frames of dt, drawing every one; returns the most shapes one frame took.
  local function play(last, dt, each)
    view.state, view.play = last.before, B.Playback(view, last)
    local most, frames = 0, 0
    while not view.play.done and frames < 5000 do
      frames = frames + 1
      view.play:Advance(dt)
      local seen = draw()
      local shapes = 0
      for _, n in pairs(drawn) do shapes = shapes + n end
      most = math.max(most, shapes)
      if each then each(view.play, seen) end
    end
    return most
  end
  local function resolved(st, picks)
    local after, last = G.Resolve(st, picks)
    last.before = st
    return after, last
  end
  local function same(last)
    local lanes = view.play.show.lanes
    for seat = 1, 2 do
      local got, want = G.Result(lanes[seat]), last.waves[seat]
      for _, key in ipairs({ "lives", "leak", "reach", "steps" }) do if got[key] ~= want[key] then return false end end
      for _, kind in ipairs({ "runner", "swarm", "brute", "flyer" }) do if got.through[kind] ~= want.through[kind] then return false end end
    end
    return true
  end

  local st = G.Start()
  view.state = st
  check(pcall(B.Draw, view, pen) and pcall(B.Back, view, pen), "Gadget Gauntlet draws for a watcher")
  draw()
  local flowing = drawn.Arrow or 0
  check(flowing > 20 and (drawn.Line or 0) > 40, "while a Round is planned the arrows run along the path and the Flyer line is there")

  -- A Round with every Tower on the first Lane and every Creep on it; the second Lane has one Arrow and lets Creeps through.
  st.round = 6
  for seat = 1, 2 do st.p[seat].gold = 400 end
  for spot, tower in pairs({ [1] = { "arrow", 2 }, [2] = { "cannon", 1 }, [6] = { "frost", 3 }, [7] = { "arcane", 1 } }) do
    st.p[1].towers[spot] = { type = tower[1], level = tower[2], old = 100, fresh = 0 }
  end
  st.p[2].towers[3] = { type = "arrow", level = 1, old = 40, fresh = 0 }
  local after, last = resolved(st, { "8c/rsbyrs", "/yybsrrs" })
  local kinds, firstFrame, mid = {}, nil, nil
  local most = play(last, 0.1, function(p, seen)
    firstFrame = firstFrame or { arrows = drawn.Arrow or 0, lines = drawn.Line or 0 }
    for kind, n in pairs(drawn) do kinds[kind] = (kinds[kind] or 0) + n end
    if not p.show.over and p.show.shown > 2 and not mid then mid = seen end
  end)
  check(firstFrame.arrows == 0 and firstFrame.lines < 10, "from the first step of the Wave the arrows and the Flyer line are gone")
  check(same(last) and view.play.show.steps == last.steps and last.waves[2].lives > 2,
    "a Round with every kind of Creep and Tower plays to its end and leaves what Resolve left: " .. last.steps .. " steps")
  check(kinds.Disc > 0 and kinds.Rect > 0 and kinds.Arrow > 0 and kinds.ThinRing > 0 and kinds.DashRing > 0 and kinds.Line > 0 and kinds.Ring > 0,
    "discs, squares and arrowheads walk; slow and crack rings, shots, splash rings and Lives lost are drawn")
  check(mid:find("Both Waves run at once.", 1, true) and mid:find("Speed x2, as agreed", 1, true) and not mid:find("lost", 1, true),
    "who watches sees the same playback, at the agreed speed")
  check(#said == 1 and said[1]:find("^Round 6: Ann lost"), "what the Round cost is said once, when the Waves are over")
  check(most < 450, "a frame of it takes " .. most .. " shapes and texts at most")
  check(draw():find("Both Waves are over.", 1, true) and draw():find("-" .. last.waves[2].lives .. " Lives", 1, true), "it stays on the board until the Round ends")

  -- Lives lost so far, per Lane, while the Wave runs.
  local counts = {}
  play(last, 0.1, function(p, seen)
    local n = math.floor(p.show.lanes[2].leak)
    if n > 0 and not counts[n] then counts[n] = seen:find("-" .. n .. (n == 1 and " Life" or " Lives"), 1, true) ~= nil end
  end)
  local all, some = true, false
  for _, ok in pairs(counts) do all, some = all and ok, true end
  check(some and all, "the Lives a Wave has cost so far stand over its Lane while it runs")

  -- A stalled Wave: ten Brutes against three Frosts of level 3.
  local slowSt = G.Start()
  slowSt.round = 5
  slowSt.p[2].gold = 400
  for _, spot in ipairs({ 1, 6, 9 }) do slowSt.p[1].towers[spot] = { type = "frost", level = 3, old = 100, fresh = 0 } end
  local _, long = resolved(slowSt, { "/", "/bbbbbbbbbb" })
  local signAt, overAt, early
  play(long, 0.1, function(p, seen)
    local sign = seen:find("Fast forward x4", 1, true) ~= nil
    if sign and not signAt then signAt = p.show.shown end
    if sign and p.show.shown < 12 then early = true end
    if p.show.over and not overAt then overAt = p.show.shown end
  end)
  local wave = G.ShowTime(long.steps, 2)
  check(wave > 12 and signAt and not early and math.abs(signAt - 12) < 0.11, "a stalled Wave: after 12 s shown the fast-forward sign comes on")
  check(same(long) and math.abs(overAt - wave) < 0.11 and math.abs(view.play.show.shown - G.RevealTime(long)) < 0.11 and wave < long.steps / 120 - 5,
    ("the rest runs four times as fast and ends at RevealTime (%.1f s, not %.1f) with the result Resolve gave"):format(G.RevealTime(long), long.steps / 120 + 1.5))

  -- A Round in which nobody sends a Creep stays for a moment.
  local _, empty = resolved(G.Start(), { "1a/", "/" })
  play(empty, 0.1)
  check(G.RevealTime(empty) == 1.5 and math.abs(view.play.show.shown - 1.5) < 0.11 and #said == 4, "a Round without Creeps is shown for 1.5 s")

  -- The fullest Wave: twelve Swarm packs on both Lanes, nine Towers each, at x4. Ticket 01 measured 455
  -- shapes at under 1 ms a frame in game, and 1609 at 2.6 ms.
  local full = G.Start()
  full.round, full.speed = 10, 4
  for seat = 1, 2 do
    full.p[seat].gold = 400
    for spot, kind in ipairs({ "arrow", "cannon", "frost", "arrow", "frost", "cannon", "arrow", "arcane", "frost" }) do
      full.p[seat].towers[spot] = { type = kind, level = 1, old = 40, fresh = 0 }
    end
  end
  local _, flood = resolved(full, { "/ssssssssssss", "/ssssssssssss" })
  local shapes = play(flood, 1 / 60)
  check(same(flood) and shapes < 700, "the fullest Wave (12 Swarm packs on both Lanes, x4) takes " .. shapes .. " shapes and texts a frame at most")

  after.winner, view.play, view.state, view.last = 1, nil, after, last
  check(pcall(B.Draw, view, pen) and B.Score(view) ~= nil, "and a finished match")
end

do -- The last turn blew my cannon to the edge of the island; the plan still holds that turn's roll.
  local st = ns.Boom.Start("5", "9")
  st.guns[2].col, st.guns[2].hp, st.winner = ns.Boom.COLS - 1, 0, 1
  local cannons = {} -- where the cannons are drawn
  local pen = setmetatable({ Disc = function(_, x) cannons[#cannons + 1] = x end }, { __index = function() return function() end end })
  local view = { state = st, seat = 2, planned = {}, plan = { ammo = "mole", roll = 2, x = -76, y = -104 }, Colors = function() return {}, {} end }
  check(pcall(ns.Boards.boom.Draw, view, pen), "Boomtown Brawl draws a finished Duel with a roll left in the plan")
  st.winner, st.guns[2].hp, view.planned = nil, 50, st
  check(pcall(ns.Boards.boom.Draw, view, pen), "and a roll off the island while it runs")
  -- Called off while the last turn was still shown: no winner, and the plan is not for this state.
  st.guns[2].col, view.planned, cannons = 100, {}, {}
  ns.Boards.boom.Draw(view, pen)
  check(cannons[2] == 100 * 4 + 2, "a Duel called off during the reveal shows the cannon where it stands, without the old roll")
  view.planned, cannons = st, {}
  ns.Boards.boom.Draw(view, pen)
  check(cannons[2] == 102 * 4 + 2, "a roll planned for this turn moves it")
end

tile("boom"):Click()
Bob:Challenge("Omny Bonk", "shove")
run(0.5)
check(popup():IsShown() and shows(popup(), "challenges you to Shove Off."), "Bob's Challenge names the game")
button(popup(), "Accept"):Click()
bobDrives = true
run(1)
check(gameWindow():IsShown() and s.seat == 2 and s.game == "shove", "accepted: Shove Off, seat 2, whatever tile is chosen")
local first = #sent
playGame("shove", 3000)
run(1) -- Bob's reveal may end a moment later
local shoveTurns = s.duel.round - 1
check(s.phase == "over" and Bob.phase == "over" and s.endReason == nil and ns.Shove.Serialize(s.duel) == bobNs.Shove.Serialize(Bob.duel),
  "both clients agree on the whole match: " .. tostring(s.result))
check(#sent - first <= 2 * shoveTurns + 2, "two messages a turn: " .. (#sent - first) .. " for " .. shoveTurns .. " turns")
check(App.stats:Games()[1].games == 1 and App.stats:Recent()[1].game == "shove", "counted for Shove Off")
throttled = 1
button(gameWindow(), "Rematch"):Click()
check(shows(gameWindow(), "WAITING"), "Rematch waits for the answer")
run(1)
run(7) -- a refused message goes out two seconds later, the next ones at half the rate
check(s.game == "shove" and s.phase == "round" and s.seat == 1, "a rematch keeps the game, also when the client throttles a message first")
run(53)
check(s.missed == 0 or s.missed == 1, "no plan: the Pick time runs out")
AIM.shove(s.duel, 1)
button(gameWindow(), "Surrender"):Click()
button(gameWindow(), "Yes, surrender"):Click()
button(gameWindow(), "Close"):Click()

-- Tic-Tac-Toe --------------------------------------------------------------------------------------

local function cellAt(i) return 320 + ((i - 1) % 3 - 1) * 134, 235 + (math.floor((i - 1) / 3) - 1) * 134 end
local function firstFree()
  for i = 1, 9 do if s.duel.cells[i] == 0 then return i end end
end
local function waitForTurn()
  for _ = 1, 100 do
    if s.phase == "over" or s:CanPick() then return end
    run(0.1)
  end
end
local function playTicTacToe()
  for _ = 1, 9 do
    waitForTurn()
    if s.phase == "over" then return end
    local x, y = cellAt(firstFree())
    drag(x, y, x, y)
    run(0.5)
  end
end
bobDrives = false
Bob:Close()
oa("practice tictactoe")
run(1)
check(gameWindow():IsShown() and shows(gameWindow(), "Tic-Tac-Toe") and shows(gameWindow(), "Three of your marks in a row win"),
  "/oa practice tictactoe opens it with its rules")
button(gameWindow(), "Got it"):Click()
waitForTurn()
run(0.3)
check(shows(gameWindow(), "Your turn: click a free field.") and not button(gameWindow(), "Lock in") and not button(gameWindow(), "Replay"),
  "it says whose turn it is; no Lock in, no Replay")
do
  local x, y = cellAt(firstFree())
  local round = s.duel.round
  drag(x, y, 5, 5)
  run(0.3)
  check(s:CanPick() and s.duel.round == round, "letting go beside the grid places nothing")
  drag(x, y, x, y)
  check(s.mine.lock, "letting go on the field is the Pick")
  run(1)
  check(s.duel.round > round, "a click places the mark at once")
end
playTicTacToe()
run(3)
check(s.phase == "over" and s.endReason == nil and (shows(gameWindow(), "VICTORY") or shows(gameWindow(), "DEFEAT") or shows(gameWindow(), "DRAW")),
  "a match against the bot runs to its end: " .. tostring(s.result))
for field, w in pairs({ gameWindow = gameWindow(), duelWindow = window() }) do -- the grips (UI/Resize.lua)
  local grip
  for _, b in ipairs(widgets) do if b.parent == w and b.kind == "Button" and b.sizeW == 14 then grip = b end end
  w:Show()
  cursorX, cursorY = 500, 300
  grip.scripts.OnMouseDown(grip, "LeftButton")
  cursorX, cursorY = 500 + w.sizeW * 0.2, 300 - w.sizeH * 0.2
  run(0.1)
  grip.scripts.OnMouseUp(grip, "LeftButton")
  local scale = OmnyArcadeDB.sizes[field].scale
  grip.scripts.OnMouseDown(grip, "RightButton")
  check(scale == 1.2 and OmnyArcadeDB.sizes[field] == nil and OmnyArcadeDB[field].point == "TOPLEFT",
    field .. ": its grip makes it larger, a right-click brings the default size back")
end
window():Hide()
button(gameWindow(), "Close"):Click()
run(ns.Session.REMATCH_WINDOW)
bobDrives = true
do
  local games = App.stats:Totals().games
  App.Challenge("Bob Stone", "tictactoe")
  run(1)
  local before = #sent
  playTicTacToe()
  run(3)
  local turns = s.duel.round - 1
  check(s.phase == "over" and Bob.phase == "over" and s.endReason == nil and ns.TicTacToe.Serialize(s.duel) == bobNs.TicTacToe.Serialize(Bob.duel),
    "against Bob over whispers both clients agree: " .. tostring(s.result) .. " after " .. turns .. " turns")
  check(#sent - before <= 2 * turns + 2 and App.stats:Totals().games == games + 1 and App.stats:Recent()[1].game == "tictactoe",
    "two messages a turn at most, counted in the Stats")
end
button(gameWindow(), "Close"):Click()

-- Other options than the usual, in every window and in the popup.
do
  bobDrives = false
  Bob:Close()
  s:Close()
  -- In a fixed order: the games draw from the same chance, so another order would change every deal after this.
  for _, pair in ipairs({ { "tictactoe;w2", "first to 2" }, { "hockey;g5;t25", "First to 5" }, { "shove;w3", "First to 3" }, { "boom;h150;r20", "Turn 1 of 20" }, { "cards;h15", "/ 15" } }) do
    local text, words = pair[1], pair[2]
    App.Practice(text)
    run(0.5)
    if s.phase == "class" and button(window(), "Ready") then button(window(), "Ready"):Click() end
    run(3)
    local root = s:Game().board and gameWindow() or window()
    if button(root, "Got it") then button(root, "Got it"):Click() end
    run(0.5)
    check(s.game == text and shows(root, words), text .. " shows in the window")
    s:Surrender()
    run(0.3)
    App.Rematch()
    run(1)
    check(s.game == text and s:InDuel(), "  and Play again keeps it")
    s:Surrender()
    s:Close()
    ns.GameWindow.Refresh()
    ns.Duel.Refresh()
  end
  run(ns.Session.REMATCH_WINDOW)
  Bob:Challenge("Omny Bonk", "cards;h15;t60")
  run(0.5)
  check(shows(popup(), "challenges you to a Class Duel.") and shows(popup(), "15 health, 60 s per turn."), "the popup names what differs from the usual")
  s:DeclineChallenge()
  run(1)
  s.lastChallenge = {}
end

-- Solitaire ------------------------------------------------------------------------------------

OmnyForeverHub:Hide()
do
  local W, Book, Solitaire, Spider, Table = ns.SolitaireWindow, ns.Book, ns.Solitaire, ns.Spider, ns.SolitaireTable
  local screenW, screenH = 1920, 1200
  UIParent.GetWidth, UIParent.GetHeight = function() return screenW end, function() return screenH end
  local toChat = {}
  _G.ChatFrameUtil = { OpenChat = function(text) toChat[#toChat + 1] = text end }

  oa("solitaire")
  local solitaire, T = OmnyArcadeSolitaireWindow, W.Table()
  local solBoard = T.frame
  local function saved(kind) return Book.Rules(kind).Load(Book.Slot(kind).game) end
  local function press(x, y)
    cursorX, cursorY = x, -y
    solBoard.scripts.OnMouseDown(solBoard, "LeftButton")
    run(0.1)
  end
  local function letGo(x, y)
    cursorX, cursorY = x, -y
    run(0.1)
    solBoard.scripts.OnMouseUp(solBoard, "LeftButton")
  end
  local function click(place, n)
    local x, y = T:Box(place, n)
    press(x + 2, y + 2); letGo(x + 2, y + 2)
  end
  local function dragTo(from, n, to) -- by the rank of the card, its corner onto the other's
    local x, y = T:Box(from, n)
    local tx, ty = T:Box(to, 0)
    press(x + 5, y + 5); letGo(tx + 5, ty + 9)
  end
  local grip
  for _, w in ipairs(widgets) do if w.parent == solitaire and w.kind == "Button" and w.sizeW == 14 then grip = w end end
  local function size(w, h) -- by the grip, in three steps
    local x, y = solitaire.sizeW, screenH - solitaire.sizeH
    cursorX, cursorY = x, y
    grip.scripts.OnMouseDown(grip, "LeftButton")
    local dw, dh = w - solitaire.sizeW, h - solitaire.sizeH
    for i = 1, 3 do
      cursorX, cursorY = x + dw * i / 3, y - dh * i / 3
      run(0.1)
    end
    grip.scripts.OnMouseUp(grip, "LeftButton")
  end
  solitaire.GetTop = function() return screenH end -- its corner at the screen's, so there is room to grow

  -- Everything on whole numbers, on the table, and every rank strip free (9 px is the least one: some 30 cards in a
  -- column of the smallest window go below it).
  local function tidy(strips)
    local g = T.g
    for _, f in pairs(T.cards) do
      if f.on then
        if f.x % 1 ~= 0 or f.y % 1 ~= 0 or f.sizeW ~= g.cw or f.sizeH ~= g.ch or f.cw ~= g.cw or f.font ~= T.font then return false, "a card" end
        if f.x < 0 or f.y < 0 or f.x + g.cw > g.w or f.y + g.ch > g.h then return false, "off the table" end
      end
    end
    for c = 1, g.columns do
      local pile, ys = T.st.tab[c], T.ys[c]
      for i = 1, #pile - 1 do
        if pile[i].up and ys[i + 1] - ys[i] < T.strip and T.strip > 9 then return false, "a strip in column " .. c end
      end
    end
    return (not strips or T.strip == g.strip) and g.cw % 1 == 0
  end

  check(solitaire:IsShown() and solitaire.sizeW == 880 and solitaire.sizeH == 690 and shows(solitaire, "0 moves") and shows(solitaire, "24")
    and shows(solitaire, "Klondike, draw 1"), "/oa solitaire deals a game in a window of 880x690")
  check(tidy(true), "the cards lie on whole numbers, each rank to be read")
  local stock = { "s" }
  click(stock)
  check(shows(solitaire, "1 move ") and shows(solitaire, "23"), "a click on the stock turns a card")
  do
    local x, y = T:Box(stock)
    cursorX, cursorY = x + 9, -y - 9
    for _ = 1, 5 do
      solBoard.scripts.OnMouseDown(solBoard, "LeftButton")
      solBoard.scripts.OnMouseUp(solBoard, "LeftButton")
    end
    check(shows(solitaire, "6 moves") and shows(solitaire, "18"), "five fast clicks turn five cards")
    for _ = 1, 5 do button(solitaire, "Undo"):Click() end
  end
  button(solitaire, "Undo"):Click()
  check(shows(solitaire, "24") and shows(solitaire, "12 moves") and #saved("klondike").waste == 0, "Undo takes them back (and counts as moves)")

  -- Plays by the hints, with the mouse; every other card by dragging.
  local function playOn(kind, atMost, test)
    local rules = Book.Rules(kind)
    for i = 1, atMost do
      if not T.st or rules.Won(T.st) or (test and test()) then return i end
      local h = rules.Hint(T.st)
      if not h then return i end
      if not h.from then click(stock) else dragTo(h.from, h.n, h.to) end
    end
    return atMost
  end
  local moves = saved("klondike").moves
  playOn("klondike", 12)
  check(saved("klondike").moves == moves + 12, "following the hints by dragging: every drag lands where it should")

  do -- a drag touches only what is in the hand
    local column
    for c = 1, 7 do if #T.st.tab[c] > 0 then column = c end end
    local x, y = T:Box({ "t", column }, 1)
    press(x + 5, y + 5)
    cursorX = cursorX + 20
    run(0.1)
    local held, before = 0, {}
    for id, f in pairs(T.cards) do
      if f.on and f.hand then held = held + 1 end
      before[id] = f.points
    end
    local places = T.held and T.held.place[2]
    for _ = 1, 10 do cursorX = cursorX + 3; run(0.1) end
    local touched = 0
    for id, f in pairs(T.cards) do if before[id] ~= f.points then touched = touched + 1 end end
    check(places == column and held == 1 and touched == 0, "dragging moves the hand, no card is laid out again")
    local text = Book.Slot("klondike").game
    letGo(-400, -300)
    check(Book.Slot("klondike").game == text and not T.held and tidy(true), "let go far outside the window: back where it was")
    press(x + 5, y + 5)
    cursorX = cursorX + 20
    run(0.1)
    _G.IsMouseButtonDown = function() return false end
    run(0.1)
    _G.IsMouseButtonDown = nil
    check(not T.held and Book.Slot("klondike").game == text, "a button let go where nobody heard it ends the drag")
  end

  do -- the hint shows, and goes
    button(solitaire, "Hint"):Click()
    check(T.marks.to:IsShown(), "Hint outlines a move")
    run(3.5)
    check(not T.marks.to:IsShown(), "for three seconds")
  end

  for _, s in ipairs({ { 520, 440 }, { 1600, 1100 }, { 1200, 440 }, { 520, 1000 }, { 880, 690 } }) do
    size(s[1], s[2])
    local ok, why = tidy(true)
    check(solitaire.sizeW == s[1] and solitaire.sizeH == s[2] and ok, "at " .. s[1] .. "x" .. s[2] .. " all is in place, cards of " .. T.g.cw .. "x" .. T.g.ch .. " " .. (why or ""))
  end
  check(OmnyArcadeDB.sizes.solitaireWindow.width == 880, "the size is kept")

  do -- the longest column Klondike can have, and what the mouse hits in it
    local real, long = T.st, Solitaire.Deal(3)
    long.tab[7], long.stock, long.waste = {}, {}, {}
    for i = 1, 6 do long.tab[7][i] = { s = 1, r = i, up = false } end
    for r = 13, 1, -1 do long.tab[7][20 - r] = { s = r % 2 * 2 + 2, r = r, up = true } end
    for c = 1, 6 do long.tab[c] = {} end
    for _, w in ipairs({ { 518, 368 }, { 518, 320 }, { 878, 618 }, { 1598, 1028 } }) do
      T:Resize(w[1], w[2], true)
      T:SetBoard(long, false)
      local ok, why = tidy(true)
      check(ok, "six cards down and a whole suit fit a table of " .. w[1] .. "x" .. w[2] .. " " .. (why or ""))
      local g, exact = T.g, true
      for i = 1, 19 do
        local x, y = Table.ColumnX(g, 7), T.ys[7][i]
        local a, n = T:At(x, y)
        local _, above = T:At(x + g.cw - 1, y - 1)
        exact = exact and a[2] == 7 and n == (i > 6 and 20 - i or 0) and (i == 1 or above == (i > 7 and 21 - i or 0))
      end
      exact = exact and T:At(Table.ColumnX(g, 7) - 1, g.tab + 5) == nil and T:At(Table.ColumnX(g, 7) + 1, T.ys[7][19] + g.ch) == nil
      check(exact, "and the mouse hits each card exactly where it is drawn")
    end
    T:SetBoard(real, false)
    size(884, 694)
    size(880, 690)
  end

  -- How the cards look: chosen in the tab's Settings, nothing in the window.
  check(not shows(solitaire, "CARD FACES") and not shows(solitaire, "Options"), "no options in the window")
  Book.SetOption("faces", "four")
  W.OptionsChanged()
  do
    local diamond
    for _, f in pairs(T.cards) do if f.on and f.up and f.s == 2 then diamond = f end end
    check(T.faces == "four" and (not diamond or diamond.pip.color[3] > 0.7), "four colours at once")
  end
  Book.SetOption("faces", "classic")
  Book.SetOption("clock", false)
  W.OptionsChanged()
  check(T.faces == "classic" and not shows(solitaire, "moves   ") and shows(solitaire, "/52 home"), "moves and time can be hidden")
  Book.SetOption("clock", true)
  W.OptionsChanged()

  -- Every kind keeps its own game.
  local klondike = Book.Slot("klondike").game
  local solvedOnes = 0
  for _, key in ipairs({ "k3", "s1", "s2", "s4", "k1" }) do
    local kind = Book.Get(key).kind
    W.New(key)
    if button(solitaire, "Drop it and deal") then
      check(shows(solitaire, "This drops your game of ") and shows(solitaire, " cards home.") and shows(solitaire, " move"), key .. ": asks in the window before it drops a game")
      button(solitaire, "Keep playing"):Click()
      check(not shows(solitaire, "This drops") and Book.Game(kind), "Keep playing leaves it")
      W.New(key)
      button(solitaire, "Drop it and deal"):Click()
    end
    check(Book.Variant() == key and shows(solitaire, Book.Get(key).name) and shows(solitaire, "0 moves") and tidy(true), key .. " is dealt")
    if kind == "spider" then check(solitaire.sizeW >= 600, "Spider has its own smallest width") end
    local won = Book.Record(key).won
    playOn(kind, kind == "spider" and 90 or 260)
    if Book.Record(key).won > won then
      solvedOnes = solvedOnes + 1
      check(shows(solitaire, "SOLVED") and Book.Slot(kind) == nil, key .. ": solved, the save is empty")
    end
    check(Book.Record(key).played == 1 + (key == "k1" and 1 or 0) and (kind ~= "spider" or klondike), key .. " counts as played once")
    for _, s in ipairs({ { 520, 440 }, { 1600, 1100 }, { 880, 690 } }) do
      size(s[1], s[2])
      local ok, why = tidy()
      check(ok, "  tidy at " .. solitaire.sizeW .. "x" .. solitaire.sizeH .. ", " .. T.st.moves .. " moves played " .. (why or ""))
    end
  end

  -- Spider: the stock, an empty column, a finished run.
  W.Show("spider")
  if Book.Game("spider") then check(shows(solitaire, "Spider, 4 suits"), "the Spider game is still there after Klondike") end
  W.New("s1")
  if button(solitaire, "Drop it and deal") then button(solitaire, "Drop it and deal"):Click() end
  check(shows(solitaire, "0/104 home") and T.count.text.text == "5", "five rows in the stock")
  do
    local packs = 0
    for _, p in ipairs(T.packs) do if p:IsShown() then packs = packs + 1 end end
    W.Show("klondike")
    local left = 0
    for _, p in ipairs(T.packs) do if p:IsShown() then left = left + 1 end end
    W.Show("spider")
    check(packs == 5 and left == 0, "Spider's stock does not stay on Klondike's table")
  end
  click(stock)
  check(#T.st.stock == 40 and T.count.text.text == "4" and shows(solitaire, "1 move "), "a click deals a card onto every column")
  do
    local st = T.st
    for _, card in ipairs(st.tab[10]) do table.insert(st.tab[9], 1, card) end
    st.tab[10] = {}
    T:Layout()
    click(stock)
    check(#T.st.stock == 40 and shows(solitaire, "Fill the empty columns first."), "not onto an empty one, and it says why")
    local run13 = {}
    for r = 13, 2, -1 do run13[#run13 + 1] = { id = r, s = 3, r = r, up = true } end
    st.tab = { run13, { { id = 1, s = 3, r = 1, up = true } }, {}, {}, {}, {}, {}, {}, {}, {} }
    T:Layout()
    dragTo({ "t", 2 }, 1, { "t", 1 })
    check(#T.st.done == 1 and #T.st.tab[1] == 0 and T.slots.done[1].pip:IsShown() and shows(solitaire, "13/104 home"), "a finished run goes home by itself")
  end
  W.Show("klondike")

  -- Finish, safe cards, New deal, the Hearthstone.
  W.New("k1")
  if button(solitaire, "Drop it and deal") then button(solitaire, "Drop it and deal"):Click() end
  click(stock)
  button(solitaire, "Hearthstone"):Click()
  check(saved("klondike").hearth == 0 and saved("klondike").moves == 2, "the Hearthstone is used up")
  button(solitaire, "Undo"):Click()
  check(saved("klondike").moves == 2, "no Undo past it")
  local game = Book.Slot("klondike").game
  button(solitaire, "New deal"):Click()
  check(Book.Slot("klondike").game == game and button(solitaire, "Drop this game?"), "New deal asks before it drops a game")
  run(4)
  check(button(solitaire, "New deal"), "and takes the question back after a while")
  button(solitaire, "New deal"):Click()
  button(solitaire, "Drop this game?"):Click()
  check(shows(solitaire, "0 moves") and Book.Slot("klondike").game ~= game, "a second click deals")
  do
    local st = T.st
    st.stock, st.waste = {}, {}
    st.found = { {}, {}, {}, {} }
    st.tab = { {}, {}, {}, {}, {}, {}, {} }
    for s = 1, 4 do for r = 13, 1, -1 do table.insert(st.tab[s], { s = s, r = r, up = true }) end end
    W.Hide()
    ns.Setup.Choose("klondike", "safe", 1)
    W.New("k1")
    if button(solitaire, "Drop it and deal") then button(solitaire, "Drop it and deal"):Click() end
    st = T.st
    st.stock, st.waste, st.found, st.tab = {}, {}, { {}, {}, {}, {} }, { {}, {}, {}, {}, {}, {}, {} }
    for s = 1, 4 do for r = 13, 1, -1 do table.insert(st.tab[s], { s = s, r = r, up = true }) end end
    ns.Setup.Choose("klondike", "safe", 0)
    click({ "t", 1 }, 1)
    check(Solitaire.Won(T.st) or Solitaire.Home(T.st) == 52, "safe cards follow by themselves")
    check(shows(solitaire, "SOLVED") and shows(solitaire, "52 moves in 0:0") and Book.Slot("klondike") == nil, "SOLVED")
    button(solitaire, "New deal"):Click() -- the one below; the card's says the same
    st = T.st
    check(shows(solitaire, "0 moves"), "a new one")
    st.stock, st.waste, st.found, st.tab = {}, {}, { {}, {}, {}, {} }, { {}, {}, {}, {}, {}, {}, {} }
    for s = 1, 4 do for r = 13, 1, -1 do table.insert(st.tab[s], { s = s, r = r, up = true }) end end
    click({ "t", 1 }, 1)
    check(Solitaire.Home(T.st) == 1 and button(solitaire, "Finish"), "without the option Finish is offered")
    -- Drag only: kept with the game, whatever is chosen meanwhile.
    ns.Setup.Choose("klondike", "move", 1)
    button(solitaire, "New deal"):Click()
    button(solitaire, "Drop this game?"):Click()
    ns.Setup.Choose("klondike", "move", 0)
    check(Book.Slot("klondike").dragOnly and shows(solitaire, "Drag each card to where it should go."), "Drag only: saved with the game, and the line below says so")
    click(stock)
    check(T.st.moves == 1 and #T.st.waste == 1, "the stock is still clicked")
    st = T.st
    st.stock, st.waste, st.found, st.tab = {}, {}, { {}, {}, {}, {} }, { {}, {}, {}, {}, {}, {}, {} }
    for s = 1, 4 do for r = 13, 1, -1 do table.insert(st.tab[s], { s = s, r = r, up = true }) end end
    T:Layout()
    click({ "t", 1 }, 1)
    check(Solitaire.Home(T.st) == 0 and T.st.moves == 1 and shows(solitaire, "Drag the card to where it should go."), "a click on a card moves nothing and says why")
    dragTo({ "t", 1 }, 1, { "f", 1 })
    check(Solitaire.Home(T.st) == 1 and T.st.moves == 2 and button(solitaire, "Finish").shown, "a drag does, and Finish is offered all the same")
    button(solitaire, "Finish"):Click()
    run(15)
    check(shows(solitaire, "SOLVED") and shows(solitaire, "52/52 home"), "and walks the rest home")
    button(solitaire, "Close"):Click()
    check(not solitaire:IsShown(), "Close closes it")
  end

  -- The clock stands while the window is closed.
  W.Show("klondike")
  click(stock)
  run(5)
  W.Hide()
  local secs = Book.Game("klondike").secs
  run(50)
  check(secs > 4 and Book.Game("klondike").secs == secs, "the clock stops while the window is closed")

  -- The daily, solved with the shipped solution of number 1.
  local SOLUTION = "D D D D D D D D D D D D wf D D D D D wt1 t7:1t1 D D wt5 D D D wt7 D D D D D D D D D D D wt2 t4:1t2 D D wt3 D D D D D D D wt7 t2:3t7 t1:3t5 t5:5t1 t5f t6f t6:1t1 t5:1t6 D wt1 t6:2t1 t5:1t6 t6:2t1 t6:1t7 wt5 D wt1 D wt5 D D D D wt7 wt7 D D D wt6 t6:2t3 D D D wt6 D D D wt6 t3:4t6 t3f t2f wf t3f D D D D wf D D D D D wt2 D D wt2 t7:9t2 t4:1t7 t4f t7:2t3 t7f t1f t1f t1f t2f t2f t2f t5f t5f t1f t1f t2f t4f D D D D wf t7:1t3 t7f D D wf t1f t1f t5f t6f t2f t2f t2f t7f D D wf wf t1f t2f t2f t6f t6f t1f t1f t1f t3f t6f t6f t6f t1f t2f t3f t3f t2f"
  local function solve(atMost)
    local n = 0
    for m in SOLUTION:gmatch("%S+") do
      if n == atMost then return end
      n = n + 1
      local a, count, b = m:match("^t(%d):(%d+)t(%d)$")
      local top = T.st.waste[#T.st.waste]
      if m == "D" then click(stock)
      elseif a then dragTo({ "t", tonumber(a) }, tonumber(count), { "t", tonumber(b) })
      elseif m == "wf" then dragTo({ "w" }, 1, { "f", top.s })
      elseif m:match("^wt") then dragTo({ "w" }, 1, { "t", tonumber(m:sub(3)) })
      else
        local pile = T.st.tab[tonumber(m:sub(2, 2))]
        dragTo({ "t", tonumber(m:sub(2, 2)) }, 1, { "f", 5 - pile[#pile].s }) -- any home takes it to its own
      end
    end
  end
  ns.Setup.Choose("klondike", "safe", 1) -- has no say in the daily
  W.Show("daily")
  check(shows(solitaire, "Daily #1") and shows(solitaire, "Par 163") and T.st.hearth == 0 and not button(solitaire, "Hint")
    and not button(solitaire, "Hearthstone") and not button(solitaire, "New deal"), "the daily: number and par, no Hint, no Hearthstone")
  check(Book.Game("klondike"), "the Klondike game stays")
  check(not W.Share() and W.DailyResult() == nil, "nothing to share yet")
  solve(20)
  check(T.st.moves == 20 and Book.DailyOpen(1), "twenty moves in")
  button(solitaire, "Restart"):Click()
  button(solitaire, "Start again?"):Click()
  check(T.st.moves == 21 and #T.st.waste == 0 and Book.DailyOpen(1) and T.st.hearth == 0, "Restart: the same deal, moves run on")
  local before = Book.Slot("daily").secs
  check(before > 1, "and so does the clock")
  W.Show("klondike")
  check(shows(solitaire, "Klondike, draw 1"), "a look at the other game")
  W.Show("daily")
  check(T.st.moves == 21, "and back")
  solve()
  check(shows(solitaire, "DAILY #1 SOLVED") and shows(solitaire, "184 moves (par 163)") and shows(solitaire, "The next daily comes in"),
    "the shipped solution solves it: result, par and the time to the next")
  local n, m = W.DailyResult()
  check(n == 1 and m == 184 and Book.Daily(1).moves == 184 and Book.Slot("daily") == nil, "the first solution is the result")
  button(solitaire, "Share"):Click()
  check(toChat[1] and toChat[1]:find("^/s Omny Arcade, Daily Solitaire #1: 184 moves %(par 163%) in %d+:%d%d%.$") ~= nil, "Share: a /say line into the chat box")
  inGroup = true
  W.Share()
  check(toChat[2]:find("^/p Omny Arcade") ~= nil, "in a party for the party")
  inGroup = false
  button(solitaire, "Play again"):Click()
  check(shows(solitaire, "Daily #1, practice") and T.st.moves == 0, "again as practice")
  solve()
  check(shows(solitaire, "as practice") and Book.Daily(1).moves == 184 and Book.Record("k1").played > 0, "a better one changes nothing")
  W.Hide()
  W.Show("daily")
  check(shows(solitaire, "DAILY #1 SOLVED") and shows(solitaire, "Your result: 184 moves"), "it shows the result again")
  button(solitaire, "Close"):Click()
  check(not solitaire:IsShown(), "its card has a Close button")

  -- Midnight UTC.
  local realTime = ns.Game.ServerTime
  local offset = 1798070400 + 86400 * 7 - 30 - realTime() -- half a minute before 2027
  ns.Game.ServerTime = function() return realTime() + offset end
  W.Show("daily")
  check(shows(solitaire, "Daily #8") and Book.Slot("daily").number == 8, "another day, another deal")
  click(stock)
  run(35)
  check(shows(solitaire, "Daily #8, not today's") and shows(solitaire, "a new daily is out") and button(solitaire, "Today's daily"), "after midnight it says so")
  click(stock)
  check(T.st.moves == 2, "and can still be played")
  W.Hide()
  W.Show("daily")
  check(shows(solitaire, "Daily #9") and T.st.moves == 0 and not shows(solitaire, "not today's"), "opening the daily again: today's, across the new year")
  Book.Put("daily", nil)
  Book.DailySolved(9, 150, 100)
  W.Hide()
  W.Show("daily")
  button(solitaire, "Play again"):Click()
  click(stock)
  offset = offset + 86400
  run(0.5)
  check(shows(solitaire, "Daily #9, practice") and not shows(solitaire, "not today's") and shows(solitaire, "Midnight UTC: a new daily is out.")
    and not shows(solitaire, "still finish"), "a practice replay stays one over midnight")
  Book.Put("daily", nil)
  ns.Game.ServerTime = realTime
  ns.Setup.Choose("klondike", "safe", 0)

  -- Data from before 0.4.0.
  local old = Solitaire.Deal(5)
  Solitaire.Draw(old)
  OmnyArcadeDB.solitaire = { game = Solitaire.Save(old), secs = 12, counted = true, played = 3, won = 1, bestMoves = 140, bestTime = 300, day = "20261222" }
  W.Show()
  check(shows(solitaire, "1 move ") and shows(solitaire, "0:12") and shows(solitaire, "Klondike, draw 1") and Book.Record("k1").played == 3,
    "an old game goes on, the old results stand")

  -- Drag only in a race.
  App.Practice("race;m1")
  run(4)
  check(s.phase == "race" and s.race.dragOnly and s.game == "race;m1", "a race with Drag only")
  s:Surrender()
  run(1)
  W.AskClose()
  check(s.phase == "idle" and not solitaire:IsShown(), "and out of it again")
  -- The race against the Training Dummy.
  W.Hide()
  oa("practice race")
  run(0.5)
  check(solitaire:IsShown() and W.RaceShown() and shows(solitaire, "Race vs Training Dummy"), "/oa practice race opens the window")
  run(1)
  check(shows(solitaire, "3") or shows(solitaire, "2"), "it counts down")
  local anyCard = false
  for _, f in pairs(T.cards) do anyCard = anyCard or f.on end
  check(not anyCard and not T.st, "with no card to see before the start")
  run(4)
  local s = App.session
  check(s.phase == "race" and T.st and T.st.hearth == 0 and shows(solitaire, "9:5") and not button(solitaire, "Hint") and not button(solitaire, "New deal"),
    "then the deal, ten minutes on the clock, no Hint")
  playOn("klondike", 25)
  check(T.st.moves == 25 and s.race.mine.down < 21, "moves count for me")
  local down = s.race.mine.down
  button(solitaire, "Start over"):Click()
  check(T.st.moves == 25 and button(solitaire, "Start again?"), "Start over asks first")
  run(4)
  check(button(solitaire, "Start over") and T.st.moves == 25, "and forgets it without a second click")
  button(solitaire, "Start over"):Click()
  button(solitaire, "Start again?"):Click()
  check(#T.st.waste == 0 and T.st.moves == 26 and s.race.mine.down == down, "Start over keeps my best count")
  button(solitaire, "Undo"):Click()
  check(T.st.moves == 27, "Undo works")
  for _, w in ipairs({ { 520, 440 }, { 880, 690 } }) do
    size(w[1], w[2])
    local ok, why = tidy(true)
    check(ok, "tidy with the rail at " .. w[1] .. "x" .. w[2] .. " " .. (why or ""))
  end
  W.Show("klondike")
  check(W.RaceShown() and said("Finish the race first."), "no other game in between")
  local function theEnd() return s.phase ~= "race" or button(solitaire, "Finish") end
  for _ = 1, 4 do playOn("klondike", 400, theEnd) end
  if button(solitaire, "Finish") then button(solitaire, "Finish"):Click() end
  run(20)
  if s.phase == "race" then -- the hints did not solve this one
    button(solitaire, "Stop here"):Click()
    button(solitaire, "Stop at " .. s.race.mine.home .. " home?"):Click()
    check(s.race.mine.ended == "done" and shows(solitaire, " home stand"), "Stop here")
    run(620)
  end
  check(s.phase == "over" and (shows(solitaire, "VICTORY") or shows(solitaire, "DEFEAT") or shows(solitaire, "DRAW")) and shows(solitaire, "Training Dummy: "),
    "the race ends with a result: " .. tostring(s.result) .. ", " .. tostring(s.endReason) .. ", " .. s.race.mine.home .. " to " .. s.race.theirs.home)
  button(solitaire, "Play again"):Click()
  run(6)
  check(s.phase == "race" and T.st.moves == 0, "Play again")
  button(solitaire, "Stop here"):Click()
  button(solitaire, "Stop at 0 home?"):Click()
  click(stock)
  check(s.race.mine.ended == "done" and T.st.moves == 0 and not button(solitaire, "Undo"), "Stop here: the cards stay where they are")
  check(shows(solitaire, "Your 0 home stand. Waiting: Training Dummy must pass them, stop too, or run out of time."), "and it says what happens now")
  button(solitaire, "X"):Click()
  check(shows(solitaire, "Leave now and you lose this race.") and not shows(solitaire, "GIVE UP?") and button(solitaire, "Leave"), "X says what leaving means now")
  button(solitaire, "Keep waiting"):Click()
  check(s.phase == "race" and not shows(solitaire, "LEAVE?"), "Keep waiting")
  check(shows(solitaire, "stopped · 0 home"), "the rail says it beside my count")
  run(60)
  check(s.phase == "over" and s.result == "loss" and shows(solitaire, "Training Dummy passed your count."), "and the Dummy wins by passing it")
  button(solitaire, "Play again"):Click()
  run(6)
  button(solitaire, "X"):Click()
  check(shows(solitaire, "GIVE UP?") and s.phase == "race", "X asks first")
  button(solitaire, "Keep playing"):Click()
  check(not shows(solitaire, "GIVE UP?"), "Keep playing")
  button(solitaire, "Give up"):Click()
  button(solitaire, "Yes, give up"):Click()
  run(11)
  check(s.phase == "over" and s.result == "loss" and shows(solitaire, "You gave up."), "then gives up")
  button(solitaire, "Close"):Click()
  check(not solitaire:IsShown() and s.phase == "idle", "Close closes")
  oa("practice race")
  run(6)
  s:Surrender()
  run(11)
  oa("practice boom")
  run(1)
  check(not solitaire:IsShown() and gameWindow():IsShown(), "another game takes the race's result away")
  if button(gameWindow(), "Got it") then button(gameWindow(), "Got it"):Click() end
  button(gameWindow(), "X"):Click()
  if button(gameWindow(), "Yes, surrender") then button(gameWindow(), "Yes, surrender"):Click() end
  button(gameWindow(), "Close"):Click()

  W.Show("klondike")
  check(shows(solitaire, "Klondike, draw 1") and Book.Game("klondike").moves == 1, "after all the races the old game is where it was")
  button(solitaire, "X"):Click()
  check(not solitaire:IsShown(), "X closes it")
  UIParent.GetWidth, UIParent.GetHeight, _G.ChatFrameUtil = nil, nil, nil
end

-- The game night -----------------------------------------------------------------------------------

do
  local W, D, Tables = ns.SolitaireWindow, ns.DemonWindow, ns.Tables
  UIParent.GetWidth, UIParent.GetHeight = function() return 1920 end, function() return 1200 end
  local t, strip = App.tables, nil
  local function seat(name)
    local row = ns.NightWindow.people.stack:Find("player", function(item) return item.name == name end)
    return row and row:IsVisible() and row or nil
  end
  local function person(name, side) -- on the tab Players
    local row = ns.NightPlayers[side or "there"].stack:Find("person", function(item) return item.name == name end)
    return row and row:IsVisible() and row or nil
  end
  local function dummy1()
    App.OpenNight("players")
    button(ns.NightWindow.frame, "Add a dummy"):Click()
    App.OpenNight("play")
  end
  local function open() App.OpenNight("play") end
  local room = function() return ns.NightWindow.IsShown() end
  Bob:Close()
  bobDrives = false
  s:Close()
  inGroup = true
  fireEvent("GROUP_ROSTER_UPDATE")
  go("Night")

  -- Bob's side of a match in his night, as Main.lua does it; against a dummy his client plays both.
  local dummy, dummyDriver
  local toOmny = Bob.send
  Bob.send = function(to, text)
    if to == bobNs.Practice.BOT then deliver(function() dummy:Receive("Bob Stone", text) end) else toOmny(to, text) end
  end
  Bob.expects = function(_, id)
    local T = BobTables:Table()
    return T ~= nil and tostring(id):find("^n" .. T.id .. "%.") ~= nil
  end
  BobTables.notify = function(kind, d)
    if kind ~= "duel" then return end
    if d.dummy then
      dummy = bobNs.Session.New({ me = bobNs.Practice.BOT, now = function() return clock end, random = rng(5),
        send = function(_, text) deliver(function() Bob:Receive(bobNs.Practice.BOT, text) end) end })
      dummyDriver = bobNs.Practice.New(dummy, rng(6))
      dummy:Join("Bob Stone", d.game, d.id, 3 - d.side)
    end
    Bob:Join(d.dummy and bobNs.Practice.BOT or d.opponent, d.game, d.id, d.side)
  end
  Bob.notify = function(kind, d)
    if not (BobTables:Match() and BobTables:Match().pairs and tostring(Bob.id) == bobNs.Duels.Id(BobTables:Match())) then return end
    if kind == "dueling" then
      local a, b = d.myClass, d.theirClass
      if Bob.seat == 2 then a, b = b, a end
      bobNs.Duels.Turn(BobTables, 0, a, b)
    elseif kind == "revealed" then bobNs.Duels.Turn(BobTables, d.round, d.picks[1], d.picks[2], Bob.duel)
    elseif kind == "picked" then bobNs.Duels.Acted(BobTables)
    elseif kind == "ended" then bobNs.Duels.Ended(BobTables, d.result) end
  end

  math.random() -- a deal whose first hints turn something over
  oa("night")
  strip = OmnyArcadeStrip
  check(t:Table() and t:Table().mine and t:Table().key == "murlocs" and seat("Omny Bonk").who.text == "You" and seen("Invite somebody, or start against dummies.") and big() == "Play against dummies"
    and seat("Omny Bonk").word.text:find("Host"), "/oa night starts one, with the game played last picked")
  oa("table race")
  check(room() and t:Table().key == "group" and seen("Solitaire Race") and tile("group").item.on and big() == "Play against dummies", "/oa table race, as it was called before: picked; one alone needs dummies")
  dummy1()
  check(big() == "Start Solitaire Race with 2" and seat("<Dummy 1>").who.text == "Dummy 1" and seat("<Dummy 1>").word.text:find("Here"), "Add a dummy: it sits down, and two can")
  run(1)
  local list = BobTables:List()
  check(#list == 1 and #list[1].seats == 2, "Bob hears of it over the party")
  BobTables:Sit(list[1].id)
  run(1)
  check(seat("Bob Stone").word.text:find("Here") and big() == "Start Solitaire Race with 3" and seen("3 players") and seen("Everybody is here."), "Bob joins and is in")
  check(seen("After first finish") and inPanel("5 min"), "the options stand beside the games")
  tile("demon"):Click()
  check(seen("Cards in the demon") and not seen("After first finish"), "another game, other options")
  tile("group"):Click()
  inPanel("3"):Click()
  inPanel("5 min"):Click()
  run(1)
  check(t:Table().game == "group;d3;l300" and seat("Bob Stone").word.text:find("Here") and BobTables:Table().game == "group;d3;l300", "changed, and nobody has to agree again")
  BobTables:Wish("murlocs")
  run(1)
  check(tile("murlocs").line.text:find("Bob") and tile("murlocs").line.text:find("wants it"), "Bob suggests a game: his name on it")
  oa("duel bob stone")
  check(t:Table() and App.session.phase == "challenging" and #t:Table().seats == 3, "a Challenge is possible in between, the seat stays")
  App.session:CancelChallenge()
  press()
  run(0.5)
  check(seen("5") and seen("Solitaire Race") and big() == "Stop" and inPanel("Take a break") and App.Status() == "Game night: Solitaire Race starts", "Start: five seconds to take a break")
  check(not (strip and strip:IsShown()), "no token while the window is open")
  App.PickGame("demon")
  check(t:Table().key == "group", "a called round keeps its game")
  button(ns.NightWindow.frame, "X"):Click()
  run(1)
  strip = OmnyArcadeStrip
  check(strip:IsShown() and tonumber(strip.count.text), "with the window closed the token counts the seconds")
  strip:Click("RightButton")
  button(strip, "Take a break"):Click()
  check(t:Out() == "x" and strip.count.text == "" and not ns.Strip.menu:IsShown(), "a right click: take a break")
  strip:Click("RightButton")
  button(strip, "I'm back"):Click()
  check(not t:Out(), "and back in")
  inCombat = true
  run(0.5)
  check(not strip:IsShown() and t:Out() == "c", "in combat it is gone, and rounds skip me")
  inCombat = false
  run(0.5)
  check(strip:IsShown() and not t:Out(), "after it both are over")
  strip:Click()
  run(0.1)
  check(room() and not strip:IsShown(), "a click leads to the game night")
  run(2.6)
  local solitaire = OmnyArcadeSolitaireWindow
  check(W.TableShown() and solitaire:IsShown() and button(solitaire, "Leave") and shows(solitaire, "Players 3") and not W.Table().st, "it opens by itself and counts down")
  check(not room() and not strip:IsShown(), "and takes the place of the window")
  open()
  check(big() == "Back to the game" and seen("The round goes on in Play.") and seat("Bob Stone").word.text:find("Playing") and App.Status() == "Game night: Solitaire Race is running", "the window says what goes on")
  App.OpenNight("tonight")
  check(seen("Wins tonight") and seen("The first round is still to come.") and not W.TableShown(), "the tab Tonight, in the same place")
  App.NightTab("play")
  check(W.TableShown() and not room(), "Play: back to the game")
  run(4)
  check(BobTables:Match() and BobTables:Match().seed == t:Match().seed and W.Table().st and W.Table().st.draw == 3 and shows(solitaire, "1. You")
    and shows(solitaire, "1. Bob Stone") and not button(solitaire, "Hint"), "everybody has the same deal, drawing three")
  oa("practice boom")
  check(App.session.phase == "idle" and said("Finish the round of the game night first"), "nothing else in between")
  W.Show("klondike")
  check(W.TableShown() and said("Finish the race first."), "no other Solitaire either")
  for _ = 1, 40 do -- my moves by the hints
    local st = W.Table().st
    local h = ns.Solitaire.Hint(st)
    if not h then break end
    local x, y
    if h.from then x, y = W.Table():Box(h.from, h.n) else x, y = W.Table():Box({ "s" }) end
    cursorX, cursorY = x + 2, -y - 2
    W.Table().frame.scripts.OnMouseDown(W.Table().frame, "LeftButton")
    run(0.1)
    W.Table().frame.scripts.OnMouseUp(W.Table().frame, "LeftButton")
  end
  run(3)
  local m = t:Match()
  check(m.known[m.me].down < 21 and BobTables:Match().known[m.me].down == m.known[m.me].down, "my count reaches Bob")
  button(solitaire, "Start over"):Click()
  button(solitaire, "Start again?"):Click()
  check(#W.Table().st.waste == 0 and W.Table().st.draw == 3, "Start over: the same deal")
  local done = { found = { {}, {}, {}, {} }, tab = { {}, {}, {}, {}, {}, {}, {} }, stock = {}, waste = {} }
  for suit = 1, 4 do for r = 1, 13 do done.found[suit][r] = { s = suit, r = r, up = true } end end
  BobTables:Act("board", done)
  run(1.5)
  check(shows(solitaire, "last call") and shows(solitaire, "Bob Stone solved it. Last call: 60 seconds."), "Bob has solved it: last call")
  button(solitaire, "Stop here"):Click()
  button(solitaire, "Stop at " .. m.known[m.me].home .. " home?"):Click()
  check(shows(solitaire, "The others play on.") and not button(solitaire, "Undo"), "Stop here")
  local lost = OmnyArcadeDB.stats.tables.group and OmnyArcadeDB.stats.tables.group.l or 0
  run(63)
  check(m.over and BobTables:Match().over and shows(solitaire, "OF 3") and shows(solitaire, "solved it in") and OmnyArcadeDB.stats.tables.group.l == lost + 1,
    "the result with the places, counted in the scores")
  check(button(solitaire, "Play again with 3") and button(solitaire, "Another game") and not shows(solitaire, "Waiting for"), "everybody stays in: again with the same players, or another game")
  button(solitaire, "Another game"):Click()
  check(not solitaire:IsShown() and t:Table() and room() and seen("Round 1  ·  Solitaire Race") and seen("won") and big() == "Play again with 3"
    and seat("Bob Stone").wins.text == 1 and t:Table().seats[3].wins == 1, "back in the window: how it ended, who has won, everybody still there")
  App.NightTab("tonight")
  check(seen("1.  Solitaire Race") and seen("Bob Stone") and button(ns.NightWindow.frame, "Play again with 3"), "Tonight lists it")
  App.NightTab("play")
  tile("demon"):Click()
  check(seen("Cards in the demon") and big() == "Start Racing Demon with 3", "another game: its options")

  -- A game for two: a match against Bob.
  App.PickGame("tictactoe") -- no poster any more, but a night with an older client may still play it
  check(seen("Tic-Tac-Toe") and seen("Who plays") and inPanel("Winner stays").chosen, "three are here: a game for two asks who plays")
  inPanel("In pairs"):Click()
  check(t:Table().who == "p", "all at once")
  App.NightTab("players")
  person("<Dummy 1>", "here").kick:Click()
  check(not person("<Dummy 1>", "here") and #t:Table().seats == 2 and #BobTables:Table().seats == 3, "x: the dummy goes")
  person("Bob Stone", "here").kick:Click()
  check(person("Bob Stone", "here").kick.label.text == "Sure?", "a player is only removed after a second click")
  run(5)
  check(person("Bob Stone", "here").kick.label.text == "x" and #t:Table().seats == 2, "which does not wait for ever")
  App.NightTab("play")
  check(big() == "Start Tic-Tac-Toe with 2" and not seen("Who plays"), "two are left, and nothing to ask")
  local games, home = App.stats:Totals().games, #sent
  press()
  run(6)
  check(s:InDuel() and s.opponent == "Bob Stone" and Bob:InDuel() and s.game == "tictactoe" and App.InNightMatch() and gameWindow():IsShown() and not room(),
    "the match runs as a Duel, without anybody having to accept it")
  run(2)
  check(s.phase == "round" and Bob.phase == "round", "both are in the first turn")
  if button(gameWindow(), "Got it") then button(gameWindow(), "Got it"):Click() end
  s:Surrender()
  run(1.5)
  check(t:Match().over and BobTables:Match().over and shows(gameWindow(), "DEFEAT") and button(gameWindow(), "Play again with 2") and button(gameWindow(), "All games")
    and not button(gameWindow(), "Rematch"), "the result goes on with the evening instead of a rematch")
  check(App.stats:Totals().games == games + 1 and App.stats:Of("tictactoe").l >= 1, "it counts like any Duel")
  button(gameWindow(), "All games"):Click()
  check(not gameWindow():IsShown() and s.phase == "idle" and seen("Round 2  ·  Tic-Tac-Toe") and t:Table().seats[2].wins == 2, "and leads back to the window")

  -- Bob cannot join the match (a Challenge of his own began at the same moment): mine does not wait for him.
  local bobHears = BobTables.notify
  BobTables.notify = function(kind) if kind == "duel" then bobNs.Duels.Ended(BobTables, "off") end end
  press()
  run(6.5)
  check(t:Match().over and s.phase == "over" and s.result == "calledoff" and shows(gameWindow(), "CALLED OFF") and App.stats:Totals().games == games + 1, "the other side cannot join: called off at once, not after 35 seconds")
  BobTables.notify = bobHears
  button(gameWindow(), "All games"):Click()

  -- Against a dummy, while Bob sits out.
  run(3) -- two matches in a few seconds have used up the messages
  BobTables:SitOut(true)
  dummy1()
  run(1)
  check(seat("Bob Stone").word.text:find("Taking a break") and big() == "Play again with 2", "Bob takes a break")
  press()
  run(1)
  check(s.opponent == ns.Practice.BOT and s:InDuel() and App.InNightMatch() and BobTables:Out() == "x", "a match against the dummy starts at once: nobody else to ask")
  run(3)
  s:Surrender()
  run(1)
  check(t:Match().over and App.stats:Totals().games == games + 1 and t:Table().seats[3].wins == 1, "the dummy wins; not in the scores")
  button(gameWindow(), "All games"):Click()

  -- I sit out and watch Bob against the dummy.
  BobTables:SitOut(false)
  inPanel("Take a break"):Click()
  run(3)
  check(t:Out() == "x" and big() == "Play again with 2" and seat("Omny Bonk").word.text:find("Taking a break") and seen("You sit this one out. 2 play."), "now I take one")
  press()
  run(6)
  check(not t:Match().me and big() == "Watch" and seen("vs") and seat("Bob Stone").word.text:find("Playing"), "they play without me: watch")
  press()
  check(App.watch and gameWindow():IsShown() and shows(gameWindow(), "You are watching.") and shows(gameWindow(), "Bob Stone") and not button(gameWindow(), "Surrender")
    and not button(gameWindow(), "Lock in"), "I watch in the same window, with nothing to press")
  button(gameWindow(), "Rules"):Click()
  run(1)
  check(shows(gameWindow(), "Got it"), "the rules open while I watch: nobody's time is mine to hold")
  button(gameWindow(), "Got it"):Click()
  local bobDriving, turns = bobNs.Practice.New(Bob, rng(8)), 0
  for _ = 1, 1500 do
    if Bob.phase == "over" and App.watch and App.watch.phase == "over" then break end
    bobDriving:Tick(clock)
    dummy:Tick()
    dummyDriver:Tick(clock)
    run(0.2)
    if App.watch and App.watch.duel then turns = math.max(turns, App.watch.duel.round) end
  end
  run(6)
  check(turns > 1 and App.watch.phase == "over" and t:Match().over and App.watch.duel and bobNs.TicTacToe.Serialize(Bob.duel) == ns.TicTacToe.Serialize(App.watch.duel),
    "every turn arrives, up to the end: " .. turns)
  check(button(gameWindow(), "Play again with 2") and button(gameWindow(), "All games"), "with the same way on")
  button(gameWindow(), "All games"):Click()
  check(not App.watch and not gameWindow():IsShown() and room(), "closed")
  Bob:Close()
  inPanel("I'm back"):Click()

  -- The host leaves: the next one is host.
  inPanel("Leave"):Click()
  local box = ns.NightWindow.nb.box
  check(box:IsShown() and shows(box, "Bob Stone will host. Everybody else stays.") and shows(box, "End the night for everybody") and t:Table(), "Leave says what comes of it")
  button(box, "Stay"):Click()
  inPanel("Leave"):Click()
  button(box, "Leave"):Click()
  run(1.5)
  check(not t:Table() and BobTables:Table().mine and not room(), "the host leaves, Bob is it now")
  BobTables:Leave()
  run(4)
  check(#t:List() == 0, "and ends it")

  -- Racing Demon in Bob's night.
  chat = {}
  BobTables:Open("demon;c7")
  run(1)
  check(said("Bob Stone has started a game night. |Haddon:OmnyArcade:join:" .. BobTables:Table().id .. "|h|cffb98cf5[Join]|r|h"), "one line in the chat with a link, no popup")
  check(App.Status() == "Bob Stone has a game night, 1 there", "the Hub's line tells of it")
  OmnyForever.OpenHub("Arcade")
  ns.Tab.Show("night")
  check(shows(ns.Night.list, "Bob Stone") and shows(ns.Night.list, "1 there, next: Racing Demon") and button(ns.Night.list, "Join"), "and so does the tab")
  onLink("addon:OmnyArcade:join:" .. BobTables:Table().id)
  check(t:Table() and not t:Table().mine and room() and not OmnyForeverHub:IsShown() and seen("to give you a seat") and inPanel("Cancel"), "a click on [Join] joins")
  run(1)
  check(seat("Omny Bonk") and seen("sets it up"), "and Bob has a seat for me")
  oa("leave")
  oa("join bob")
  check(t:Table() and said("You are in the game night of Bob Stone."), "/oa join does as well")
  run(1)
  check(not big() and seen("to start Racing Demon."), "nothing to do for a guest: no dead button")
  tile("murlocs"):Click()
  check(big() == "Suggest Crazy Murlocs" and seen("Cards you may draw"), "a guest's click on a game: suggest it?")
  press()
  run(1)
  check(BobTables:Wishes("murlocs")[1] == "Omny Bonk" and big() == "Take it back", "Bob hears of it")
  tile("murlocs"):Click()
  check(not big() and seen("Racing Demon") and inPanel("7").chosen and not inPanel("7").pick, "back: what comes next, to read")
  BobTables:AddDummy()
  BobTables:Start()
  run(1)
  check(big() == "Take a break" and ns.NightWindow.call.frame:IsVisible(), "Bob calls the round")
  run(5)
  local window = OmnyArcadeDemonWindow
  check(window:IsShown() and button(window, "Leave") and shows(window, "Bob Stone keeps the middle"), "Bob starts: its own window")
  run(3)
  local T = D.Table()
  m = t:Match()
  local h = m.hands[m.me]
  local function tidy()
    local g, seen = T.g, 0
    for _, lot in ipairs({ T, T.middle }) do
      for _, f in pairs(lot.cards) do
        if f.on and not f.hand then
          seen = seen + 1
          if f.x % 1 ~= 0 or f.y % 1 ~= 0 or f.x < 0 or f.y < 0 or f.x + f.sizeW > g.w or f.y + f.sizeH > g.h then return false end
          if lot == T.middle and f.y + f.sizeH > g.line or lot == T and f.y < g.line then return false end
        end
      end
    end
    return seen > 0 and g.wasteX + 2 * g.fan + g.cw <= g.w and g.demonX >= 0 and DemonStep(g) >= g.strip
  end
  function DemonStep(g) return ns.DemonTable.Step(g, 13) end
  check(tidy() and #h.demon == 7 and T.counts.d.text.text == "7", "the cards lie on the table")
  for players = 2, 5 do
    for _, size in ipairs({ { 518, 320 }, { 878, 570 }, { 1598, 980 }, { 1198, 320 }, { 518, 880 } }) do
      local g = ns.DemonTable.Measure(size[1], size[2], players)
      check(g.wasteX + 2 * g.fan + g.cw <= g.w and g.demonX >= 0 and g.top + g.ch + 12 * g.strip <= g.h and DemonStep(g) >= g.strip
        and g.mid.x >= 0 and g.mid.x + (g.mid.each - 1) * g.mid.stepX + g.mid.cw <= g.w and g.mid.stepX > g.mid.cw and g.mid.cw >= 20,
        string.format("  %dx%d with %d players: cards %d and %d wide", size[1], size[2], players, g.cw, g.mid.cw))
    end
  end
  local function press(place, which)
    local x, y, w, height = T:Box(place, 1)
    cursorX, cursorY = x + w - 3, -(y + height - 3)
    T.frame.scripts.OnMouseDown(T.frame, which or "LeftButton")
    run(0.1)
  end
  local function click(place)
    press(place)
    T.frame.scripts.OnMouseUp(T.frame, "LeftButton")
  end
  local stock = #h.stock
  click("s")
  check(#h.stock == stock - 3 and #h.waste == 3, "a click on the stock turns three")
  press("t1", "RightButton")
  check(#h.stock == stock - 6, "a right-click anywhere the next three")
  h.waste[#h.waste] = { s = 1, r = 1, up = true }
  T:Layout()
  click("w")
  check(#h.pending == 1 or m.mid.piles[1].r == 1, "a click sends an Ace to the middle")
  run(1)
  check(#h.pending == 0 and m.mid.cnt[m.me] == 1 and T.middle.cards[1].on and T.owner[1]:IsShown(), "Bob's client confirms it")
  h.cols[1], h.cols[2] = { { s = 1, r = 5, up = true } }, { { s = 3, r = 6, up = true } }
  T:Layout()
  press("t1")
  local x, y, w, height = T:Box("t2", 1)
  cursorX, cursorY = x + w - 8, -(y + height + 6)
  run(0.1)
  check(T.held and T.held.place == "t1", "a card in the hand")
  T.frame.scripts.OnMouseUp(T.frame, "LeftButton")
  check(#h.cols[2] == 2 and not T.held and #h.cols[1] == 1 and #h.demon == 6, "laid onto a column; the empty one is filled from the demon")
  press("t2")
  cursorX = cursorX + 30
  run(0.1)
  local pile = h.cols[2]
  h.cols[2] = { { s = 4, r = 9, up = true } } -- something else lies there now
  run(0.1)
  check(not T.held, "a card that is gone from under the hand is let go")
  h.cols[2] = pile
  run(10)
  check(tidy() and shows(window, "pts") or shows(window, "points"), "still tidy while the others play")

  -- A reload keeps the seat.
  fireEvent("PLAYER_LOGOUT")
  local saved = OmnyArcadeDB.table
  check(saved and saved.s.match.id == m.id, "a logout keeps the round")
  fireEvent("PLAYER_LOGIN")
  t = App.tables
  s = App.session
  check(OmnyArcadeDB.table == nil and t:Playing() and t:Match().id == m.id, "and the login goes on with it")
  run(2)
  m = t:Match()
  check(D.TableShown() and button(window, "Leave"), "with its window")
  button(window, "X"):Click()
  check(not window:IsShown() and t:Playing(), "X only closes it: I play on")
  strip = OmnyArcadeStrip
  run(0.5)
  strip:Click()
  check(window:IsShown() and not strip:IsShown(), "the token opens it again")
  D.AskGiveUp()
  check(shows(window, "GIVE UP?"), "giving up asks first")
  button(window, "Yes, give up"):Click()
  check(shows(window, "YOU GAVE UP") and not t:Playing(), "given up")
  button(window, "Close"):Click()
  for _ = 1, 370 do if not m.over then run(1) end end
  check(m.over and window:IsShown() and shows(window, "OF 3") and shows(window, "in the middle, "), "the result opens the window again")
  check(shows(window, "Bob Stone picks the next game.") and t:Table().seats[1].num == "x" and not t:Out(), "who did nothing for a whole round takes a break; I do not")
  button(window, "Go on"):Click()
  check(not window:IsShown() and t:Table() and room(), "Go on: to the choice of the next game")
  inPanel("Take a break"):Click()
  check(t:Out() == "x" and inPanel("I'm back") and seen("You are taking a break."), "a break in the window")
  inPanel("Leave"):Click()
  run(1)
  check(not t:Table() and #BobTables:Table().seats == 2 and not room(), "Leave: a guest between two rounds is not asked")
  App.SetSetting("dnd", true)
  BobTables:Leave()
  run(4)
  chat = {}
  BobTables:Open("group")
  run(1)
  check(not said("game night") and #t:List() == 1, "Do not disturb: listed, but nothing in the chat")
  App.SetSetting("dnd", false)
  oa("debug")
  check(said("game nights = 1"), "/oa debug tells of it")
  oa("join nobody")
  check(said("No game night by that name"), "/oa join says when there is none")
  oa("join")
  run(1)
  oa("practice boom")
  run(1)
  check(t:Table() and App.session:InDuel() and t:Out() == "d" and BobTables:Table().seats[2].num == "d" and t:Table().seats[2].num == "d", "a Duel keeps the seat: rounds skip me meanwhile")
  s:Surrender()
  s:Close()
  ns.GameWindow.Refresh()
  run(1)
  check(not t:Out() and tonumber(BobTables:Table().seats[2].num), "and am back by myself after it")
  inGroup = false
  run(6)
  check(t:Table() and #BobTables:Table().seats == 2, "out of the group, the seat stays")
  local quiet, before = true, #sent
  run(25)
  for i = before + 1, #sent do quiet = quiet and sent[i].channel == "WHISPER" end
  check(quiet and t:Table().host == "Bob Stone" and BobTables:Table().seats[2].at > clock - 21, "it goes on by whisper")
  oa("leave")
  run(1)
  BobTables:Leave()
  run(95)
  check(#t:List() == 0, "and is gone a while after it ended")

  do
    -- Invitations, without a group.
    local window, there = ns.NightWindow, ns.NightPlayers.there
    local function type_(name) there.box:SetText(name) window.Refresh() end
    App.lobby.known["bob stone"] = nil
    App.lobby.versions["bob stone"] = nil
    oa("night demon")
    App.NightTab("players")
    type_("bob st")
    check(person("Bob St") and person("Bob St").word.text == "Not known if they have it" and person("Bob St").act.label.text == "Invite", "a name in no list can be typed")
    type_("zed")
    check(not person("Zed").act:IsShown() and person("Zed").word.text == "First name and surname, please", "but the whole one")
    chat = {}
    there.box.scripts.OnEnterPressed(there.box)
    check(said("is not a whole name") and there.box:GetText() == "zed", "Enter says so, too")
    type_("bob")
    there.box.scripts.OnEnterPressed(there.box)
    check(t:Table() and t:Table().mine and there.box:GetText() == "" and shows(window.frame, "Waiting for Bob") and big() == "Play against dummies", "Enter invites the only one who fits")
    run(1)
    check(bobTells[1][1] == "invited" and BobInvites.mine[1].from == "Omny Bonk" and App.invites.sent[1].state == "there", "Bob has it")
    type_("bob stone")
    check(person("Bob Stone").word.text == "Invited, no answer yet" and person("Bob Stone").act.label.text == "Cancel", "and can lose it again")
    person("Bob Stone").act:Click()
    run(1)
    check(#BobInvites.mine == 0 and #App.invites.sent == 0 and not t:Admits("Bob Stone"), "Cancel takes it back")
    person("Bob Stone").act:Click()
    run(1)
    BobInvites:Decline(t:Table().id)
    run(1)
    type_("bob stone")
    check(person("Bob Stone").word.text == "Said no" and person("Bob Stone").act.label.text == "Again", "Bob says no")
    BobInvites.muted = {}
    person("Bob Stone").act:Click()
    run(1)
    check(not BobInvites.mine[1], "no second one within a minute")
    run(61)
    oa("invite Bob Stone")
    run(1)
    local mine = BobInvites.mine[1]
    check(BobTables:Await(mine.id, mine.from, mine.game), "Bob comes")
    run(2)
    check(#t:Table().seats == 2 and person("Bob Stone", "here").word.text:find("Here") and #App.invites.sent == 0 and BobTables:Table().host == "Omny Bonk", "and sits, without a group between us")
    type_("")
    button(window.frame, "Only invited"):Click()
    check(t:Table().access == "i" and OmnyArcadeDB.nightAccess == "i" and ns.NightPlayers.here.stack.pools.access[1].choices[2].on:IsShown(), "the door is closed")
    App.SetNightAccess("g")
    window.Hide()
    App.PickGame("murlocs")
    t:Start()
    run(9)
    check(t:Playing() and t:Match().agreed[2] and OmnyArcadeMurlocWindow:IsShown(), "a round by whisper; the closed window opens by itself")
    App.LeaveNight()
    check(not OmnyArcadeMurlocWindow:IsShown() and not t:Table(), "Leave closes the game with it")
    run(2)
    BobTables:Leave()
    run(4)

    -- Bob invites me.
    chat = {}
    BobTables:Open("demon", "i")
    BobTables:Admit("Omny Bonk", true)
    inCombat = true
    BobInvites:Invite("Omny Bonk", BobTables:Table())
    run(1)
    check(#chat == 0 and App.invites.mine[1] and not t.s.tables[BobTables:Table().id], "in a fight nothing is said")
    inCombat = false
    run(0.3)
    local id = BobTables:Table().id
    check(said("Bob Stone invites you to a game night: Racing Demon, 1 there. |Haddon:OmnyArcade:join:" .. id .. "|h"), "afterwards one line with a link")
    check(App.Status() == "Bob Stone invites you to a game night", "the Hub's line tells of it")
    OmnyForever.OpenHub("Arcade")
    ns.Tab.Show("night")
    check(shows(ns.Night.list, "Invites you: Racing Demon") and button(ns.Night.list, "Join") and button(ns.Night.list, "No"), "the tab lists it")
    button(ns.Night.list, "No"):Click()
    run(1)
    check(not App.invites.mine[1] and BobInvites.sent[1].state == "no", "No")
    onLink("addon:OmnyArcade:join:" .. id)
    check(not t:Table() and said("That game night is over, or the invitation is gone."), "the link is dead then")
    BobInvites:Cancel()
    App.invites.muted, App.invites.lastFrom = {}, {}
    BobInvites:Invite("Omny Bonk", BobTables:Table())
    run(1)
    fireEvent("PLAYER_LOGOUT")
    fireEvent("PLAYER_LOGIN")
    t, s = App.tables, App.session
    check(App.invites.mine[1] and App.invites.mine[1].id == id, "a reload keeps an invitation")
    App.OpenNight()
    check(OmnyForeverHub:IsShown() and not window.IsShown() and button(ns.Night.list, "Join"), "without a night the window's place is the tab, which offers it")
    button(ns.Night.list, "Join"):Click()
    check(seen("to give you a seat") and t:Table().key == "demon", "a click: Bob is asked for a seat")
    run(1)
    check(seat("Omny Bonk") and #BobTables:Table().seats == 2 and not App.invites.mine[1] and not BobInvites.sent[1], "and there it is")
    App.NightTab("players")
    check(not inPanel("Only invited") and seen("Bob invites the players") and not there.box:IsVisible() and not (person("Bob Stone") and person("Bob Stone").act:IsShown()), "a guest invites nobody")
    BobTables:Remove("Omny Bonk")
    run(1)
    check(not t:Table() and said("You no longer have a seat"), "taken out")
    BobTables:Leave()
    run(4)

    -- A friend's night: heard of because I ask, no invitation needed.
    _G.LOCALIZED_CLASS_NAMES_MALE = { MAGE = "Mage" }
    _G.C_FriendList = { GetNumFriends = function() return 1 end, GetFriendInfoByIndex = function() return { name = "Bob Stone", className = "Mage", connected = true } end }
    bobKnows = true
    run(6)
    check(not window.IsShown(), "the window goes with the seat")
    BobTables:Open("group")
    BobTables:ShowTo("Omny Bonk") -- his answer to my PING
    run(1)
    chat = {}
    App.OpenNight()
    check(#t:List() == 1 and #chat == 0 and shows(ns.Night.list, "Bob Stone"), "a friend's night is listed, without a line in the chat")
    button(ns.Night.list, "Join"):Click()
    run(1)
    check(#BobTables:Table().seats == 2 and t:Table().host == "Bob Stone", "and a friend walks in")
    oa("leave")
    run(1)
    BobTables:Leave()
    run(4)
    _G.C_FriendList, bobKnows = nil, false
    run(6)
  end
  oa("table demon")
  dummy1()
  before = #sent
  panel().button:Click()
  run(20)
  check(D.TableShown() and t:Match().key == "demon" and #sent == before and shows(window, "You keep the middle"), "alone with a dummy: it starts at once, nothing is sent")
  t:Leave()
  window:Hide()
  run(3)

  -- Crazy Murlocs with Bob and a dummy: the whole window.
  local M, Cards, Murlocs = ns.MurlocWindow, ns.MurlocCards, ns.Murlocs
  BobTables:Leave()
  inGroup = true
  fireEvent("GROUP_ROSTER_UPDATE")
  oa("night murlocs")
  dummy1()
  run(1)
  BobTables:Sit(t:Table().id)
  run(2)
  panel().button:Click()
  run(6)
  window = OmnyArcadeMurlocWindow
  m = t:Match()
  check(m.key == "murlocs" and M.TableShown() and button(window, "Leave") and shows(window, "Players 3") and shows(window, "Your cards are below."), "Crazy Murlocs: its own window, a countdown")
  run(3)
  T = M.Table()
  -- Every card I hold lies in the window, in its place, in the order of the hand.
  local function neat()
    local g, last = T.g, nil
    for _, id in ipairs(Cards.Sorted(m.st.hands[m.me])) do
      local f = T.on[id]
      if not f or not f:IsVisible() or f.x < 0 or f.x + 88 * f.s > g.w or f.y + 126 * f.s > g.h or (last and f.x <= last) then return false end
      last = f.x
    end
    return g.handY > g.pileY + 126 * g.ps and not next(T.moving)
  end
  check(neat() and not shows(window, "Your cards are below."), "my cards lie on the table")
  check(shows(window, "Bob Stone") and shows(window, "Dummy 1") and shows(window, " left") and shows(window, " played") and shows(window, "History"), "the others around the table, the stock, the count of what was played")
  local fit = true
  for others = 1, 10 do
    for _, size in ipairs({ { 620, 480 }, { 880, 640 }, { 1300, 900 }, { 620, 1100 }, { 1900, 480 } }) do
      local g = ns.MurlocBoard.Measure(size[1] - 2, size[2] - 31, others, others < 10)
      fit = fit and #g.seats == others and g.carpet.y >= g.farH and g.label.y >= g.carpet.y and g.ring.rx > g.pw and g.ring.ry > 20 and g.bar.h >= 28 and g.pileY + g.ph + 6 + g.plate <= g.front and g.front < g.statusY and g.ph >= 60 and g.sayW >= 300
      for k, place in ipairs(g.seats) do
        fit = fit and place.x >= 0 and place.x + place.w <= g.w and place.y >= 0 and place.y + place.h <= g.front and place.w >= 75 and (place.pos == 0 or place.x + place.w <= g.carpet.x or place.x >= g.carpet.x + g.carpet.w)
        for i = k + 1, #g.seats do -- nobody sits on another
          local other = g.seats[i]
          fit = fit and (place.x + place.w <= other.x or other.x + other.w <= place.x or place.y + place.h <= other.y or other.y + other.h <= place.y)
        end
        for _, n in ipairs({ 0, 1, 7, 40 }) do -- their cards and the number stay with them
          local x, step = ns.MurlocBoard.Fan(g, place, n)
          local to = x + 88 * place.mh / 126 + math.max(0, n - 1) * step
          fit = fit and x >= place.start - 1 and to <= place.start + place.room + 1 and (place.pos == 0 or x >= place.count.x + place.count.w or to <= place.count.x + 1)
        end
      end
      if not fit then check(false, others .. " others at " .. size[1] .. " x " .. size[2]) break end
    end
  end
  check(fit, "one to ten others fit at every size of the window")
  T.logButton:Click()
  check(T.log.frame:IsShown() and shows(T.log.frame, "To the latest") ~= nil, "the history: a drawer")
  T.logButton:Click()
  check(not T.log.frame:IsShown(), "and shut again")

  -- My turn: which cards may be played, a click, the colours.
  -- Puts cards into my hand (names) and on top of the pile and makes it my turn, everywhere the same.
  local function rig(top, mine)
    for _, st in ipairs({ m.st, BobTables:Match().st }) do
      local used = {}
      local function get(name)
        for id = 1, #Cards.ALL do
          if not used[id] and Cards.Name(id) == name then
            used[id] = true
            for _, list in ipairs({ st.stock, st.pile, st.hands[1], st.hands[2], st.hands[3] }) do
              for i, held in ipairs(list) do if held == id then return id, list, i end end
            end
          end
        end
      end
      local id, list, i = get(top)
      list[i], st.pile[#st.pile] = st.pile[#st.pile], id
      local hand = st.hands[m.me]
      while #hand > #mine do table.insert(st.stock, 1, table.remove(hand)) end
      while #hand < #mine do hand[#hand + 1] = table.remove(st.stock) end
      for k, name in ipairs(mine) do
        id, list, i = get(name)
        list[i], hand[k] = hand[k], id
      end
      st.color, st.turn, st.pending, st.drew, st.owes, st.dir = Cards.ALL[st.pile[#st.pile]].s, m.me, 0, {}, 0, 1
      st.turns, st.called[m.me] = st.turns + 1, false
    end
    m.turnKey, m.missed = nil, 0
    M.Refresh()
    run(0.4)
  end
  local function card(name) for _, id in ipairs(m.st.hands[m.me]) do if Cards.Name(id) == name then return T.on[id] end end end
  rig("Fire 6", { "Fire 2", "Nature 5", "Arcane 6", "Polymorph" })
  check(shows(T.sign, "YOUR TURN") and T.mug:IsShown() and T.todo.text == "" and shows(T.fits, "Fire / 6") and neat(), "my turn: a sign, my mug, what fits; no sentence")
  check(T.board.at == "me", "the lamp shines on me")
  do -- a picture loaded in the middle of a swing would be missing for a moment
    local loads, shown = 0, true
    for _, tex in ipairs(T.board.dark) do tex.SetTexture = function() loads = loads + 1 end end
    for _, at in ipairs({ 1, 2, "me", 1 }) do
      T.board:Light(at)
      for _ = 1, 10 do
        T.board:_swing(0.05)
        local n = 0
        for _, tex in ipairs(T.board.dark) do if tex.color[4] > 0 then n = n + 1 end end
        shown = shown and n == 1
      end
    end
    T.board:Light("me")
    T.board:_swing(1)
    check(loads == 0 and shown, "the lamp swings with pictures it has, always exactly one of them")
  end
  check(card("Fire 2").y < card("Nature 5").y and not card("Fire 2").dim and card("Nature 5").dim and not card("Arcane 6").dim, "and shows it: raised, the others dark")
  local moves = #m.log
  card("Nature 5"):Click()
  check(#m.log == moves, "a card that does not fit stays")
  card("Fire 2"):GetScript("OnEnter")(card("Fire 2"))
  check(T.hovered and GameTooltip:IsShown() ~= false, "hover: a tooltip")
  card("Fire 2"):GetScript("OnLeave")(card("Fire 2"))
  check(not T.hovered, "and gone again")
  card("Polymorph"):Click()
  check(T.chooser:IsShown() and shows(T.sign, "PICK A COLOUR") and shows(window, "you hold 1") and #m.log == moves, "a wild card asks for the colour")
  card("Polymorph"):Click()
  check(not T.chooser:IsShown(), "the card again: never mind")
  card("Polymorph"):Click()
  T.chooser.buttons[2]:Click()
  check(#m.log == moves + 1 and m.st.color == 2 and not T.chooser:IsShown(), "played")
  check(next(T.moving) ~= nil, "the card glides")
  run(1)
  local seenByBob = false
  for _, id in ipairs(BobTables:Match().st.pile) do seenByBob = seenByBob or Cards.Name(id) == "Polymorph" end
  check(#BobTables:Match().log >= moves + 1 and seenByBob, "Bob sees it")

  -- Drawing, the pending cards, the call.
  rig("Fire 6", { "Nature 5", "Arcane 9", "Frost 1" })
  check(shows(T.draw, "DRAW") and T.draw.look == "wanted" and not T.stop:IsShown(), "nothing fits")
  local stock = #m.st.stock
  T.stock:Click()
  check(#m.st.hands[m.me] == 4 and #m.st.stock == stock - 1 and Cards.Due(m.st) == m.me and T.stop:IsShown() and shows(T.draw, "AGAIN"), "a click on the stock draws one, and nothing else happens")
  run(1)
  T.stock:Click()
  check(#m.st.hands[m.me] == 5 and m.st.turn == m.me, "as many as I like")
  run(1)
  T.stop:Click()
  check(m.st.turn ~= m.me, "END TURN ends it")
  rig("Fire Murloc Pair", { "Nature 5", "Arcane 9", "Frost 1" })
  for _, st in ipairs({ m.st, BobTables:Match().st }) do st.pending, st.from = 12, 2 end
  M.Refresh()
  check(shows(T.draw, "TAKE 12") and T.due.text == "+12" and shows(window, "for you") and #m.st.hands[m.me] == 3, "+12: nobody takes them for me")
  run(5)
  check(#m.st.hands[m.me] == 3, "not after some seconds either")
  T.stock:Click()
  check(#m.st.hands[m.me] == 15 and not T.due:IsShown() and m.st.turn ~= m.me, "a click on the stock takes all twelve")
  run(0.5)
  check(shows(window, "+12") and shows(window, "cards") and not shows(window, "now "), "and says so")
  rig("Fire 6", { "Fire 2", "Nature 5" })
  check(shows(T.mrgl, "CALL MRGL!") and T.mrgl.state == "call", "two cards left: the bubble beside my hand comes up")
  T.mrgl:Click()
  check(m.calling and shows(T.mrgl, "Called"), "the call before the last but one card")
  card("Fire 2"):Click()
  check(m.st.called[m.me] and m.st.owes == 0, "goes along with it")
  rig("Fire 6", { "Fire 2", "Nature 5" })
  card("Fire 2"):Click()
  check(m.st.owes == m.me and T.mrgl:IsShown() and T.mrgl.state == "must" and shows(T.sign, "ONE CARD LEFT"), "without it: three seconds to call, the bubble in red")
  T.mrgl:Click()
  check(m.st.called[m.me] and #m.st.hands[m.me] == 1 and T.mrgl.state == "called", "in time")
  rig("Fire 6", { "Frost 2", "Nature 5" })
  check(not T.mrgl:IsShown(), "nothing to play: nothing to call")

  -- House rules: jump in, and a 7 that swaps.
  for _, side in ipairs({ t, BobTables }) do side:Match().st.jump, side:Match().st.swap = 1, 1 end
  m.set.jump, m.set.swap = 1, 1
  rig("Fire 6", { "Fire 6", "Fire 7", "Nature 5", "Arcane 9", "Frost 1" })
  card("Fire 7"):Click()
  check(not T.chooser:IsShown() and shows(T.sign, "PICK A PLAYER") and T.seats[1].back:IsShown() and T.seats[2].back:IsShown() and not T.seats[1].count:IsShown() and T.board.at == nil, "a 7 asks whose hand: light everywhere, the numbers become backs to take")
  T.seats[1]:GetScript("OnEnter")(T.seats[1])
  check(shows(T.seats[1], "Take") and not shows(T.seats[2], "Take"), "the mouse on one: Take")
  T.seats[1]:GetScript("OnLeave")(T.seats[1])
  card("Fire 7"):Click()
  for _, st in ipairs({ m.st, BobTables:Match().st }) do st.turn = m.me % 3 + 1 end
  M.Refresh()
  check(not T.myTurn and type(T.board.at) == "number" and not T.seats[1].back:IsShown() and T.jump == card("Fire 6").id and not shows(window, "jump in"), "out of turn: the same card glows, no words about it")
  moves = #m.log
  card("Nature 5"):Click()
  check(#m.log == moves, "no other one")
  card("Fire 6"):Click()
  check(#m.log == moves + 1 and m.st.events[#m.st.events].what == "jump", "jumped in")
  for _, side in ipairs({ t, BobTables }) do side:Match().st.jump, side:Match().st.swap = 0, 0 end
  m.set.jump, m.set.swap = 0, 0

  -- Away: my client plays for me until I say that I am back.
  rig("Fire 6", { "Fire 2", "Nature 5", "Arcane 9", "Frost 1", "Frost 2" })
  m.missed = 1
  run(26)
  check(m.away and shows(window, "You are away. A dummy plays for you.") and T.back:IsShown(), "away after two turns missed")
  T.back:Click()
  check(not m.away and not shows(window, "You are away"), "back again")

  -- A reload in the middle, the questions, the result.
  local log = #m.log
  fireEvent("PLAYER_LOGOUT")
  fireEvent("PLAYER_LOGIN")
  t = App.tables
  s = App.session
  run(2)
  m = t:Match()
  check(M.TableShown() and #m.log >= log and button(window, "Leave") and neat(), "a reload goes on with it")
  button(window, "Rules"):Click()
  check(shows(window, "Same colour") or shows(window, "Get rid of your cards."), "Rules")
  button(window, "Got it"):Click()
  button(window, "X"):Click()
  check(not window:IsShown() and t:Playing(), "X only closes it")
  App.OpenNight()
  check(window:IsShown() and not room(), "and it opens again")
  button(window, "Leave"):Click()
  check(shows(window, "A dummy plays on for you in this round.") and t:Playing(), "Leave asks first")
  button(window, "Stay"):Click()
  rig("Fire 6", { "Fire 2" })
  card("Fire 2"):Click()
  run(1)
  check(m.over and shows(window, "VICTORY") and shows(window, "no cards left") and shows(window, "worth"), "the last card: the result")

  -- The next round without the last seat: the history still holds the lines of who has left.
  local last = m
  m.st.events[#m.st.events + 1] = { what = "draw", seat = 3, turn = m.st.turns, n = 1 }
  T:Layout(true)
  check(T.log.rows[#T.log.rows].seat == 3, "the third seat is in the history")
  m = setmetatable({ names = { m.names[1], m.names[2] }, over = false, st = Cards.New({ seed = 5, human = { true, true }, size = 7, stack = 3, goal = 0 }) }, { __index = last })
  t.s.match = m
  local ok, err = pcall(T.SetGame, T, t, m)
  check(ok, "a round with fewer players than the one before: " .. tostring(err))
  check(#T.log.rows == #ns.MurlocLog.Rows(m.st), "its history begins anew")
  m = last
  t.s.match = m

  -- Whoever only watches sees everybody around the table and no hand.
  m.me, m.hands, m.over, m.st = nil, {}, false, Cards.New({ seed = 5, human = { true, true, false }, size = 7, stack = 3, goal = 0 })
  m.log = {}
  T:SetGame(t, m)
  M.Refresh()
  check(#T.g.seats == 3 and T.seats[3]:IsShown() and not T.seats[4]:IsShown() and not T.stop:IsShown() and not T.mrgl:IsShown() and shows(window, "Omny Bonk"), "watching")
  button(window, "X"):Click()
  check(not window:IsShown(), "whoever watches just closes")
  t.s.match = nil
  t:Leave()
  BobTables:Leave()
  inGroup = false
  run(6)

  -- A Solitaire Race against dummies alone, with Moving cards as chosen in the window: a click on a card moves it, or nothing.
  local function byClick(choice, moved)
    oa("table race")
    dummy1()
    inPanel(choice):Click()
    check(inPanel(choice).chosen and t:Table().set.move == (moved and 0 or 1), choice .. ": set for the night")
    panel().button:Click()
    run(10)
    local game = W.Table()
    check(W.TableShown() and game.st, choice .. ": the round against a dummy runs")
    local st = game.st
    st.stock, st.waste, st.found, st.tab = {}, {}, { {}, {}, {}, {} }, { {}, {}, {}, {}, {}, {}, {} }
    for suit = 1, 4 do for r = 13, 1, -1 do table.insert(st.tab[suit], { s = suit, r = r, up = true }) end end
    game:Layout()
    local x, y = game:Box({ "t", 1 }, 1)
    cursorX, cursorY = x + 2, -y - 2
    game.frame.scripts.OnMouseDown(game.frame, "LeftButton")
    run(0.1)
    game.frame.scripts.OnMouseUp(game.frame, "LeftButton")
    check(ns.Solitaire.Home(game.st) == (moved and 1 or 0), choice .. ": a click on an ace against dummies")
    check(shows(OmnyArcadeSolitaireWindow, "Drag the card to where it should go.") == not moved, choice .. ": and what it says")
    W.Hide()
    t:Leave()
    run(6)
  end
  byClick("Click or drag", true)
  byClick("Drag only", false)
  ns.Setup.Choose("group", "move", 0)
  UIParent.GetWidth, UIParent.GetHeight = nil, nil
end
tile("cards"):Click()

-- The side games -----------------------------------------------------------------------------------------

do
  local friends = { { name = "Bob Stone", className = "Mage", connected = true }, { name = "Tim", className = "Mage", connected = true }, { name = "Off Line", className = "Mage", connected = false } }
  _G.LOCALIZED_CLASS_NAMES_MALE = { MAGE = "Mage" }
  _G.C_FriendList = { GetNumFriends = function() return #friends end, GetFriendInfoByIndex = function(i) return friends[i] end,
    IsIgnored = function(name) return name == "Bad Guy" end }
  _G.BNGetNumFriends = function() return 2 end
  _G.C_BattleNet = { GetFriendAccountInfo = function(i)
    return i == 1 and { gameAccountInfo = { isOnline = true, characterName = "Al", className = "Mage" } } or { gameAccountInfo = { isOnline = true, characterName = "Net Pal", className = "Mage" } } end }
  local guildAsked = 0
  _G.IsInGuild = function() return true end
  _G.GetNumGuildMembers = function() return 1 end
  _G.GetGuildRosterInfo = function() return "Gil Dee-Realm", "Member", 1, 60, "Mage", "", "", "", true, 0, "MAGE" end
  _G.C_GuildInfo = { GuildRoster = function() guildAsked = guildAsked + 1 end }
  local alt = false
  _G.IsAltKeyDown = function() return alt end
  local named = {}
  for _, f in ipairs(ns.Game.Friends()) do named[#named + 1] = f.name .. (f.unreachable and "?" or "") .. (f.online and "+" or "") end
  check(table.concat(named, ", ") == "Bob Stone+, Tim?+, Off Line, Al?+, Net Pal+" and ns.Game.Friends()[1].class == "MAGE", "friends of both kinds; a first name alone cannot be whispered to")

  local bobResults, bobSaid = {}, {}
  bobSide = bobNs.Side.New({ me = "Bob Stone", db = {}, now = function() return clock end, time = _G.time, random = rng(5),
    cast = function(_, _, make) deliver(function()
      local text = make()
      if text then fireEvent("CHAT_MSG_ADDON", "OmnyArcade", text, "WHISPER", "Bob Stone") end
    end) end,
    notify = function(kind) bobSaid[kind] = true end, result = function(r) bobResults[#bobResults + 1] = r end })
  inGroup = false
  run(6)
  fireEvent("CHAT_MSG_ADDON", "OmnyArcade", bobNs.Protocol.Encode("VER", "0.8.0", "-"), "WHISPER", "Bob Stone")
  local mark = #sent
  oa("")
  button(OmnyForeverHub, "Side games"):Click()
  run(8)
  local pinged = {}
  for i = mark + 1, #sent do if sent[i].text:find("|PING", 1, true) then pinged[#pinged + 1] = tostring(sent[i].target) end end
  table.sort(pinged)
  check(table.concat(pinged, ", ") == "Bob Stone, Net Pal", "only friends who are online and can be reached are asked by themselves: " .. table.concat(pinged, ", "))
  local tab = ns.SideTab
  local function row(name)
    for _, r in ipairs(tab.people.rows) do if r:IsVisible() and r.left.text:find(name, 1, true) then return r end end
  end
  local go = function() return tab.panel.button end
  check(row("Bob Stone") and row("Tim") and not row("Off Line") and not row("Gil Dee") and guildAsked == 0, "the list: friends who are there; the guild only when it is wanted")
  App.SetSetting("sideGuild", true)
  run(3)
  check(row("Gil Dee") and guildAsked >= 1, "with the setting its members show, read from the roster")
  App.SetSetting("sideGuild", false)
  check(go().look == "off", "nobody chosen: the big button waits")
  row("Tim"):Click()
  check(go().look == "off" and shows(OmnyForeverHub, "Type the whole one"), "a first name alone: type the rest")
  row("Bob Stone"):Click()
  check(go().label.text == "Set it up" and go().look == "go", "Bob can be invited: first what is played")
  go():Click()
  check(shows(OmnyForeverHub, "SET UP THE GAME") and shows(OmnyForeverHub, "Against Bob.") and not row("Bob Stone")
    and go().label.text == "Invite Bob", "the step with the options takes the panel")
  local function choice(label)
    for _, r in ipairs(ns.SideTab.step.rows) do
      for _, b in ipairs(r.choices) do if b:IsVisible() and b.label.text == label then return b end end
    end
  end
  check(choice("4") and choice("5") and choice("8 x 7") and choice("9 x 8") and choice("11 x 10") and choice("9 x 8").chosen,
    "four or five in a row, and three boards to go with it")
  choice("4"):Click()
  check(choice("6 x 5") and choice("7 x 6") and choice("9 x 8") and choice("7 x 6").chosen and ns.SideTab.Text("five") == "five;n4"
    and shows(OmnyForeverHub, "Four in a Row"), "four in a row: smaller boards, and the game is called Four in a Row")
  choice("5"):Click()
  button(OmnyForeverHub, "Cancel"):Click()
  check(not shows(OmnyForeverHub, "SET UP THE GAME") and row("Bob Stone") and ns.SideTab.Text("five") == "five", "Cancel: back to the list, five in a row again")
  go():Click()
  go():Click()
  local w = OmnyArcadeSideWindow
  local side = App.side
  local g = side.games[1]
  check(w:IsShown() and shows(w, "Waiting for Bob") and g.game == "five", "the window opens and waits for Bob")
  run(2)
  local theirs = bobSide.games[1]
  check(theirs and theirs.phase == "i" and theirs.id == g.id, "the invitation is there")
  bobSide:Accept(theirs.id)
  run(2)
  check(g.phase == "p" and shows(w, "their move") and shows(w, "You are green") and ns.SideWindow.fields[72]:IsShown(), "he plays: the board, and he begins")
  local before = #widgets
  local fields = ns.SideWindow.fields
  bobSide:Click(theirs.id, 1)
  run(5)
  check(#g.moves == 1 and g.moves[1] == 64 and shows(w, "your move") and fields[64].stone:IsShown(), "his stone lies at the bottom of its column")
  fields[5].scripts.OnEnter(fields[5])
  check(fields[68].stone:IsShown() and #g.moves == 1, "under the mouse: a pale stone where mine would come to lie")
  fields[5]:Click()
  check(not g.draft and #g.moves == 2 and g.moves[2] == 68 and not shows(w, "Undo") and shows(w, "their move"), "one click anywhere in the column is the move")
  fields[5].scripts.OnLeave(fields[5])
  run(2)
  check(#theirs.moves == 2 and fields[68].stone:IsShown() and not fields[59].stone:IsShown(), "it is there, and nothing hangs in the air")
  ns.SideWindow.Hide()
  bobSide:Click(theirs.id, 1)
  run(5)
  check(w:IsShown() and not shows(w, "Five in a Row") and shows(w, "your move") and not ns.SideWindow.IsOpen(), "closed: his move brings one line back")
  local handle = w.shape
  ns.SideWindow.Show()
  check(ns.SideWindow.IsOpen() and handle:find("line"), "and it opens")

  -- In a boss fight that locks the messages.
  _G.C_ChatInfo.InChatMessagingLockdown = function() return true end
  run(2)
  fields[6]:Click()
  run(5)
  check(g.draft == 69 and #g.moves == 3 and shows(w, "Sent after the boss fight"), "while messages are locked the move waits")
  _G.C_ChatInfo.InChatMessagingLockdown = function() return false end
  run(3)
  check(not g.draft and #g.moves == 4, "then it goes out")
  ns.SideWindow.Hide()
  inCombat = true
  bobSide:Click(theirs.id, 1)
  run(6)
  check(#g.moves == 5 and not w:IsShown(), "nothing comes up in a fight")
  inCombat = false
  run(1)
  check(w:IsShown(), "but afterwards")
  ns.SideWindow.Show()

  -- To the end: Bob makes five.
  local total = App.stats:Of("five").l
  for _, field in ipairs({ 7, 9 }) do
    fields[field]:Click()
    run(5)
    bobSide:Click(theirs.id, 1)
    run(5)
  end
  check(side:Result(g) == "loss" and shows(w, "they won") and button(w, "Play again") and App.stats:Of("five").l == total + 1 and #bobResults == 1, "five in a row: over, in the Stats once")
  check(App.stats:Recent()[1].opponent == "Bob Stone" and App.stats:Recent()[1].game == "five", "and under Recent")
  -- What the slices make of it together: XP once, seen in the small window, also when Bob says it all again and after a reload.
  local gain, xp = App.GainOf(g.id .. ".1"), App.profile.mine.total
  check(gain and gain.xp == 15 and shows(w, "+15 XP"), "the small window says what the board has brought")
  local again = bobSide:Text(theirs.id)
  for _ = 1, 3 do fireEvent("CHAT_MSG_ADDON", "OmnyArcade", again, "WHISPER", "Bob Stone") end
  run(2)
  check(App.stats:Of("five").l == total + 1 and App.profile.mine.total == xp, "said again: no second result, no more XP")
  fireEvent("PLAYER_LOGOUT")
  App.side, App.profile = nil, nil
  OmnyArcadeDB.faces["bob stone"] = { name = "Bob Stone", level = 3, pro = "i_red.-.0", at = _G.time() + 1 }
  local made = #widgets
  fireEvent("PLAYER_LOGIN")
  before = before + #widgets - made -- of the login itself
  check(ns.SideWindow.tabs[1].face.def.icon == "i_red", "after a login the tab shows the other one's icon, although nothing was heard yet")
  s, side = App.session, App.side
  g = side.games[1]
  fireEvent("CHAT_MSG_ADDON", "OmnyArcade", again, "WHISPER", "Bob Stone")
  run(4)
  check(side:Result(g) == "loss" and App.stats:Of("five").l == total + 1 and App.profile.mine.total == xp and ns.SideWindow.IsOpen(), "after a reload neither")
  button(w, "Play again"):Click()
  run(3)
  check(#g.moves == 0 and side:MyMove(g) and shows(w, "0 : 1"), "Play again: an empty board, the other one begins, the series stays")
  check(#widgets == before, "all of it made no frame or texture")

  -- Tic-Tac-Toe, from Bob; do not disturb.
  bobSide:Invite("Omny Bonk", "tictactoe")
  run(2)
  local t = side:With("Bob Stone", "tictactoe")
  check(t and side:Waits(t) and said("Bob Stone invites you to Tic-Tac-Toe"), "an invitation: a line in the chat, and it waits")
  button(OmnyForeverHub, "Play"):Click()
  check(t.phase == "p" and shows(w, "You are O"), "accepted in the tab: the small board")
  run(2)
  ns.SideWindow.tabs[2]:Click("RightButton")
  for _, e in ipairs(widgets) do if e.item and e.item.text == "Close the game" and e:IsVisible() then e:Click() break end end
  run(3)
  check(not side:With("Bob Stone", "tictactoe") and bobSaid.closed, "right-click on its tab closes it, and Bob hears of it")

  -- Zeppelin Hunt with Bob: the fleet, a salvo, both skies, the end.
  bobSide:Invite("Omny Bonk", "zeppelins")
  run(2)
  local z = side:With("Bob Stone", "zeppelins")
  check(z and said("Bob Stone invites you to Zeppelin Hunt"), "an invitation to Zeppelin Hunt")
  side:Accept(z.id)
  ns.SideWindow.Show(z.id)
  run(1)
  local skies = ns.SideWindow.sky
  local cells = skies.fields
  local function part(b) return b.hull:IsShown() or b.beam:IsShown() end
  local function partsShown()
    local n = 0
    for _, b in ipairs(cells) do n = n + (part(b) and 1 or 0) end
    return n
  end
  check(shows(w, "Drag to move, click to turn") and partsShown() == 12 and not fields[1]:IsVisible() and not skies.strip:IsShown(), "first my own fleet, all twelve parts of it")
  local salt = z.salt
  -- By hand: a click turns a zeppelin, dragging moves it.
  local yard, cell, Z = skies.yard, skies.cell, ns.Zeppelins
  yard.GetLeft, yard.GetTop, yard.GetEffectiveScale = function() return 0 end, function() return 0 end, function() return 1 end
  local function mouse(col, row) cursorX, cursorY = (col + 0.5) * cell, -(row + 0.5) * cell end
  local function grab(cells)
    local col, row, down = Z.At(cells)
    mouse(col, row)
    yard.scripts.OnMouseDown(yard, "LeftButton")
    return col, row, down
  end
  z.salt = nil
  repeat side:_map(z) local f = Z.Fleet(z.salt) z.salt = f and z.salt until z.salt
  local lies = { Z.Cells(4, 0, 0, false), Z.Cells(3, 0, 2, false), Z.Cells(3, 0, 4, false), Z.Cells(2, 0, 6, false) }
  side:Shuffle(z.id, lies)
  ns.SideWindow.Refresh()
  local col, row, down = grab(Z.Fleet(z.salt)[1])
  check(col == 0 and row == 0 and not down and skies.held, "the mouse holds a zeppelin")
  mouse(3, 1)
  yard.scripts.OnUpdate(yard, 0.1)
  yard.scripts.OnMouseUp(yard, "LeftButton")
  col, row, down = Z.At(Z.Fleet(z.salt)[1])
  check(col == 3 and row == 1 and not down and not skies.held and partsShown() == 12, "dragged: it lies there now, right beside another one")
  grab(Z.Fleet(z.salt)[1])
  mouse(3, 2)
  yard.scripts.OnUpdate(yard, 0.1)
  yard.scripts.OnMouseUp(yard, "LeftButton")
  col, row = Z.At(Z.Fleet(z.salt)[1])
  check(col == 3 and row == 2, "side by side is allowed")
  grab(Z.Fleet(z.salt)[1])
  mouse(0, 2)
  yard.scripts.OnUpdate(yard, 0.1)
  check(shows(w, "No room for it there"), "not on another one: it says so")
  yard.scripts.OnMouseDown(yard, "RightButton")
  mouse(7, 0)
  yard.scripts.OnUpdate(yard, 0.1)
  check(skies.held.down and shows(w, "Right click turns it"), "a right click turns the one that is held")
  yard.scripts.OnMouseUp(yard, "LeftButton")
  col, row, down = Z.At(Z.Fleet(z.salt)[1])
  check(col == 7 and row == 0 and down, "and there it lies")
  grab(Z.Fleet(z.salt)[4])
  yard.scripts.OnMouseUp(yard, "LeftButton")
  check(select(3, Z.At(Z.Fleet(z.salt)[4])), "a click alone turns one")
  salt = z.salt
  skies.bar.shuffle:Click()
  check(z.salt ~= salt and partsShown() == 12, "Shuffle: another map")
  skies.bar.ready:Click()
  check(z.ready and shows(w, "Bob still hides a fleet") and skies.strip:IsShown() and not skies.bar:IsShown(), "Ready: now for Bob's")
  local bz = bobSide:With("Omny Bonk", "zeppelins")
  bobSide:Ready(bz.id)
  run(2)
  local target, open = {}, {}
  for _, ship in ipairs(ns.Zeppelins.Fleet(bz.salt)) do for _, i in ipairs(ship) do target[#target + 1] = i target[-i] = true end end
  for i = 1, 64 do if not target[-i] then open[#open + 1] = i end end
  check(side:MyMove(z) and shows(w, "Three shots") and partsShown() == 0, "my turn, and nothing is seen of Bob's fleet")
  local count = #widgets
  cells[target[9]]:Click() -- the zeppelin of three
  cells[open[1]]:Click()
  check(#z.draft == 2 and shows(w, "1 more shot") and cells[target[9]].ring:IsShown() and #z.moves == 0, "two shots are marked")
  cells[open[1]]:Click()
  check(#z.draft == 1 and shows(w, "2 more shots") and not cells[open[1]].ring:IsShown(), "a click takes one back")
  cells[target[10]]:Click()
  cells[target[8]]:Click()
  check(not z.draft and #z.moves == 3 and cells[target[8]].ask:IsShown() and shows(w, "On its way..."), "the third one sends them: not answered yet")
  run(2)
  check(shows(w, "You hit 3 of 3") and cells[target[8]].cross:IsShown() and partsShown() == 3 and shows(w, "3 : 0 of 12"), "three hits, and what is down is seen")
  skies.strip:Click()
  check(skies.own and partsShown() == 12, "a click on the strip: my own sky")
  skies.strip:Click()
  check(not skies.own and partsShown() == 3, "and back")
  skies.strip:Click()
  for i = 1, 3 do bobSide:Click(bz.id, i) end
  run(2)
  check(not skies.own and side:MyMove(z) and shows(w, "your move"), "Bob has shot: back to what I shoot at")
  App.side:Resign(z.id)
  run(3)
  check(shows(w, "they won") and z.open == bz.salt and partsShown() == 12 and button(w, "Play again"), "given up: his map is open")
  button(w, "Play again"):Click()
  check(side:Placing(z) and skies.bar:IsShown() and partsShown() == 12, "the next board: a fleet to lock in again")
  check(#widgets == count, "all of it made no frame or texture")
  side:Close(z.id)
  run(3)

  App.SetSetting("dnd", true)
  mark = #sent
  fireEvent("CHAT_MSG_ADDON", "OmnyArcade", bobNs.Protocol.Encode("SG", "zzzzzzzz", "five", "i", 0, "-", 1, "1.0.0.0"), "WHISPER", "Some Body")
  run(3)
  local declined
  for i = mark + 1, #sent do declined = declined or sent[i].target == "Some Body" and sent[i].text:find("|dnd", 1, true) end
  check(#side.games == 1 and declined, "do not disturb: a stranger's invitation is declined")
  App.SetSetting("dnd", false)
  mark = #sent
  fireEvent("CHAT_MSG_ADDON", "OmnyArcade", bobNs.Protocol.Encode("SG", "yyyyyyyy", "five", "i", 0, "-", 1, "1.0.0.0"), "WHISPER", "Bad Guy")
  run(3)
  local word
  for i = mark + 1, #sent do word = word or sent[i].target == "Bad Guy" end
  check(#side.games == 1 and not word, "an ignored player gets no word")
  oa("side")
  oa("five Far Away")
  check(side:With("Far Away", "five"), "/oa five <name>")
  side:Close(side:With("Far Away", "five").id)
  side:Close(g.id)
  run(3)
  check(not w:IsShown() and #side.games == 0 and OmnyArcadeDB.arcade["bob stone"].version == "0.8.0", "no game, no window; the version is remembered")

  -- Somebody outside the group who plays with me sees my icon, and I see theirs.
  App.SetSetting("sideSounds", true)
  mark = #sent
  fireEvent("CHAT_MSG_ADDON", "OmnyArcade", bobNs.Protocol.Encode("SG", "xxxxxxxx", "tictactoe", "i", 0, "-", 1, "1.0.0.0"), "WHISPER", "New Pal")
  run(1)
  local function told()
    local n = 0
    for i = mark + 1, #sent do if sent[i].target == "New Pal" and sent[i].text:find("|PRO|", 1, true) then n = n + 1 end end
    return n
  end
  check(told() == 0, "who only invites hears nothing of me yet")
  side:Accept("xxxxxxxx")
  ns.SideWindow.Show("xxxxxxxx")
  fireEvent("CHAT_MSG_ADDON", "OmnyArcade", bobNs.Protocol.Encode("SG", "xxxxxxxx", "tictactoe", "p", 0, "-", 0, "1.0.0.0"), "WHISPER", "New Pal")
  run(15)
  check(told() == 1, "my profile goes to somebody I play with, once: " .. told())
  fireEvent("CHAT_MSG_ADDON", "OmnyArcade", "2|PRO|15|i_blue|lag|3", "WHISPER", "New Pal")
  run(1)
  check(ns.SideWindow.tabs[1].face.def.icon == "i_blue", "and theirs shows on the tab as soon as it is there")

  -- Another character without games does not put the window of this one away; their windows are their own.
  local me, mine = App.me, App.side
  App.me, App.side = "Alt Two", ns.Side.New({ me = "Alt Two", db = OmnyArcadeDB, now = GetTime, time = _G.time, random = rng(3), cast = function() end })
  ns.SideWindow.Restore()
  check(not w:IsShown(), "another character without games: no window")
  App.me, App.side = me, mine
  ns.SideWindow.Restore()
  check(ns.SideWindow.IsOpen(), "back again: the window is open as it was")

  -- A fight that begins while the window is dragged waits for the end of that.
  w.shown = true
  local bar, touch
  for _, x in ipairs(widgets) do if x.parent == w and x.scripts.OnDragStart then bar = x end end
  bar.EnableMouse = function(_, on) touch = on end
  bar.scripts.OnDragStart(bar)
  inCombat = true
  run(0.5)
  check(touch == nil, "a drag goes on when a fight begins")
  bar.scripts.OnDragStop(bar)
  run(0.5)
  check(touch == false, "then clicks go through")
  inCombat = false
  run(0.5)
  check(touch == true, "after the fight no longer")
  bar.scripts.OnDragStart(bar)
  bar.scripts.OnHide(bar)
  check(not bar.moving, "a window that goes in the middle of a drag ends it")

  -- A drawn board has no sound of a loss.
  local heard = #sounds
  local all = { 1, 2, 3, 5, 4, 6, 8, 7, 9 }
  local function sends(n) fireEvent("CHAT_MSG_ADDON", "OmnyArcade", bobNs.Protocol.Encode("SG", "xxxxxxxx", "tictactoe", "p", n, ns.Five.Pack({ unpack(all, 1, n) }), 0, "1.0.0.0"), "WHISPER", "New Pal") end
  sends(8)
  run(7)
  ns.SideWindow.squares[9]:Click()
  local cats = App.stats.data.byGame.tictactoe
  cats.d = 24
  sends(9)
  run(1)
  check(said("New: Cat's Game"), "a gold icon earned beside something else: a line in the chat")
  local loss = 0
  for i = heard + 1, #sounds do if sounds[i] == SOUNDKIT.IG_QUEST_FAILED then loss = loss + 1 end end
  check(App.stats:Of("tictactoe").d >= 1 and loss == 0 and shows(w, "+2 XP"), "a drawn board: +2 XP, and not the sound of a loss")
  App.SetSetting("sideSounds", false)
  side:Close("xxxxxxxx")
  run(1)
  bobSide = nil
  _G.C_FriendList, _G.C_BattleNet, _G.BNGetNumFriends = nil, nil, nil
  button(OmnyForeverHub, "Challenge"):Click()
end

-- A start whose messages get lost -----------------------------------------------------------------

do
  bobDrives, inGroup = true, true
  run(ns.Session.REMATCH_WINDOW)
  Bob:Challenge("Omny Bonk", "hockey")
  run(0.3)
  deaf = true
  App.AcceptChallenge()
  run(1)
  check(s.phase == "class" and gameWindow():IsShown() and shows(gameWindow(), "Getting ready..."), "hockey: the start waits for Bob")
  run(5)
  check(shows(gameWindow(), "Waiting for Bob Stone... ") and shows(gameWindow(), "asking again"), "no answer: the window says what it waits for")
  oa("debug")
  check(said("my Pick: locked true, shown false; theirs: locked false"), "/oa debug says what the match waits for")
  deaf = false
  run(11)
  check(s.phase == "round" and Bob.phase == "round" and not shows(gameWindow(), "Waiting for Bob Stone... "), "the messages get through again: the match begins")
  s:Surrender()
  run(1)
  ns.GameWindow.Leave()
  Bob:Close()
end

-- Profile and level ------------------------------------------------------------------------------

do
  local P = App.profile
  local function cell(key)
    for _, w in ipairs(widgets) do if w.def and w.def.key == key and w.scripts.OnClick then return w end end
  end
  button(OmnyForeverHub, "Profile"):Click()
  local level = P.mine.level
  check(shows(OmnyForeverHub, "Omny Bonk") and shows(OmnyForeverHub, "Arcade level " .. level) and shows(OmnyForeverHub, "Surprise me") and shows(OmnyForeverHub, "Straw hat"), "the sub-tab Profile")
  local function part(name)
    for _, w in ipairs(widgets) do if w.def and w.def.name == name and w.def.look and w:IsVisible() then return w end end
  end
  part("Pirate hat"):Click()
  check(P:Look().hat == "pirate" and P:Own().icon == "m-" .. ns.Murloc.Text(P:Look()), "a click puts a part on my murloc")
  part("Crown"):Click()
  check(P:Look().hat == "pirate" and shows(OmnyForeverHub, "Win 10 rounds of Crazy Murlocs."), "one not earned yet says how to get it")
  button(OmnyForeverHub, "Undo"):Click()
  check(P:Look().hat ~= "pirate", "Undo takes it off again")
  button(OmnyForeverHub, "Costumes"):Click()
  part("Captain"):Click()
  check(P:Look().coat == "captain" and P:Look().color == "red", "a costume puts on all of it")
  button(OmnyForeverHub, "Surprise me"):Click()
  for _, name in ipairs({ "Eyes", "Mouth", "Clothes", "Extra", "Icons" }) do button(OmnyForeverHub, name):Click() end
  cell("a_boom"):Click()
  P:Set("title", "luck")
  ns.ProfilePage.Refresh()
  check(P:Own().icon == "a_boom" and shows(OmnyForeverHub, "Beginner's Luck") and OmnyArcadeDB.profile.icon == "a_boom", "a click takes another icon")
  cell("f_king"):Click()
  check(P:Own().icon == "a_boom", "a gold icon not earned cannot be taken")
  cell("f_king").scripts.OnEnter(cell("f_king"))
  for _, w in ipairs(widgets) do if w.ticked and w:IsVisible() then w:Click() break end end
  check(P:Own().level == nil and shows(OmnyForeverHub, "Level hidden"), "the level can be hidden")
  oa("profile")

  -- Bob says who he is; the popup shows it, and he hears of me once.
  bobDrives = true
  ns.GameWindow.Leave()
  run(ns.Session.REMATCH_WINDOW + 1)
  local from = #sent + 1
  fireEvent("CHAT_MSG_ADDON", "OmnyArcade", ns.Protocol.VERSION .. "|PRO|15|i_blue|lag|3", "WHISPER", "Bob Stone")
  Bob:Challenge("Omny Bonk", "cards")
  run(1)
  check(popup():IsShown() and shows(popup(), "Blames the Lag") and shows(popup(), "15"), "the Challenge popup shows his title and level")
  button(popup(), "Accept"):Click()
  run(2)
  local pros = {}
  for i = from, #sent do if sent[i].text:find("|PRO|", 1, true) then pros[#pros + 1] = sent[i].target .. " " .. sent[i].text end end
  check(#pros <= 1 and (not pros[1] or pros[1] == "Bob Stone 2|PRO|-|a_boom-" .. P:Own().look .. "|luck|" .. P:Own().frame), "he hears of my icon at most once: " .. (pros[1] or "later"))
  playThrough(400)
  local got = App.GainOf(s.id)
  check(s.phase == "over" and got and got.xp >= 20 and got.xp <= 24 and shows(window(), "+" .. got.xp .. " XP"), "the result says what it has brought: +" .. (got and got.xp or "?") .. " XP")
  run(5)
  for i = from, #sent do if sent[i].text:find("|PRO|", 1, true) and not pros[1] then pros[1] = sent[i].target .. " " .. sent[i].text end end
  check(pros[1] and pros[1]:find("^Bob Stone 2|PRO|%-|a_boom%-%a+|luck|"), "and Bob knows my icon by now")
  local before = P.mine.total
  button(window(), "Rematch"):Click()
  run(1.5)
  button(window(), "Surrender"):Click()
  if button(window(), "Yes, surrender") then button(window(), "Yes, surrender"):Click() end
  run(1)
  check(s.phase == "over" and P.mine.total == before, "given up at once: no XP")
  button(window(), "Close"):Click()
  P:Set("hideLevel", nil)

  -- A deal of Solitaire solved by hand counts at once.
  ns.Book.Played("k1") ns.Book.Solved("k1", 100, 200)
  check(App.Solved().xp == 5, "a solved deal: 5 XP")
end

-- Secret values: the client hides some answers from AddOns, comparing one is an error there ---------

do
  local G, isUnit, exists, raid, count = ns.Game, UnitIsUnit, UnitExists, IsInRaid, GetNumGroupMembers
  local function hidden(fn)
    _G.issecretvalue = function(v) return v == true end
    local result = fn()
    _G.issecretvalue = nil
    return result
  end
  _G.UnitIsAFK = function() return true end
  check(G.Away() == true and hidden(G.Away) == false, "a secret away flag counts as not away")
  _G.UnitIsAFK = nil
  local SECRET = {}
  local names = UnitName
  _G.UnitName = function(unit) return names(unit == "raid1" and "player" or unit == "raid2" and "party1" or unit) end
  _G.UnitExists, _G.IsInRaid, _G.GetNumGroupMembers = function() return true end, function() return true end, function() return 2 end
  _G.UnitIsUnit = function() return SECRET end
  _G.issecretvalue = function(v) return v == SECRET end
  local members = G.GroupMembers()
  check(#members == 1 and members[1].name == "Bob Stone", "who is me hidden: the raid's members without myself, by the name")
  _G.issecretvalue, _G.UnitName = nil, names
  _G.UnitIsUnit, _G.UnitExists, _G.IsInRaid, _G.GetNumGroupMembers = isUnit, exists, raid, count
end

-- Logout during a Duel -------------------------------------------------------------------------

bobDrives = true
inGroup = true
run(ns.Session.REMATCH_WINDOW)
oa("duel")
run(1)
fireEvent("PLAYER_LOGOUT")
check(part.logout and sent[#sent].text:find("|BYE|", 1, true) and sent[#sent].text:find("left", 1, true), "a logout or reload calls the Duel off")

io.write("\nsmoke passed\n")
