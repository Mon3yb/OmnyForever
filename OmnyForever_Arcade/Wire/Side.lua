-- Arcade: wiring of the side games: the message SG, saving, settings and commands (through the hooks at the
-- top of Main.lua), and the one list of everybody one could play with. The rules are in Core/Side.lua, the
-- window in UI/SideWindow.lua, the sub-tab in UI/Side.lua.
--   App.side                 the player's games (Core/Side.lua), nil until the client tells who the player is
--   App.People()             everybody one could play with (Lobby:People), read again every PEOPLE_FOR seconds
--   App.AskFriends()         call it while such a list is open: friends who are online are asked, one after another
--   App.AskOne(name)         asks one player by whisper whether they have Omny Arcade
--   App.InviteAside(name, text, class)   invites to a side game; true when it is out
local _, ns = ...

local App, Game, Comm, Side = ns.App, ns.Game, ns.Comm, ns.Side
local Protocol, Session, Tables, Window = ns.Protocol, ns.Session, ns.Tables, ns.SideWindow
local short = ns.Style.Short

App.AddSetting({ key = "sideFade", name = "Side games step back in a fight", default = true,
  text = "In combat their window turns pale and clicks go through it. Hold Alt to play." })
App.AddSetting({ key = "sideSounds", name = "Sounds of the side games",
  text = "A soft one when the other player has moved. Never in combat." })
App.AddSetting({ key = "sideGuild", name = "Guild members in the lists",
  text = "Under Side games and in the Game Night's window: who is online. Nobody in your guild is asked or told anything unless you invite them." })

ns.Tab.AddView({ key = "side", name = "Side games", view = ns.SideTab, before = "solo" })

-- Everybody one could play with ---------------------------------------------------------------------------

local PEOPLE_FOR, ROSTER_EVERY = 2, 30
local people, peopleAt = {}, nil
local rosterAt = -100

