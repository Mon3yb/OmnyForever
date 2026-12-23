-- Arcade: wiring. OmnyArcadeDB, the player's Session and the Training Dummy's,
-- the AddOn messages, the lobby, the Stats, sounds and emotes, /oa.
-- (/arcade is Polestar Arcade's, so Omny Arcade uses /oa and /omnyarcade.)
local _, ns = ...

local Rules, Session, Practice, Protocol, Games = ns.Rules, ns.Session, ns.Practice, ns.Protocol, ns.Games
local Game, Comm = ns.Game, ns.Comm

local App = {}
ns.App = App

App.Print = OmnyForever.Printer("Arcade", "b98cf5")

OmnyForever.RegisterModule({
  key = "Arcade", name = "Arcade", accent = ns.Style.COLOR.accent, tab = ns.Tab.Build,
  status = function() return App.Status() end,
})

App.lobby = ns.Lobby.New()

-- Settings (OmnyArcadeDB.settings, per account) -------------------------------------------------

local DEFAULTS = { dnd = false, sounds = true, emotes = false }

function App.Setting(key)
  local s = type(OmnyArcadeDB) == "table" and type(OmnyArcadeDB.settings) == "table" and OmnyArcadeDB.settings
  if s and s[key] ~= nil then return s[key] == true end
  return DEFAULTS[key]
end

function App.SetSetting(key, on)
  if type(OmnyArcadeDB) ~= "table" then return end
  if type(OmnyArcadeDB.settings) ~= "table" then OmnyArcadeDB.settings = {} end
  OmnyArcadeDB.settings[key] = on == true
end

function App.Sound(what)
  if App.Setting("sounds") then Game.Sound(what) end
end

-- The game chosen in the tab (OmnyArcadeDB.game): what Challenge and Practice
-- start; Solitaire until one is. It is none for two, so OmnyArcadeDB.duelGame keeps the last one that is.
App.SOLITAIRE = "solitaire"

function App.GameChosen()
  local key = type(OmnyArcadeDB) == "table" and OmnyArcadeDB.game
  return key ~= "race" and Games.Get(key) and key or App.SOLITAIRE -- the race is a part of Solitaire
end

function App.DuelGame()
  local key = App.GameChosen()
  if Games.Get(key) then return key end
  key = type(OmnyArcadeDB) == "table" and OmnyArcadeDB.duelGame
  return Games.Get(key) and key or Games.ORDER[1]
end

function App.ChooseGame(key)
  if type(OmnyArcadeDB) ~= "table" then return end
  OmnyArcadeDB.game = key
  if Games.Get(key) then OmnyArcadeDB.duelGame = key end
  ns.Tab.Refresh()
  if OmnyForever.RefreshHubContext then OmnyForever.RefreshHubContext() end
end

-- Texts -------------------------------------------------------------------------------------

local short = ns.Style.Short
local FINISH_FIRST = "Finish or close the current Duel first."

local DECLINED = {
  declined = "%s declined.", busy = "%s is busy right now.", dnd = "%s does not want to be disturbed.",
  combat = "%s is in combat.", instance = "%s is in an instance.", timeout = "%s did not answer.",
  wait = "%s asked you to wait a minute before the next Challenge.",
  version = "%s has another Omny Arcade version: both need the same one.",
  noanswer = "No answer from %s (offline, or no Omny Arcade?).",
}

-- A typed name as the game writes it: "un  ravell" -> "Un Ravell" (each
-- word capitalised, single spaces; a "-Realm" dropped: Forever has none).
local function properName(name)
  local words = {}
  for word in ((name or ""):match("^([^%-]*)") or ""):gmatch("%S+") do
    words[#words + 1] = word:sub(1, 1):upper() .. word:sub(2)
  end
  return table.concat(words, " ")
end

-- Sessions ------------------------------------------------------------------------------------

local bot, dummy -- the Training Dummy's Session and its driver (Practice)

local function busyReason()
  if App.Setting("dnd") then return "dnd" end
  if Game.InCombat() then return "combat" end
  if Game.InInstance() then return "instance" end
end

-- The local line between the player and the Training Dummy: a short delay
-- as a whisper would have, and like whispers strictly in sending order
-- (C_Timer does not keep the order of timers that fall due together).
local line = {} -- { at, target, from, text }, oldest first

local function later(target, from, text)
  line[#line + 1] = { at = Game.Now() + 0.15, target = target, from = from, text = text }
end

local function deliverLine()
  while line[1] and line[1].at <= Game.Now() do
    local m = table.remove(line, 1)
    if m.target then m.target:Receive(m.from, m.text) end
  end
end

local function sendFromPlayer(target, text)
  if target == Practice.BOT then
    later(bot, App.me, text)
  else
    Comm.Whisper(target, text)
  end
end

-- The window of the game played: Class Duel has its own, the board games share one.
-- A game in real time (Solitaire Race) is played in the Solitaire window:
--   ns.SolitaireWindow.ShowRace(session)     opens it on the race (countdown, race or result)
--   ns.SolitaireWindow.RefreshRace(session)  something the race shows has changed
--   ns.SolitaireWindow.RaceShown()           whether it is open on a race
local function raceWindow(name, ...)
  local window = ns.SolitaireWindow
  if window and window[name] then return window[name](...) end
end

function App.ShowWindow()
  if App.session:Game().live then
    ns.Duel.Hide()
    ns.GameWindow.Refresh() -- closes itself
    raceWindow("ShowRace", App.session)
  elseif App.session:Game().board then
    ns.GameWindow.Show()
    ns.Duel.Hide()
  else
    ns.Duel.Show()
  end
end

function App.WindowShown() return ns.Duel.IsShown() or ns.GameWindow.IsShown() or raceWindow("RaceShown") == true end

local function refreshAll()
  if App.session:Game().live then
    ns.Duel.Hide() -- a race took the place of a Class Duel
    raceWindow("RefreshRace", App.session)
  else
    ns.Duel.Refresh()
  end
  ns.GameWindow.Refresh()
  ns.Popup.Refresh()
  ns.Tab.Refresh()
end

local function onEnded(data)
  local practice = data.opponent == Practice.BOT
  if data.result == "win" then App.Sound("win") elseif data.result == "loss" then App.Sound("loss") end
  if practice then return end
  if App.stats then
    App.stats:Record({ result = data.result, game = data.game, opponent = data.opponent, myClass = data.myClass,
      theirClass = data.theirClass, rounds = data.rounds, time = Game.Time(),
      home = data.home, theirHome = data.theirHome, secs = data.secs })
  end
  if App.Setting("emotes") then
    if data.result == "win" then Game.Emote("CHEER") elseif data.result == "loss" then Game.Emote("BOW") end
  end
end

local function notify(kind, data)
  if kind == "challenged" then
    ns.Popup.Refresh()
  elseif kind == "declined" then
    App.Print(string.format(DECLINED[data.reason] or "%s declined.", short(data.from)))
  elseif kind == "challengeGone" and data.reason == "cancelled" then
    App.Print(short(data.from) .. " withdrew the Challenge.")
  elseif kind == "theyLocked" then
    if App.session.phase == "round" and not App.session.mine.lock then App.Sound("lock") end
  elseif kind == "theyEnded" then
    App.Sound("lock")
  elseif kind == "started" then
    App.ShowWindow()
  elseif kind == "revealed" then
    App.Sound("reveal")
    -- Someone was stunned (a stun also makes them immune; Vanish does not).
    local after = App.session.duel
    for seat = 1, after and after.players and 2 or 0 do
      if after.players[seat].stunImmune and not data.before.players[seat].stunImmune then App.Sound("stun") break end
    end
  elseif kind == "ended" then
    onEnded(data)
  end
  refreshAll()
end

local function newPlayerSession()
  App.me = Game.Me()
  App.session = Session.New({
    me = App.me, send = sendFromPlayer, now = Game.Now, random = Game.Random,
    busyReason = busyReason, notify = notify,
    defaultClass = Rules.IsClass(Game.Class()) and Game.Class() or "WARRIOR",
  })
end

-- Practice vs Bot: a fresh Training Dummy, challenged at once to game (the
-- one chosen in the tab by default).
function App.Practice(game)
  local s = App.session
  if not s:IsFree() then
    App.Print(FINISH_FIRST)
    return
  end
  bot = Session.New({
    me = Practice.BOT, now = Game.Now, random = Game.Random,
    send = function(_, text) later(App.session, Practice.BOT, text) end,
  })
  dummy = Practice.New(bot, Game.Random)
  s:Challenge(Practice.BOT, game or App.DuelGame())
end

-- Challenges a player by name to game (the one chosen in the tab by default). true when sent.
function App.Challenge(name, game)
  name = properName(name)
  if name == "" then return false end
  local ok, why = App.session:Challenge(name, game or App.DuelGame())
  if ok then
    if App.session.phase == "challenging" then App.Print("Challenge to " .. App.session:Game().name .. " sent to " .. short(name) .. ".") end
  elseif why == "busy" then
    App.Print(FINISH_FIRST)
  elseif why == "self" then
    App.Print("You cannot challenge yourself (try /oa ping to test the line).")
  end
  return ok
end

function App.AcceptChallenge()
  if not App.session:AcceptChallenge() then App.Print(FINISH_FIRST) end
end

function App.Rematch()
  local s = App.session
  if s.opponent == Practice.BOT then return App.Practice(s.game) end
  s:Rematch()
end

-- After the Duel window closed: a waiting Challenge shows in the popup.
function App.AfterClose() refreshAll() end

-- Lobby: asks the party or raid who has Omny Arcade (at most every 3 s). quietly:
-- who has not answered so far does not show as being asked again.
local lastAsk = -100
function App.AskGroup(quietly)
  local now = Game.Now()
  if now - lastAsk < 3 then return end
  lastAsk = now
  if Comm.Group(Protocol.Encode("PING")) and not quietly then App.lobby:Asked(now) end
end

-- The other members of the group ({ name, class }), read again every few seconds and
-- when the group changes (App.GroupChanged).
local MEMBERS_FOR = 5
local members, membersAt = {}, nil
function App.Members()
  local now = Game.Now()
  if not membersAt or now - membersAt >= MEMBERS_FOR then members, membersAt = Game.GroupMembers(), now end
  return members
end

local function memberNamed(name)
  for _, member in ipairs(App.Members()) do
    if Session.SameName(member.name, name) then return member end
  end
end

-- Who plays? The opponent chosen in the tab: a name and, when in the group, the
-- member; nil: the Training Dummy. A member who has left the group is no longer
-- chosen (LEFT_FOR seconds later: names can be unreadable for a moment).
local LEFT_FOR = 5
local chosen -- { name, grouped, goneAt } or nil
function App.Opponent()
  if not chosen then return nil end
  local member = memberNamed(chosen.name)
  if member then
    chosen.name, chosen.grouped, chosen.goneAt = member.name, true, nil
  elseif chosen.grouped then
    chosen.goneAt = chosen.goneAt or Game.Now()
    if Game.Now() - chosen.goneAt >= LEFT_FOR then
      chosen = nil
      return nil
    end
  end
  return chosen.name, member
end

-- Chooses name (as typed; nil: the Training Dummy). false when it is no possible opponent.
function App.ChooseOpponent(name)
  if name ~= nil then
    name = properName(name)
    if name == "" then return false end
    if Session.SameName(name, App.me) then
      App.Print("You cannot challenge yourself (try /oa ping to test the line).")
      return false
    end
  end
  chosen = name and { name = name } or nil
  if name then App.AskGroup(true) end
  ns.Tab.Refresh()
  return true
end

function App.GroupChanged()
  membersAt = nil
  ns.Tab.Refresh()
end

-- The opponent of the Duel or Challenge as the tab writes the name.
function App.OpponentName()
  local name = App.session.opponent
  return name == Practice.BOT and "the Training Dummy" or short(name)
end

-- The Hub's line about the Module: what goes on, else who is ready.
function App.Status()
  local s = App.session
  if not s then return nil end
  if s.incoming then return short(s.incoming.from) .. " challenges you to " .. Games.Get(s.incoming.game).name end
  if s:InDuel() then return s:Game().name .. " with " .. App.OpponentName() end
  if s.phase == "challenging" then return "Challenge to " .. s:Game().name .. " sent to " .. App.OpponentName() end
  local ready, now = 0, Game.Now()
  for _, member in ipairs(App.Members()) do
    if App.lobby:Status(member.name, now) == "ready" then ready = ready + 1 end
  end
  if ready > 0 then return ready .. (ready == 1 and " player" or " players") .. " ready in your group" end
  return "Games for two and Solitaire   /oa"
end

local function myStatus()
  local s = App.session
  if s and (s:InDuel() or s.phase == "challenging") then return "busy" end
  if App.Setting("dnd") then return "dnd" end
  return "ready"
end

-- /oa ping: the time a ping went to each name.
local pings = {}

local function onMessage(channel, from, text)
  local msg = Protocol.Decode(text)
  if not msg then return end
  if msg.type == "PING" then
    if Session.SameName(from, App.me) and channel ~= "WHISPER" then return end -- our own group ping
    Comm.Whisper(from, Protocol.Encode("PONG", myStatus()))
    -- My result in today's daily deal, once it is solved.
    local number, moves, secs = raceWindow("DailyResult")
    if number then Comm.Whisper(from, Protocol.Encode("DAY", number, moves, math.floor(secs))) end
  elseif msg.type == "PONG" then
    local now = Game.Now()
    App.lobby:Heard(from, msg.fields[1], msg.version, now)
    if pings[from] then
      App.Print(string.format("Pong from %s after %.2f s (status %s, version %s).", short(from), now - pings[from],
        tostring(msg.fields[1]), tostring(msg.version)))
      pings[from] = nil
    end
    ns.Tab.Refresh()
  elseif msg.type == "DAY" then
    App.lobby:HeardDaily(from, msg.fields[1], msg.fields[2], msg.fields[3])
    ns.Tab.Refresh()
  elseif channel == "WHISPER" then
    App.session:Receive(from, text)
  end
end

-- Events and timers -----------------------------------------------------------------------------

local ticker = CreateFrame("Frame")
local elapsed = 0
-- The Dummy thinks about a board game's turn a little every frame.
local THINK_MS = 3
local function think()
  local start = Game.Clock()
  while dummy:Think() do
    if not start or (Game.Clock() or 0) - start >= THINK_MS then return end
  end
end

ticker:SetScript("OnUpdate", function(_, dt)
  if dummy then think() end
  elapsed = elapsed + dt
  if elapsed < 0.2 or not App.session then return end
  elapsed = 0
  deliverLine()
  App.session:Tick()
  if bot then
    bot:Tick()
    dummy:Tick(Game.Now())
  end
end)

local events = CreateFrame("Frame")
events:RegisterEvent("PLAYER_LOGIN")
events:RegisterEvent("PLAYER_LOGOUT")
events:RegisterEvent("GROUP_ROSTER_UPDATE")
events:SetScript("OnEvent", function(_, event)
  if event == "PLAYER_LOGIN" then
    -- Per account: settings, Stats, the Duel window's and the popup's positions.
    if type(OmnyArcadeDB) ~= "table" then OmnyArcadeDB = {} end
    App.stats = ns.Stats.Open(OmnyArcadeDB)
    newPlayerSession()
    Comm.Init(onMessage)
  elseif event == "PLAYER_LOGOUT" then
    -- A reload or logout ends a running Duel without a result and answers
    -- what waits for an answer.
    local s = App.session
    if not s then return end
    if s:InDuel() then s:CallOff("left") end
    s:CancelChallenge()
    s:DeclineChallenge("declined")
  elseif event == "GROUP_ROSTER_UPDATE" then
    App.GroupChanged()
  end
end)

-- /oa debug -----------------------------------------------------------------------------------------

local function debugLines(print)
  print("  prefix " .. Protocol.PREFIX .. " registered = " .. tostring(Comm.registered) .. ", protocol version " .. Protocol.VERSION)
  local s = App.session
  print(string.format("  me = %s, phase = %s, opponent = %s, seat = %s, round = %s", tostring(App.me), s.phase,
    tostring(s.opponent), tostring(s.seat), tostring(s.round)))
  print(string.format("  game = %s, chosen = %s, result = %s, reason = %s", tostring(s.game), App.GameChosen(), tostring(s.result), tostring(s.endReason)))
  local mine, theirs = s.mine or {}, s.theirs or {}
  print(string.format("  my Pick: locked %s, shown %s; theirs: locked %s, shown %s; last heard %s s ago", tostring(mine.lock ~= nil),
    tostring(mine.shown == true), tostring(theirs.lock ~= nil), tostring(theirs.choice ~= nil),
    s.heard and string.format("%.0f", Game.Now() - s.heard) or "-"))
  print(string.format("  busy reason = %s, in group = %s", tostring((busyReason())), tostring(Game.InGroup())))
  local sounds = {}
  for what, key in pairs(Game.SOUNDS) do
    sounds[#sounds + 1] = what .. "=" .. (Game.SoundKey(what) or (key[1] .. " (missing)"))
  end
  table.sort(sounds)
  print("  sounds: " .. table.concat(sounds, ", "))
  print("  emotes possible = " .. tostring(Game.CanEmote()))
  print("  last messages (newest first):")
  for _, line in ipairs(Comm.log) do print("    " .. line) end
end

local function debugDump(...) OmnyForever.Debug("Arcade", "OmnyForever_Arcade", App.Print, debugLines, ...) end

local HELP = "/oa - open the Arcade tab, /oa duel [game] [name] - challenge a player (or your target), "
  .. "/oa practice [game] - Practice vs Bot (games: shove, boom, hockey, tictactoe, race, cards), /oa solitaire - Darkmoon Solitaire, "
  .. "/oa show - show the running game's window, /oa ping [name] - test the line (yourself by default), "
  .. "/oa debug - checks"

SLASH_OMNYARCADE1 = "/oa"
SLASH_OMNYARCADE2 = "/omnyarcade"
SlashCmdList.OMNYARCADE = function(msg)
  local cmd, rest = (msg or ""):match("^%s*(%S*)%s*(.-)%s*$")
  cmd = (cmd or ""):lower()
  if cmd == "" then OmnyForever.OpenHub("Arcade")
  elseif cmd == "duel" then
    local game, others = rest:match("^(%S+)%s*(.*)$")
    game = game and Games.Get(game:lower()) and game:lower() or nil
    if game then rest = others end
    local name = rest ~= "" and rest or Game.TargetPlayer()
    if not name then App.Print("/oa duel <name>, or target a player first.") return end
    App.Challenge(name, game)
  elseif cmd == "practice" then App.Practice(Games.Get(rest:lower()) and rest:lower() or nil)
  elseif cmd == "solitaire" then ns.SolitaireWindow.Show()
  elseif cmd == "show" then
    if App.session.phase == "idle" or App.session.phase == "challenging" then App.Print("No Duel to show.")
    else App.ShowWindow() end
  elseif cmd == "ping" then
    local name = rest ~= "" and properName(rest) or App.me
    pings[name] = Game.Now()
    Comm.Whisper(name, Protocol.Encode("PING"))
    App.Print("Ping sent to " .. short(name) .. "...")
    Game.After(5, function()
      if pings[name] then
        pings[name] = nil
        App.Print("No pong from " .. short(name) .. " within 5 s.")
      end
    end)
  elseif cmd == "debug" then debugDump()
  else App.Print(HELP) end
end
