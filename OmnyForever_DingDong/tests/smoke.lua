-- Smoke test: loads the Core and DingDong in TOC order against a stubbed WoW
-- API and plays a day: the auction house Reminder in Stormwind, Later, the x and the
-- List, a full scan, the next day; a Toast and a Banner that run out, combat,
-- the mailbox, another character; then the Module Tab: a new Reminder, every
-- card of the editor, the zone picker, Preview, Delete, the Settings; reload,
-- /ding. Catches wiring errors the pure tests cannot see.
-- Run from the Module folder: luajit tests/smoke.lua
local chat = {}
_G.DEFAULT_CHAT_FRAME = { AddMessage = function(_, m) chat[#chat + 1] = m end }
_G.print = function(...) chat[#chat + 1] = table.concat({ ... }, " ") end
_G.SlashCmdList = {}

local KNOWN_EVENTS = {}
for _, e in ipairs({ "PLAYER_LOGIN", "PLAYER_ENTERING_WORLD", "AUCTION_HOUSE_SHOW", "MAIL_SHOW", "PLAYER_REGEN_DISABLED",
  "PLAYER_REGEN_ENABLED", "SPELL_UPDATE_COOLDOWN", "BAG_UPDATE_COOLDOWN", "DISPLAY_SIZE_CHANGED", "UI_SCALE_CHANGED" }) do KNOWN_EVENTS[e] = true end
_G.C_EventUtils = { IsEventValid = function(e) return KNOWN_EVENTS[e] == true end } -- no BANKFRAME_OPENED on purpose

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
  for i = 1, #widgets do
    local w = widgets[i]
    if w.scripts.OnShow and inside(w, self) and w:IsVisible() then w.scripts.OnShow(w) end
  end
end
function Widget:Hide()
  if not self.shown then return end
  local was = self:IsVisible()
  self.shown = false
  if self.scripts.OnHide then self.scripts.OnHide(self) end
  if not was then return end
  for i = 1, #widgets do
    local w = widgets[i]
    if w.scripts.OnHide and w.shown and inside(w, self) and w.parent:IsShown() then w.scripts.OnHide(w) end
  end
end
function Widget:SetShown(shown) if shown then self:Show() else self:Hide() end end
function Widget:IsShown() return self.shown end
function Widget:IsVisible() return self.shown and (self.parent == nil or self.parent:IsVisible()) end
function Widget:SetSize(w, h) self.sizeW, self.sizeH = w, h end
function Widget:SetWidth(w) self.sizeW = w end
function Widget:SetHeight(h) self.sizeH = h end
function Widget:GetWidth() return self.sizeW or 0 end
function Widget:GetHeight() return self.sizeH or 0 end
function Widget:SetText(text)
  if text == nil then error("SetText(nil)", 2) end
  self.text = tostring(text)
  if self.scripts.OnTextChanged then self.scripts.OnTextChanged(self) end
end
function Widget:GetText() return self.text end
function Widget:SetTexture(t) self.texture = t end
function Widget:SetFrameStrata(strata) self.strata = strata end
function Widget:SetPoint(...) self.point = { ... } end
function Widget:ClearAllPoints() self.point = nil end
function Widget:GetPoint() if self.point then return unpack(self.point) end end
function Widget:GetFrameLevel() return 1 end
function Widget:IsMouseOver() return self.hovered or false end
function Widget:CreateTexture() return newWidget("Texture", self) end
function Widget:CreateFontString() return newWidget("FontString", self) end
local focus
function Widget:SetFocus()
  if focus then focus:ClearFocus() end
  focus = self
  if self.scripts.OnEditFocusGained then self.scripts.OnEditFocusGained(self) end
end
function Widget:ClearFocus()
  if focus ~= self then return end
  focus = nil
  if self.scripts.OnEditFocusLost then self.scripts.OnEditFocusLost(self) end
end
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
  AddDoubleLine = function(_, a, b) tooltip[#tooltip + 1] = a .. ": " .. b end,
  Show = function() end, Hide = function() end,
}
_G.C_Timer = { After = function() end }
_G.C_AddOns = {
  GetNumAddOns = function() return 0 end,
  GetAddOnInfo = function() end, IsAddOnLoaded = function() end, GetAddOnDependencies = function() end,
}
local function fireEvent(event, ...)
  for i = 1, #widgets do
    local f = widgets[i]
    if f.events[event] and f.scripts.OnEvent then f.scripts.OnEvent(f, event, ...) end
  end
end

-- The client ------------------------------------------------------------------------------

local osTime, osDate = os.time, os.date
local now = osTime({ year = 2026, month = 12, day = 22, hour = 18, min = 30 }) -- a Tuesday
local reset = osTime({ year = 2026, month = 12, day = 23, hour = 8, min = 0 })
local zone, map, instance, instanceID, combat = "Ironforge", 1455, "none", 0, false
local name, surname = "Omny", "Bonk"
_G.time = function(t) if t then return osTime(t) end return now end
_G.date = function(f, t) return osDate(f, t or now) end
_G.GetServerTime = function() return now end
_G.C_DateAndTime = { GetSecondsUntilDailyReset = function()
  while reset <= now do reset = reset + 86400 end
  return reset - now
end }
_G.GetRealZoneText = function() return zone end
_G.GetSubZoneText = function() return "" end
_G.C_Map = { GetBestMapForUnit = function() return map end }
_G.GetInstanceInfo = function() return zone, instance, 0, "", 0, 0, false, instanceID end
_G.IsInRaid = function() return false end
_G.IsInGroup = function() return false end
_G.InCombatLockdown = function() return combat end
_G.UnitName = function() return name, surname end
_G.UnitFactionGroup = function() return "Alliance", "Allianz" end
_G.SOUNDKIT = { RAID_WARNING = 8959, TELL_MESSAGE = 3081 }
-- Cooldowns: what this character has, as the client answers.
local clockOff = 1000000 -- GetServerTime() minus GetTime()
local items, known, cooling, learned, recipeLeft = {}, {}, {}, {}, {}
local SECRET = {}
_G.issecretvalue = function(v) return v == SECRET end
_G.GetTime = function() return now - clockOff end
local function cooldown(id)
  local c = cooling[id]
  if c == SECRET then return SECRET, SECRET end
  if not c or c.start + c.duration <= now then return 0, 0 end
  return c.start - clockOff, c.duration
end
_G.C_Item = { GetItemCount = function(id, bank) assert(bank == true) return items[id] or 0 end }
_G.C_Container = { GetItemCooldown = function(id) local s, d = cooldown(id) return s, d, 1 end }
_G.C_SpellBook = { IsSpellKnown = function(id) return known[id] == true end }
_G.C_Spell = { GetSpellCooldown = function(id)
  local s, d = cooldown(id)
  return { startTime = s, duration = d }
end }
_G.C_TradeSkillUI = {
  GetRecipeInfo = function(id) if learned[id] ~= nil then return { learned = learned[id] } end end,
  GetRecipeCooldown = function(id) if recipeLeft[id] then return recipeLeft[id], false, 0, 0 end end,
}
local sounds = {}
_G.PlaySound = function(id) sounds[#sounds + 1] = id end
local scan
_G.Auctionator = {
  FullScan = { Events = { ScanComplete = "full" } }, IncrementalScan = { Events = { ScanComplete = "browse" } },
  EventBus = { Register = function(_, listener, events)
    assert(#events == 2, "both scan events")
    scan = function() listener:ReceiveEvent("browse", {}) end
  end },
}

-- Load --------------------------------------------------------------------------------------

local function loadAddOn(dir, addonName)
  local ns = {}
  for line in io.lines(dir .. addonName .. ".toc") do
    if line:match("%.lua%s*$") then
      assert(loadfile(dir .. (line:gsub("\\", "/"):gsub("%s+$", ""))))(addonName, ns)
    end
  end
  return ns
end
local ns, App
-- Lets time pass in steps of a second; every shown frame's OnUpdate runs.
local function pass(seconds)
  for _ = 1, seconds do
    now = now + 1
    for i = 1, #widgets do
      local w = widgets[i]
      if w.scripts.OnUpdate and w:IsVisible() then w.scripts.OnUpdate(w, 1) end
    end
  end
end
local function login(isReload)
  for _, w in ipairs(widgets) do if w ~= UIParent and w ~= Minimap then w.shown = false; w.events = {} end end
  widgets = {}
  loadAddOn("../OmnyForever/", "OmnyForever")
  OmnyForever.ShowDebugWindow = function(_, text) for line in text:gmatch("[^\n]+") do _G.print(line) end end
  ns = loadAddOn("", "OmnyForever_DingDong")
  App = ns.App
  fireEvent("PLAYER_LOGIN")
  fireEvent("PLAYER_ENTERING_WORLD", not isReload, isReload == true)
  pass(4)
end
local function go(z, m, i, id)
  zone, map, instance, instanceID = z, m, i or "none", id or 0
  pass(1)
end
local function stormwind() go("Stormwind City", 1453) end
local function elwynn() go("Elwynn Forest", 1429) end

local function check(cond, msg) if not cond then error(msg, 2) end; io.write("  ok   ", msg, "\n") end
local function frameShown(key) local f = _G["OmnyDingDong_" .. key]; return f ~= nil and f:IsShown() end
local function word(r) return (App.Why(r)) end
local function click(b, button)
  assert(b:IsVisible(), "clicked a hidden button")
  b.scripts.OnClick(b, button or "LeftButton")
end
local function button(key, i) -- the i-th Announcement shown in a frame
  local n = 0
  for _, w in ipairs(widgets) do
    if w.parent == _G["OmnyDingDong_" .. key] and w.id and w:IsVisible() then
      n = n + 1
      if n == (i or 1) then return w end
    end
  end
end
local function labelled(parent, text)
  for _, w in ipairs(widgets) do
    if w.kind == "Button" and w.label and w.label.text == text and w:IsVisible() and (w.parent == parent or inside(w, parent)) then return w end
  end
  error("no button " .. text, 2)
end
local function choose(menu, text)
  for _, e in ipairs(menu.entries) do
    if e:IsVisible() and e.text:GetText() == text then return click(e) end
  end
  error("no menu entry " .. text, 2)
end
local function chatHas(text)
  for _, l in ipairs(chat) do if l:find(text, 1, true) then return true end end
end
local function type_(box, text, key)
  box:SetFocus()
  box:SetText(text)
  if key ~= "none" then box.scripts[key or "OnEnterPressed"](box) end
end

-- A day ----------------------------------------------------------------------------------------

login()
stormwind()
check(#App.Reminders() == 0 and not frameShown("notes") and #sounds == 0, "a new account starts without Reminders")
go("Ironforge", 1455)
OmnyForever.OpenHub("DingDong")
click(ns.Tab.new)
choose(ns.Tab.menu, "Scan the auction house")
local ah = App.Reminders()[1]
check(#App.Reminders() == 1 and ah.name == "Scan the auction house" and ah.on, "+ New Reminder offers the auction house one")
OmnyForeverHub:Hide()
check(word(ah) == "Waiting" and not frameShown("notes"), "nothing shows in Ironforge")
stormwind()
check(word(ah) == "Due here" and frameShown("notes") and #sounds == 1, "in Stormwind the Note shows, with one sound")
pass(20)
check(#sounds == 1, "the sound plays once")
local note = button("notes")
check(note.title:GetText() == "Scan the auction house" and note.ticks:GetText():find("full scan"), "the Note says what and how it ticks itself off")
check(note.later.label:GetText() == "Later (15 min)", "Later says how long")
click(note.later)
check(word(ah) == "Later" and not frameShown("notes"), "Later puts it off")
pass(901)
check(frameShown("notes"), "and it comes back")
click(button("notes").close)
check(word(ah) == "Put away" and frameShown("list"), "the x puts it on the List")
check(button("list").title:GetText() == ah.name, "the List names it")
zone, map = "", nil
pass(2)
check(word(ah) == "Put away", "a loading screen is not leaving the place")
elwynn()
check(not frameShown("list") and word(ah) == "Waiting", "outside the List is gone")
stormwind()
check(frameShown("notes"), "the next visit announces again")
scan()
check(word(ah) == "Done" and not frameShown("notes") and chatHas("done: Scan the auction house"), "a full scan ticks it off")
local _, why = App.Why(ah)
check(why == "Done. Due again Wed 08:00.", "it says when it is due again: " .. why)
now = reset + 3600
pass(1)
check(frameShown("notes"), "the next day it is due again")
go("Ironforge", 1455)
scan()
stormwind()
check(word(ah) == "Done", "a scan in another city counts")

-- Preview over a Note that is on screen anyway: the scan (or an answer) counts.
App.Undo(ah)
App.Preview(ah)
scan()
check(word(ah) == "Done" and not frameShown("notes"), "a scan ends a previewed Note as well")
App.Undo(ah)
App.Preview(ah)
click(labelled(button("notes"), "Done"))
check(word(ah) == "Done" and not frameShown("notes"), "Done on a due Note counts after a Preview")
App.Preview(ah)
check(button("notes").ticks:GetText():find("^Preview"), "a Preview that is not due says so")
scan()
check(not frameShown("notes"), "a scan ends it")

-- Announcements ----------------------------------------------------------------------------------

local toast = App.Create({ name = "Toasted", text = "t", show = "toast", conditions = { Place = { values = { OmnyForever.Places.ZoneList.Get("zone", 1453) } } } })
check(frameShown("toasts"), "a Toast shows")
button("toasts").hovered = true
pass(15)
check(word(toast) == "Due here", "the mouse holds a Toast")
button("toasts").hovered = false
pass(11)
check(word(toast) == "Put away" and frameShown("list") and not frameShown("toasts"), "a Toast that runs out goes to the List")
click(button("list"), "RightButton")
check(word(toast) == "Later", "right-click on the List: later")
pass(901)
click(button("toasts"))
check(word(toast) == "Done", "a click on the Toast: done")
App.Undo(toast)
check(word(toast) == "Due here", "Undo")
App.Answer(toast.id, "Done")

local first = App.Create({ name = "Big one", show = "banner", sound = "alarm", every = "visit", scope = "character",
  conditions = { Instance = { values = { "Dungeon" } } } })
local second = App.Create({ name = "Big two", show = "banner", every = "visit", scope = "character",
  conditions = { Instance = { values = { "Dungeon" } } } })
combat = true
go("Stratholme", nil, "party", 329)
check(word(first) == "Held" and not frameShown("banner"), "combat holds a Banner")
combat = false
sounds = {}
pass(1)
check(OmnyDingDong_banner.title:GetText() == "Big one" and #sounds == 1 and sounds[1] == 8959, "then one Banner, with the raid warning")
pass(7)
check(word(first) == "Put away" and OmnyDingDong_banner.title:GetText() == "Big two", "the second Banner waits for the first")
pass(8)
App.Answer(first.id, "Done")
App.Answer(second.id, "Done")
check(word(first) == "Done" and not frameShown("list"), "done for this visit")
stormwind()
go("Stratholme", nil, "party", 329)
check(word(first) == "Due here", "the next visit: due again")
App.Delete(first)
App.Delete(second)
stormwind()

local mail = App.Create({ name = "Mail", show = "note", done = "mail", scope = "character" })
fireEvent("MAIL_SHOW")
check(word(mail) == "Done", "opening the mailbox ticks it off")

-- The Module Tab -------------------------------------------------------------------------------------

App.Select(ah.id)
local page = OmnyForever.OpenHub("DingDong")
local E, Tab, Book = ns.Editor, ns.Tab, ns.Book
local def = OmnyForever.Modules()[1]
check(def.key == "DingDong" and def.group == "Character", "registered in the Character group")
check(#OmnyForever.GetAnchors() == 4, "Notes, Toasts, Banner and List are in Edit layout")
check(E.head.name:GetText() == ah.name, "the first Reminder is chosen")
check(E.head.sentence:GetText() == "Every day, in Stormwind City, until the auction house is scanned.", "its sentence")
check(Tab.rows[1]:IsVisible() and Tab.rows[3]:IsVisible() and Tab.rows[1].state:GetText() == "Done", "the list with their states")
check(E.done.mark.label:GetText() == "Undo", "done: Undo is offered")
click(E.done.mark)
check(word(ah) == "Due here" and E.done.mark.label:GetText() == "Mark done" and def.status() == "1 to do here", "undone")
click(E.done.mark)
check(word(ah) == "Done" and def.status() == "Nothing to do here", "marked done")

click(Tab.new)
choose(Tab.menu, "Empty Reminder")
local r = App.Selected()
check(r.name == "New Reminder" and #App.Reminders() == 4, "+ New Reminder, an empty one")
type_(E.head.name, "Turn in Marks")
check(r.name == "Turn in Marks" and Tab.rows[4].name:GetText() == "Turn in Marks", "renamed")
type_(E.head.name, "   ")
check(r.name == "Turn in Marks" and E.head.name:GetText() == "Turn in Marks", "a blank name keeps the old one")
type_(E.head.name, "Nope", "OnEscapePressed")
check(r.name == "Turn in Marks" and E.head.name:GetText() == "Turn in Marks", "Escape keeps the old one")
type_(E.head.name, "Marks", "none")
click(Tab.rows[1])
check(r.name == "Marks" and ah.name == "Scan the auction house" and App.Selected() == ah, "choosing another one keeps the typed name")
click(Tab.rows[4])
type_(E.show.text, "At the quartermaster")
check(r.text == "At the quartermaster", "the text")
click(E.head.icon)
local picker = E.icons
check(picker:IsVisible() and picker.box.focused and picker.buttons[1].name == "INV_Misc_Bell_01", "the icon picker opens on the suggested icons")
check(picker.buttons[1].mark:IsShown() and not picker.buttons[2].mark:IsShown(), "the Reminder's icon is marked")
picker.buttons[1].scripts.OnEnter(picker.buttons[1])
picker.scripts.OnMouseWheel(picker, -1)
check(picker.buttons[1].name ~= "INV_Misc_Bell_01", "the wheel scrolls")
type_(picker.box, "battleground", "none")
check(picker.buttons[1].name == "INV_BannerPVP_02" and picker.count:GetText():find("^%d+ icons?$"), "a search")
type_(picker.box, "qqqq", "none")
check(not picker.buttons[1]:IsShown() and picker.count:GetText() == "0 icons", "nothing found")
picker.box.scripts.OnEnterPressed(picker.box)
check(picker:IsShown() and r.icon == "INV_Misc_Bell_01", "Enter without a find does nothing")
picker.box.scripts.OnEscapePressed(picker.box)
check(picker:IsShown() and picker.buttons[1].name == "INV_Misc_Bell_01", "Escape empties the search")
picker.box.scripts.OnEscapePressed(picker.box)
check(not picker:IsShown(), "and closes the picker")
click(E.head.icon)
type_(picker.box, "undermine real", "none")
click(picker.buttons[1])
check(r.icon == "INV_Misc_Coin_16" and not picker:IsShown(), "a click takes an icon")
click(E.head.icon)
type_(picker.box, "battleground")
check(r.icon == "INV_BannerPVP_02" and not picker:IsShown(), "Enter takes the first")

click(E.when.every.buttons.days)
check(E.when.days:IsVisible() and word(r) == "Never", "Weekdays without a day: never")
click(E.when.dayButtons[3]) -- it is Wednesday
check(r.days[1] == 3 and word(r) == "Due here", "due on Wednesday")
click(E.when.keep)
check(r.keep == true, "stay due until done")
click(E.when.every.buttons.after)
type_(E.when.hours, "72")
check(r.hours == 72 and E.head.sentence:GetText():find("72 h after it was done", 1, true), "a cooldown of 72 h")
type_(E.when.hours, "0")
check(r.hours == 72 and E.when.hours:GetText() == "72", "no cooldown of 0 h")
click(E.when.every.buttons.day)

click(E.done.how)
choose(E.menu, "Auction house opened")
check(r.done == "ahopen", "what ticks it off")
click(E.done.scope.buttons.character)
check(r.scope == "character", "counts per character")

local place = E.rows.Place
click(place.state.buttons.is)
check(OmnyDingDongZonePicker:IsVisible() and place.empty and ns.Editor.note:GetText():find("Place", 1, true) and word(r) == "Waiting", "Place: Is opens the zone picker")
click(OmnyDingDongZonePicker.addCurrent)
check(#r.conditions.Place.values == 1 and ns.PlaceLabel(r.conditions.Place.values[1]) == "Stormwind City", "the current zone is added")
check(place.items[1]:IsVisible() and not place.empty and word(r) == "Due here", "it is a chip in the row")
for _, w in ipairs({ "Ironforge", "Darnassus", "Elwynn Forest", "Westfall", "Duskwood" }) do
  OmnyDingDongZonePicker.manual:SetText(w)
  click(OmnyDingDongZonePicker.addTyped)
end
check(#r.conditions.Place.values == 6 and place.more:IsVisible() and place.zones:IsVisible(), "too many Places: +n more")
click(place.items[1])
check(#r.conditions.Place.values == 5, "a click on a chip removes it")
click(place.state.buttons.ignore)
check(r.conditions.Place == nil and not OmnyDingDongZonePicker:IsVisible() and not place.zones:IsVisible(), "Ignore drops the Condition")
click(place.state.buttons.isnot)
check(#r.conditions.Place.values == 5 and r.conditions.Place.negated and not OmnyDingDongZonePicker:IsVisible(), "Is not brings the Places back")
click(place.zones)
click(place.zones)
check(not OmnyDingDongZonePicker:IsVisible(), "Zones... opens and closes the picker")
click(place.state.buttons.ignore)

local group = E.rows.Group
click(group.state.buttons.is)
check(group.empty and ns.Editor.note:GetText():find("Group", 1, true), "Group without a value warns")
click(group.items[1])
check(r.conditions.Group.values[1] == "Solo" and word(r) == "Due here", "Group: Solo")
local char = E.rows.Character
click(char.state.buttons.is)
click(char.items[1])
check(r.conditions.Character.values[1] == "Omny Bonk", "Character: this one, with its surname")
local clock = E.rows.Time
click(clock.state.buttons.is)
clock.till.scripts.OnMouseWheel(clock.till, 1)
click(clock.from.minus)
check(r.conditions.Time.from == 17 and r.conditions.Time.to == 0 and clock.till.label:GetText() == "00:00", "Time of day")
click(clock.state.buttons.ignore)

click(E.show.show.buttons.toast)
click(E.show.sound.buttons.alarm)
check(r.show == "toast" and r.sound == "alarm", "Toast and Alarm")
App.Answer(r.id, "Done")
click(E.head.preview)
check(frameShown("toasts") and word(r) == "Done", "Preview shows it though it is done")
click(button("toasts"))
check(not frameShown("toasts") and word(r) == "Done", "answering a Preview changes nothing")
click(E.head.on)
check(r.on == false and word(r) == "Off" and not E.done.mark:IsShown(), "switched off")

-- The right-click menu of the list.
local root, closed
local function node()
  local n = { entries = {} }
  local function add(text, fn, isSet)
    local e = node()
    e.fn, e.isSet = fn, isSet
    n.entries[text] = e
    n.entries[#n.entries + 1] = text
    return e
  end
  function n.CreateButton(_, text, fn) return add(text, fn) end
  function n.CreateCheckbox(_, text, isSet, fn) return add(text, fn, isSet) end
  return n
end
_G.MenuResponse = { CloseAll = "close" }
_G.MenuUtil = { CreateContextMenu = function(_, build) root = node(); build(nil, root) end }
local function rowOf(x)
  for _, b in ipairs(Tab.rows) do if b:IsVisible() and b.id == x.id then return b end end
  error("no row of " .. x.name, 2)
end
click(Tab.rows[1])
click(rowOf(r), "RightButton")
check(table.concat(root.entries, ",") == "Duplicate,Rename,On,Delete" and App.Selected() == ah, "a right-click opens the menu and chooses nothing")
check(root.entries.On.isSet() == false, "On shows whether it is on")
closed = root.entries.On.fn()
check(r.on and closed == "close" and root.entries.On.isSet(), "On switches it on")
root.entries.On.fn()
check(not r.on, "and off")
root.entries.Rename.fn()
check(App.Selected() == r and E.head.name.focused, "Rename opens it with the cursor in its name")
type_(E.head.name, "Honor Marks")
check(r.name == "Honor Marks", "renamed from the menu")
click(rowOf(ah), "RightButton")
sounds = {}
root.entries.Duplicate.fn()
local twin = App.Selected()
check(twin == App.Reminders()[2] and twin.name == ah.name .. " (2)" and E.head.name:GetText() == twin.name, "Duplicate: the copy is below it and in the editor")
check(not twin.on and word(twin) == "Off" and #sounds == 0 and word(ah) == "Done", "switched off, the original as it was")
click(Tab.rows[1])
type_(E.head.name, "Typed", "none")
click(rowOf(ah), "RightButton")
root.entries.Duplicate.fn()
check(ah.name == "Typed" and App.Selected().name == "Typed (2)", "a name being typed counts for the copy")
click(rowOf(App.Selected()), "RightButton")
check(root.entries.Delete.fn == nil, "Delete alone deletes nothing")
root.entries.Delete.entries["Yes, delete"].fn()
check(#App.Reminders() == 5 and App.Selected() == twin, "Yes, delete: the next one is chosen")
click(rowOf(ah))
type_(E.head.name, "Scan the auction house")
click(rowOf(twin), "RightButton")
local stale = root
root.entries.Delete.entries["Yes, delete"].fn()
check(not App.Get(twin.id) and App.Selected() == ah, "deleting another one leaves the editor alone")
stale.entries.Duplicate.fn()
stale.entries.Rename.fn()
stale.entries.On.fn()
stale.entries.Delete.entries["Yes, delete"].fn()
check(#App.Reminders() == 4, "a menu whose Reminder is gone does nothing")
_G.MenuUtil = nil
click(rowOf(r), "RightButton")
check(App.Selected() == ah, "without the game's menus a right-click does nothing")
click(rowOf(r))

-- Dragging a Reminder in the list. The list's rows start 42 below its top, 38 each.
local mouseX, mouseY = 0, 0
_G.GetCursorPosition = function() return mouseX, mouseY end
Tab.side.GetTop, Tab.side.GetLeft = function() return 1000 end, function() return 100 end
Tab.side.GetEffectiveScale = function() return 2 end
local function mouse(x, y) -- x, y in the rows' area
  mouseX, mouseY = (100 + x) * 2, (1000 - 42 - y) * 2
  if Tab.side.scripts.OnUpdate then Tab.side.scripts.OnUpdate(Tab.side, 0.05) end
end
local function names()
  local out = {}
  for i, x in ipairs(App.Reminders()) do out[i] = x.name end
  return table.concat(out, ",")
end
check(names() == "Scan the auction house,Toasted,Mail,Honor Marks", "the order before")
local grabbed = Tab.rows[4]
local cursor
_G.SetCursor = function(name) cursor = name; return true end
local function press(b, button) b.scripts.OnMouseDown(b, button or "LeftButton") end
press(grabbed)
mouse(50, 130)
check(not Tab.heldFrame:IsShown() and cursor == nil, "a short click shows no frame")
for _ = 1, 4 do mouse(50, 130) end
check(Tab.heldFrame:IsShown() and not Tab.dropLine:IsShown() and cursor == "UI_MOVE_CURSOR", "held still: it looks picked up, with the arrow cross")
cursor = "the client's"
mouse(50, 130)
check(cursor == "UI_MOVE_CURSOR", "the cross stays when the client changes the cursor")
grabbed.scripts.OnMouseUp(grabbed, "LeftButton")
check(not Tab.heldFrame:IsShown() and Tab.side.scripts.OnUpdate == nil and cursor == nil, "let go: as before")
press(grabbed, "RightButton")
for _ = 1, 9 do mouse(50, 130) end
check(not Tab.heldFrame:IsShown(), "not for a right-click")
press(grabbed)
for _ = 1, 9 do mouse(50, 130) end
OmnyForeverHub:Hide()
OmnyForever.OpenHub("DingDong")
check(not Tab.heldFrame:IsShown() and Tab.side.scripts.OnUpdate == nil and cursor == nil, "closing the Hub ends it")
press(grabbed)
for _ = 1, 9 do mouse(50, 130) end
grabbed.scripts.OnDragStart(grabbed)
mouse(50, 40)
check(not Tab.heldFrame:IsShown() and Tab.dropLine:IsShown() and Tab.dropLine.point[3] == -79, "a line shows where it would go")
check(cursor == "UI_MOVE_CURSOR", "the cross stays while dragging")
grabbed.scripts.OnDragStop(grabbed)
check(names() == "Scan the auction house,Honor Marks,Toasted,Mail" and Tab.rows[2].name:GetText() == "Honor Marks", "dragged to the second place")
check(cursor == nil and App.Selected() == r and not Tab.dropLine:IsShown() and Tab.side.scripts.OnUpdate == nil, "the editor keeps its Reminder")
grabbed = Tab.rows[1]
grabbed.scripts.OnDragStart(grabbed)
mouse(50, 70)
mouse(400, 70)
check(not Tab.dropLine:IsShown(), "outside the list there is no line")
grabbed.scripts.OnDragStop(grabbed)
check(names() == "Scan the auction house,Honor Marks,Toasted,Mail", "and nothing moves")
grabbed.scripts.OnDragStart(grabbed)
mouse(50, 70)
OmnyForeverHub:Hide()
grabbed.scripts.OnDragStop(grabbed)
OmnyForever.OpenHub("DingDong")
check(names() == "Scan the auction house,Honor Marks,Toasted,Mail" and not Tab.dropLine:IsShown(), "closing the Hub ends a drag")
grabbed.scripts.OnDragStart(grabbed)
for _, y in ipairs({ 5000, -200 }) do
  mouse(50, 70)
  mouse(50, y)
  check(not Tab.dropLine:IsShown(), "far above or below the list there is no line")
end
grabbed.scripts.OnDragStop(grabbed)
check(names() == "Scan the auction house,Honor Marks,Toasted,Mail", "and nothing moves there either")
grabbed.scripts.OnDragStart(grabbed)
mouse(50, 300)
grabbed.scripts.OnDragStop(grabbed)
check(names() == "Honor Marks,Toasted,Mail,Scan the auction house", "below the last one: to the end")
App.Move(ah.id, 0)
App.Select(nil)
App.Move(mail.id, 0)
check(App.Selected() == ah, "the first one, open without a click, stays open")
App.Move(mail.id, 4)
App.Move(r.id, 4)
click(rowOf(r))
check(names() == "Scan the auction house,Toasted,Mail,Honor Marks", "back in the old order")

local count = #App.Reminders()
click(E.head.delete)
check(#App.Reminders() == count and E.head.delete.label:GetText() == "Sure?", "Delete asks")
pass(5)
check(E.head.delete.label:GetText() == "Delete", "and calms down")
click(E.head.delete)
E.head.name:SetFocus()
E.head.name:SetText("Half typed")
click(E.head.delete)
check(#App.Reminders() == count - 1 and not App.Get(r.id), "deleted on the second click")
for _, x in ipairs(App.Reminders()) do assert(x.name ~= "Half typed", "a half typed name went to another Reminder") end

for i = 1, 14 do App.Create({ name = "Filler " .. i, on = false }) end
Tab.Select(App.Reminders()[#App.Reminders()].id)
local seen
for _, b in ipairs(Tab.rows) do if b:IsVisible() and b.id == App.Selected().id then seen = true end end
check(seen, "a long list scrolls to the chosen one")
local last = App.Selected()
for _, b in ipairs(Tab.rows) do if b:IsVisible() and b.id == last.id then grabbed = b end end
grabbed.scripts.OnDragStart(grabbed)
for _ = 1, 100 do mouse(50, -10) end
check(Tab.rows[1].id == ah.id, "dragging at the top edge scrolls up")
grabbed.scripts.OnDragStop(grabbed)
check(App.Reminders()[1] == last, "to the very top of a long list")
App.Move(last.id, #App.Reminders())
for i = 1, 14 do App.Delete(App.Selected()) end

Tab.Show("settings")
click(labelled(page, "1 hour"))
click(labelled(page, "Top"))
click(labelled(page, "Midnight"))
local settings = App.db.settings
check(settings.later == 60 and settings.layer == "DIALOG" and settings.dayStart == "midnight", "the Settings")
check(OmnyDingDong_notes.strata == "DIALOG" and OmnyDingDong_toasts.strata == "DIALOG" and OmnyDingDong_banner.strata == "DIALOG", "the frames follow the layer")
check(OmnyDingDong_list.strata == "LOW", "the List stays behind windows, whatever the layer")
_, why = App.Why(ah)
check(why == "Done. Due again Thu 00:00.", "days from midnight: " .. why)
click(labelled(page, "Daily reset"))
click(labelled(page, "15 min"))

OmnyForeverMinimapButton.scripts.OnEnter(OmnyForeverMinimapButton)
check(table.concat(tooltip, "|"):find("Nothing to do here", 1, true), "the Minimap Button tooltip")

-- Reload, another character, /ding -----------------------------------------------------------------------

App.Undo(ah)
App.Answer(ah.id, "Away")
login(true)
ah = App.Reminders()[1]
check(#App.Reminders() == 3 and word(ah) == "Put away", "a reload keeps everything, also what was put away")
name, surname = "Pfeil", "Bonk"
login()
ah = App.Reminders()[1]
local mail2 = App.Reminders()[3]
check(word(ah) == "Due here", "a login announces again")
check(word(mail2) == "Due here" and mail2.name == "Mail", "per character: not done on the other one")
check(#App.Characters() == 2 and App.Characters()[1] == "Pfeil Bonk", "both characters to choose from, this one first")

chat = {}
SlashCmdList.OMNYDINGDONG("debug")
check(chatHas("scan events = 2") and chatHas("does not know = BANKFRAME_OPENED") and chatHas("counts as Wed"), "/ding debug")
SlashCmdList.OMNYDINGDONG("list")
check(chatHas("Mail: Due here now."), "/ding list")
DingDongDB.notes = { point = "CENTER", relPoint = "CENTER", x = 1, y = 2 }
SlashCmdList.OMNYDINGDONG("place")
check(DingDongDB.notes == nil and OmnyDingDong_notes.point[1] == "TOP", "/ding place")
SlashCmdList.OMNYDINGDONG("settings")
SlashCmdList.OMNYDINGDONG("nonsense")
check(chatHas("/ding settings"), "/ding help")
SlashCmdList.OMNYDINGDONG("")
while App.Selected() do App.Delete(App.Selected()) end
check(#App.Reminders() == 0 and def.status() ~= nil, "every Reminder deleted: the tab lives on")

-- Without Auctionator.
DingDongDB, _G.Auctionator = nil, nil
login()
check(#App.Reminders() == 0, "it runs without Auctionator")
App.Create({ name = "One" })

-- Profession cooldowns ----------------------------------------------------------------------------------

local HOUR = 3600
DingDongDB = nil
name, surname, combat = "Tobin", "Salt", false
items[15846] = 1
login()
check(DingDongDB.cooldowns["Tobin Salt"].saltshaker == nil, "right after the login a 0 is not believed")
cooling[15846] = { start = now - HOUR, duration = 71 * HOUR }
fireEvent("BAG_UPDATE_COOLDOWN")
pass(3)
local shaker = DingDongDB.cooldowns["Tobin Salt"].saltshaker
check(shaker.readyAt == cooling[15846].start + 71 * HOUR, "the Salt Shaker's real ready time")
elwynn()
OmnyForever.OpenHub("DingDong")
E, Tab = ns.Editor, ns.Tab
click(Tab.new)
choose(Tab.menu, "Profession cooldown ready")
local cd = App.Reminders()[1]
check(cd.timer == "any" and word(cd):find("^in 2 d 2[12] h$"), "the template counts down: " .. word(cd))
check(E.when.next:IsVisible() and E.when.next:GetText():find("^Next: Salt Shaker on Tobin Salt, in") and not E.when.count:IsVisible(), "the editor says what is next")
check(E.done.using:IsVisible() and not E.done.how:IsVisible(), "using it is what ticks it off")
check(not E.done.mark:IsVisible(), "no Mark done for a profession cooldown")
click(E.when.timer)
local texts = {}
for _, e in ipairs(E.menu.entries) do if e:IsVisible() then texts[#texts + 1] = e.text:GetText() end end
check(table.concat(texts, ", ") == "Any profession cooldown, Salt Shaker", "the menu lists what the characters have")
click(E.when.kind.buttons.own)
check(cd.timer == nil and E.when.count:IsVisible() and E.when.hours:GetText() == "72" and E.done.how:IsVisible(), "Own timer: the hours")
check(E.when.tail:GetText() == "hours after I click Done" and not E.when.which:IsVisible() and E.when.next:IsVisible(), "it says what starts it")
E.when.hours:SetFocus()
E.when.hours:SetText("48")
click(E.when.kind.buttons.profession)
check(cd.timer == "any" and cd.hours == 48 and E.when.which:IsVisible() and not E.when.count:IsVisible(), "back: the hours are kept")
click(E.when.timer)
choose(E.menu, "Salt Shaker")
check(cd.timer == "saltshaker" and E.head.sentence:GetText() == "When Salt Shaker is ready on any character, in: Open world.", "one cooldown only")
check(cd.name == "Salt Shaker ready" and cd.icon == "INV_Misc_Dust_01" and not E.ask:IsVisible(), "a default name and icon follow without a question")
E.head.name:SetFocus()
E.head.name:SetText("My cooldowns")
click(E.when.timer)
choose(E.menu, "Any profession cooldown")
check(cd.name == "My cooldowns" and cd.timer == "any" and E.ask:IsVisible(), "a name of one's own is asked about, the Timer counts already")
check(E.ask.now.name:GetText() == "My cooldowns" and E.ask.new.name:GetText() == "Profession cooldown ready"
  and E.ask.new.icon.icon.texture:find("Trade_Alchemy"), "with a look at both")
click(E.ask.no)
check(cd.name == "My cooldowns" and cd.icon == "INV_Misc_Dust_01" and not E.ask:IsVisible(), "Keep mine")
click(E.when.kind.buttons.own)
click(E.when.kind.buttons.own)
check(cd.timer == nil and cd.name == "My cooldowns" and cd.icon == "INV_Misc_Dust_01", "Own timer leaves name and icon alone")
click(E.when.kind.buttons.profession)
check(cd.timer == "any" and not E.ask:IsVisible(), "the cooldown of before is back, without asking again")
click(E.when.timer)
choose(E.menu, "Salt Shaker")
check(E.ask:IsVisible(), "asked again for another one")
click(Tab.rows[1])
check(not E.ask:IsVisible(), "a click elsewhere closes it")
click(E.when.timer)
choose(E.menu, "Salt Shaker")
click(E.ask.yes)
check(cd.name == "Salt Shaker ready" and E.head.name:GetText() == "Salt Shaker ready" and not E.ask:IsVisible(), "Change")
click(E.when.timer)
choose(E.menu, "Any profession cooldown")
click(Tab.new)
choose(Tab.menu, "Own timer")
local own = App.Selected()
check(own.every == "after" and own.timer == nil and own.hours == 24 and E.when.count:IsVisible() and word(own) == "Due here", "the template with an own timer")
click(E.when.kind.buttons.profession)
check(own.timer == "any" and own.name == "Profession cooldown ready" and not E.ask:IsVisible(), "a first cooldown brings its name")
App.Delete(own)
click(Tab.new)
choose(Tab.menu, "Empty the mailbox")
own = App.Selected()
click(E.when.every.buttons.after)
check(own.timer == nil and own.hours == 24 and E.when.tail:GetText() == "hours after it was done", "Cooldown starts on Own timer")
App.Delete(own)
App.Select(cd.id)
OmnyForeverHub:Hide()

-- Another character: the saved time counts there.
name, surname = "Maren", "Flask"
items[15846], cooling[15846] = nil, nil
known[17187], known[25146] = true, true
login()
elwynn()
cd = App.Reminders()[1]
check(word(cd):find("^in 2 d"), "the other character sees it run")
pass(15)
check(word(cd) == "Due here" and button("toasts").names[1]:GetText() == "Transmute: Maren Flask", "her own transmute is ready")
check(button("toasts"):GetHeight() == 46 + 13, "the Toast has room for the name")
chat = {}
cooling[17187] = { start = now, duration = 47 * HOUR }
cooling[25146] = cooling[17187]
fireEvent("SPELL_UPDATE_COOLDOWN")
pass(3)
check(word(cd):find("^in 1 d") and not frameShown("toasts") and #chat == 0, "transmuting is Done, without a word")
now = shaker.readyAt
pass(1)
check(button("toasts").names[1]:GetText() == "Transmute: Maren Flask" and button("toasts").names[2]:GetText() == "Salt Shaker: Tobin Salt",
  "Tobin's Salt Shaker is reminded of on Maren, next to her own")
pass(11)
check(word(cd) == "Put away" and button("list") and OmnyDingDong_list.strata == "LOW", "run out: on the List, behind windows by default as well")
check(button("list").title:GetText() == "Transmute: Maren Flask" and button("list", 2).title:GetText() == "Salt Shaker: Tobin Salt"
  and not button("list", 3) and OmnyDingDong_list.count:GetText() == "2", "the List has a row for each cooldown that is ready")
button("list", 2).scripts.OnEnter(button("list", 2))
check(tooltip[1] == cd.name and tooltip[2] == "Salt Shaker: Tobin Salt" and not table.concat(tooltip, "|"):find("Transmute", 1, true),
  "a row's tooltip names the Reminder and its own cooldown")
check(table.concat(tooltip, "|"):find("Right-click: later, for all of this Reminder.", 1, true), "and that a right-click is for all its rows")
check(table.concat(tooltip, "|"):find("Goes away when you use it", 1, true) and not button("list").box:IsShown(), "nothing to tick there")
do -- More cooldowns than the List has rows: no other Reminder is pushed off it.
  local ready, names = App.Ready, {}
  for i = 1, 10 do names[i] = "Transmute: Alt " .. i end
  App.Ready = function(r, max) return r.id == "many" and names or r.id == "two" and { "Salt Shaker: A", "Salt Shaker: B" } or {} end
  local function reminder(id) return { id = id, name = "The " .. id, text = "", every = "day", sound = "none" } end
  local function show(...)
    ns.Announce.Show({}, {}, nil, { ... }, DingDongDB.settings, {})
    local out, i = {}, 1
    while button("list", i) do out[i] = button("list", i).title:GetText(); i = i + 1 end
    return table.concat(out, ", "), #out
  end
  local text, n = show(reminder("many"), reminder("two"), reminder("mail"))
  check(n == 8 and text:find("Transmute: Alt 4, and 6 more, Salt Shaker: A, Salt Shaker: B, The mail", 1, true)
    and OmnyDingDong_list.count:GetText() == "13", "ten cooldowns leave room for the other Reminders, and the count is of all")
  text, n = show(reminder("many"), reminder("a"), reminder("b"), reminder("c"), reminder("d"), reminder("e"), reminder("f"), reminder("g"))
  check(n == 8 and text == "The many, The a, The b, The c, The d, The e, The f, The g", "with no room to spare it has one row, with its own name")
  App.Ready = ready
  fireEvent("ZONE_CHANGED")
  pass(1)
  check(button("list", 2) and not button("list", 3), "back to the real ones")
end
click(button("list"))
App.MarkDone(cd)
check(word(cd) == "Put away" and frameShown("list"), "a click does not make it Done")
OmnyForever.OpenHub("DingDong")
ns.Tab.Select(cd.id)
check(not ns.Editor.done.mark:IsVisible() and ns.Editor.done.using:GetText() == "Using the cooldown", "no Mark done while it is Due either")
OmnyForeverHub:Hide()
login()
elwynn()
check(word(cd) == "Due here" and button("toasts").hint:GetText():find("^Click: put away"), "the next login reminds again")
click(button("toasts"))
check(word(cd) == "Put away" and not frameShown("toasts"), "a click on the Toast puts it away")
fireEvent("MAIL_SHOW")

-- The global cooldown over the recipe's own call is no use of it.
do
  local entry = DingDongDB.cooldowns["Maren Flask"].transmute
  local saved = entry.readyAt
  now = saved + HOUR
  pass(61)
  local dings = #sounds
  for _ = 1, 3 do
    cooling[17187], recipeLeft[17187] = { start = now + 1, duration = 3 }, 1.2
    fireEvent("SPELL_UPDATE_COOLDOWN")
    pass(3)
  end
  cooling[17187], recipeLeft[17187] = nil, nil
  pass(3)
  check(entry.readyAt == saved and #sounds == dings, "casting something else announces nothing anew")
end

-- Settings: a character that is gone is forgotten.
OmnyForever.OpenHub("DingDong")
ns.Tab.Show("settings")
click(ns.Tab.forget)
choose(ns.Tab.menu, "Tobin Salt (Salt Shaker)")
check(DingDongDB.cooldowns["Tobin Salt"] == nil and #ns.Due.Cooldowns(cd, now, { cooldowns = DingDongDB.cooldowns }) == 1, "Forget cooldowns")
click(ns.Tab.forget)
choose(ns.Tab.menu, "Maren Flask (Transmute)")
pass(2)
check(DingDongDB.cooldowns["Maren Flask"].transmute, "the one being played has its own back at once")
ns.Tab.Show("reminders")
OmnyForeverHub:Hide()

-- In combat the times are secret: the saved one stands.
local before = DingDongDB.cooldowns["Maren Flask"].transmute.readyAt
cooling[17187], combat = SECRET, true
fireEvent("SPELL_UPDATE_COOLDOWN")
pass(70)
combat = false
pass(70)
check(DingDongDB.cooldowns["Maren Flask"].transmute.readyAt == before, "a secret time changes nothing")
SlashCmdList.OMNYDINGDONG("debug")
check(chatHas("cooldown Transmute: client has = true") and chatHas("left = nil") and chatHas("cooldown Mooncloth: client has = false"), "/ding debug says what the client says")

-- A recipe only its window knows, read by Blizzard's own call.
learned[18560], recipeLeft[18560] = true, 95 * HOUR
_G.C_Spell = nil
pass(61)
check(DingDongDB.cooldowns["Maren Flask"].mooncloth.readyAt > now + 94 * HOUR, "Mooncloth over the recipe's own call")
learned[18560] = nil
pass(61)
check(not DingDongDB.cooldowns["Maren Flask"].mooncloth.gone, "a closed window is not unlearning")
known[17187], known[25146] = nil, nil
pass(61)
check(DingDongDB.cooldowns["Maren Flask"].transmute.gone, "unlearned: gone")

-- A client without any of it.
DingDongDB = nil
for _, api in ipairs({ "C_Item", "C_Container", "C_SpellBook", "C_TradeSkillUI", "GetTime" }) do _G[api] = nil end
login()
pass(20)
cd = App.Create({ name = "Nobody", every = "after", timer = "any", show = "note" })
check(word(cd) == "None found" and next(DingDongDB.cooldowns["Tobin Salt"] or {}) == nil, "without the functions: none found, no error")
App.Preview(cd)
check(frameShown("notes") and button("notes").done.label:GetText() == "Put away", "its Preview shows, without Done")
