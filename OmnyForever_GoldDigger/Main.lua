-- GoldDigger: wiring. GoldDiggerDB, the loot events (money and items, each
-- item with its Item Value from the vendor and the auction house price), the
-- Session and its window, the Ledger, /gd.
local _, ns = ...

local App = {}
ns.App = App

App.Print = OmnyForever.Printer("GoldDigger", "b8e04a")

-- A Loaded Module of Omny Forever with its Module Tab (UI/Tab.lua). No
-- Minimap Button tooltip section.
OmnyForever.RegisterModule({
  status = function()
    local s = App.Session()
    if not s then return "No session running" end
    -- As the page's card and the Session window: grey paused, orange Away (the clock stands too).
    if s.state == "paused" then return "Session paused", ns.Style.COLOR.dim end
    if type(s.awayAt) == "number" then return "Session away", ns.Style.COLOR.away end
    return "Session running", ns.Style.COLOR.accent
  end,
  action = function()
    if not App.Session() then return { label = "Start session", onClick = App.Start } end
  end,
  key = "GoldDigger", name = "GoldDigger", accent = ns.Style.COLOR.accent, tab = ns.Tab.Build,
})

-- Session -----------------------------------------------------------------------

-- Set at login (open, below): the Sessions kept in GoldDiggerDB and the player's character
-- (a Session belongs to one character; "?" when the client gives no name).
local sessions, character
local exceptions -- set at login too: the Item Exceptions (Core/Exceptions.lua)

local function refresh()
  ns.SessionWindow.Refresh()
  ns.Tab.Refresh()
  OmnyForever.RefreshHubContext()
end

local function summary(s)
  local now = ns.Game.Now()
  return string.format("%s, Haul %s, Rate %s / h", ns.Format.Duration(ns.Session.RunningTime(s, now)),
    ns.Format.Money(ns.Session.Haul(s)), ns.Format.Money(ns.Session.Rate(s, now)))
end

-- The character's Session (running or paused), nil when it has none.
function App.Session()
  return sessions and sessions:Current(character)
end

-- The stopped Sessions of the account, oldest first.
function App.Saved()
  return sessions and sessions:Saved() or {}
end

-- Farms (Core/Farm.lua) -------------------------------------------------------------

-- A single item worth this much gold counts as luck: it stays in the Haul,
-- the usual Rate of a Farm leaves it out (GoldDiggerDB.luck).
function App.Luck()
  local g = type(GoldDiggerDB) == "table" and GoldDiggerDB.luck
  if type(g) == "number" and g >= ns.Farm.LUCK_MIN and g <= ns.Farm.LUCK_MAX then return math.floor(g) end
  return ns.Farm.LUCK
end

-- The saved Sessions read as Farms; read anew after savedChanged().
local book
local function savedChanged() book = nil end

function App.Book()
  book = book or ns.Farm.Book(App.Saved(), App.Luck() * 10000)
  return book
end