local function recent()
  local list = {}
  for _, r in ipairs(App.stats and App.stats:Recent() or {}) do
    for _, p in ipairs(r.names or { { name = r.opponent } }) do
      if type(p.name) == "string" and not Tables.IsDummy(p.name) then list[#list + 1] = { name = p.name } end
    end
  end
  return list
end

function App.People()
  local now = Game.Now()
  if peopleAt and now - peopleAt < PEOPLE_FOR then return people end
  peopleAt = now
  local before = recent()
  for _, p in ipairs(before) do p.unreachable = App.Unreachable(p.name) end
  local sources = { { from = "group", list = App.Members() }, { from = "friend", list = Game.Friends() }, { from = "recent", list = before } }
  if App.Setting("sideGuild") then
    if now - rosterAt >= ROSTER_EVERY then
      rosterAt = now
      Game.AskGuildRoster()
    end
    sources[4] = { from = "guild", list = Game.GuildMembers() }
  end
  people = App.lobby:People(sources, now, App.me)
  return people
end

function App.AskOne(name)
  App.lobby:AskedOne(name, Game.Now())
  peopleAt = nil
  Comm.Quietly(name, "ping", Protocol.Encode("PING"))
end

function App.AskFriends()
  if Game.InCombat() or Comm.Locked() then return end
  local name = App.lobby:NextFriend(App.People(), Game.Now())
  if name then App.AskOne(name) end
end

-- The games -------------------------------------------------------------------------------------------------

local function gameName(g) return ns.Games.Get(g.game).name end

local function sound(what)
  if App.Setting("sideSounds") and not Game.InCombat() then Game.Sound(what) end
end

local SAY = {
  invited = function(g) return short(g.who) .. (g.phase == "o" and " is still playing " .. gameName(g) .. " with you." or " invites you to " .. gameName(g) .. ".") .. " It waits under Side games: /oa side" end,
  answered = function(g) return short(g.who) .. " plays " .. gameName(g) .. " with you." end,
  refused = function(g) return short(g.who) .. (g.reason == "version" and " has an Omny Arcade without " .. gameName(g) .. "." or " does not want to play " .. gameName(g) .. " now.") end,
  closed = function(g) return short(g.who) .. " has closed " .. gameName(g) .. "." end,
  cheated = function(g) return gameName(g) .. " with " .. short(g.who) .. " is called off: the map does not fit the answers. The board counts for nobody." end,
  lost = function(g) return gameName(g) .. " with " .. short(g.who) .. " is called off: one of the maps is lost, as after a crash. The board counts for nobody." end,
}
local SOUND = { invited = "challenge", answered = "reveal", moved = "pick" }

local function notify(kind, g)
  if SAY[kind] then App.Print(SAY[kind](g)) end
  if SOUND[kind] then sound(SOUND[kind]) end
  if kind ~= "changed" and kind ~= "restored" then Window.News(g) end
  if kind == "restored" then Window.Note(g, "Restored from " .. short(g.who):match("^%S+") .. "'s copy") end
  Window.Refresh()
  ns.Tab.Refresh()
end

local function onResult(r)
  if r.result ~= "draw" then sound(r.result) end
  if not App.stats then return end
  local early = ns.Level and ns.Level.Early and ns.Level.Early({ gaveUp = r.gaveUp, rounds = r.rounds }) or nil
  App.stats:Record({ result = r.result, game = r.game, opponent = r.opponent, rounds = r.rounds, time = Game.Time(), detail = r.detail,
    id = r.id, early = early })
  local gain = App.GainOf(r.id)
  for _, feat in ipairs(gain and gain.feats or {}) do App.Print("New: " .. feat.name .. ", a gold icon and a title under Profile.") end
end

local lockedNow, enteredAt = false, nil

local function start()
  if App.side or not App.me then return end
  local db = OmnyArcadeDB
  if type(db.arcade) ~= "table" then db.arcade = {} end
  App.lobby:Keep(db.arcade)
  App.side = Side.New({
    me = App.me, db = db, now = Game.Now, time = Game.ServerTime, random = Game.Random,
    cast = function(name, key, make)
      Comm.line:Cast({ name }, key, make)
      -- Whom I play with, or have invited, sees my icon; whoever only wants something of me does not.
      local g = App.side and App.side:Find(key:sub(3))
      if g and App.profile and (g.phase == "p" or g.phase == "i" and g.seat == 1) then App.profile:Owe(name) end
    end,
    forget = function(name, key) Comm.line:Forget({ name }, key) end,
    hold = function() return lockedNow or Comm.Locked() end,
    may = function(name)
      if Game.IsIgnored(name) then return "ignored" end
      return App.Setting("dnd") and "dnd" or nil
    end,
    notify = notify, result = onResult,
  })
  enteredAt = Game.Now()
  Window.Restore()
end

App.On("login", start)

App.On("tick", function()
  start()
  if not App.side then return end
  local was = lockedNow
  lockedNow = Comm.Locked()
  if was and not lockedNow then App.side:Resync() end -- what they sent in the fight may be lost
  App.side:Tick()
  Window.Tick()
end)

App.OnMessage("SG", function(from, fields) if App.side then App.side:Receive(from, fields) end end, { via = "WHISPER" })

-- Somebody has shown up: what they have not confirmed yet is said again.
function Comm.onState(name, state)
  if App.side and state == "here" then App.side:Nudge(name) end
end

-- Friends who have just come online are there, too.
local online = {}
local function lookAtFriends()
  if not App.side or not App.side.games[1] then return end
  for _, f in ipairs(Game.Friends()) do
    if f.online and online[f.name] == false then
      Comm.line:Seen(f.name)
      App.side:Nudge(f.name)
    end
    online[f.name] = f.online
  end
end

local events = CreateFrame("Frame")
for _, event in ipairs({ "PLAYER_ENTERING_WORLD", "FRIENDLIST_UPDATE", "BN_FRIEND_INFO_CHANGED", "PLAYER_REGEN_DISABLED", "PLAYER_REGEN_ENABLED", "MODIFIER_STATE_CHANGED" }) do
  pcall(events.RegisterEvent, events, event)
end
events:SetScript("OnEvent", function(_, event)
  if not App.side then return end
  if event == "PLAYER_ENTERING_WORLD" then
    if Game.Now() - enteredAt > 5 then App.side:Resync() end -- a loading screen; the login itself asks already
  elseif event == "FRIENDLIST_UPDATE" or event == "BN_FRIEND_INFO_CHANGED" then lookAtFriends()
  else Window.Tick() end
end)

-- What the player asks for -------------------------------------------------------------------------------------

local WHY = { self = "That is one of your own characters.", full = "You have four side games already. Close one first: right-click its tab." }

function App.SideFull() App.Print(WHY.full) end

function App.InviteAside(name, text, class)
  if not App.side or not App.MayReach(name) then return false end
  local g, why, there = App.side:Invite(name, text, class)
  if not g and not there then
    App.Print(WHY[why] or "That did not work.")
    return false
  end
  Window.Show((g or there).id)
  return true
end

-- The Hub's line: whose move it is.
function App.SideStatus()
  if not App.side then return nil end
  local mine, waiting = App.side:MyMoves(), nil
  for _, g in ipairs(App.side.games) do if App.side:Waits(g) then waiting = waiting or g end end
  if waiting then return short(waiting.who) .. " invites you to " .. gameName(waiting) end
  if #mine == 1 then return (App.side:Placing(mine[1]) and "Your fleet waits: " or "Your move: ") .. gameName(mine[1]) .. " with " .. short(mine[1].who) end
  if #mine > 1 then return "Your move in " .. #mine .. " side games" end
end

local function openTab()
  OmnyForever.OpenHub("Arcade")
  ns.Tab.Show("side")
end
App.OpenSide = openTab

function App.Commands.side()
  if App.side and App.side.games[1] and not Window.IsOpen() then Window.Show() else openTab() end
end

for _, key in ipairs(ns.Games.SIDE) do
  App.Commands[key] = function(rest)
    ns.SideTab.Choose(key)
    local name = rest ~= "" and App.ProperName(rest) or Game.TargetPlayer()
    if name then App.InviteAside(name, ns.SideTab.Text(key)) else openTab() end
  end
end
