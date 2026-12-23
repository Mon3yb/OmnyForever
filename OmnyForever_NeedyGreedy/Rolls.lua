-- NeedyGreedy: wiring of the Roll Session: chat lines in, one session at a
-- time (kept in NeedyGreedyDB.rollSession over a /reload), its window
-- (UI/Rolls.lua), the lines said in the group. The rules are Core/RollSession.lua's.
local _, ns = ...

local Rolls = {}
ns.Rolls = Rolls

local db = {} -- NeedyGreedyDB from login on
local parse -- function(text) -> a Chat Roll
local session
local recent = {} -- Chat Rolls outside a session: { roll, at }
local seen, hidden = 0, 0 -- Chat Rolls read; system lines the game hid
local note -- one line in the window about the last announcement
local loot -- the items to roll for (Core/LootList.lua)
local demo -- while the demo shows: { loot, roster }

-- The Winner of an ended session stands on the loot list; then the window shows what changed.
local function changed()
  if session and session.lootId and loot then
    local best = session.open and {} or session:Leaders()
    local r = #best == 1 and best[1]
    Rolls.Loot():Done(session.lootId, r and { name = r.name, class = r.class, roll = r.roll } or nil)
  end
  ns.RollWindow.Refresh()
end

function Rolls.Loot() return demo and demo.loot or loot end
function Rolls.InDemo() return demo ~= nil end
-- The rows of the loot list and how many are still to roll for.
function Rolls.LootRows() return Rolls.Loot():Rows(ns.Game.Time() or 0) end
function Rolls.RemoveLoot(id) Rolls.Loot():Remove(id); changed() end

local function quality(link) return ns.Game.Quality(ns.Drop.ItemID(link)) end
-- The entry of the loot list for an item named by hand (dropped, or linked to /ng roll).
function Rolls.Pick(link) return Rolls.Loot():Pick(link, ns.Game.Time() or 0, quality(link)) end

function Rolls.Session() return session end
function Rolls.Rules() return ns.RollSession.Rules(db.chatRolls) end
function Rolls.Note() return note end
-- Lines the game hid while the session ran: rolls may be missing.
function Rolls.HiddenLines() return session and session.hidden or 0 end

function Rolls.SetRule(key, value)
  local rules = Rolls.Rules()
  rules[key] = value
  db.chatRolls = ns.RollSession.Rules(rules)
  changed()
end

function Rolls.Roster()
  if session and session.demo then return session.demo, true end
  return ns.Group.Roster()
end

local function take(chatRoll, now, early)
  local roster, whole = Rolls.Roster()
  local member, unclear = ns.ChatRoll.Member(chatRoll.name, roster)
  session:Add(chatRoll, member, now, unclear, not whole, early)
end