-- What the saved Session `s` farmed (Farm.Book's reading).
function App.Reading(s)
  return App.Book().of[s]
end

-- The tab's - and + (`direction` -1, 1).
function App.StepLuck(direction)
  if type(GoldDiggerDB) ~= "table" then return end
  GoldDiggerDB.luck = ns.Farm.StepLuck(App.Luck(), direction)
  savedChanged()
  refresh()
end

-- The player says what the saved Session `s` farmed (Farm.Fix).
function App.FixFarm(s, name, group)
  ns.Farm.Fix(s, name, group)
  savedChanged()
  refresh()
end

-- The same in the order the tab's headers chose (Sessions:Sorted), and that
-- order: what they are sorted by ("date", "haul", "rate", "time", "farm") and whether reversed.
function App.Sorted()
  return sessions and sessions:Sorted(function(s) return App.Reading(s).name end) or {}
end

function App.Sort()
  if sessions then return sessions:Sort() end
  return "date", false
end

-- A click on the tab's header `by`: sorts by it, or turns the order round.
function App.SortBy(by)
  if not sessions then return end
  sessions:SortBy(by)
  ns.Tab.Refresh()
end

-- How the items of a Session are sorted ("value" or "rarity"), and the
-- tab's button that changes it.
function App.ItemSort() return sessions and sessions:ItemSort() or "value" end

function App.SwitchItemSort()
  if not sessions then return end
  sessions:SwitchItemSort()
  ns.Tab.Refresh()
end

-- How the items of the Stock are sorted: "value" (at first; the ignored ones
-- by name) or "rarity" (GoldDiggerDB.stockSort), and the button that changes it.
function App.StockSort()
  return type(GoldDiggerDB) == "table" and GoldDiggerDB.stockSort == "rarity" and "rarity" or "value"
end

function App.SwitchStockSort()
  if type(GoldDiggerDB) ~= "table" then return end
  GoldDiggerDB.stockSort = App.StockSort() == "value" and "rarity" or "value"
  ns.Tab.Refresh()
end

-- The saved Sessions, the one stopped last first, and that one alone.
function App.NewestFirst()
  return sessions and sessions:Newest() or {}
end

function App.Newest()
  local saved = App.Saved()
  return saved[#saved]
end

-- The Hauls of the saved Sessions added up (copper).
function App.TotalHaul()
  return sessions and sessions:TotalHaul() or 0
end

-- Deletes the saved Session `session` (one of App.Sorted), for good.
function App.Delete(session)
  if sessions and sessions:Delete(session) then savedChanged(); refresh() end
end

-- Reads whether the character is Away into the Session (defined below).
local syncAway

function App.Start()
  if not sessions then return end
  local zone = ns.Game.Zone()
  if not sessions:Start(character, zone, ns.Game.Now(), ns.Game.Place()) then
    App.Print("A Session already exists. /gd stop ends it.")
    return
  end
  App.Print("Session started" .. (zone and (" in " .. zone) or "") .. ".")
  syncAway() -- already flagged AFK: the clock stands from now on
  refresh()
end

-- Auto-start (off unless turned on; per account): with no Session, the
-- player's first loot (GoldDiggerDB.auto) or entering a dungeon
-- (GoldDiggerDB.autoDungeon) starts one by itself, and a Session it started
-- stops and is saved after GoldDiggerDB.autoIdle minutes without loot, its
-- time ending at the last loot. With autoDungeon on it does not stop during
-- a dungeon visit (Core/Visit.lua) and ends at the exit at the earliest.
-- Manually started Sessions never stop by themselves.
App.AUTO_IDLE = 10 -- minutes, when GoldDiggerDB.autoIdle is unset
App.AUTO_IDLE_MIN, App.AUTO_IDLE_MAX = 1, 120

function App.Auto()
  return type(GoldDiggerDB) == "table" and GoldDiggerDB.auto == true
end

function App.AutoDungeon()
  return type(GoldDiggerDB) == "table" and GoldDiggerDB.autoDungeon == true
end

-- The dungeon the character visits, and the Dungeon Reset (below).
local visit, reset = ns.Visit.New(), ns.DungeonReset.New({})

-- Minutes without loot until an Auto-start Session stops.
function App.AutoIdle()
  local m = type(GoldDiggerDB) == "table" and GoldDiggerDB.autoIdle
  if type(m) == "number" and m >= App.AUTO_IDLE_MIN and m <= App.AUTO_IDLE_MAX then return math.floor(m) end
  return App.AUTO_IDLE
end

local function autoText()
  local loot, dungeon = App.Auto(), App.AutoDungeon()
  if not (loot or dungeon) then return "Auto-start off: start Sessions by hand." end
  local what = loot and dungeon and "your first loot or entering a dungeon" or loot and "your first loot" or "entering a dungeon"
  return string.format("Auto-start on: %s starts a Session, which stops after %d min without loot%s.", what, App.AutoIdle(),
    dungeon and ", but never in a dungeon" or "")
end

-- Auto-stop's minutes (`minutes` within its range).
local function setAutoIdle(minutes)
  if type(GoldDiggerDB) ~= "table" then return end
  GoldDiggerDB.autoIdle = math.floor(minutes)
  refresh()
end

-- The tab's - and + (`direction` -1, 1).
function App.StepAutoIdle(direction)
  setAutoIdle(ns.Visit.StepIdle(App.AutoIdle(), direction))
end

-- Turns Auto-start at the first loot on or off (nil: switches it); says so in chat.
function App.SetAuto(on)
  if type(GoldDiggerDB) ~= "table" then return false end
  if on == nil then on = not App.Auto() end
  GoldDiggerDB.auto = on == true
  App.Print(autoText())
  refresh()
  return GoldDiggerDB.auto
end

-- When the player last did something (Game.ACTIVITY_EVENTS, loot): the
-- idle time from then until an AFK flag is taken back.
local lastActivity
local function active() lastActivity = ns.Game.Now() end

-- With Auto-start on and no Session: starts one for the loot that just came.
-- The loot window opened while no Session ran ({ at, sources, group }):
-- Auto-start counts its Sources once it starts the Session.
local uncounted

-- `from`: the Source the loot will be credited to (Source.PeekItem /
-- PeekMoney); a container opened from the bags (a pouch at the mailbox)
-- starts no Session, nor does loot in a dungeon whose Session the player
-- stopped (with Auto-start on dungeon entry on).
local function autoStart(from)
  if not (App.Auto() and sessions) or sessions:Current(character) then return end
  if App.AutoDungeon() and visit:Declined() then return end
  if type(from) == "table" and from.kind == "container" then return end
  local zone, now = ns.Game.Zone(), ns.Game.Now()
  if sessions:Start(character, zone, now, ns.Game.Place(), true) then
    App.Print("Session started automatically" .. (zone and (" in " .. zone) or "") .. ".")
    if uncounted and now - uncounted.at <= ns.Source.MAX_OPEN then
      for _, src in pairs(uncounted.sources) do
        sessions:Credit(character, ns.Source.Key(src), uncounted.group, { looted = 1 })
      end
    end
    uncounted = nil
    syncAway()
  end
end

-- Stops an Auto-start Session that has had no loot for too long. Not while
-- a Dungeon Reset is about to happen: that needs the Session (its time ends
-- at the same moment, however late it is stopped).
local function autoStop()
  if not ((App.Auto() or App.AutoDungeon()) and sessions) or reset:Timed() then return end
  local s = App.Session()
  local at = s and ns.Session.AutoStopAt(s, ns.Game.Now(), App.AutoIdle() * 60)
  if not at then return end
  local _, kept = sessions:StopAuto(character)
  savedChanged()
  if kept then
    App.Print(string.format("Session stopped after %d min without loot and saved: %s.", App.AutoIdle(), summary(s)))
  elseif not ns.Session.HasLoot(s) then
    App.Print(string.format("Session stopped after %d min without loot and dropped: nothing looted.", App.AutoIdle()))
  else
    App.Print(string.format("Session stopped after %d min without loot and dropped: less than %d s up to its last loot.",
      App.AutoIdle(), ns.Session.AUTO_MIN_TIME))
  end
  refresh()
end

function App.Pause()
  if not App.Session() then App.Print("No Session. /gd start begins one."); return end
  App.Print(sessions:Pause(character, ns.Game.Now()) and "Session paused." or "The Session is already paused.")
  refresh()
end

function App.Resume()
  if not App.Session() then App.Print("No Session. /gd start begins one."); return end
  local resumed = sessions:Resume(character, ns.Game.Now())
  App.Print(resumed and "Session resumed." or "The Session is already running.")
  if resumed then syncAway() end
  refresh()
end

-- The window's Pause / Resume button.
function App.TogglePause()
  local s = App.Session()
  if s and s.state == "paused" then App.Resume() else App.Pause() end
end

function App.Stop()
  local s = sessions and sessions:Stop(character, ns.Game.Now())
  if not s then App.Print("No Session. /gd start begins one."); return end
  savedChanged()
  visit:Decline() -- stopped in a dungeon: no new one during this visit
  App.Print("Session stopped and saved: " .. summary(s) .. ".")
  refresh()
end

-- Whether the Session window is the compact bar (D3) instead of the normal
-- window; kept per account in GoldDiggerDB.compact (anything but true is normal).
function App.Compact()
  return type(GoldDiggerDB) == "table" and GoldDiggerDB.compact == true
end

-- Switches the Session window between normal and compact (a right-click on
-- its title bar or bar, /gd compact); returns whether it is compact now.
function App.ToggleCompact()
  if type(GoldDiggerDB) ~= "table" then return false end
  GoldDiggerDB.compact = not App.Compact()
  ns.SessionWindow.Refresh()
  ns.Tab.Refresh()
  return GoldDiggerDB.compact
end

-- /gd compact: the same, said in chat (the window may not be shown).
local function toggleCompact()
  App.Print(App.ToggleCompact() and "Session window: compact (right-click it for the normal window)."
    or "Session window: normal (right-click its title bar for the compact bar).")
end

-- Dungeon Reset -------------------------------------------------------------------

-- With the switch "Auto reset instance" on, a dungeon the character leaves
-- alive during a running Session is reset after a countdown
-- (Core/DungeonReset.lua); switch and strip are in the Session window. Kept
-- per account in GoldDiggerDB: `autoReset` (the choice for playing alone),
-- `autoResetGroup` (the character whose group it is on for, across a
-- /reload), `autoResetDelay` (seconds).
local lastAnswer -- for /gd debug: the game's last answer to a reset

local function resetWorld()
  local kind, name = ns.Game.Instance()
  local s = App.Session()
  return { kind = kind, name = name, ghost = ns.Game.IsGhost(), may = ns.Game.MayReset(),
    grouped = ns.Game.InGroup(), session = s and s.state or false }
end

local function openReset()
  reset = ns.DungeonReset.New({ solo = GoldDiggerDB.autoReset, delay = GoldDiggerDB.autoResetDelay,
    group = GoldDiggerDB.autoResetGroup == character })
end

-- Not before the login (openReset): an event that early would write the
-- defaults over what is kept.
local function keepReset()
  if not sessions or type(GoldDiggerDB) ~= "table" then return end
  GoldDiggerDB.autoReset, GoldDiggerDB.autoResetDelay = reset.solo, reset.delay
  GoldDiggerDB.autoResetGroup = reset.group and character or nil
end

-- The switch as the window shows it: whether it is on; nil outside a
-- dungeon and for a member of someone else's group (no switch).
function App.AutoReset()
  if not reset:Inside() then return nil end
  local world = resetWorld()
  if not world.may then return nil end
  return reset:On(world)
end

function App.SetAutoReset(on)
  reset:Switch(resetWorld(), on)
  keepReset()
  refresh()
end

-- The choice for playing alone, wherever the character is (the tab's Settings).
function App.ResetAlone()
  return reset.solo
end

function App.SetResetAlone(on)
  reset:Switch({ grouped = false }, on)
  keepReset()
  refresh()
end

-- The countdown in seconds; the tab's - and + (`direction` -1, 1).
function App.ResetDelay()
  return reset.delay
end

local function setResetDelay(seconds)
  reset:SetDelay(seconds)
  keepReset()
  refresh()
end

function App.StepResetDelay(direction)
  setResetDelay(ns.DungeonReset.Step(reset.delay, direction))
end

-- What the window's strip shows (DungeonReset's View), nil when nothing.
function App.ResetView()
  return reset:View(ns.Game.Now())
end

-- The strip's buttons.
function App.ResetDungeon()
  if reset:Click(resetWorld(), ns.Game.Now()) then ns.Game.ResetInstances() end
  ns.SessionWindow.Refresh()
end

function App.KeepDungeon()
  reset:Keep()
  ns.SessionWindow.Refresh()
end

-- The window's row of LockedOut's count (Slots.Row), from the Session's
-- first dungeon on (kept as its `dungeon`), outside too: there the player
-- decides whether to walk in again. Nil before that and without LockedOut.
function App.LimitView()
  local s = App.Session()
  if not s then return nil end
  if reset:Inside() then s.dungeon = true end
  if not s.dungeon then return nil end
  return ns.Slots.Row(ns.Slots.Status())
end

-- After a loading screen, and at a new zone should the client know the place
-- only then: into a dungeon or out of it.
local function lookAtDungeon()
  reset:Look(resetWorld(), ns.Game.Now())
  keepReset()
  ns.SessionWindow.Refresh()
end

-- The group changed: one that was left takes its choice with it.
local function groupChanged()
  reset:Sync(resetWorld())
  keepReset()
  ns.SessionWindow.Refresh()
end

-- Twice a second while there is something to do: the countdown, the
-- outcomes, waiting to be alive again.
local RESET_TICK = 0.5
local sinceReset = 0
local function tickReset(elapsed)
  if not reset:Active() then sinceReset = 0; return end
  sinceReset = sinceReset + elapsed
  if sinceReset < RESET_TICK then return end
  sinceReset = 0
  if reset:Tick(resetWorld(), ns.Game.Now()) then ns.Game.ResetInstances() end
  ns.SessionWindow.Refresh()
end

-- A message of the game: maybe its answer to a reset.
local function resetMessage(...)
  if not reset.strip then return end
  local message = ns.Game.MessageText(...)
  local kind, name = ns.DungeonReset.Read(message, ns.Game.ResetTexts())
  if not kind then return end
  lastAnswer = message
  reset:Answer(kind, name, ns.Game.Now())
  ns.SessionWindow.Refresh()
end

-- Auto-start on dungeon entry ------------------------------------------------------

-- With the switch on, during a visit: starts the Session that is missing
-- and holds an Auto-start Session (Session.Hold).
local function keepVisit(world)
  if not (sessions and App.AutoDungeon() and visit:Holds()) then return end
  local now = ns.Game.Now()
  if visit:Starts(world) then
    local zone = world.name or ns.Game.Zone()
    if sessions:Start(character, zone, now, ns.Game.Place(), true) then
      uncounted = nil
      App.Print("Session started automatically on entering " .. (zone or "a dungeon") .. ".")
      syncAway()
      refresh()
    end
  end
  sessions:Hold(character, now)
end

-- After a loading screen (`reloaded`: a /reload's) and at a new zone. Before
-- lookAtDungeon, so that the Dungeon Reset sees the Session.
local function enterVisit(reloaded)
  local world = resetWorld()
  visit:Enter(world, reloaded)
  keepVisit(world)
end

-- Every AUTO_CHECK seconds, before autoStop.
local function tickVisit()
  if not visit:Holds() then return end
  local world = resetWorld()
  visit:Tick(world)
  keepVisit(world)
end

-- Turns Auto-start on dungeon entry on or off (nil: switches it); says so
-- in chat. On in a dungeon: it starts the Session there, too.
function App.SetAutoDungeon(on)
  if type(GoldDiggerDB) ~= "table" then return false end
  if on == nil then on = not App.AutoDungeon() end
  GoldDiggerDB.autoDungeon = on == true
  App.Print(autoText())
  if on then
    visit:Want()
    keepVisit(resetWorld())
  end
  refresh()
  return GoldDiggerDB.autoDungeon
end

-- Whether the Auto-start Session the character left by a logout or a
-- disconnect goes on: back in a dungeon before Auto-stop's minutes are over.
local function backInDungeon()
  local s = App.Session()
  return App.AutoDungeon() and s ~= nil and s.auto == true and s.state == "running" and type(s.leftAt) == "number"
    and ns.Game.Now() - s.leftAt <= App.AutoIdle() * 60 and resetWorld().kind == "party"
end

-- What the character's Session farms now (Farm.Live); nil without one.
function App.LiveReading()
  local s = App.Session()
  if not s then return nil end
  local world = resetWorld()
  return ns.Farm.Live(s, ns.Game.Now(), App.Luck() * 10000, App.Book(), world.kind == "party", world.grouped)
end

-- Ledger ------------------------------------------------------------------------

-- Set at login (open, below): the Ledger kept in GoldDiggerDB.ledger, and
-- the worth of the Hoard per day in the same form in GoldDiggerDB.hoard.
local ledger, hoardLedger
local SETTLE = 3 -- seconds after entering the world until the gold is read once more

-- Today as the Ledger's day number, nil when the client gives no date.
local function today()
  local year, month, day = ns.Game.Today()
  return year and ns.Ledger.Day(year, month, day)
end

-- What the client says now: the character's name, the day and its gold
-- (`copper`; nil and `why` when it cannot be read).
local function readGold()
  local copper, why = ns.Game.Gold()
  return { name = ns.Game.Character(), day = today(), copper = copper, why = why }
end

-- Notes the character's gold of today in the Ledger. Nothing is stored when
-- the gold is secret or the client names no character or no date. `unsure`:
-- right after entering the world the client may not know the gold yet and
-- say 0; such a 0 is not believed (the read after SETTLE is).
local function recordGold(unsure)
  if not ledger then return end
  local g = readGold()
  if not (g.name and g.day and g.copper) or (unsure and g.copper == 0) then return end
  if ledger:Record(g.name, g.day, g.copper) then ns.Tab.Refresh() end
end

-- The day a time (seconds since 1970) is on, nil when the client cannot say.
function App.DayOf(t)
  local at = ns.Game.DateParts(t)
  return at and ns.Ledger.Day(at.year, at.month, at.day)
end

-- What the account owned on each day up to today (Wealth.Days), with what
-- its saved and its running or paused Sessions farmed; none before login.
function App.Days()
  if not ledger then return {} end
  local all = sessions:All()
  return ns.Wealth.Days(ledger, hoardLedger, all, today(), App.DayOf)
end

-- The logged-in character, under the name the Ledger keeps it as (nil when
-- the client gives none).
function App.Character()
  return (ns.Game.Character())
end

-- Events ------------------------------------------------------------------------

-- What arrived since load, for /gd debug: per event its count, its last
-- arguments and whether any of them was secret; the last money message and
-- the last item message of the player's own and what each was read as.
local seen = {}
local lastMoney, lastItem

local function note(event, ...)
  local parts, secret = {}, false
  for i = 1, select("#", ...) do
    local v = select(i, ...)
    if ns.Game.IsSecret(v) then parts[i], secret = "<secret>", true else parts[i] = tostring(v) end
  end
  local s = seen[event] or { count = 0 }
  s.count, s.args, s.secret = s.count + 1, table.concat(parts, ", "), secret
  seen[event] = s
end

-- The Name Book (Core/Names.lua, GoldDiggerDB.names): set at login. It
-- learns the NPCs the player targets, mouses over or loots with them
-- targeted, and asks the client for those looted without a name.
local nameBook
local ASK_EVERY = 0.5 -- seconds between two questions
local sinceAsk, namesCame = 0, false

local function learnName(id, name)
  if nameBook then nameBook:Learn(id, name) end
end

-- The NPC of the Source `src` (of a loot window or a Session) is to be
-- asked for, unless it has a name.
local function wantName(src)
  if (src.kind == "mob" or src.kind == "gather") and not src.name then nameBook:Want(src.id) end
end

local function openNames()
  nameBook = ns.Names.Open(GoldDiggerDB, ns.Game.Locale())
  for _, s in ipairs(sessions:All()) do
    for _, src in ipairs(type(s.sources) == "table" and s.sources or {}) do wantName(src) end
  end
end

-- Asks the client for one NPC, when one is due and it can answer.
local function askName(elapsed)
  sinceAsk = sinceAsk + elapsed
  if sinceAsk < ASK_EVERY or not nameBook or nameBook:Waiting() == 0 then return end
  sinceAsk = 0
  local now = ns.Game.Now()
  local id = nameBook:Next(now)
  if not id or not ns.Game.MayAskNames() then return end
  local before = nameBook:Of(id)
  local name, why = ns.Game.AskNPCName(id)
  nameBook:Answer(id, name, now, why)
  if name and name ~= before then namesCame = true end
end

-- The name of a Source known today and whether it is sure (Breakdown.LootFrom's
-- nameOf): the Name Book's, else QuestieDB's (asked once per NPC and load; not sure).
local known = {}
function App.NameOf(kind, id)
  if kind ~= "mob" and kind ~= "gather" then return nil end
  if nameBook then
    local name, sure = nameBook:Of(id)
    if name then return name, sure end
  end
  if known[id] == nil then known[id] = ns.Game.KnownNPCName(id) or false end
  return known[id] or nil, false
end

-- Places, Away and Sources ---------------------------------------------------------

-- The character is where the client says now: the Session's running time
-- from now on goes to that Place.
local function move()
  if sessions and sessions:Move(character, ns.Game.Place(), ns.Game.Now()) then refresh() end
end

-- The character is Away or back as the client says now.
-- Whether going Away and coming back is said in chat (on unless turned
-- off: GoldDiggerDB.awayChat false; /gd away on | off).
function App.AwayChat()
  return not (type(GoldDiggerDB) == "table" and GoldDiggerDB.awayChat == false)
end

function syncAway()
  if not sessions then return end
  local away = ns.Game.IsAway()
  if away == nil then return end
  local now = ns.Game.Now()
  local changed, tookBack
  if away then changed, tookBack = sessions:Away(character, now, lastActivity)
  else changed = sessions:Back(character, now); active() end
  if not changed then return end
  if App.AwayChat() then
    local s = App.Session()
    if away then
      App.Print("Away: clock paused" .. ((tookBack or 0) >= 1
        and (" (took back " .. ns.Format.Duration(tookBack) .. " idle).") or "."))
    else
      App.Print(string.format("Back: clock resumed (Away %s in this Session).",
        ns.Format.Duration(s and ns.Session.AwayTime(s, now) or 0)))
    end
  end
  refresh()
end

-- The loot windows' slots waiting for their loot messages (Core/Source.lua),
-- whether a loot window is open (LOOT_READY and LOOT_OPENED both fire for
-- one), and the memory of this load of the corpses and objects opened
-- (Source.Memory: each counts as looted once; a corpse emptied before is
-- gathered: skinned, mined, ...).
local pending, windowOpen, memory = {}, false, ns.Source.Memory()
local lastWindow -- for /gd debug: { slots, fishing, sources, skinned }
local rolls = {} -- the items rolled on, waiting for their loot message (Source.Rolled)
local lastCast -- for /gd debug: the player's last own cast { spellID, at }
local skinCast -- the player's last cast that was, or may have been, Skinning (Source.Skinned); the next loot window takes it
local lastUsed -- the bag item the player used last { id, at }: what a window from an item may have used up
local bagHooked -- whether bag item uses are seen (Game.OnBagItemUsed)
local lastConsumed -- for /gd debug: what the last window from an item used up (Used up) { id, how, taken }

-- The one GUID all slots of a loot window come from; nil when there are
-- more, or a hidden one.
local function onlyGUID(raw)
  local only
  for _, slot in ipairs(raw) do
    for _, f in ipairs(slot.from) do
      if f.hidden or (only and only ~= f.guid) then return nil end
      only = f.guid
    end
  end
  return only
end

-- The name of the NPC `src` (opened from `guid`): the target or the unit
-- under the mouse when its GUID is `guid` (the book learns it).
local function nameSource(src, guid)
  local name = ns.Game.NameOf(guid)
  if name and (src.kind == "mob" or src.kind == "gather") then learnName(src.id, name) end
  return name
end

-- A loot window opened: its slots wait for their messages, and every
-- corpse, object or container it holds counts as looted once.
local function lootOpened()
  if windowOpen then return end
  windowOpen = true
  local now = ns.Game.Now()
  local raw, fishing = ns.Game.LootSlots()
  local bySlot, sources, counting, consumed = {}, {}, {}, {}
  local only = onlyGUID(raw)
  local skinned = ns.Source.Skinned(skinCast, now, only ~= nil, ns.Source.OnlyLeather(raw, ns.Game.IsLeather))
  skinCast = nil
  for i, slot in ipairs(raw) do
    local from = {}
    for j, f in ipairs(slot.from) do
      -- A hidden origin: one Source "hidden" for the whole window (fishing stays fishing).
      local key = f.hidden and "hidden" or f.guid
      local src = sources[key]
      if not src then
        local counts = true
        if f.hidden then
          src = fishing and ns.Source.FromGUID(nil, true) or { kind = ns.Source.HIDDEN.kind }
        else
          src, counts = ns.Source.Open(memory, f.guid, fishing, skinned)
          src.name = nameSource(src, f.guid)
          if nameBook then wantName(src) end
        end
        sources[key] = src
        if counts then counting[key] = src end
        if counts and src.kind == "container" then consumed[#consumed + 1] = f.guid end
      end
      from[j] = { source = ns.Source.Key(src), quantity = f.quantity, guid = f.guid }
    end
    bySlot[i] = { item = slot.item, link = slot.link, money = slot.money, from = from, index = slot.index }
  end
  -- Where the window was opened: its loot is credited there when its messages come.
  local s = App.Session()
  local group, place = ns.Game.InGroup(), s and s.place
  ns.Source.Window(pending, bySlot, now, { place = place, group = group }, memory)
  local n, credited = 0, true
  for _ in pairs(sources) do n = n + 1 end
  for _, src in pairs(counting) do
    credited = sessions ~= nil and sessions:Credit(character, ns.Source.Key(src), group, { looted = 1 }, place) and credited
  end
  -- No running Session yet (Auto-start begins one at this window's first
  -- loot message): its Sources are counted then (autoStart).
  uncounted = not credited and { at = now, sources = counting, group = group } or nil
  lastWindow = { slots = #raw, fishing = fishing, sources = n, skinned = skinned }
  -- A window from an item (disenchanting, a clam, a lockbox) used that item
  -- up: what comes out of it is counted, so the item leaves the Haul. Not
  -- again when the same item is opened once more for loot left in it.
  for _, guid in ipairs(consumed) do
    local fromGUID = ns.Game.ItemOfGUID(guid)
    local id = ns.Source.ConsumedItem(fromGUID, lastUsed, now)
    -- Disenchanted when the player's last own cast, just before, was Disenchant; else opened.
    local how = lastCast and ns.Game.IsDisenchant(lastCast.spellID) and now - lastCast.at <= ns.Source.USED_AGE
      and "disenchanted" or "opened"
    local taken = id and sessions and sessions:Consume(character, id, how) or 0
    lastConsumed = { id = id, how = fromGUID and "GUID" or (id and "bag item used" or "unknown"), taken = taken, as = how }
    lastUsed = nil
    if taken > 0 then refresh() end
  end
end

-- Whether loot InstaYoink leaves in a corpse counts as looted (off unless
-- turned on: GoldDiggerDB.countLeft; /gd left on | off).
function App.CountLeft()
  return type(GoldDiggerDB) == "table" and GoldDiggerDB.countLeft == true
end

local countLeft -- defined below, with the looted items
local lastLeft -- for /gd debug: { left (what InstaYoink said), counted, why }

local function lootClosed()
  if not windowOpen then return end
  windowOpen = false
  countLeft() -- before Source.Closed drops what was left in the window
  ns.Source.Closed(pending, memory, ns.Game.Now())
end

-- Credits counted loot (an item and its count, or copper) to its Sources,
-- at the Place and group of the loot window it came from (loot no window
-- explains: the current ones).
local function creditItem(id, count)
  local group = ns.Game.InGroup()
  for _, part in ipairs(ns.Source.TakeItem(pending, id, count, ns.Game.Now(), rolls, memory)) do
    local g = part.group
    if g == nil then g = group end
    if not part.counted then -- counted when it stayed in its corpse (countLeft)
      sessions:Credit(character, part.source, g, { item = id, count = part.count, drops = part.drops }, part.place)
    end
  end
end

local function creditMoney(copper, share)
  local group = ns.Game.InGroup()
  for _, part in ipairs(ns.Source.TakeMoney(pending, copper, ns.Game.Now(), share and ns.Source.SHARE or nil)) do
    local g = part.group
    if g == nil then g = group end
    sessions:Credit(character, part.source, g, { money = part.copper }, part.place)
  end
end

-- Looted items -----------------------------------------------------------------

-- The IDs of the items some Session holds without a value, because the
-- client did not know the item when it was looted: { [id] = true }.
local waiting = {}

-- The prices of item `id` for Core/ItemValue.lua: what the client knows of it
-- (Game.ItemPrices: nil and why while it cannot say yet) plus its auction
-- house price, when Auctionator has one (third result: why it has none).
-- `prices.lastAuction`: Auctionator's last price when it was a Lone Listing
-- far above the usual price (Auction.Price), for /gd debug.
-- `prices.exception`: its Item Exception; an ignored item needs no price.
local function itemPrices(id)
  local prices, noPrice = ns.Game.ItemPrices(id)
  local noAuction
  if prices then prices.auction, noAuction, prices.lastAuction = ns.Auction.Price(id) end
  local rule = App.Exception(id)
  if rule == "ignore" then prices = prices or {} end
  if prices then prices.exception = rule end
  return prices, noPrice, noAuction
end

-- Values what the Sessions hold of item `id` without a value, if the client
-- knows the item by now (asking makes it load it). An item the client never
-- comes to know keeps waiting, at 0, and is asked for again at every load.
local function valueWaiting(id)
  if not (sessions and waiting[id]) then return end
  local prices, noPrice, noAuction = itemPrices(id)
  if not prices then return end
  waiting[id] = nil
  -- /gd debug shows the prices of the last item also when it was valued late.
  if lastItem and lastItem.id == id and not lastItem.prices then
    lastItem.prices, lastItem.noPrice, lastItem.noAuction = prices, noPrice, noAuction
    lastItem.value, lastItem.source = ns.ItemValue.Of(prices, lastItem.count)
  end
  if sessions:Value(id, prices) then savedChanged(); refresh() end
end

-- An item message arrived. Counted is the player's own loot only ("loot":
-- enemies, chests, herbs, ore, skinning), in a running Session; not what the
-- client calls pushed (quest rewards, bought items) or created (crafted).
-- Returns what was read and done, for /gd debug: { kind, link, id, count,
-- value, source, prices (as valued: vendor, auction, bind), noPrice (why
-- the client gave no vendor price), noAuction (why there is no auction
-- price), counted, why (it was not counted) }; nil when the message is no
-- item of the player's own.
local function lootItem(message)
  local read = ns.Game.LootedItem(message)
  if not read then return nil end
  local prices
  if read.id then
    prices, read.noPrice, read.noAuction = itemPrices(read.id)
    if prices then read.value, read.source = ns.ItemValue.Of(prices, read.count) end
  end
  read.prices = prices
  if read.kind == "won" then ns.Source.Rolled(rolls, read.id, ns.Game.Now()) end
  if read.kind == "loot" and read.id then active(); autoStart(ns.Source.PeekItem(pending, read.id, ns.Game.Now())) end
  local s = App.Session()
  -- What was counted when it stayed in its corpse (countLeft) and is taken
  -- by hand now is not counted again.
  local before = read.kind == "loot" and read.id and type(read.count) == "number"
    and ns.Source.PeekCounted(pending, read.id, read.count, ns.Game.Now()) or 0
  local item = read
  if before > 0 and before < read.count then
    item = { id = read.id, link = read.link, count = read.count - before }
  end
  if read.kind ~= "loot" then read.why = "no loot (" .. tostring(read.kind) .. ")"
  elseif not read.id then read.why = "no item ID in the message"
  elseif not s then read.why = "no Session"
  elseif s.state ~= "running" then read.why = "Session " .. s.state
  elseif before >= read.count then read.why = "counted when it was left in the corpse"
  elseif not sessions:AddItem(character, item, prices, ns.Game.Now()) then read.why = "no count"
  else
    read.counted = true
    creditItem(read.id, read.count)
    -- The client knows the item now: also value what waited of it (a client
    -- that never sends ITEM_INFO_EVENT).
    if prices then valueWaiting(read.id) else waiting[read.id] = true end
    refresh()
  end
  -- Own loot no Session counted still takes its slots of the waiting
  -- windows, so they cannot take (or keep Auto-start from) later loot.
  if not read.counted and read.kind == "loot" and read.id and type(read.count) == "number" then
    ns.Source.TakeItem(pending, read.id, read.count, ns.Game.Now(), rolls, memory)
  end
  return read
end

-- The loot window closes: what InstaYoink left in a corpse on purpose (its
-- Never Yoink list, the BoP rule) in a dungeon boss counts as looted, since
-- the game mails it; taking it from the mail gives no loot message. Only
-- with the option on, in a running Session, alone, and once per corpse
-- (Source.Left). What is left in another mob stays there: not counted.
countLeft = function()
  if not App.CountLeft() then lastLeft = nil; return end
  local left = ns.Yoink.Left()
  lastLeft = { left = #left, counted = 0 }
  local s = App.Session()
  if not ns.Yoink.Has() then lastLeft.why = "no InstaYoink"
  elseif #left == 0 then lastLeft.why = "nothing left"
  elseif not (sessions and s) then lastLeft.why = "no Session"
  elseif s.state ~= "running" then lastLeft.why = "Session " .. s.state end
  if lastLeft.why then return end
  local now = ns.Game.Now()
  for _, part in ipairs(ns.Source.Left(pending, memory, left, ns.Bosses)) do
    local prices = itemPrices(part.id)
    if sessions:AddItem(character, { id = part.id, link = part.link, count = part.count }, prices, now) then
      sessions:Credit(character, part.source, part.group == true, { item = part.id, count = part.count, drops = part.drops }, part.place)
      if prices then valueWaiting(part.id) else waiting[part.id] = true end
      lastLeft.counted = lastLeft.counted + part.count
    end
  end
  if lastLeft.counted > 0 then active(); refresh()
  else lastLeft.why = "no boss, in a group, a hidden corpse, taken, or counted before" end
end

-- Hoard -------------------------------------------------------------------------

local stockItems -- kinds of items at the last look

-- What the account's characters hold in bags, bank and mail, valued at
-- today's prices (Hoard.View; `only` narrows the items to a character, a
-- place); nil without Syndicator, which records it. A whole valuing (every
-- item known, Syndicator not just reading the bags) is also kept as each
-- character's worth of today. Second result: whether it was.
function App.Hoard(only)
  local holders = ns.Holdings.Characters()
  if not holders then return nil, false end
  local view = ns.Hoard.View(holders, function(id) return (itemPrices(id)) end, only)
  if not only then stockItems = #view.items end
  local day = today()
  if not (hoardLedger and day) or view.loading or not ns.Holdings.Settled() then return view, false end
  local there = {}
  for _, c in ipairs(view.characters) do
    there[c.character] = true
    hoardLedger:Record(c.character, day, math.floor(c.total + 0.5))
  end
  -- One Syndicator no longer lists (deleted there) holds nothing any more.
  for _, c in ipairs(#view.characters > 0 and hoardLedger:Characters() or {}) do
    if not there[c.character] and c.gold > 0 then hoardLedger:Record(c.character, day, 0) end
  end
  return view, true
end

-- How many kinds of items the Stock held at the last look, nil before one.
function App.StockItems()
  return stockItems
end

-- The Hoard's worth is kept by itself too, the tab open or not: first
-- HOARD_FIRST seconds after load, then every HOARD_EVERY; while that is not
-- possible yet (items not loaded) sooner, each time after twice as long.
local HOARD_FIRST, HOARD_EVERY = 10, 300
local hoardWait, hoardIn = HOARD_FIRST, HOARD_FIRST

local function keepHoard(elapsed)
  hoardIn = hoardIn - elapsed
  if hoardIn > 0 then return end
  local _, kept = App.Hoard()
  hoardWait = kept and HOARD_EVERY or math.min(HOARD_EVERY, hoardWait * 2)
  hoardIn = hoardWait
end

-- /gd stock (or /gd hoard), /gd sessions: the tab on that page.
local function openPage(key)
  return function()
    if key == "sessions" then ns.SessionsView.Forget() end
    ns.Tab.Show(key)
    OmnyForever.OpenHub("GoldDigger")
  end
end

-- Repricing ---------------------------------------------------------------------

local REPRICE_AGAIN = 2 -- seconds until the items the client did not know are tried once more

-- How a repricing went, in chat: "Repriced 9 Sessions at today's prices: Haul 168g 51s -> 120g 3s."
local function repricedText(result)
  local text = string.format("Repriced %d Session%s at today's prices: Haul %s -> %s.", result.sessions,
    result.sessions == 1 and "" or "s", ns.Format.Money(result.before), ns.Format.Money(result.after))
  if result.kept > 0 then
    text = text .. string.format(" %d item%s the client does not know yet kept %s old value.", result.kept,
      result.kept == 1 and "" or "s", result.kept == 1 and "its" or "their")
  end
  return text
end

-- Values the saved Sessions' items again at today's auction house and
-- vendor prices (Sessions:Reprice): all of them, or only `session` (one of
-- App.Sorted). An item the client does not know yet keeps its old value;
-- asking for it makes the client load it, so those are tried once more
-- REPRICE_AGAIN seconds later.
function App.Reprice(session)
  if not sessions then return end
  local function pricesOf(id) return (itemPrices(id)) end
  local result = sessions:Reprice(pricesOf, ns.Game.Now(), session)
  if result.sessions == 0 then App.Print("No saved Session to reprice."); return end
  App.Print(repricedText(result))
  savedChanged()
  refresh()
  if result.kept == 0 then return end
  ns.Game.After(REPRICE_AGAIN, function()
    local again = sessions:Reprice(pricesOf, ns.Game.Now(), session)
    if again.sessions == 0 or again.kept == result.kept then return end
    App.Print(repricedText(again))
    savedChanged()
    refresh()
  end)
end

-- Item Exceptions ---------------------------------------------------------------

-- The rule of item `id` ("ignore", "vendor"; nil: the best price), and all
-- of them or those of one `rule` (Exceptions:List).
function App.Exception(id)
  return exceptions and exceptions:Rule(id)
end

function App.Exceptions(rule)
  return exceptions and exceptions:List(rule) or {}
end

local SAID = { ignore = "Ignored", vendor = "Always vendor price" }

-- Gives item `id` the `rule` (nil: the best price again). It holds for loot
-- from now on, for the current Sessions and the Stock at once; the saved
-- Sessions follow when they are repriced.
function App.SetException(id, rule, link)
  if not exceptions then return end
  link = link or (GoldDiggerDB.exceptions[id] or {}).link
  if not exceptions:Set(id, rule, link) then return end
  App.Print((ns.Format.LinkName(link) or "Item " .. id) .. ": " .. (SAID[rule] or "Best price"))
  local function value()
    local prices = itemPrices(id)
    sessions:Except(id, prices)
    ns.StockView.Stale()
    -- The Net Worth is read from what the Hoard was worth last: value it now.
    local _, kept = App.Hoard()
    if not kept then hoardWait, hoardIn = HOARD_FIRST, 0 end -- an item not loaded: again at the next check
    refresh()
    return prices ~= nil
  end
  if not value() then ns.Game.After(REPRICE_AGAIN, value) end -- asking made the client load it
end

-- What the corpses of NPC `npc` held in every Session (Drops.Of); `chosen`:
-- the Session it is looked at from.
function App.Drops(npc, chosen)
  return ns.Drops.Of(sessions and sessions:All() or {}, npc, chosen, ns.Game.IsLeather)
end

-- Who dropped item `item` in every Session (Drops.By), for other Modules:
-- { { npc, name, boss, zone, count, rate }, ... }, the most found first.
-- name: the mob's, else "Unknown boss 9097" / "Unknown mob 9097"; boss: one
-- of Core/Bosses.lua; rate: the Drop Rate as written ("42%", "~0.8%"), nil
-- without enough corpses looted alone. Empty before login.
function App.DroppedBy(item)
  local list = {}
  for i, mob in ipairs(ns.Drops.By(sessions and sessions:All() or {}, item, App.NameOf, ns.Game.IsLeather)) do
    local boss = ns.Bosses[mob.npc] and true or false
    list[i] = { npc = mob.npc, name = mob.name or ((boss and "Unknown boss " or "Unknown mob ") .. mob.npc), boss = boss,
      zone = mob.zone, count = mob.count, rate = mob.per100 and ns.Drops.RateText(mob) or nil }
  end
  return list
end

-- GoldDigger's public face for other Modules (InstaYoink's List editor shows
-- who dropped an item). Changes nothing and never errors.
OmnyForever_GoldDigger = {
  -- DroppedBy(itemID): the mobs whose corpses held the item in the account's
  -- Sessions, as App.DroppedBy; an empty list when none did or it cannot say.
  DroppedBy = function(item)
    local ok, list = pcall(App.DroppedBy, item)
    return ok and type(list) == "table" and list or {}
  end,
}

-- Per account: the Sessions (Core/Sessions.lua), the Ledger (Core/Ledger.lua)
-- and the window's position (UI/SessionWindow.lua). Opened once, at the first event of a load.
local function open()
  if sessions then return end
  if type(GoldDiggerDB) ~= "table" then GoldDiggerDB = {} end
  sessions = ns.Sessions.Open(GoldDiggerDB)
  ledger = ns.Ledger.Open(GoldDiggerDB)
  hoardLedger = ns.Ledger.Open(GoldDiggerDB, "hoard")
  exceptions = ns.Exceptions.Open(GoldDiggerDB)
  openNames()
  local name, firstName = ns.Game.Character()
  character = name or "?"
  -- Up to 0.5.0 a character was kept under its first name alone.
  if name and firstName then
    sessions:Rename(firstName, name)
    ledger:Rename(firstName, name)
  end
  ns.Holdings.OnChange(ns.StockView.Stale)
  openReset()
  -- Items looted before the client knew them: ask again.
  waiting = sessions:Pending()
  for id in pairs(waiting) do valueWaiting(id) end
end

bagHooked = ns.Game.OnBagItemUsed(function(id) lastUsed = { id = id, at = ns.Game.Now() } end)
local frame = CreateFrame("Frame")
local registered = ns.Game.Watch(frame)
local itemInfoRegistered = ns.Game.Register(frame, ns.Game.ITEM_INFO_EVENT)
local placeRegistered = {}
for _, event in ipairs(ns.Game.PLACE_EVENTS) do placeRegistered[event] = ns.Game.Register(frame, event) end
local awayRegistered = ns.Game.Register(frame, ns.Game.AWAY_EVENT)
frame:RegisterEvent("PLAYER_LOGIN")
frame:RegisterEvent("PLAYER_ENTERING_WORLD")
frame:RegisterEvent("PLAYER_LOGOUT")
local isMessage = {}
for _, event in ipairs(ns.Game.MESSAGE_EVENTS) do isMessage[event] = ns.Game.Register(frame, event) end
ns.Game.Register(frame, ns.Game.GROUP_EVENT)
local nameUnit = {}
for event, unit in pairs(ns.Game.NAME_EVENTS) do
  if ns.Game.Register(frame, event) then nameUnit[event] = unit end
end
local isActivity = {}
for _, event in ipairs(ns.Game.ACTIVITY_EVENTS) do
  if ns.Game.Register(frame, event) then isActivity[event] = true end
end
local returned = false -- the first PLAYER_ENTERING_WORLD after load was handled
local AUTO_CHECK = 5 -- seconds between Auto-stop checks (and keepHoard's)
local sinceCheck = 0
frame:SetScript("OnUpdate", function(_, elapsed)
  elapsed = type(elapsed) == "number" and elapsed or 0
  tickReset(elapsed)
  askName(elapsed)
  sinceCheck = sinceCheck + elapsed
  if sinceCheck < AUTO_CHECK then return end
  keepHoard(sinceCheck)
  sinceCheck = 0
  tickVisit()
  autoStop()
  if namesCame then
    namesCame = false
    ns.Tab.Refresh()
  end
end)
frame:SetScript("OnEvent", function(_, event, ...)
  if event == "PLAYER_LOGIN" then
    open()
    return
  end
  if event == "PLAYER_ENTERING_WORLD" then
    -- Once per load: a Session that was running when the character left goes
    -- on after a reload and is paused after anything else (a logout, a
    -- disconnect). Later loading screens change nothing.
    local reloaded = false
    if not returned then
      returned = true
      open()
      local _, isReloadingUi = ...
      reloaded = isReloadingUi == true
      local goesOn = not reloaded and backInDungeon()
      if (App.Auto() or App.AutoDungeon()) and not reloaded then
        -- An Auto-start Session (of any character) does not wait paused for
        -- that character's next login: saved, ending at its last loot. Only
        -- one interrupted in a dungeon the character is back in goes on.
        local saved, dropped = sessions:SaveAuto(goesOn and character or nil)
        savedChanged()
        for _, s in ipairs(saved) do
          App.Print("Auto-start Session saved at the logout: " .. summary(s) .. ".")
        end
        if #dropped > 0 then
          App.Print(string.format("%d Auto-start Session%s dropped at the logout: nothing looted or less than %d s.",
            #dropped, #dropped == 1 and "" or "s", ns.Session.AUTO_MIN_TIME))
        end
      end
      sessions:Return(character, not reloaded)
      if goesOn and sessions:Resume(character, ns.Game.Now()) then
        App.Print("The Session goes on in the dungeon; the time offline does not count.")
      end
    end
    -- At login, and again after every loading screen.
    move()
    enterVisit(reloaded)
    syncAway()
    lookAtDungeon()
    recordGold(true)
    ns.Game.After(SETTLE, function() recordGold() end)
    refresh()
    return
  end
  if event == "PLAYER_LOGOUT" then
    -- Fires before a reload too; which it was shows at the next PLAYER_ENTERING_WORLD.
    if sessions then sessions:Leave(character, ns.Game.Now()) end
    return
  end
  if placeRegistered[event] then
    move()
    if event == "ZONE_CHANGED_NEW_AREA" then
      enterVisit()
      lookAtDungeon()
    end
    return
  end
  if event == ns.Game.GROUP_EVENT then
    groupChanged()
    return
  end
  if isMessage[event] then
    resetMessage(...)
    return
  end
  if nameUnit[event] then
    learnName(ns.Game.UnitNPC(nameUnit[event]))
    return
  end
  if isActivity[event] then
    local unit = ...
    if event ~= "UNIT_SPELLCAST_SUCCEEDED" then active()
    elseif not ns.Game.IsSecret(unit) and unit == "player" then
      active()
      local spellID = select(3, ...)
      local skinning = ns.Game.IsSkinning(spellID)
      -- A spell the client hides does not replace a Skinning cast just before.
      local now = ns.Game.Now()
      local fresh = skinCast and skinCast.skinning and now - skinCast.at <= ns.Source.SKIN_AGE
      if skinning or skinning == nil and not fresh then
        skinCast = { at = now, skinning = skinning }
      end
      lastCast = { spellID = not ns.Game.IsSecret(spellID) and spellID or nil, at = ns.Game.Now() }
    end
    return
  end
  if event == "LOOT_OPENED" then active() end
  if event == ns.Game.AWAY_EVENT then
    local unit = ...
    if unit == "player" then syncAway() end
    return
  end
  if event == ns.Game.ITEM_INFO_EVENT then
    local id = ...
    if not ns.Game.IsSecret(id) then valueWaiting(id) end
    return
  end
  note(event, ...)
  if event == ns.Game.ITEM_EVENT then
    local message = ...
    lastItem = lootItem(message) or lastItem -- other players' loot arrives here too
  elseif event == ns.Game.MONEY_EVENT then
    local message = ...
    local copper, share = ns.Game.LootedMoney(message)
    if copper then active(); autoStart(ns.Source.PeekMoney(pending, ns.Game.Now())) end
    local counted = copper ~= nil and sessions ~= nil and sessions:AddMoney(character, copper, ns.Game.Now())
    if counted then creditMoney(copper, share)
    elseif copper then ns.Source.TakeMoney(pending, copper, ns.Game.Now()) end -- the same for money
    lastMoney = { copper = copper, counted = counted }
    if counted then refresh() end
  elseif event == ns.Game.GOLD_EVENT then
    recordGold()
  elseif event == ns.Game.ROLL_EVENT then
    local rollID = ...
    ns.Source.Rolled(rolls, ns.Game.RollItem(rollID), ns.Game.Now())
  elseif ns.Game.LOOT_OPEN_EVENTS[event] then
    lootOpened()
  elseif event == ns.Game.LOOT_CLOSED_EVENT then
    lootClosed()
  elseif event == ns.Game.LOOT_CLEARED_EVENT then
    local index = ...
    if windowOpen and not ns.Game.IsSecret(index) then ns.Source.Cleared(pending, index) end
  end
end)

-- /gd debug ---------------------------------------------------------------------

local SESSION_FIELDS = { "state", "character", "zone", "startedAt", "banked", "resumedAt", "leftAt", "stoppedAt", "money",
  "awayAt", "away", "auto", "heldAt" }

-- What the last item message was read as.
local function lastItemLine()
  if not lastItem then return "none read as an item of the player's own yet" end
  local value = lastItem.value and string.format("value %s (%s)", ns.Format.Money(lastItem.value), lastItem.source)
    or lastItem.id and ("value unknown (" .. tostring(lastItem.noPrice) .. ")") or "no value"
  if lastItem.value and lastItem.noPrice then value = value .. ", no vendor price (" .. lastItem.noPrice .. ")" end
  return string.format("%s x%d, item %s, %s, %s, %s", lastItem.link, lastItem.count, tostring(lastItem.id), lastItem.kind,
    value, lastItem.counted and (lastItem.value and "counted" or "counted, valued once the client knows the item")
      or ("not counted: " .. lastItem.why))
end

-- The prices the last item message was valued from: the item's bind type
-- (how "can be traded" is read), its vendor and auction price for one, and
-- the price source chosen.
local BIND = { [0] = "none", "when picked up", "when equipped", "when used", "quest" }
local function lastPricesLine()
  if not lastItem then return "no item yet" end
  local p = lastItem.prices
  if not p then return "not read (" .. tostring(lastItem.noPrice or "no item ID") .. ")" end
  return string.format("bind type %s, %s, vendor %s, auction %s, price source %s",
    p.bind and string.format("%s (%s)", tostring(p.bind), BIND[p.bind] or "unknown") or "not given",
    p.bind == nil and "taken as tradable" or ns.ItemValue.CanTrade(p.bind) and "can be traded" or "cannot be traded",
    p.vendor and ns.Format.Money(p.vendor) or ("none (" .. tostring(lastItem.noPrice) .. ")"),
    p.auction and (ns.Format.Money(p.auction) .. (p.lastAuction and string.format(
      " (Auctionator's last %s is a lone listing far above the usual price)", ns.Format.Money(p.lastAuction)) or ""))
      or ("none (" .. tostring(lastItem.noAuction) .. ")"),
    tostring(lastItem.source))
end

local function debugLines(print)
  print("  character = " .. tostring(character) .. ", zone = " .. tostring(ns.Game.Zone()) .. ", now = " .. ns.Game.Now())
  for _, event in ipairs(ns.Game.EVENTS) do
    local s = seen[event]
    print(string.format("  %s = %s%s", event, registered[event] and "registered" or "NOT REGISTERED",
      s and string.format(", seen %dx, %s (last: %s)", s.count, s.secret and "SECRET" or "not secret", s.args)
        or ", not seen yet"))
  end
  local texts = ns.Game.MoneyTexts()
  print("  money texts = " .. table.concat(texts.own, " | ") .. " | " .. tostring(texts.gold) .. " | "
    .. tostring(texts.silver) .. " | " .. tostring(texts.copper))
  print("  last money message = " .. (lastMoney and string.format("%s, %s",
    lastMoney.copper and (lastMoney.copper .. " copper") or "not read as the player's own money",
    lastMoney.counted and "counted" or "not counted") or "none yet"))
  local itemTexts = {}
  for i, t in ipairs(ns.Game.LootTexts()) do itemTexts[i] = t.kind .. ": " .. t.text end
  print("  item texts = " .. table.concat(itemTexts, " | "))
  print("  last own item message = " .. lastItemLine())
  print("  last own item's prices = " .. lastPricesLine())
  print("  Auctionator.API.v1 = " .. (ns.Auction.Available() and "present" or "MISSING (every item at its vendor price)"))
  local ids = {}
  for id in pairs(waiting) do ids[#ids + 1] = tostring(id) end
  table.sort(ids)
  print(string.format("  %s = %s, items waiting for their prices = %s", ns.Game.ITEM_INFO_EVENT,
    itemInfoRegistered and "registered" or "NOT REGISTERED", #ids > 0 and table.concat(ids, ", ") or "none"))
  print(string.format("  Auto-start = %s, stops after %d min without loot, on dungeon entry = %s, visit = %s", App.Auto() and "on" or "off",
    App.AutoIdle(), App.AutoDungeon() and "on" or "off",
    not visit:Holds() and "none" or tostring(visit.now.name) .. (visit:Declined() and " (stopped)" or "")))
  local s = App.Session()
  if s then
    local parts = {}
    for _, field in ipairs(SESSION_FIELDS) do
      if s[field] ~= nil then parts[#parts + 1] = field .. "=" .. tostring(s[field]) end
    end
    print("  Session = " .. table.concat(parts, ", "))
    print(string.format("    items = %d (value %s), Loot Burst lines = %d", #s.items, ns.Format.Money(ns.Session.ItemsValue(s)),
      #ns.Session.Recent(s)))
    print("    " .. summary(s))
    local now = ns.Game.Now()
    local places = ns.Session.Places(s, now)
    print(string.format("    Place = %s, Places = %d, Away %s, Sources = %d", s.place and string.format("%s / %s / %s",
      tostring(s.place.mapID), tostring(s.place.zone), tostring(s.place.subzone)) or "none", #places,
      ns.Format.Duration(ns.Session.AwayTime(s, now)), #s.sources))
  else
    print("  Session = none")
  end
  local placeEvents = {}
  for _, event in ipairs(ns.Game.PLACE_EVENTS) do
    placeEvents[#placeEvents + 1] = event .. (placeRegistered[event] and "" or " (NOT REGISTERED)")
  end
  print("  Place events = " .. table.concat(placeEvents, ", ") .. "; " .. ns.Game.AWAY_EVENT
    .. (awayRegistered and "" or " (NOT REGISTERED)") .. ", Away now = " .. tostring(ns.Game.IsAway()))
  print("  QuestieDB = " .. (ns.Game.HasNPCNames() and "NPC names" or "not there"))
  if nameBook then
    print(string.format("  Name Book = %d names (%s), waiting = %d; asked %d times: %d named, %d hidden, %d given up; may ask now = %s",
      nameBook.count, tostring(GoldDiggerDB.namesLocale), nameBook:Waiting(), nameBook.asked,
      nameBook.named, nameBook.secret, nameBook.given, tostring(ns.Game.MayAskNames())))
  end
  print("  last loot window = " .. (lastWindow and string.format("%d slots, %d Sources%s", lastWindow.slots,
    lastWindow.sources, lastWindow.fishing and ", fishing" or "") .. (lastWindow.skinned and ", skinned" or "")
    or "none yet") .. ", windows waiting = " .. #pending .. ", rolls waiting = " .. #rolls)
  print("  count loot left in a boss = " .. (App.CountLeft() and "on" or "off") .. ", InstaYoink = "
    .. (ns.Yoink.Has() and "says what it leaves" or "not there") .. ", last window = "
    .. (lastLeft and string.format("%d left by InstaYoink, %d counted%s", lastLeft.left, lastLeft.counted,
      lastLeft.why and " (" .. lastLeft.why .. ")" or "") or "none yet"))
  print("  last own cast = " .. (lastCast and string.format("spell %s, %ds ago", tostring(lastCast.spellID),
    ns.Game.Now() - lastCast.at) or "none yet") .. ", cleared slots reported = " .. tostring(memory.clears))
  print("  last item used up = " .. (lastConsumed and string.format("item %s (from %s), %s, left the Haul = %d",
    tostring(lastConsumed.id), lastConsumed.how, lastConsumed.as, lastConsumed.taken) or "none yet")
    .. ", bag item hook = " .. tostring(bagHooked))
  local w = resetWorld()
  local function onOff(on) return on and "on" or "off" end
  print(string.format("  Auto reset instance = %s, alone %s, group %s, after %d s, place = %s, ghost = %s, may reset = %s, strip = %s, last answer = %s",
    onOff(reset:On(w)), onOff(reset.solo), onOff(reset.group), reset.delay, tostring(w.kind), tostring(w.ghost), tostring(w.may),
    reset.strip and reset.strip.state or (reset.died and "waits for life") or "none", tostring(lastAnswer or "none")))
  print("  saved Sessions = " .. #App.Saved())
  local hoard = App.Hoard()
  print("  Hoard = " .. (hoard and string.format("bags %s, bank %s, mail %s, characters = %d, items = %d, without a price = %d, not known yet = %d",
    ns.Format.Money(hoard.bags), ns.Format.Money(hoard.bank), ns.Format.Money(hoard.mail), #hoard.characters, #hoard.items, hoard.worthless, hoard.waiting)
    or "Syndicator is MISSING"))
  if hoardLedger then
    print(string.format("  Hoard: kept for %d characters, together %s, Syndicator settled = %s", #hoardLedger:Characters(),
      ns.Format.Money(hoardLedger:Total()), tostring(ns.Holdings.Settled())))
  end
  if ledger then
    local g = readGold()
    print(string.format("  Ledger: gold = %s, character = %s, day = %s", g.copper and (g.copper .. " copper")
      or ("NOT READ (" .. tostring(g.why) .. ")"), tostring(g.name), tostring(g.day)))
    local recorded = g.name and ledger:Gold(g.name)
    print(string.format("  Ledger: recorded for the character = %s, total = %s, characters = %d",
      recorded and (recorded .. " copper") or "nothing", ns.Format.Money(ledger:Total()), #ledger:Characters()))
  end
end

local function debugDump(...) OmnyForever.Debug("GoldDigger", "OmnyForever_GoldDigger", App.Print, debugLines, ...) end

-- Slash command -----------------------------------------------------------------

-- /gd auto [on | off | <minutes>]: Auto-start at the first loot on, off,
-- switched, or the idle minutes; /gd auto loot | dungeon [on | off]: that switch.
local AUTO_SWITCH = { ["on"] = true, ["off"] = false }
local function autoCommand(arg)
  arg = (arg or ""):lower()
  local minutes = tonumber(arg)
  local which, state = arg:match("^(%a+)%s*(%a*)$")
  local set = which == "loot" and App.SetAuto or which == "dungeon" and App.SetAutoDungeon
  if set and (state == "" or AUTO_SWITCH[state] ~= nil) then set(AUTO_SWITCH[state])
  elseif arg == "" then App.SetAuto()
  elseif AUTO_SWITCH[arg] ~= nil then App.SetAuto(AUTO_SWITCH[arg])
  elseif minutes then
    if minutes < App.AUTO_IDLE_MIN or minutes > App.AUTO_IDLE_MAX then
      App.Print(string.format("Minutes without loot: %d to %d.", App.AUTO_IDLE_MIN, App.AUTO_IDLE_MAX))
      return
    end
    setAutoIdle(minutes)
    App.Print(autoText())
  else App.Print("/gd auto [on | off] - at the first loot, /gd auto dungeon [on | off] - on entering a dungeon, /gd auto <minutes> - stop after minutes without loot.") end
end

-- Whether Away and back are said in chat.
function App.SetAwayChat(on)
  if type(GoldDiggerDB) == "table" then GoldDiggerDB.awayChat = on == true end
  ns.Tab.Refresh()
end

function App.SetCountLeft(on)
  if type(GoldDiggerDB) == "table" then GoldDiggerDB.countLeft = on == true end
  ns.Tab.Refresh()
end

-- /gd left [on | off] (switched without an argument).
local function leftCommand(arg)
  if type(GoldDiggerDB) ~= "table" then return end
  local on
  if arg == "on" then on = true elseif arg == "off" then on = false else on = not App.CountLeft() end
  App.SetCountLeft(on)
  App.Print(on and ("Loot left in a boss counts: what InstaYoink leaves behind in a dungeon boss is counted as looted, since the game mails it."
    .. (ns.Yoink.Has() and "" or " InstaYoink is not there, so nothing is counted yet."))
    or "Loot left in a boss no longer counts.")
end

-- /gd away [on | off] (switched without an argument).
local function awayCommand(arg)
  if type(GoldDiggerDB) ~= "table" then return end
  local on
  if arg == "on" then on = true elseif arg == "off" then on = false else on = not App.AwayChat() end
  App.SetAwayChat(on)
  App.Print(on and "Away chat on: going Away and coming back is said here while a Session runs."
    or "Away chat off: the Session still stands while you are Away, without a line in chat.")
end

-- /gd reset [on | off | <seconds>]: the switch "Auto reset instance" as the
-- character plays now (alone, in this group) or its countdown; alone it says
-- both. It resets nothing itself.
local function resetCommand(arg)
  local seconds = tonumber(arg)
  if seconds then
    if seconds < 0 or seconds > ns.DungeonReset.DELAY_MAX then
      App.Print(string.format("Seconds until an instance is reset: 0 to %d.", ns.DungeonReset.DELAY_MAX))
      return
    end
    setResetDelay(seconds)
  end
  local world = resetWorld()
  if not world.may then App.Print("Only the group's leader can reset instances."); return end
  if arg == "on" or arg == "off" then App.SetAutoReset(arg == "on") end
  local whose = world.grouped and " for this group" or ""
  App.Print(reset:On(world) and string.format("Auto reset instance is on%s: leaving a dungeon during a Session resets it after %d s.", whose, reset.delay)
    or string.format("Auto reset instance is off%s (/gd reset on | off | seconds).", whose))
end

-- The commands that take an argument.
local WITH_ARGUMENT = { auto = true, away = true, left = true, reset = true }

local COMMANDS = { reset = resetCommand, away = awayCommand, left = leftCommand, auto = autoCommand, start = App.Start, pause = App.Pause, resume = App.Resume, stop = App.Stop, compact = toggleCompact,
  reprice = App.Reprice, hoard = openPage("stock"), stock = openPage("stock"), sessions = openPage("sessions"), debug = debugDump }

SLASH_GOLDDIGGER1 = "/gd"
SlashCmdList.GOLDDIGGER = function(msg)
  local cmd, arg = (msg or ""):lower():match("^%s*(%S*)%s*(.-)%s*$")
  if cmd == "" then OmnyForever.OpenHub("GoldDigger")
  elseif COMMANDS[cmd] then COMMANDS[cmd](WITH_ARGUMENT[cmd] and arg or nil)
  else App.Print("/gd - open the GoldDigger tab, /gd start | pause | resume | stop - the Session, /gd away [on | off] - say Away and back in chat, /gd left [on | off] - count loot InstaYoink leaves in a boss, /gd auto [on | off | minutes] - start Sessions at the first loot, stop them after minutes without loot, /gd auto dungeon [on | off] - start them on entering a dungeon, /gd reset on | off | seconds - reset a dungeon when you leave it, /gd compact - the Session window as one line or normal, /gd reprice - every saved Session at today's prices, /gd stock - what your bags, banks and mail are worth, /gd sessions - the saved Sessions, /gd debug - loot event and Ledger checks") end
end
