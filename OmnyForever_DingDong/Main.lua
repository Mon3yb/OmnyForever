-- DingDong: wiring. DingDongDB, a look at the world once a second, what the
-- player does (a scan, the mailbox...), the Announcements, /ding.
local _, ns = ...

local Due, Book, Text, Game, Announce, Cooldowns = ns.Due, ns.Book, ns.Text, ns.Game, ns.Announce, ns.Cooldowns

local App = {}
ns.App = App

App.Print = OmnyForever.Printer("DingDong", "4fa3ff")

local db
local opt = { reset = 0, tz = 0, later = 900, holdCombat = true } -- see Core/Due.lua
local world                 -- as last read; kept during a loading screen
local character = "?"
local selected              -- the id of the Reminder in the editor
local announced = {}        -- [id] = the Announcement it shows as now
local previews = {}         -- [id] = true: shown whatever the world says
local dueHere = 0
local scanEvents, lastScan, missingEvents = 0, nil, {}

-- For the tab ------------------------------------------------------------------------------

function App.Reminders() return db and db.reminders or {} end
function App.Get(id) return db and (Book.Get(db, id)) end
function App.Selected() return App.Get(selected) or App.Reminders()[1] end
function App.Select(id) selected = id end
function App.Characters()
  -- This character first, then the others.
  local list = { character }
  for _, name in ipairs(db.characters) do if name ~= character then list[#list + 1] = name end end
  return list
end
function App.Templates() return Book.Templates(Game.Cities()) end
function App.Progress(r) return Book.Progress(db, r, character, Game.Now()) end

-- Text.Why for the Reminder as things are now.
function App.Why(r)
  if not world then return "...", "", "wait" end
  return Text.Why(r, App.Progress(r), world, Game.Now(), opt, Game.Clock)
end

-- For a Reminder on a profession cooldown: the names of what is ready (at most
-- `max` lines), the editor's line, and the Timers to choose from.
function App.Ready(r, max) return Text.Ready(r, Game.Now(), opt, max) end
function App.Next(r) return Text.Next(r, Game.Now(), opt) end
function App.Timers(r)
  local list, chosen = { Cooldowns.ANY }, r.timer
  for _, key in ipairs(Cooldowns.Found(db.cooldowns)) do
    list[#list + 1] = key
    if key == chosen then chosen = nil end
  end
  if chosen and chosen ~= Cooldowns.ANY then list[#list + 1] = chosen end -- nobody has it now
  return list
end

function App.CooldownCharacters() return Cooldowns.Characters(db.cooldowns) end

-- The client's profession cooldowns: looked at soon after an event, else once a
-- minute, never in combat (the times are secret then). Until SETTLE seconds
-- after a loading screen it may say 0 or "not there" (Cooldowns.Learn).
local SETTLE, LOOK, SOON = 15, 60, 2
local age, look = 0, 0
local function readCooldowns() -- once a second
  local before = age
  age, look = age + 1, look - 1
  if before < SETTLE and age >= SETTLE then look = 0 end
  if look > 0 or world and world.combat then return end
  look = LOOK
  for _, def in ipairs(Cooldowns.LIST) do
    Cooldowns.Learn(db.cooldowns, character, def.key, Game.ReadCooldown(def), Game.Now(), age >= SETTLE)
  end
end

function App.ForgetCooldowns(who)
  Cooldowns.Forget(db.cooldowns, who)
  look = 0 -- the one being played has its own again at once
  App.Edited()
end

-- What is shown ------------------------------------------------------------------------------

-- The day's start and the time zone, anew: they can change while playing.
local function readClock()
  opt.tz = Game.TimeZone()
  local midnight = -opt.tz % 86400
  opt.reset = db.settings.dayStart == "reset" and (Game.ResetOffset() or opt.lastReset) or midnight
  if db.settings.dayStart == "reset" then opt.lastReset = opt.reset end
  opt.later, opt.holdCombat = db.settings.later * 60, db.settings.holdCombat
end

local function update()
  if not db then return end
  world = Game.World() or world
  if not world then return end
  local now = Game.Now()
  local notes, toasts, banner, list, count = {}, {}, nil, {}, 0
  for _, r in ipairs(db.reminders) do
    local s = App.Progress(r)
    Due.Settle(r, s, world, now, opt)
    local state = Due.Read(r, s, world, now, opt)
    if state == "announce" or state == "list" or state == "later" or state == "combat" then count = count + 1 end
    -- A Reminder that shows anyway needs no Preview: its answers count.
    if state == "announce" then previews[r.id] = nil
    elseif previews[r.id] then state = "announce" end
    local show = state == "announce" and r.show or nil
    if show == "banner" and banner then show = nil end -- waits for the one before it
    if show == "note" then notes[#notes + 1] = r
    elseif show == "toast" then toasts[#toasts + 1] = r
    elseif show == "banner" then banner = r
    elseif state == "list" and db.settings.list or show == "list" then list[#list + 1] = r end
    if show and announced[r.id] == nil then Game.Sound(r.sound) end
    announced[r.id] = show
  end
  Announce.Show(notes, toasts, banner, list, db.settings, previews)
  ns.Tab.RefreshState()
  if count ~= dueHere then
    dueHere = count
    OmnyForever.RefreshHubContext()
  end
end

-- After any change in the tab.
function App.Edited()
  update()
  ns.Tab.Refresh()
end

-- What the player answers ------------------------------------------------------------------

-- what: "Done", "Later" or "Away". A preview only goes away. A profession
-- cooldown is Done by using it alone, so there a click only puts it away.
function App.Answer(id, what)
  local r = App.Get(id)
  if not r then return end
  if what == "Done" and Due.OnTimer(r) then what = "Away" end
  if previews[id] then previews[id] = nil
  else Due[what](App.Progress(r), Game.Now(), opt) end
  App.Edited()
end

-- "Mark done" in the editor counts, whatever a Preview shows.
function App.MarkDone(r)
  previews[r.id] = nil
  App.Answer(r.id, "Done")
end

function App.Undo(r)
  Due.Undo(App.Progress(r))
  App.Edited()
end

function App.Preview(r)
  if not r then return end
  previews[r.id], announced[r.id] = true, nil
  update()
end

-- The player did something ("ahscan", "mail"...): every Reminder that waits
-- for it and is Due is done, wherever the player is.
local function happened(kind)
  if not db then return end
  local now = Game.Now()
  for _, r in ipairs(db.reminders) do
    -- A scan needs an open auction house, so it covers "opened" as well.
    local fits = r.done == kind or kind == "ahscan" and r.done == "ahopen"
    if fits then previews[r.id] = nil end -- a Preview of it has shown enough
    if r.on and fits and not Due.OnTimer(r) and Due.IsDue(r, App.Progress(r), now, opt) then
      -- "Every visit" only counts during the visit.
      if r.every ~= "visit" or world and not Due.Failing(r, world, now, opt) then
        Due.Done(App.Progress(r), now)
        App.Print("done: " .. r.name)
      end
    end
  end
  App.Edited()
end

-- What the editor changes ---------------------------------------------------------------------

function App.Set(r, field, value) return Book.Set(db, r, field, value, Game.Now()) end
function App.ToggleDay(r, day) Book.ToggleDay(db, r, day, Game.Now()) end

function App.Create(template)
  local r = Book.New(db, template)
  update()
  return r
end

-- Its copy (Book.Duplicate), or nil.
function App.Duplicate(id)
  local r = Book.Duplicate(db, id)
  update()
  return r
end

-- Moves it in the list (Book.Move); the editor keeps its Reminder.
function App.Move(id, gap)
  local chosen = App.Selected()
  selected = chosen and chosen.id
  if Book.Move(db, id, gap) then update() end
  ns.Tab.Refresh()
end

-- The Reminder in the editor stays there, unless it is the deleted one.
function App.Delete(r)
  if not r then return end
  local chosen = App.Selected()
  previews[r.id], announced[r.id] = nil, nil
  local next = Book.Delete(db, r.id)
  if chosen ~= r then next = chosen end
  ns.Tab.Select(next and next.id)
  update()
end

function App.SetSetting(key, value)
  Book.SetSetting(db, key, value)
  readClock()
  App.Edited()
end

-- The Module ------------------------------------------------------------------------------------

OmnyForever.RegisterModule({
  key = "DingDong", name = "DingDong", group = "Character", accent = ns.Style.COLOR.accent,
  tab = ns.Tab.Build, tooltip = ns.Tab.Tooltip,
  status = function()
    if dueHere == 0 then return "Nothing to do here", ns.Style.COLOR.dim end
    return dueHere .. " to do here", ns.Style.COLOR.text
  end,
})

local frame = CreateFrame("Frame")
frame:RegisterEvent("PLAYER_LOGIN")
frame:RegisterEvent("PLAYER_ENTERING_WORLD")

local function login()
  character = Game.Character()
  DingDongDB = Book.Open(DingDongDB)
  db = DingDongDB
  App.db = db
  Book.Meet(db, character)
  opt.cooldowns, opt.character = db.cooldowns, character
  readClock()
  missingEvents = Game.Watch(frame)
  scanEvents = Game.OnScan(function(event)
    lastScan = tostring(event) .. " " .. Game.Clock(Game.Now())
    happened("ahscan")
  end)
end

frame:SetScript("OnEvent", function(_, event, isLogin)
  if event == "PLAYER_LOGIN" then login()
  elseif Game.COOLDOWN_EVENTS[event] then look = math.min(look, SOON)
  elseif event == "PLAYER_ENTERING_WORLD" then
    age, look = 0, 0
    -- After a login, not a reload or a loading screen: what was put away shows again.
    if isLogin == true and db then
      for _, r in ipairs(db.reminders) do Due.Login(App.Progress(r)) end
    end
  else happened(Game.EVENTS[event]) end
end)

-- Once a second is enough for zone, group, combat and time, without an event
-- for each; the first look comes 3 s after the login.
local wait, minute = 3, 60
frame:SetScript("OnUpdate", function(_, elapsed)
  wait, minute = wait - elapsed, minute - elapsed
  if wait > 0 or not db then return end
  readCooldowns()
  wait = 1
  if minute <= 0 then
    minute = 60
    readClock()
  end
  update()
end)

-- /ding -------------------------------------------------------------------------------------------

local function debugLines(print)
  if not (db and world) then return print("  not started yet") end
  local where, now = world.where, Game.Now()
  local today = Due.DayOf(now, opt)
  print("  zone = " .. tostring(where.zoneText) .. " / " .. tostring(where.subZoneText) .. ", map = " .. tostring(where.mapID)
    .. ", instance = " .. tostring(where.instanceType) .. " " .. tostring(where.instanceID))
  print("  character = " .. character .. ", group = " .. world.group .. ", combat = " .. tostring(world.combat))
  print("  day starts at " .. db.settings.dayStart .. ", seconds to the daily reset = " .. tostring(Game.SecondsToReset())
    .. ", this day began " .. Game.Clock(Due.StartOf(today, opt)) .. " and counts as " .. Text.DAYS[Due.Weekday(today, opt)])
  print("  Auctionator scan events = " .. scanEvents .. " (0: a scan ticks nothing off), last scan = " .. tostring(lastScan))
  print("  events the client does not know = " .. (#missingEvents > 0 and table.concat(missingEvents, ", ") or "none"))
  for _, def in ipairs(Cooldowns.LIST) do
    local said, e = Game.ReadCooldown(def) or {}, (db.cooldowns[character] or {})[def.key]
    print("  cooldown " .. def.name .. ": client has = " .. tostring(said.has) .. ", sure = " .. tostring(said.sure)
      .. ", left = " .. tostring(said.left) .. " of " .. tostring(said.duration)
      .. "; saved = " .. (e and Game.Clock(e.readyAt) .. (e.gone and " (gone)" or "") or "nothing"))
  end
  for _, r in ipairs(db.reminders) do
    local word, why = App.Why(r)
    print("  #" .. r.id .. " " .. r.name .. " [" .. r.show .. ", " .. r.done .. ", " .. r.scope .. "]: " .. word .. ". " .. why)
    print("     " .. Text.Sentence(r))
  end
end

local HELP = "/ding - open the DingDong tab, /ding settings, /ding list - every Reminder and why it shows or not, "
  .. "/ding place - Notes, Toasts, Banner and list back to their places, /ding debug - what the client says"

SLASH_OMNYDINGDONG1 = "/ding"
SLASH_OMNYDINGDONG2 = "/dingdong"
SlashCmdList.OMNYDINGDONG = function(msg)
  local cmd = (msg or ""):lower():match("^%s*(%S*)")
  if cmd == "" or cmd == "settings" then
    OmnyForever.OpenHub("DingDong")
    if cmd == "settings" then ns.Tab.Show("settings") end
  elseif not db then App.Print("not started yet.")
  elseif cmd == "list" then
    if #db.reminders == 0 then App.Print("no Reminders yet.") end
    for _, r in ipairs(db.reminders) do
      local _, why = App.Why(r)
      App.Print(r.name .. ": " .. why)
    end
  elseif cmd == "place" then
    Announce.ResetPlaces()
    App.Print("everything is back in its place.")
  elseif cmd == "debug" then OmnyForever.Debug("DingDong", "OmnyForever_DingDong", App.Print, debugLines)
  else App.Print(HELP) end
end
