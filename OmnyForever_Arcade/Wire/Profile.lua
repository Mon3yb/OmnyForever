-- Arcade: wiring of profiles and levels (Core/Level.lua, Core/Profile.lua): the sub-tab, the message PRO, who hears of
-- mine and when, and what a result has brought.
--   App.profile        the Profile, from the login on
--   App.GainOf(id)     what the match, the race or the round of that id has brought (Profile:Gain), nil: nothing
--   App.Solved()       a deal of Solitaire alone was solved: what it has brought
local _, ns = ...

local App, Game, Comm = ns.App, ns.Game, ns.Comm

ns.Tab.AddView({ key = "profile", name = "Profile", view = ns.ProfilePage, still = true, before = "settings" })

local gains, ids = {}, {} -- the newest few by id

function App.GainOf(id) return id ~= nil and gains[id] or nil end
function App.Solved() return App.profile:Gain() end

-- Runs before the windows show the result: the Stats tell of it while they record it.
local function onResult(_, xp, id)
  local gain = App.profile:Gain()
  gain.early = xp == 0 or nil
  if id == nil then return end
  if gains[id] == nil then ids[#ids + 1] = id end
  gains[id] = gain
  if #ids > 10 then gains[table.remove(ids, 1)] = nil end
end

-- A game runs: its messages have the line to themselves. While both are getting ready there is room.
local function playing()
  local s = App.session
  return s:InDuel() and s.phase ~= "class" or App.tables:Playing()
end

App.On("login", function()
  App.profile = ns.Profile.New({ db = OmnyArcadeDB, me = App.me, class = Game.Class(), others = App.others, now = Game.Now, time = Game.ServerTime,
    scores = function() return ns.Others.Mine(App.stats, Game.Class()) end, share = function() return App.Setting("share") end, playing = playing,
    here = function(name)
      local state = Comm.line:State(name)
      return state == "here" or state == "maybe"
    end,
    send = function(name, key, make) Comm.line:Cast({ name }, key, make, { quiet = true, ttl = 60 }) end })
  App.stats.onResult = onResult
  ns.SideWindow.Refresh() -- it may stand there since a moment ago, without anybody's icon
end)

-- Whoever asks for me, is challenged by me or has challenged me sees my profile next.
local TELLS = { PONG = true, CHAL = true, ACC = true }
App.On("said", function(name, text)
  local msg = App.profile and ns.Protocol.Decode(text)
  if msg and TELLS[msg.type] then App.profile:Owe(name) end
end)

local news = false -- somebody has another icon now
App.OnMessage("PRO", function(from, f)
  if App.profile and App.profile:Hear(from, f) then news = true end
end, { via = "WHISPER" })

-- Everybody with a seat in my night hears it, too, once for every change: my murloc sits at the table with them.
local TELL_EVERY = 3
local toldAt, told = 0, {} -- by name: the profile they had from me
local function tellNight()
  local T = App.tables:Table()
  if not T or T.blank or playing() then return end
  local text = App.profile:Text()
  for _, seat in ipairs(T.seats) do
    if not seat.left and not ns.Tables.IsDummy(seat.name) and told[seat.name] ~= text then
      told[seat.name] = text
      App.profile:Owe(seat.name)
    end
  end
end

local LOOK_EVERY = 0.5
local lookedAt = 0
App.On("tick", function(now)
  if not App.profile then return end
  App.profile:Tick()
  if now - toldAt >= TELL_EVERY then
    toldAt = now
    tellNight()
  end
  if not news or now - lookedAt < LOOK_EVERY then return end
  news, lookedAt = false, now
  ns.Tab.Refresh()
  ns.GameWindow.Refresh()
  ns.Duel.Refresh()
  ns.SideWindow.Refresh()
end)

function App.OpenProfile()
  OmnyForever.OpenHub("Arcade")
  ns.Tab.Show("profile")
end
App.Commands.profile = App.OpenProfile
