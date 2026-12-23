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
local linked = {} -- item links from the group's chat, newest first
local seen, hidden = 0, 0 -- Chat Rolls read; system lines the game hid
local note -- one line in the window about the last announcement
local LINKS = 9

function Rolls.Session() return session end
function Rolls.Rules() return ns.RollSession.Rules(db.chatRolls) end
function Rolls.Note() return note end
-- Lines the game hid while the session ran: rolls may be missing.
function Rolls.HiddenLines() return session and session.hidden or 0 end

function Rolls.SetRule(key, value)
  local rules = Rolls.Rules()
  rules[key] = value
  db.chatRolls = ns.RollSession.Rules(rules)
  ns.RollWindow.Refresh()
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
    ns.RollWindow.Refresh()
  else
    recent[#recent + 1] = { roll = chatRoll, at = now }
    if #recent > 80 then table.remove(recent, 1) end
  end
end

local function onLinked(text)
  local links = ns.ChatRoll.Links(text)
  for i = #links, 1, -1 do
    for k = #linked, 1, -1 do if linked[k] == links[i] then table.remove(linked, k) end end
    table.insert(linked, 1, links[i])
  end
  while #linked > LINKS do table.remove(linked) end
  if #links > 0 then ns.RollWindow.Refresh() end
end

-- The items to choose from: the open loot window's, then those linked in the group's chat.
function Rolls.Choices()
  local list, has = {}, {}
  for _, links in ipairs({ ns.Group.Loot(), linked }) do
    for _, link in ipairs(links) do
      if not has[link] and #list < LINKS then has[link] = true; list[#list + 1] = link end
    end
  end
  return list
end

local function say(line, warning)
  if not line or session.demo then note = session.demo and "Demo: nothing is said in chat." or nil return end
  local how, why = ns.Group.Say(line, warning)
  note = how == "typed" and "Press Enter to send the line in the chat box." or not how and ("Not announced: " .. why) or nil
  return how ~= nil
end

-- Starts a session for item (a link or nil); announce: say so in the group,
-- and later offer to name the Winner there.
function Rolls.Start(item, announce)
  local rules, now = Rolls.Rules(), ns.Game.Now()
  session = ns.RollSession.New({ item = item, off = rules.off, seconds = rules.seconds, announce = announce }, now)
  db.rollSession, note = session, nil
  for _, r in ipairs(recent) do
    if now - r.at <= ns.RollSession.EARLY then take(r.roll, now, true) end
  end
  recent = {}
  if announce then say(session:StartLine(), true) end
  ns.RollWindow.Refresh()
end

-- Counts 3, 2, 1 and ends; a second click ends at once.
function Rolls.Stop()
  if session then session:CountDown(ns.Game.Now()) end
  Rolls.Tick()
  ns.RollWindow.Refresh()
end

-- Back to choosing an item.
function Rolls.Clear()
  session, note, db.rollSession = nil, nil, nil
  ns.RollWindow.Refresh()
end

function Rolls.TieBreak()
  if session and session:TieBreak(ns.Game.Now()) then
    note = nil
    if session.announce then say(session:StartLine(), true) end
  end
  ns.RollWindow.Refresh()
end

function Rolls.AnnounceWinner()
  if session and say(session:WinnerLine(), false) then session.told = true end
  ns.RollWindow.Refresh()
end

function Rolls.Toggle(roll)
  if session and session:Toggle(roll) then session.told = nil end
  ns.RollWindow.Refresh()
end

-- Says the countdown and ends the session when its time is up, also with the window closed.
function Rolls.Tick()
  if not (session and session.open) then return end
  local now = ns.Game.Now()
  local n = session:NextCount(now)
  if n then
    if session.announce and not session.demo and Rolls.Rules().countdown then ns.Group.Call(tostring(n)) end
    ns.RollWindow.Refresh()
  end
  if session:Tick(now) then ns.RollWindow.Refresh() end
end

-- Opens the window; with an item it is chosen, unless a session still runs.
function Rolls.Open(item)
  if item and session then
    if session.open then
      ns.App.Print("A Roll session is still running: stop it first.")
      item = nil
    else Rolls.Clear() end
  end
  ns.RollWindow.Open(item)
end

function Rolls.Command(rest)
  if rest:lower() == "demo" then return Rolls.Demo() end
  Rolls.Open(ns.ChatRoll.Links(rest)[1])
end

-- A made-up session with every kind of Issue, to look at; nothing is said.
function Rolls.Demo()
  if session and session.open and not session.demo then return Rolls.Open() end
  local G = {}
  for name, class in ("Omny Bonk=PALADIN,Mira Vale=ROGUE,Borin Flint=WARRIOR,Kael Dusk=MAGE,Tor Stone=WARRIOR,Thorn Ash=DRUID,"
    .. "Mira Frost=MAGE,Sera Dawn=PRIEST,Fen Oak=HUNTER,Nia Snow=PRIEST,Vex Shade=WARLOCK,Hal Brook=HUNTER"):gmatch("([^=,]+)=(%u+)") do
    G[#G + 1] = { name = name, class = class }
  end
  local now = ns.Game.Now()
  session = ns.RollSession.New({ item = "|cffa335ee|Hitem:17068::::::::60:::::|h[Deathbringer]|h|r", off = 99, seconds = 30,
    announce = true }, now)
  session.demo, note = G, "Demo: nothing is said in chat."
  for name, roll, high, early in ("Vex Shade,91,100,e;Borin Flint,87,100;Omny Bonk,96,100;Mira Frost,88,99;Nia Snow,113,150;"
    .. "Mira Vale,96,100;Borin Flint,100,100;Thorn Ash,99,99;Rook Hill,84,100;Kael Dusk,58,100;Mira,75,100;Sera Dawn,72,99;"
    .. "Mira Vale,98,99;Tor Stone,21,100;Fen Oak,44,99"):gmatch("([^,;]+),(%d+),(%d+),?(e?)") do
    take({ name = name, roll = tonumber(roll), low = 1, high = tonumber(high) }, now, early == "e")
  end
  ns.RollWindow.Open()
end

function Rolls.Login(store)
  db = store
  session = ns.RollSession.Restore(db.rollSession, ns.Game.Now())
  db.rollSession = session
  parse = ns.ChatRoll.Parser(ns.Group.RollFormat())
  ns.Group.Watch({
    system = onSystem, linked = onLinked,
    hidden = function()
      hidden = hidden + 1
      if session and session.open then session.hidden = (session.hidden or 0) + 1; ns.RollWindow.Refresh() end
    end,
    changed = function() ns.RollWindow.Refresh() end,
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
    "Roll session = " .. (session and string.format("%s, round %d, %d rolls", session.open and "open" or "ended", session.round,
      #session.rolls) or "none"),
  }
end
