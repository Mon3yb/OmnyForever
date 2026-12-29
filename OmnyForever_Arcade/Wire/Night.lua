-- Arcade: wiring of the game night's invitations (Core/Invites.lua), which reach any player who is online, in a group
-- or not. Who gets a seat decides Core/Tables.lua, which App.tables is; the window is UI/NightWindow.lua.
--   App.invites              the invitations, mine and those to me; nil until the login
--   App.Invite(name)         invites a player to my night, and starts one if there is none. true when it is out
--   App.Uninvite(name)       takes that back
--   App.Accept(id), App.Refuse(id)   answers one to me
--   App.InviteWords(i, brief)   what one to me says: "Crazy Murlocs, 2 there"; brief: the game alone
--   App.CanInvite(version)   whether a version of the AddOn knows invitations; nil: unknown
local _, ns = ...

local App, Game, Comm = ns.App, ns.Game, ns.Comm
local Invites, Protocol, Session, Tables = ns.Invites, ns.Protocol, ns.Session, ns.Tables
local Setup = ns.Setup
local short = ns.Style.Short

App.CanInvite = ns.Side.HasThem -- they came with the same version
App.INVITES_NEED = ns.Side.NEEDS

function App.InviteWords(i, brief)
  if brief then return i.game and Tables.GameName((Setup.Read(i.game))) or "No game yet" end
  return (i.game and App.GameWords(i.game) or "no game picked yet") .. ", " .. i.seated .. " there"
end

-- One line in the chat for each, once I am out of the fight.
local untold = {}
local function tellNew()
  if not untold[1] or Game.InCombat() then return end
  local i = table.remove(untold, 1)
  if App.invites:Mine(i.id) ~= i then return end
  App.Print(short(i.from) .. " invites you to a game night: " .. App.InviteWords(i) .. ". "
    .. (App.links and Game.Link("join", i.id, "|cffb98cf5[Join]|r") or "Join in the Arcade tab or with /oa join."))
end

local function refresh()
  ns.NightWindow.Refresh()
  ns.Tab.Refresh()
end

local function notify(kind, i)
  if kind == "invited" then
    untold[#untold + 1] = i
    tellNew()
  elseif kind == "refused" and not ns.NightWindow.IsShown() then
    App.Print(short(i.name) .. (i.state == "dnd" and " does not want to be disturbed." or " does not come to your game night."))
  end
  refresh()
end

App.On("login", function()
  local saved = OmnyArcadeDB.invites
  OmnyArcadeDB.invites = nil
  App.invites = Invites.New({
    me = App.me, now = Game.Now,
    send = function(name, key, text) Comm.line:Cast({ name }, key, function() return text end, { ttl = Invites.LIFE }) end,
    forget = function(name, key) Comm.line:Forget({ name }, key) end,
    may = function(name)
      if Game.IsIgnored(name) then return "ignored" end
      return App.Setting("dnd") and "dnd" or nil
    end,
    notify = notify,
  })
  App.invites:Restore(saved)
end)

App.On("logout", function() OmnyArcadeDB.invites = App.invites and App.invites:Export() end)

for msgType in pairs(Invites.TYPES) do
  App.OnMessage(msgType, function(from, f) App.invites:Receive(from, msgType, f) end, { via = "WHISPER" })
end

App.On("tick", function()
  if not App.invites then return end
  local T = App.tables:Table()
  App.invites:Tick(T and T.mine and T or nil)
  if T and Tables.SeatOf(T, App.me) then App.invites:Done(T.id) end
  tellNew()
end)

-- What the player asks for ----------------------------------------------------------------------------------

-- Whether nobody else has room in a night: dummies give up their seats.
function App.NightFull(T)
  local n = 0
  for _, seat in ipairs(T.seats) do if not Tables.IsDummy(seat.name) then n = n + 1 end end
  return n >= Tables.SEATS
end

function App.Invite(name)
  name = App.ProperName(name)
  if not App.invites or name == "" then return false end
  if Session.SameName(name, App.me) then
    App.Print("You are there already.")
    return false
  elseif not Protocol.IsName(name) or not ns.Names.realms and not ns.Names.Whisperable(name) then
    App.Print(ns.Names.Words().notWhole:format((name:gsub("|", "||"))))
    return false
  elseif not App.MayReach(name) then return false
  elseif App.CanInvite(App.lobby:Known(name)) == false then
    App.Print(short(name) .. " has Omny Arcade " .. App.lobby:Known(name) .. ". Invitations need " .. App.INVITES_NEED .. ".")
    return false
  end
  local T = App.tables:Table()
  if T and not T.mine then
    App.Print("Only " .. short(T.host) .. " can invite to this game night.")
    return false
  end
  if not T and not App.StartNight() then return false end
  T = App.tables:Table()
  if Tables.SeatOf(T, name) then
    App.Print(short(name) .. " is there already.")
    return false
  elseif App.NightFull(T) then
    App.Print("All seats are taken.")
    return false
  elseif not App.tables:Admit(name, true) then
    App.Print("The names at this table are too long together for one more.")
    return false
  end
  App.invites:Invite(name, T)
  if not App.lobby:Known(name) then App.AskOne(name) end -- which version they have, if any
  return true
end

function App.Uninvite(name)
  App.invites:Cancel(name)
  App.tables:Admit(name, false)
end

function App.Accept(id) return App.JoinNight(id) end
function App.Refuse(id) App.invites:Decline(id) end

function App.Commands.invite(rest)
  local name = rest ~= "" and rest or Game.TargetPlayer()
  if not name then return App.Print("/oa invite " .. ns.Names.Words().usage .. ", or target a player first.") end
  if App.Invite(name) then App.Print("Invitation to your game night sent to " .. short(App.ProperName(name)) .. ".") end
end
