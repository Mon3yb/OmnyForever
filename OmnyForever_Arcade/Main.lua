-- Arcade: wiring. OmnyArcadeDB, the player's Session and the Training Dummy's,
-- the AddOn messages, the lobby, the Stats, sounds and emotes, /oa.
-- (/arcade is Polestar Arcade's, so Omny Arcade uses /oa and /omnyarcade.)
-- Whole parts of their own are wired in Wire/*.lua, loaded after this file, and hang themselves in here:
--   App.OnMessage(type, fn, opts)   reads a type of message      App.On(what, fn)   login, tick, logout, said
--   App.AddSetting(def)             a switch in the Settings     App.Commands       /oa <name>
--   ns.Tab.AddView(def)             a sub-tab (UI/Tab.lua)
local _, ns = ...

local Rules, Session, Practice, Protocol, Games = ns.Rules, ns.Session, ns.Practice, ns.Protocol, ns.Games
local Setup, Tables = ns.Setup, ns.Tables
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

local DEFAULTS = { dnd = false, sounds = true, emotes = false, share = true, strip = true }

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

-- One more switch: { key, name, text, default }. Read it with App.Setting(key).
function App.AddSetting(def)
  assert(DEFAULTS[def.key] == nil, def.key .. " is a setting already")
  DEFAULTS[def.key] = def.default == true
  ns.Tab.AddSwitch(def.key, def.name, def.text)
end

-- fn is called at "login" (the saved data, the Session and the game night are there), ten times a second
-- ("tick", with the time) and at "logout" (the last chance to write into OmnyArcadeDB, or to say something).
-- "said" (name, text): I have whispered that to a player: an answer to a PING, or a message of a match for two.
local hooks = { login = {}, tick = {}, logout = {}, said = {} }
function App.On(what, fn) table.insert(hooks[what], fn) end
local function runHooks(what, ...) for _, fn in ipairs(hooks[what]) do fn(...) end end

function App.Sound(what)
  if App.Setting("sounds") then Game.Sound(what) end
end

-- The game for two chosen under Challenge (OmnyArcadeDB.game): what /oa duel and /oa practice start without one.
function App.GameChosen()
  local key = type(OmnyArcadeDB) == "table" and OmnyArcadeDB.game
  local game = Games.Get(key)
  return game and not game.side and key or Games.ORDER[1] -- a side game is played in its own window
end

function App.ChooseGame(key)
  if type(OmnyArcadeDB) ~= "table" then return end
  OmnyArcadeDB.game = key
  ns.Tab.Refresh()
end

-- Texts -------------------------------------------------------------------------------------

local short = ns.Style.Short
local FINISH_FIRST = "Finish or close the current Duel first."
local ROUND_FIRST = "Finish the round of the game night first, or leave it."

local DECLINED = {
  declined = "%s declined.", busy = "%s is busy right now.", dnd = "%s does not want to be disturbed.",
  combat = "%s is in combat.", instance = "%s is in an instance.", timeout = "%s did not answer.",
  wait = "%s asked you to wait a minute before the next Challenge.",
  version = "%s has another Omny Arcade version: both need the same one.",
  noanswer = "No answer from %s (offline, or no Omny Arcade?).",
}

-- A typed name as the game writes it: "un  ravell" -> "Un Ravell" (Core/Names.lua).
local properName = ns.Names.Typed

App.ProperName = properName

-- Sessions ------------------------------------------------------------------------------------

local bot, dummy -- the Training Dummy's Session and its driver (Practice)

local function busyReason()
  if App.tables and App.tables:Playing() then return "busy" end
  if App.Setting("dnd") then return "dnd" end
  if Game.InCombat() then return "combat" end
  if Game.InInstance() then return "instance" end
end

-- Whether the Session plays a match of the game night (Core/Duels.lua gives those their ids).
function App.InNightMatch()
  local s = App.session
  return s ~= nil and type(s.id) == "string" and s.id:sub(1, 1) == "n" and s.phase ~= "idle"
end

-- Whether a Duel may begin; says why not.
local function mayDuel()
  if not App.tables:Playing() then return true end
  App.Print(ROUND_FIRST)
  return false
end

-- A game as a sentence names it: "Tauren Air Hockey (first to 5 goals)". text: as it is sent (Setup.lua).
function App.GameWords(text)
  local game = Games.Get(text) or Tables.GAMES[(Setup.Read(text))]
  local words = Setup.Words(text)
  return (game and game.name or "?") .. (words and " (" .. words .. ")" or "")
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
    runHooks("said", target, text)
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
  ns.NightWindow.Hide()
  if App.InNightMatch() then App.Stand(App.session:Game().board and "gameWindow" or "duelWindow") end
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
  if not App.session or not App.tables then return end
  if App.session:Game().live then
    ns.Duel.Hide() -- a race took the place of a Class Duel
    raceWindow("RefreshRace", App.session)
  else
    ns.Duel.Refresh()
  end
  ns.GameWindow.Refresh()
  ns.Popup.Refresh()
  ns.Strip.Refresh()
  ns.Tab.Refresh()
end

-- Opens a game's window; in combat only once that is over.
local waiting -- what to open then
local function openGame(show)
  waiting = Game.InCombat() and show or nil
  if not waiting then show() end
end

local function onEnded(data)
  local practice = data.opponent == Practice.BOT
  if data.result == "win" then App.Sound("win") elseif data.result == "loss" then App.Sound("loss") end
  if practice then return end
  local gaveUp = data.reason ~= nil and ns.Duel.REASON[data.reason] ~= nil
  if App.stats then
    App.stats:Record({ result = data.result, game = data.game, opponent = data.opponent, myClass = data.myClass,
      theirClass = data.theirClass, rounds = data.rounds, time = Game.Time(), detail = data.detail,
      home = data.home, theirHome = data.theirHome, secs = data.secs, id = App.session.id,
      early = ns.Level.Early({ gaveUp = gaveUp, rounds = data.rounds, secs = data.secs }) })
  end
  if App.Setting("emotes") then
    if data.result == "win" then Game.Emote("CHEER") elseif data.result == "loss" then Game.Emote("BOW") end
  end
end

local BY_HAND = { surrender = true, closed = true, left = true } -- how I lose by something I do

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
    App.watch = nil
    openGame(App.ShowWindow)
  elseif kind == "dueling" then
    if App.InNightMatch() then
      local s = App.session
      local mine, theirs = data.myClass, data.theirClass
      if s.seat == 2 then mine, theirs = theirs, mine end
      ns.Duels.Turn(App.tables, 0, mine, theirs)
    end
  elseif kind == "revealed" then
    if App.InNightMatch() then
      ns.Duels.Turn(App.tables, data.round, data.picks[1], data.picks[2], App.session.duel)
    end
    App.Sound("reveal")
    -- Someone was stunned (a stun also makes them immune; Vanish does not).
    local after = App.session.duel
    for seat = 1, after and after.players and 2 or 0 do
      if after.players[seat].stunImmune and not data.before.players[seat].stunImmune then App.Sound("stun") break end
    end
  elseif kind == "picked" then
    if App.InNightMatch() then ns.Duels.Acted(App.tables) end
    return
  elseif kind == "ended" then
    onEnded(data)
    if App.InNightMatch() and data.result == "loss" and BY_HAND[data.reason] then ns.Duels.Acted(App.tables) end
    if App.InNightMatch() then ns.Duels.Ended(App.tables, data.result) end
  end
  refreshAll()
end

local function newPlayerSession()
  App.me = Game.Me()
  App.session = Session.New({
    me = App.me, send = sendFromPlayer, now = Game.Now, random = Game.Random,
    busyReason = busyReason, notify = notify, expects = function(...) return App.ExpectsMatch(...) end,
    defaultClass = Rules.IsClass(Game.Class()) and Game.Class() or "WARRIOR",
  })
end

local function newDummy()
  bot = Session.New({
    me = Practice.BOT, now = Game.Now, random = Game.Random,
    send = function(_, text) later(App.session, Practice.BOT, text) end,
  })
  dummy = Practice.New(bot, Game.Random)
end

-- Practice: the turn being shown is over in that many seconds at the latest, for both sides.
function App.Hurry(seconds)
  if App.session.opponent ~= Practice.BOT then return end
  for _, s in ipairs({ App.session, bot }) do
    if s.phase == "reveal" then s.revealUntil = math.min(s.revealUntil, Game.Now() + seconds) end
  end
end

-- Practice vs Bot: the turn being shown ends in so many seconds, for the Dummy too. For a board that lets the
-- speed of its showing be changed meanwhile (Gadget Gauntlet); against a player the agreed time stands.
function App.RevealIn(seconds)
  local s = App.session
  if s.opponent ~= Practice.BOT or s.phase ~= "reveal" then return false end
  local at = Game.Now() + (seconds > 0 and seconds or 0)
  s.revealUntil = at
  if bot and bot.phase == "reveal" then bot.revealUntil = at end
  return true
end

-- Practice vs Bot: a fresh Training Dummy, challenged at once to game (a text of
-- Setup.lua; the one chosen under Challenge by default).
function App.Practice(game)
  local s = App.session
  if not mayDuel() then return end
  if not s:IsFree() then
    App.Print(FINISH_FIRST)
    return
  end
  newDummy()
  game = game or Setup.Next(App.GameChosen())
  dummy.keep = Games.DummyKeep(game) -- what is set for the Dummy (Gadget Gauntlet: its difficulty), fixed for the match
  s:Challenge(Practice.BOT, game)
end

-- A line about the Training Dummy for the result of the Practice that just ended (Gadget Gauntlet: its Tactic);
-- nil while the match runs, so nothing of it shows before.
function App.DummyNote()
  local s = App.session
  if s.phase ~= "over" or s.opponent ~= Practice.BOT or not dummy or not bot or bot.id ~= s.id then return nil end
  return Games.DummyNote(s.game, dummy.keep)
end

-- Challenges a player by name to game (the one chosen under Challenge by default). true when sent.
function App.Challenge(name, game)
  name = properName(name)
  if name == "" or not mayDuel() or not App.MayReach(name) then return false end
  local ok, why = App.session:Challenge(name, game or Setup.Next(App.GameChosen()))
  if ok then
    if App.session.phase == "challenging" then App.Print("Challenge to " .. App.GameWords(App.session.game) .. " sent to " .. short(name) .. ".") end
  elseif why == "busy" then
    App.Print(FINISH_FIRST)
  elseif why == "self" then
    App.Print("You cannot challenge yourself (try /oa ping to test the line).")
  end
  return ok
end

function App.AcceptChallenge()
  if not mayDuel() then return end
  if not App.session:AcceptChallenge() then App.Print(FINISH_FIRST) end
end

function App.Rematch()
  local s = App.session
  if not mayDuel() then return end
  if s.opponent == Practice.BOT then return App.Practice(s.game) end
  if not App.MayReach(s.opponent) then return end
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

-- Who plays? The opponent chosen under Challenge: a name and, when in the group, the
-- member; nil: nobody yet. A member who has left the group is no longer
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

-- Chooses name (as typed; nil: nobody). false when it is no possible opponent.
function App.ChooseOpponent(name)
  if name ~= nil then
    name = properName(name)
    if name == "" then return false end
    if Session.SameName(name, App.me) then
      App.Print("You cannot challenge yourself (try /oa ping to test the line).")
      return false
    end
    if not App.MayReach(name) then return false end
  end
  chosen = name and { name = name } or nil
  if name then App.AskGroup(true) end
  ns.Tab.Refresh()
  return true
end

-- Whether no message of ours gets to name: they are on another realm and not in my group (Retail). On Forever
-- nobody knows that of a whole name.
function App.Unreachable(name)
  return ns.Names.realms and not ns.Names.Whisperable(name) and memberNamed(name) == nil or nil
end

-- The same for a name about to be asked something, and says so.
function App.MayReach(name)
  if not App.Unreachable(name) then return true end
  App.Print(short(name) .. " is on another realm. Arcade reaches them once you are in a group together.")
  return false
end

function App.GroupChanged()
  membersAt = nil
  ns.Tab.Refresh()
end

-- Whether name is a friend of mine: who may come to my night without being asked.
local FRIENDS_FOR = 5
local friends, friendsAt = {}, nil
function App.IsFriend(name)
  local now = Game.Now()
  if not friendsAt or now - friendsAt >= FRIENDS_FOR then
    friends, friendsAt = {}, now
    for _, f in ipairs(Game.Friends()) do if not f.unreachable or ns.Names.realms then friends[f.name:lower()] = true end end
  end
  return friends[name:lower()] == true
end

-- The game night (Core/Tables.lua): two to ten players ----------------------------------------

-- The window a game for everybody is played in: the race is played in Solitaire's.
local function tableWindow(key) return key == "murlocs" and ns.MurlocWindow or key == "demon" and ns.DemonWindow or ns.SolitaireWindow end

local function hideWindows(but)
  for _, window in ipairs({ ns.SolitaireWindow, ns.DemonWindow, ns.MurlocWindow or ns.DemonWindow }) do
    if window ~= but then window.Hide() end
  end
end

local TABLE_KEY = { murlocs = "murlocWindow", demon = "demonWindow", group = "solitaireWindow" }

-- All windows of a game night stand where the last one stood, as if it were one window.
local stands = "nightWindow"
function App.Stand(key)
  local both = { nightWindow = true, murlocWindow = true }
  ns.Resize.Share(stands, key, both[stands] and both[key])
  stands = key
end

-- Whether the round has a window for me: I play in it, or I look on where that can be done.
local function tableToSee(m) return m ~= nil and not m.pairs and (m.me ~= nil or m.key == "murlocs") end

function App.ShowTable()
  local m = App.tables:Match()
  if m and m.pairs then return m.me and App.ShowWindow() end
  if not tableToSee(m) then return end
  hideWindows(tableWindow(m.key))
  App.Stand(TABLE_KEY[m.key])
  ns.NightWindow.Hide()
  if App.session.phase == "over" then App.session:Close() end
  App.watch = nil
  ns.Duel.Hide()
  ns.GameWindow.Refresh() -- closes itself
  tableWindow(m.key).ShowTable(App.tables)
  ns.Strip.Refresh()
end

-- The window of what I play now.
function App.ShowGame()
  if App.session:InDuel() then App.ShowWindow() else App.ShowTable() end
end

-- Whether the window of what I play is open.
function App.PlayingShown()
  local m = App.tables:Match()
  return App.WindowShown() or (tableToSee(m) and tableWindow(m.key).TableShown()) or false
end

-- Whether there is a game of the night to go back to (or to look on at) now.
function App.GameOn()
  if App.InNightMatch() and App.session:InDuel() or App.watch then return true end
  local m, T = App.tables:Match(), App.tables:Table()
  return tableToSee(m) and T ~= nil and m.table == T.id and not m.over and not m.quit
end

-- Opens the game night: on one of its tabs ("play", "players", "tonight"), else what is on now, the game or the choice of
-- the next one. The Hub and the game's window make room for it.
function App.OpenNight(tab)
  if not App.tables:Table() then -- it starts in the Arcade tab
    OmnyForever.OpenHub("Arcade")
    return ns.Tab.Show("night")
  end
  if OmnyForeverHub then OmnyForeverHub:Hide() end
  if tab == nil and App.GameOn() then
    if App.watch then
      ns.NightWindow.Hide()
      return ns.GameWindow.Show()
    end
    return App.ShowGame()
  end
  local m = App.tables:Match()
  if tableToSee(m) then tableWindow(m.key).Hide() end
  if App.InNightMatch() or App.watch then
    ns.GameWindow.Hide()
    ns.Duel.Hide()
  end
  App.Stand("nightWindow")
  ns.NightWindow.Show(tab or "play")
end

-- A click on a tab of the night's title bar.
function App.NightTab(tab)
  if tab == "play" then App.OpenNight() else App.OpenNight(tab) end
end

local function refreshTables()
  local m = App.tables:Match()
  if tableToSee(m) then tableWindow(m.key).RefreshTable(App.tables) end
  if App.InNightMatch() or App.watch then
    ns.GameWindow.Refresh()
    ns.Duel.Refresh()
  end
  ns.Strip.Refresh()
  ns.Tab.Refresh()
end

-- A round is over: its sound, and a line in the Stats when somebody else took part. The matches of a
-- round in pairs have had both already (onEnded).
local function onRoundOver(m)
  if m.pairs or not m.me then return end
  local others, first, place, count, names, gone = false, nil, nil, 0, {}, m.quit
  for i, name in ipairs(m.names) do if i ~= m.me and not Tables.IsDummy(name) then others = true end end
  for i, x in ipairs(App.tables:Standings()) do
    names[i] = { name = x.name, place = x.place, me = x.seat == m.me or nil }
    if x.seat == m.me then place = x.place end
    if x.place == 1 then first, count = x, count + 1 end
    gone = gone or x.gone or x.how == "g"
  end
  local result = place ~= 1 and "loss" or count > 1 and "draw" or "win"
  if not m.quit then App.Sound(result == "loss" and "loss" or "win") end
  if others and first and App.stats then
    local game = App.tables:Game()
    App.stats:RecordTable(m.key, result, game.Detail and game.Detail(App.tables, m), { place = place, names = names, id = m.id,
      -- A round somebody gave up in its first minute is worth nothing if it ended with that, and never to them.
      early = ns.Level.Early({ gaveUp = gone, secs = (m.quitAt or m.overAt) - m.startAt }) })
  end
end

-- My match of a round in pairs begins.
local function onDuel(d)
  hideWindows()
  local s, ok = App.session, nil
  if App.InNightMatch() and s:InDuel() then s:CallOff("noresponse") end -- the last one, which the other side never began
  if d.dummy then
    if not s:InDuel() then
      newDummy()
      bot:Join(App.me, d.game, d.id, 3 - d.side)
      ok = s:Join(Practice.BOT, d.game, d.id, d.side)
    end
  else ok = s:Join(d.opponent, d.game, d.id, d.side) end
  if not ok then ns.Duels.Ended(App.tables, "off") end -- a Challenge of mine goes on
end

-- Whether a match of the night I am in is about to begin here: the other client was faster.
function App.ExpectsMatch(from, id)
  local T = App.tables and App.tables:Table()
  if not Tables.SeatOf(T, from) then return false end
  local round = T and type(id) == "string" and tonumber(id:match("^n" .. T.id .. "%.(%d+)%.%d+$"))
  return round ~= nil and round >= T.round
end

local function onTables(kind, data)
  if not App.tables then return end
  local T = App.tables:Table()
  if kind == "opened" then
    if not App.Setting("dnd") and not T and not App.tables:Playing() then
      App.Print(short(data.host) .. " has started a game night. "
        .. (App.links and Game.Link("join", data.id, "|cffb98cf5[Join]|r") or "Join in the Arcade tab or with /oa join."))
    end
  elseif kind == "call" then
    App.Sound("reveal")
    -- A closed window opens again for a new round, but not for whoever has a break or plays something else.
    if not App.tables:Out() then
      openGame(function() if T and T.state == "call" and App.tables:Table() == T then App.OpenNight("play") end end)
    end
  elseif kind == "begin" then
    local watched = App.watch ~= nil
    App.watch = nil
    ns.GameWindow.Refresh() -- closes itself
    if watched and data.pairs and not data.pair and not Game.InCombat() then App.WatchPair(1) end
    if data.me and not data.pairs then
      App.session:CancelChallenge()
      if App.session:InDuel() then App.tables:Quit() -- a Challenge of mine goes on
      else openGame(App.ShowTable) end
    elseif tableToSee(data) and ns.NightWindow.IsShown() then App.ShowTable() end
  elseif kind == "over" then onRoundOver(data)
  elseif kind == "refused" then App.invites:Done(data)
  elseif kind == "duel" then onDuel(data)
  elseif kind == "giveup" then
    if App.InNightMatch() and App.session:InDuel() then App.session:Surrender("left") else ns.Duels.Ended(App.tables, "off") end
  elseif kind == "alone" then
    if App.InNightMatch() then App.session:CallOff("noresponse") end
  elseif kind == "late" then App.Sound("no")
  elseif kind == "note" then
    local m = App.tables:Match()
    if not (m and m.me and not m.pairs and (m.quit or tableWindow(m.key).TableShown())) then App.Print(data.text) end
  end
  -- The round knows how my match ended before it began here: the other side could not join it.
  local m, s = App.tables:Match(), App.session
  if m and m.pair and m.res[m.pair] ~= "-" and s.phase == "class" and s.id == ns.Duels.Id(m) then s:CallOff("noresponse") end
  refreshTables()
end

local NO_SEAT = { gone = "That game night is over, or the invitation is gone.", busy = "You are in a game night already.", full = "All seats are taken." }

-- Who may come to my nights without an invitation (Tables:SetAccess): as it was set last.
function App.NightAccess() return type(OmnyArcadeDB) == "table" and OmnyArcadeDB.nightAccess == "i" and "i" or "g" end
function App.SetNightAccess(access)
  OmnyArcadeDB.nightAccess = access
  App.tables:SetAccess(access)
  ns.NightWindow.Refresh()
end

function App.StartNight()
  local key = Tables.GameOf(OmnyArcadeDB.nightGame or "") and OmnyArcadeDB.nightGame or Tables.ORDER[1] -- what we played last
  if App.tables:Open(Setup.Next(key), App.NightAccess()) then return true end
  App.Print(App.tables:Playing() and ROUND_FIRST or NO_SEAT.busy)
  return false
end

-- Joins the night of an id, also one I am only invited to. One of my own with nobody else in it gives way.
function App.JoinNight(id)
  local T = App.tables:Table()
  if T and T.id == id then return true end
  if T and T.mine and not App.tables:Playing() then
    local alone = true
    for _, seat in ipairs(T.seats) do if not Tables.IsDummy(seat.name) and not Session.SameName(seat.name, App.me) then alone = false end end
    if alone then App.tables:Leave() end
  end
  local invited = App.invites:Mine(id)
  local ok, why
  if invited then ok, why = App.tables:Await(id, invited.from, invited.game) else ok, why = App.tables:Sit(id) end
  if not ok then App.Print(NO_SEAT[why] or NO_SEAT.gone) end
  return ok
end

-- All windows of the night go with it.
local function closeNight()
  local m = App.tables:Match()
  if tableToSee(m) then tableWindow(m.key).Hide() end
  if App.watch then ns.GameWindow.Leave() end
  if App.InNightMatch() then
    ns.GameWindow.Hide()
    ns.Duel.Hide()
  end
  ns.NightWindow.Hide()
end

-- I go, also out of a running round: a dummy plays on there. The next seat is host then.
function App.LeaveNight()
  local heir = App.tables:Heir()
  closeNight()
  App.tables:Leave()
  if heir then App.Print("You left. " .. short(heir) .. " hosts the game night now.") end
end

-- The same with the question first, where one is needed (UI/NightBar.lua).
function App.AskLeaveNight()
  if App.tables:Heir() or App.tables:Playing() then
    App.OpenNight("tonight")
    ns.NightWindow.nb:AskLeave()
  else App.LeaveNight() end
end

function App.EndNight()
  closeNight()
  App.tables:End()
end

-- The host picks the next game.
function App.PickGame(key)
  local T = App.tables:Table()
  if not T or not T.mine then return end
  OmnyArcadeDB.nightGame = key
  App.tables:Pick(Setup.Next(key))
  ns.Tab.Refresh()
end

-- Looking on at a pair of the running round (Core/Watch.lua).
function App.CanWatch(pair)
  local m = App.tables:Match()
  return m ~= nil and m.pairs ~= nil and not m.over and pair ~= m.pair and m.res[pair] ~= nil and Games.Get(m.game).board == true
end

function App.WatchPair(pair)
  if not App.CanWatch(pair) then return end
  if App.session:InDuel() then return App.Print(FINISH_FIRST) end
  if not ns.Duels.Watch(App.tables, pair) then return end
  local m = App.tables:Match()
  local p = ns.Duels.List(m)[pair]
  local names = {}
  for side = 1, 2 do names[side] = short((m.names[p[side]]:gsub("[<>]", ""))) end
  App.session:Close()
  hideWindows()
  ns.NightWindow.Hide()
  ns.Duel.Hide()
  App.Stand("gameWindow")
  App.watch = ns.Watch.New({ id = "w" .. m.id .. "." .. pair, game = m.game, names = names, film = m.film[pair], now = Game.Now })
  App.watch.pair, App.watch.match = pair, m
  ns.GameWindow.Show()
end

function App.StopWatching()
  if App.watch then ns.Duels.Watch(App.tables, nil) end
  App.watch = nil
end

local function tickWatch()
  local w = App.watch
  if not w then return end
  local moved = w:Tick()
  if w.match.res[w.pair] ~= "-" and w:Ended(w.match.res[w.pair], w.match.info[w.pair][1]) then moved = true end
  if moved then ns.GameWindow.Refresh() end
end

-- The result of a round stands for some seconds, then the window goes on to the choice of the next game.
local RESULT_FOR = 9
local function tickResult()
  local m, T = App.tables:Match(), App.tables:Table()
  if not tableToSee(m) or not m.over or m.shown or not T or T.id ~= m.table then return end
  if Game.Now() - m.overAt < RESULT_FOR then return end
  m.shown = true
  if tableWindow(m.key).TableShown() then App.OpenNight("play") end
end

local function newTables()
  App.tables = Tables.New({ me = App.me, now = Game.Now, random = Game.Random, say = Comm.Reach, room = Comm.RoomFor, notify = onTables, locked = Comm.Locked, friend = App.IsFriend,
    status = function()
      if App.session:InDuel() and not App.InNightMatch() then return "d" end
      return Game.InCombat() and "c" or Game.Away() and "a" or nil
    end,
    member = function(name)
      return Game.InGroup() and memberNamed(name) ~= nil
    end })
  local saved = OmnyArcadeDB.table
  OmnyArcadeDB.table = nil
  if saved and App.tables:Restore(saved, Game.ServerTime()) and App.tables:Playing() then Game.After(1, function() openGame(App.ShowTable) end) end
  App.links = Game.OnLink(function(what, id)
    if what == "join" and App.JoinNight(id) then App.OpenNight() end
  end)
end

-- In no group for some seconds (names and the group can be unreadable for a moment): the game nights of others are
-- gone, but for the one I sit in.
local ALONE_FOR = 5
local aloneSince
local function tickTables()
  if Game.InGroup() then aloneSince = nil
  else
    aloneSince = aloneSince or Game.Now()
    if aloneSince >= 0 and Game.Now() - aloneSince >= ALONE_FOR then
      aloneSince = math.huge -- once
      App.tables:GroupLeft()
    end
  end
  App.tables:Tick()
  tickResult()
  tickWatch()
  ns.Strip.Refresh()
  runHooks("tick", Game.Now())
  Comm.Pump()
end

-- The opponent of the Duel or Challenge as the tab writes the name.
function App.OpponentName()
  local name = App.session.opponent
  return name == Practice.BOT and "the Training Dummy" or short(name)
end

-- The Hub's line about the Module: what goes on, else who is ready.
function App.Status()
  local s, t = App.session, App.tables
  if not s or not t then return nil end
  if s.incoming then return short(s.incoming.from) .. " challenges you to " .. Games.Get(s.incoming.game).name end
  if s:InDuel() then return s:Game().name .. " with " .. App.OpponentName() end
  if s.phase == "challenging" then return "Challenge to " .. s:Game().name .. " sent to " .. App.OpponentName() end
  local T, theirs = t:Table(), t:List()[1]
  local name = T and T.key and Tables.GameName(T.key)
  if T and T.state == "run" then return "Game night: " .. name .. " is running" end
  if T and T.state == "call" then return "Game night: " .. name .. " starts" end
  if T and T.mine then return "Game night: " .. (name and name .. " is next" or "you pick the game") end
  if T then return "Game night: " .. (name and name .. " is next" or short(T.host) .. " picks the game") end
  local invited = App.invites and App.invites.mine[1]
  if invited then return short(invited.from) .. " invites you to a game night" end
  if theirs then return short(theirs.host) .. " has a game night, " .. #theirs.seats .. " there" end
  local ready, now = 0, Game.Now()
  for _, member in ipairs(App.Members()) do
    if App.lobby:Status(member.name, now) == "ready" then ready = ready + 1 end
  end
  local aside = App.SideStatus and App.SideStatus() -- Wire/Side.lua
  if aside then return aside end
  if ready > 0 then return ready .. (ready == 1 and " player" or " players") .. " ready in your group" end
  return "Games for your group, for two and for one   /oa"
end

local function myStatus()
  local s = App.session
  if s and (s:InDuel() or s.phase == "challenging") or App.tables:Playing() then return "busy" end
  if App.Setting("dnd") then return "dnd" end
  return "ready"
end

-- The scores of others (Core/Others.lua) ---------------------------------------------------------

local function newOthers()
  App.others = ns.Others.New({
    db = OmnyArcadeDB, now = Game.Now, time = Game.ServerTime, send = Comm.Quietly,
    today = function() return ns.Daily.Number(Game.ServerTime()) end,
    mine = function() return ns.Others.Mine(App.stats, Game.Class(), App.profile and App.profile:Text()) end,
    share = function() return App.Setting("share") end,
  })
end

-- Asks a player by name (as typed) for the scores. The full name, nil when it is none.
function App.LookUp(name)
  name = properName(name)
  if name == "" or Session.SameName(name, App.me) then return nil end
  if not App.Unreachable(name) then App.others:LookUp(name) end
  return name
end

-- /oa ping: the time a ping went to each name.
local pings = {}

-- Who reads which message: { [type] = { fn, any, via } }.
local handlers = {}

-- fn(from, fields, channel, msg) gets every message of msgType (Protocol.lua). Only those of my own protocol
-- version and never my own ones, unless opts.any; opts.via: only what came as a "WHISPER" or over the "GROUP".
-- What nobody reads and was whispered is the Session's.
function App.OnMessage(msgType, fn, opts)
  assert(Protocol.FIELDS[msgType], "unknown message type " .. tostring(msgType))
  assert(not handlers[msgType], msgType .. " has a reader already")
  handlers[msgType] = { fn = fn, any = opts and opts.any, via = opts and opts.via }
end

local function onMessage(channel, from, text)
  local msg = Protocol.Decode(text)
  if not msg then return end
  local h = handlers[msg.type]
  if not h then
    if channel == "WHISPER" then App.session:Receive(from, text) end
    return
  end
  if not h.any and (msg.version ~= Protocol.VERSION or Session.SameName(from, App.me)) then return end -- /oa ping to myself
  if h.via and h.via ~= ((channel == "PARTY" or channel == "RAID" or channel == "INSTANCE_CHAT") and "GROUP" or channel) then return end
  h.fn(from, msg.fields, channel, msg)
end

App.OnMessage("PING", function(from, _, channel)
  if Session.SameName(from, App.me) then
    if channel ~= "WHISPER" then return end -- our own group ping
  elseif not App.lobby:MayAnswer(from, Game.Now(), memberNamed(from) ~= nil) then return end
  local pong = Protocol.Encode("PONG", myStatus())
  Comm.Whisper(from, pong)
  runHooks("said", from, pong)
  App.others:SendVersion(from, Game.Version())
  App.tables:ShowTo(from)
  -- My result in today's daily deal, once it is solved.
  local number, moves, secs = raceWindow("DailyResult")
  if number and App.Setting("share") then Comm.Whisper(from, Protocol.Encode("DAY", number, moves, math.floor(secs))) end
end, { any = true })

App.OnMessage("PONG", function(from, f, _, msg)
  local now = Game.Now()
  App.lobby:Heard(from, f[1], msg.version, now)
  App.others:HeardPong(from)
  if pings[from] then
    App.Print(string.format("Pong from %s after %.2f s (status %s, version %s).", short(from), now - pings[from], tostring(f[1]), tostring(msg.version)))
    pings[from] = nil
  end
  ns.Tab.Refresh()
end, { any = true })

App.OnMessage("DAY", function(from, f)
  App.lobby:HeardDaily(from, f[1], f[2], f[3])
  if not Session.SameName(from, App.me) then App.others:HeardDaily(from, f[1], f[2], f[3]) end
  ns.Tab.Refresh()
end, { any = true })

App.OnMessage("VER", function(from, f)
  App.lobby:HeardVersion(from, f[1], Game.ServerTime())
  App.others:HeardVersion(from, f[2])
  ns.Tab.Refresh()
end, { via = "WHISPER" })

for _, msgType in ipairs({ "ASK", "STA", "DYS" }) do
  App.OnMessage(msgType, function(from, f)
    App.others:Receive(from, msgType, f)
    ns.Tab.Refresh()
  end, { via = "WHISPER" })
end

for msgType in pairs(Tables.TYPES) do
  App.OnMessage(msgType, function(from, f) App.tables:Receive(from, msgType, f) end)
end

-- Events and timers -----------------------------------------------------------------------------

local ticker = CreateFrame("Frame")
local elapsed, tableElapsed = 0, 0
-- The Dummies think a little every frame: about a board game's turn, or their moves at a table.
local THINK_MS = 3
local function think(step)
  local start = Game.Clock()
  while step() do
    if not start or (Game.Clock() or 0) - start >= THINK_MS then return end
  end
end

local function thinkDummy() return dummy:Think() end
local function thinkTable() return ns.Dummies.Think(App.tables) end

ticker:SetScript("OnUpdate", function(_, dt)
  if dummy then think(thinkDummy) end
  if App.tables then
    if App.tables:Playing() then think(thinkTable) end
    tableElapsed = tableElapsed + dt
    if tableElapsed >= 0.1 then
      tableElapsed = 0
      tickTables()
    end
  end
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
events:RegisterEvent("PLAYER_REGEN_ENABLED")
events:SetScript("OnEvent", function(_, event)
  if event == "PLAYER_LOGIN" then
    -- Per account: settings, Stats, the Duel window's and the popup's positions.
    if type(OmnyArcadeDB) ~= "table" then OmnyArcadeDB = {} end
    App.stats = ns.Stats.Open(OmnyArcadeDB, Game.Time)
    newOthers()
    newPlayerSession()
    newTables()
    Comm.Init(onMessage)
    runHooks("login")
  elseif event == "PLAYER_LOGOUT" then
    -- A reload or logout ends a running Duel without a result and answers
    -- what waits for an answer. A seat in a game night outlasts a reload.
    local s = App.session
    if not s then return end
    OmnyArcadeDB.table = App.tables:Export(Game.ServerTime())
    if s:InDuel() then s:CallOff("left") end
    s:CancelChallenge()
    s:DeclineChallenge("declined")
    runHooks("logout")
    Comm.Flush()
  elseif event == "GROUP_ROSTER_UPDATE" then
    App.GroupChanged()
  elseif event == "PLAYER_REGEN_ENABLED" and waiting then
    local show = waiting
    waiting = nil
    if App.session:InDuel() or App.tables:Table() then show() end
  end
end)

-- Commands ----------------------------------------------------------------------------------------

local command = {}
App.Commands = command -- name -> fn(rest)

-- Opens my night, with a game or without; also as /oa table, as it was called before.
function command.night(rest)
  local key = rest:lower()
  key = key == "race" and "group" or key
  if App.tables:Table() or App.StartNight() then
    if Tables.GameOf(key) then App.PickGame(key) end
    App.OpenNight()
  end
end
command.table = command.night

function command.join(rest)
  for _, i in ipairs(App.invites.mine) do
    if rest == "" or i.from:lower():find(rest:lower(), 1, true) then
      if App.Accept(i.id) then App.OpenNight() end
      return
    end
  end
  for _, T in ipairs(App.tables:List()) do
    if not T.mine and (rest == "" or T.host:lower():find(rest:lower(), 1, true)) then
      if App.JoinNight(T.id) then
        App.Print("You are in the game night of " .. short(T.host) .. ". " .. short(T.host) .. " picks the games.")
        App.OpenNight()
      end
      return
    end
  end
  App.Print("No game night" .. (rest ~= "" and " by that name" or " of your group or friends, and no invitation") .. ". Start one: /oa night.")
end

function command.leave()
  if App.tables:Table() then App.LeaveNight() else App.Print("You are in no game night.") end
end

function command.stats(rest)
  OmnyForever.OpenHub("Arcade")
  ns.Tab.Show("scores")
  if rest == "" then ns.Scores.Show("overview") else ns.Scores.LookUp(rest) end
end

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
  print("  " .. Comm.Describe())
  local t = App.tables
  local T, m = t:Table(), t:Match()
  print(string.format("  game nights = %d, mine = %s (%s, %s, host %s, epoch %s, round %s, %d seats, %d ready, out %s), links = %s", #t:List(), T and T.id or "-",
    T and T.game or "-", T and T.state or "-", T and T.host or "-", T and T.epoch or "-", T and T.round or "-", T and #T.seats or 0, T and Tables.Ready(T) or 0, tostring(t:Out()),
    tostring(App.links)))
  if m then
    local seats = {}
    for i, name in ipairs(m.names) do seats[i] = string.format("%s %.0f s ago", name, t:Silent(m, i)) end
    print(string.format("  round = %s (%s), seat %s, over = %s, heard: %s", m.id, m.game, tostring(m.me), tostring(m.over), table.concat(seats, ", ")))
  end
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
  .. "/oa practice [game] - Practice vs Bot (games: shove, boom, hockey, hooligans, gauntlet, race, cards), "
  .. "/oa side - your side games, /oa five [name], /oa zeppelins [name] or /oa tictactoe [name] - invite a player (or your target) to Four or Five in a Row, Zeppelin Hunt or Tic-Tac-Toe, "
  .. "/oa night [game] - start a game night for two to ten (also murlocs, demon), /oa invite [name] - invite a player (or your target) to it, /oa join [name] - join one, /oa leave - leave it, /oa stats [name] - your scores, or somebody else's, /oa profile - your icon and level, /oa solitaire - Darkmoon Solitaire, "
  .. "/oa show - show the running game's window, /oa ping [name] - test the line (yourself by default), "
  .. "/oa debug - checks"

SLASH_OMNYARCADE1 = "/oa"
SLASH_OMNYARCADE2 = "/omnyarcade"
SlashCmdList.OMNYARCADE = function(msg)
  local cmd, rest = (msg or ""):match("^%s*(%S*)%s*(.-)%s*$")
  cmd = (cmd or ""):lower()
  if cmd == "" then OmnyForever.OpenHub("Arcade")
  elseif command[cmd] then command[cmd](rest)
  elseif cmd == "duel" then
    local game, others = rest:match("^(%S+)%s*(.*)$")
    game = game and Games.ForDuel(game:lower()) and game:lower() or nil
    if game then rest = others end
    local name = rest ~= "" and rest or Game.TargetPlayer()
    if not name then App.Print("/oa duel <name>, or target a player first.") return end
    App.Challenge(name, game and Setup.Next(game))
  elseif cmd == "practice" then App.Practice(Games.ForDuel(rest:lower()) and Setup.Next(rest:lower()) or nil)
  elseif cmd == "solitaire" then ns.SolitaireWindow.Show()
  elseif cmd == "show" then
    if App.tables:Playing() then App.ShowGame()
    elseif App.session.phase == "idle" or App.session.phase == "challenging" then App.Print("No Duel to show.")
    else App.ShowWindow() end
  elseif cmd == "ping" then
    local name = rest ~= "" and properName(rest) or App.me
    if not App.MayReach(name) then return end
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