local function onSystem(text)
  local chatRoll = parse and parse(text)
  if not chatRoll then return end
  seen = seen + 1
  local now = ns.Game.Now()
  if session and not session.demo then
    take(chatRoll, now)
    changed()
  else
    recent[#recent + 1] = { roll = chatRoll, at = now }
    if #recent > 80 then table.remove(recent, 1) end
  end
end

local function onLinked(text)
  local links = ns.ChatRoll.Links(text)
  for _, link in ipairs(links) do loot:Linked(link, ns.Game.Time() or 0, quality(link)) end
  if #links > 0 then changed() end
end

local function readLoot()
  loot:Read(ns.Group.Loot(), ns.Game.Time() or 0)
end

local function say(line, warning)
  if not line or session.demo then if session.demo then return true end return end
  local how, why = ns.Group.Say(line, warning)
  note = how == "typed" and "Press Enter to send the line in the chat box." or not how and ("Not announced: " .. why) or nil
  return how ~= nil
end

-- Starts a session for an entry of the loot list (or nil: no item named); announce: say so in the group,
-- and later offer to name the Winner there.
function Rolls.Start(entry, announce)
  local rules, now = Rolls.Rules(), ns.Game.Now()
  session = ns.RollSession.New({ item = entry and entry.link, off = rules.off, seconds = rules.seconds, announce = announce }, now)
  session.lootId = entry and entry.id
  if demo then return Rolls.DemoRolls(now) end
  db.rollSession, note = session, nil
  for _, r in ipairs(recent) do
    if now - r.at <= ns.RollSession.EARLY then take(r.roll, now, true) end
  end
  recent = {}
  if announce then say(session:StartLine(), true) end
  changed()
end

-- Counts 3, 2, 1 and ends; a second click ends at once.
function Rolls.Stop()
  if session then session:CountDown(ns.Game.Now()) end
  Rolls.Tick()
  changed()
end

-- Back to choosing an item.
function Rolls.Clear()
  session, note = nil, demo and note or nil
  if not demo then db.rollSession = nil end
  changed()
end

function Rolls.TieBreak()
  if session and session:TieBreak(ns.Game.Now()) then
    if not demo then note = nil end
    if session.announce then say(session:StartLine(), true) end
  end
  changed()
end

function Rolls.AnnounceWinner()
  if session and say(session:WinnerLine(), false) then session.told = true end
  changed()
end

function Rolls.Toggle(roll)
  if session and session:Toggle(roll) then session.told = nil end
  changed()
end

-- Says the countdown and ends the session when its time is up, also with the window closed.
function Rolls.Tick()
  if not (session and session.open) then return end
  local now = ns.Game.Now()
  local n = session:NextCount(now)
  if n then
    if session.announce and not session.demo and Rolls.Rules().countdown then ns.Group.Call(tostring(n)) end
    changed()
  end
  if session:Tick(now) then changed() end
end

-- Opens the window; with an item it is chosen, unless a session still runs.
function Rolls.Open(item)
  if item and session then
    if session.open then
      ns.App.Print("A Roll session is still running: stop it first.")
      item = nil
    else Rolls.Clear() end
  end
  readLoot()
  ns.RollWindow.Open(item and Rolls.Pick(item).id)
end

function Rolls.Command(rest)
  local size = rest:lower():match("^demo%s*(%d*)$")
  if size then return Rolls.Demo(tonumber(size)) end
  Rolls.EndDemo()
  Rolls.Open(ns.ChatRoll.Links(rest)[1])
end

-- The demo: a made-up raid with Onyxia's loot; a started session gets rolls
-- with every kind of Issue at once. Nothing is said, nothing is kept. Closing
-- the window ends it, any other /ng roll too. With a size (/ng roll demo 40)
-- a raid of that many, who all roll.
local DEMO_LOOT = "18423:4:Head of Onyxia,17068:4:Deathbringer,17075:4:Vis'kag the Bloodletter,18813:4:Ring of Binding,"
  .. "17064:4:Shard of the Scale,18205:4:Eskhandar's Collar,17067:4:Ancient Cornerstone Grimoire,18705:4:Mature Black Dragon Sinew,"
  .. "16921:4:Halo of Transcendence,16914:4:Netherwind Crown,16908:4:Bloodfang Hood,16939:4:Dragonstalker's Helm,"
  .. "16963:4:Helm of Wrath,17966:3:Onyxia Hide Backpack"
local DEMO_NOTE = "Demo: nothing is said in chat. Close the window to end it."

local FIRST = { "Ann", "Bob", "Cid", "Dee", "Eli", "Fin", "Gus", "Hal" }
local LAST = { "Stone", "Rock", "Quickfoot", "Moor", "Ravenwood" }
local CLASSES = { "WARRIOR", "MAGE", "ROGUE", "PRIEST", "HUNTER", "DRUID", "PALADIN", "WARLOCK" }

function Rolls.Demo(size)
  if session and session.open and not session.demo then return Rolls.Open() end
  local G, slots = {}, {}
  for name, class in ("Omny Bonk=PALADIN,Mira Vale=ROGUE,Borin Flint=WARRIOR,Kael Dusk=MAGE,Tor Stone=WARRIOR,Thorn Ash=DRUID,"
    .. "Mira Frost=MAGE,Sera Dawn=PRIEST,Fen Oak=HUNTER,Nia Snow=PRIEST,Vex Shade=WARLOCK,Hal Brook=HUNTER"):gmatch("([^=,]+)=(%u+)") do
    G[#G + 1] = { name = name, class = class }
  end
  for id, q, name in DEMO_LOOT:gmatch("(%d+):(%d):([^,]+)") do
    slots[#slots + 1] = { from = "demo", quality = tonumber(q),
      link = (q == "4" and "|cffa335ee" or "|cff0070dd") .. "|Hitem:" .. id .. "::::::::60:::::|h[" .. name .. "]|h|r" }
  end
  if size then
    G = {}
    for i = 0, math.max(1, math.min(size, #FIRST * #LAST)) - 1 do
      G[i + 1] = { name = FIRST[i % #FIRST + 1] .. " " .. LAST[math.floor(i / #FIRST) + 1], class = CLASSES[(i * 3) % #CLASSES + 1] }
    end
  end
  demo = { size = size, roster = G, loot = ns.LootList.Open({}) }
  demo.loot:Read(slots, ns.Game.Time() or 0)
  demo.loot:Done(8, { name = "Hal Brook", class = "HUNTER", roll = 71 })
  session, note = nil, DEMO_NOTE
  ns.RollWindow.Open()
end

function Rolls.EndDemo()
  if not demo then return end
  demo, session, note = nil, nil, nil
end

function Rolls.DemoRolls(now)
  session.demo, session.announce, note = demo.roster, true, DEMO_NOTE
  if demo.size then
    for i, m in ipairs(demo.roster) do
      local off = i % 4 == 0
      take({ name = m.name, roll = (i * 37) % (off and 99 or 100) + 1, low = 1, high = off and 99 or 100 }, now)
      if i % 9 == 0 then take({ name = m.name, roll = (i * 53) % 100 + 1, low = 1, high = 100 }, now) end
    end
    return changed()
  end
  for name, roll, high, early in ("Vex Shade,91,100,e;Borin Flint,87,100;Omny Bonk,96,100;Mira Frost,88,99;Nia Snow,113,150;"
    .. "Mira Vale,96,100;Borin Flint,100,100;Thorn Ash,99,99;Rook Hill,84,100;Kael Dusk,58,100;Mira,75,100;Sera Dawn,72,99;"
    .. "Mira Vale,98,99;Tor Stone,21,100;Fen Oak,44,99"):gmatch("([^,;]+),(%d+),(%d+),?(e?)") do
    take({ name = name, roll = tonumber(roll), low = 1, high = tonumber(high) }, now, early == "e")
  end
  changed()
end

function Rolls.Login(store)
  db = store
  loot = ns.LootList.Open(db)
  session = ns.RollSession.Restore(db.rollSession, ns.Game.Now())
  db.rollSession = session
  parse = ns.ChatRoll.Parser(ns.Group.RollFormat())
  ns.Group.Watch({
    system = onSystem, linked = onLinked,
    hidden = function()
      hidden = hidden + 1
      if session and session.open then session.hidden = (session.hidden or 0) + 1; changed() end
    end,
    changed = function() readLoot(); changed() end,
  })
  local ticker, since = CreateFrame("Frame"), 0
  ticker:SetScript("OnUpdate", function(_, elapsed)
    since = since + elapsed
    if since >= 0.05 then since = 0; Rolls.Tick() end
  end)
  if session and session.open then ns.RollWindow.Open() end
end

function Rolls.DebugLines()
  local roster, whole = ns.Group.Roster()
  return {
    "RANDOM_ROLL_RESULT = " .. tostring(ns.Group.RollFormat()),
    string.format("Chat Rolls read = %d, system lines hidden by the game = %d, group = %d%s", seen, hidden, #roster,
      whole and "" or " (not all readable)"),
    "Group chat = " .. (ns.Group.ChatRefused() and "refused by the game (lines go into the chat box)" or ns.Group.Locked()
      and "closed right now" or "open"),
    "Loot list = " .. #loot:Rows(ns.Game.Time() or 0) .. " items",
    "Roll session = " .. (session and string.format("%s, round %d, %d rolls", session.open and "open" or "ended", session.round,
      #session.rolls) or "none"),
  }
end
