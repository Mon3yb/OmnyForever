-- Arcade: tables in the group: games for two to five players (Solitaire Race for more than two,
-- Racing Demon). Somebody opens a table and is its host, the others sit down, the host starts
-- with everybody who is ready. After a round the table is open again and everybody still sits
-- there. Training Dummies take empty seats; the host's client plays them. Pure: the client is
-- injected, so five of them can play whole rounds in a test.
--
-- The group channel loses messages and lets only so many through, so every message is a full
-- state, never a change: a newer one takes the place of an older one still waiting to go out
-- (the same key), and a lost one is made good by the next.
--
--   TBL|id|round|game|state|hash|secret|name~number,...   the host: everything about the table,
--                       now and then again. state o (open), r (running) or g (gone); game as in Setup.lua
--   SIT|id|round|number   I want a seat, or to play the next round
--   UP|id                 I leave the table
--   what the games say: GroupRace.lua, Middle.lua, Murlocs.lua
--
-- A fair deal: the host lays the hash of a secret number open before anybody sits down, every
-- seat adds a number, the secret comes with the start. The deal is their sum, so nobody can
-- choose it (Hash.lua is no cryptography: it keeps honest players honest).
--
-- All that is known lies in self.s, plain data, so a reload does not throw anybody out
-- (Export, Restore):
--   tables   { [id] = { id, host, mine, game (text), key, set, state ("open", "run", "gone"), round, hash,
--            secret, seats = { { name, num ("-": not ready) } }, at (last heard), saidAt } }
--   at       the id of the table I sit at, nil: none;  want  { round, num, at, had }: my SIT on its way
--   match    the round played or shown last:
--            { id, table, game, key, set, names, me (my seat), host0 (the host's), seed, startAt, over, overAt, quit (I gave up),
--              hands = { [seat] = the cards of the seats this client plays: mine, and the host's dummies },
--              heard = { [seat] = when } } and what its game adds
--   tally    rounds won at this table by name
local _, ns = ...

local Hash, Protocol, Setup, Session = ns.Hash, ns.Protocol, ns.Setup, ns.Session
local floor, max, min = math.floor, math.max, math.min

local Tables = {}
Tables.__index = Tables
ns.Tables = Tables

Tables.SEATS = 5
Tables.COUNTDOWN = 3 -- seconds from the start to the first card
Tables.BEAT = 6 -- the host says the table again after so many seconds
Tables.FORGET = 40 -- a table not heard of for so long is gone (its host may be reloading)
Tables.SIT_AGAIN = 2 -- my SIT goes out again after so long without a seat
Tables.GONE = 25 -- a player without a word for so long is out of the round
Tables.KEEP = 60 -- a reload may take so many seconds
Tables.MAX = 255 -- bytes of a message

Tables.GAMES = {} -- key -> the game (GroupRace.lua, Middle.lua, Murlocs.lua)
Tables.ORDER = { "murlocs", "group", "demon" }

local STATE = { open = "o", run = "r", gone = "g" }
local STATE_OF = { o = "open", r = "run", g = "gone" }

-- opts: me (my name), now(), random() ([0, 1)), say(key, text) (to the group; an unsent one of the
-- same key is replaced), room() (how many messages may go out at once now), notify(kind, data):
--   "changed"; "opened" (a table: somebody else's, for the first time); "note" ({ text, bad });
--   "begin" (a round), "over" (it); "take" ({ seat, card }: a card of mine lies in the middle), "late" (too late)
function Tables.New(opts)
  return setmetatable({ me = opts.me, now = opts.now, random = opts.random, send = opts.say, room = opts.room or function() return 10 end,
    notify = opts.notify or function() end, s = { tables = {}, tally = {} } }, Tables)
end

function Tables:Say(key, msgType, ...) self.send(key, Protocol.Encode(msgType, ...)) end

-- A line for the player, shown for a few seconds.
function Tables:Tell(text, bad)
  self.note = { text = text, bad = bad, at = self.now() }
  self.notify("note", self.note)
end

local same = Session.SameName
local function number(self) return string.format("%d", floor(self.random() * 1000000)) end

function Tables.IsDummy(name) return name:sub(1, 1) == "<" end
function Tables.SeatOf(T, name)
  for i, seat in ipairs(T and T.seats or {}) do if same(seat.name, name) then return i end end
end

function Tables:Table() return self.s.at and self.s.tables[self.s.at] or nil end
function Tables:Match() return self.s.match end
function Tables:Game() return self.s.match and Tables.GAMES[self.s.match.key] end
-- Whether a round is on for me (not any more once I gave it up; it goes on for the others).
function Tables:Playing()
  local m = self.s.match
  return m ~= nil and not m.over and not m.quit
end
-- Whether I play the next round at my table: the host always does.
function Tables:Agreed()
  local T = self:Table()
  local seat = T and Tables.SeatOf(T, self.me)
  return T ~= nil and (T.mine or self.s.want ~= nil or seat ~= nil and T.seats[seat].num ~= "-") or false
end
function Tables.Ready(T)
  local n = 0
  for _, seat in ipairs(T.seats) do if seat.num ~= "-" then n = n + 1 end end
  return n
end

-- The tables of others and mine, open ones first, the oldest first.
function Tables:List()
  local list = {}
  for _, T in pairs(self.s.tables) do if T.state ~= "gone" then list[#list + 1] = T end end
  table.sort(list, function(a, b)
    if a.state ~= b.state then return a.state == "open" end
    if a.host ~= b.host then return a.host < b.host end
    return a.id < b.id
  end)
  return list
end

-- The host ----------------------------------------------------------------------------------

local function text(T)
  local seats = {}
  for i, seat in ipairs(T.seats) do seats[i] = seat.name .. "~" .. seat.num end
  return Protocol.Encode("TBL", T.id, T.round, T.game, STATE[T.state], T.hash, T.state == "run" and T.secret or "-", table.concat(seats, ","))
end

local function sayTable(self, T)
  T.saidAt = self.now()
  self.send("TBL" .. T.id, text(T))
end

local function fresh(self, T)
  T.secret = string.format("%08d", floor(self.random() * 100000000))
  T.hash = Hash.Of(T.secret)
end

-- Whether one more seat for name still fits into a message.
local function fits(T, name) return #text(T) + #name + 8 + (T.state == "open" and 8 or 0) + 7 * #T.seats <= Tables.MAX end

-- The numbers of the seats this client plays; whoever else sits there has to say so again.
local function askAgain(self, T)
  for _, seat in ipairs(T.seats) do seat.num = (same(seat.name, self.me) or Tables.IsDummy(seat.name)) and number(self) or "-" end
end

-- Opens a table for game (a text of Setup.lua). false when I sit at one.
function Tables:Open(game)
  local key, set = Setup.Read(game)
  if self:Table() or self:Playing() or not key or not Tables.GAMES[key] then return false end
  local T = { id = string.format("%d", 1000 + floor(self.random() * 9000)), host = self.me, mine = true, game = game, key = key, set = set,
    state = "open", round = 1, seats = { { name = self.me, num = number(self) } } }
  while self.s.tables[T.id] do T.id = string.format("%d", 1000 + floor(self.random() * 9000)) end
  fresh(self, T)
  self.s.tables[T.id], self.s.at, self.s.match, self.s.tally, self.note = T, T.id, nil, {}, nil
  sayTable(self, T)
  self.notify("changed")
  return true
end

-- My table, as long as nobody plays at it.
local function mine(self)
  local T = self:Table()
  return T and T.mine and T.state == "open" and T or nil
end

-- Another game, or other options, at my table: everybody has to agree again.
function Tables:Change(game)
  local T, key, set = mine(self), Setup.Read(game)
  if not T or not key or not Tables.GAMES[key] then return false end
  if game == T.game then return true end
  T.game, T.key, T.set, T.round = game, key, set, T.round + 1
  fresh(self, T)
  askAgain(self, T)
  sayTable(self, T)
  self.notify("changed")
  return true
end

function Tables:AddDummy()
  local T = mine(self)
  if not T or #T.seats >= Tables.SEATS then return false end
  local i = 1
  while Tables.SeatOf(T, "<Dummy " .. i .. ">") do i = i + 1 end
  T.seats[#T.seats + 1] = { name = "<Dummy " .. i .. ">", num = number(self) }
  sayTable(self, T)
  self.notify("changed")
  return true
end

local function removeSeat(self, T, name)
  local i = Tables.SeatOf(T, name)
  if not i then return end
  table.remove(T.seats, i)
  sayTable(self, T)
  self.notify("changed")
end

-- Takes a player or a dummy off my table.
function Tables:Remove(name)
  local T = mine(self)
  if T and not same(name, self.me) then removeSeat(self, T, name) end
end

-- Starts with everybody who is ready (two at least).
function Tables:Start()
  local T = mine(self)
  if not T or Tables.Ready(T) < 2 then return false end
  for i = #T.seats, 1, -1 do if T.seats[i].num == "-" then table.remove(T.seats, i) end end
  T.state = "run"
  sayTable(self, T)
  self:_begin(T)
  return true
end

-- Everybody else -------------------------------------------------------------------------------

-- Sits down at a table, or says at mine that I play the next round. false and why when that is not possible.
function Tables:Sit(id)
  local T, s = self.s.tables[id], self.s
  if not T or T.state ~= "open" or T.mine then return false, "gone" end
  if s.at and s.at ~= id or self:Playing() then return false, "busy" end
  local seat = Tables.SeatOf(T, self.me)
  if not seat and #T.seats >= Tables.SEATS then return false, "full" end
  if s.at ~= id then s.tally = {} end
  s.at, self.note = id, nil
  s.want = { round = T.round, num = number(self), at = -100, had = seat ~= nil }
  self:_sit(T)
  self.notify("changed")
  return true
end

function Tables:_sit(T)
  local want = self.s.want
  want.at = self.now()
  self:Say("SIT", "SIT", T.id, T.round, want.num)
end

-- Leaves the table (and gives up the round); the host closes it.
function Tables:Leave()
  local T, s = self:Table(), self.s
  if self:Playing() then self:Quit() end
  s.at, s.want = nil, nil
  if T and T.mine then
    T.state, T.left = "gone", 3 -- said three times
    sayTable(self, T)
  elseif T then
    self:Say("UP", "UP", T.id)
  end
  self.notify("changed")
end

-- Off the table without a word to anybody: it is gone, or I am not at it any more.
function Tables:_off(why, bad)
  self.s.at, self.s.want = nil, nil
  if not self:Playing() then self:Tell(why, bad) end
  self.notify("changed")
end

-- I am in no group any more: the tables of others are out of reach, mine keeps its dummies.
function Tables:GroupLeft()
  local s = self.s
  for id, T in pairs(s.tables) do
    if not T.mine then
      s.tables[id] = nil
      if s.at == id then self:_off("You left the group, and with it the table.") end
    elseif T.state == "open" then
      for i = #T.seats, 1, -1 do
        local name = T.seats[i].name
        if not Tables.IsDummy(name) and not same(name, self.me) then table.remove(T.seats, i) end
      end
    end
  end
  self.notify("changed")
end

-- A round ----------------------------------------------------------------------------------------

function Tables:_begin(T)
  if Hash.Of(T.secret) ~= T.hash then return self:_off("Called off: the deal was changed after you sat down.", true) end
  local s, now = self.s, self.now()
  local seed, names, heard, me = tonumber(T.secret), {}, {}, nil
  for i, seat in ipairs(T.seats) do
    seed, names[i], heard[i] = seed + (tonumber(seat.num) or 0), seat.name, now
    if same(seat.name, self.me) then me = i end
  end
  local m = { id = T.id .. "." .. T.round, table = T.id, game = T.game, key = T.key, set = T.set, names = names, me = me,
    host0 = Tables.SeatOf(T, T.host), seed = seed, startAt = now + Tables.COUNTDOWN, heard = heard, met = {}, hands = {}, over = false }
  s.match, s.want, self.note = m, nil, nil
  local game = Tables.GAMES[T.key]
  for i, name in ipairs(names) do
    if i == me or (T.mine and Tables.IsDummy(name)) then m.hands[i] = game.Hand(m, i) end
  end
  game.Begin(self, m)
  self.notify("begin", m)
  self.notify("changed")
end

-- The round is decided for this client; the host opens the next one at once.
function Tables:Finished()
  local s, m = self.s, self.s.match
  if m.over then return end
  m.over, m.overAt = true, self.now()
  local T = s.tables[m.table]
  if self:Table() == T and T then
    for _, x in ipairs(self:Standings()) do
      if x.place == 1 and not x.gone then s.tally[x.name] = (s.tally[x.name] or 0) + 1 end
    end
  end
  if T and T.mine and T.state == "run" then
    T.round, T.state = T.round + 1, "open"
    fresh(self, T)
    askAgain(self, T)
    sayTable(self, T)
  end
  self.notify("over", m)
  self.notify("changed")
end

-- Seconds without a word from the client that plays a seat (the first host's plays the dummies).
function Tables:Silent(m, seat)
  if m.hands[seat] then return 0 end
  return self.now() - m.heard[Tables.IsDummy(m.names[seat]) and m.host0 or seat]
end

-- Everybody, the best first: { seat, name, place, gone, ... } and what the game adds.
function Tables:Standings()
  local m = self.s.match
  return m and self:Game().Standings(self, m) or {}
end

function Tables:Countdown() return max(0, self.s.match.startAt - self.now()) end
function Tables:Elapsed() return max(0, self.now() - self.s.match.startAt) end
function Tables:Left() return max(0, self:Game().Left(self, self.s.match)) end

-- A move of mine (action: see the game). true when it was one.
function Tables:Act(action, ...)
  local m = self.s.match
  if not m or m.over or self.now() < m.startAt then return false end
  local done = self:Game().Act(self, m, m.me, action, ...)
  if done then self.notify("changed") end
  return done
end

function Tables:Quit()
  local m = self.s.match
  if not self:Playing() then return end
  m.startAt = min(m.startAt, self.now())
  self:Act("quit")
  m.quit = true
  self.notify("changed")
end

-- Messages --------------------------------------------------------------------------------------

local receive = {}
Tables.TYPES = { TBL = true, SIT = true, UP = true, TRN = true, PUT = true, MID = true, CRZ = true }

-- A message of the group (from: who, never myself; the fields of Protocol.Decode).
function Tables:Receive(from, msgType, f)
  if same(from, self.me) then return end
  if receive[msgType] then return receive[msgType](self, from, f) end
  local m = self.s.match
  if not m or f[1] ~= m.id then return end
  for i, name in ipairs(m.names) do
    if same(name, from) then
      m.heard[i], m.met[i] = self.now(), true
      return Tables.GAMES[m.key].Receive(self, m, i, msgType, f)
    end
  end
end

local function readSeats(roster)
  local seats = {}
  for part in (roster .. ","):gmatch("([^,]*),") do
    local name, num = part:match("^([^~]+)~([%d%-]+)$")
    if not name or (num ~= "-" and not num:match("^%d%d?%d?%d?%d?%d?$")) or #seats == Tables.SEATS then return nil end
    seats[#seats + 1] = { name = name, num = num }
  end
  return seats
end

function receive.TBL(self, from, f)
  local id, round, state, s = f[1], tonumber(f[2]), STATE_OF[f[4]], self.s
  local old = s.tables[id]
  if old and not same(old.host, from) then return end -- of the same number: the first one counts
  if state == "gone" then
    s.tables[id] = nil
    if s.at == id then self:_off(from .. " closed the table.") end
    self.notify("changed")
    return
  end
  local key, set = Setup.Read(f[3])
  local seats = readSeats(f[7])
  if not key or not Tables.GAMES[key] or not round or not state or not seats then return end
  local T = { id = id, host = from, round = round, game = f[3], key = key, set = set, state = state, hash = f[5], secret = f[6], at = self.now(), seats = seats }
  if not Tables.SeatOf(T, from) then return end -- a host always sits at the own table
  if old and old.round == round and old.hash ~= T.hash then return end -- a round's hash never changes
  s.tables[id] = T
  if not old and state == "open" then self.notify("opened", T) end
  if s.at == id then self:_myTable(T) end
  self.notify("changed")
end

-- News of the table I sit at.
function Tables:_myTable(T)
  local s = self.s
  local seat = Tables.SeatOf(T, self.me)
  if T.state == "run" then
    if not seat then return self:_off("They started without you.") end
    if (not s.match or s.match.id ~= T.id .. "." .. T.round) and not self:Playing() then self:_begin(T) end
    return
  end
  if seat then
    if s.want then s.want.had = true end
    return
  end
  if s.want and not s.want.had and #T.seats < Tables.SEATS then return end -- my SIT is on its way
  self:_off(#T.seats >= Tables.SEATS and "The table is full." or "You no longer have a seat at that table.")
end

function receive.SIT(self, from, f)
  local T = self.s.tables[f[1]]
  if not T or not T.mine or T.state ~= "open" or tonumber(f[2]) ~= T.round or not f[3]:match("^%d%d?%d?%d?%d?%d?$") then return end
  local i = Tables.SeatOf(T, from)
  if i then T.seats[i].num = f[3]
  elseif #T.seats < Tables.SEATS and fits(T, from) then T.seats[#T.seats + 1] = { name = from, num = f[3] } end
  sayTable(self, T)
  self.notify("changed")
end

function receive.UP(self, from, f)
  local T = self.s.tables[f[1]]
  if T and T.mine and T.state == "open" then removeSeat(self, T, from) end
end

-- Time --------------------------------------------------------------------------------------------

-- Whether somebody may not have heard of the start yet.
local function waiting(self, T)
  local m = self.s.match
  if T.state ~= "run" or not m or m.table ~= T.id or self.now() - m.startAt > 15 then return false end
  for i, name in ipairs(m.names) do if i ~= m.me and not Tables.IsDummy(name) and not m.met[i] then return true end end
  return false
end

function Tables:_tickTable(T, now)
  local s = self.s
  if T.mine then
    if T.state == "gone" then
      if now - T.saidAt >= 1 then
        T.left = T.left - 1
        if T.left <= 0 then s.tables[T.id] = nil else sayTable(self, T) end
      end
    elseif now - T.saidAt >= (waiting(self, T) and 2 or Tables.BEAT) then
      sayTable(self, T)
    end
  elseif now - T.at > Tables.FORGET then
    s.tables[T.id] = nil
    if s.at == T.id then self:_off("No word from the host any more: the table is closed.") end
    self.notify("changed")
  elseif s.at ~= T.id and T.state == "open" and Tables.SeatOf(T, self.me) and now - (self.upAt or -100) > 2 then
    self.upAt = now -- they still think I sit there
    self:Say("UP", "UP", T.id)
  end
end

-- Moves everything on: call it often.
function Tables:Tick()
  local s, now = self.s, self.now()
  local ids = {}
  for id in pairs(s.tables) do ids[#ids + 1] = id end
  for _, id in ipairs(ids) do if s.tables[id] then self:_tickTable(s.tables[id], now) end end
  local T, want = self:Table(), s.want
  if T and want and not T.mine and T.state == "open" then
    if want.round ~= T.round then s.want = nil
    else
      local seat = Tables.SeatOf(T, self.me)
      if (not seat or T.seats[seat].num ~= want.num) and now - want.at >= Tables.SIT_AGAIN then self:_sit(T) end
    end
  end
  if s.match then
    ns.Dummies.Tick(self, s.match)
    self:Game().Tick(self, s.match)
  end
end

-- A reload --------------------------------------------------------------------------------------------

-- What to keep over a reload (nil: nothing), with the time on the server's clock.
function Tables:Export(at)
  if not self.s.at and not self:Playing() then return nil end
  return { v = 1, at = at, me = self.me, clock = self.now(), s = self.s }
end

-- Goes on with it. false when it is too old or not mine. Nobody counts as silent for the time I was away.
function Tables:Restore(saved, at)
  if type(saved) ~= "table" or saved.v ~= 1 or saved.me ~= self.me or type(saved.s) ~= "table" or type(saved.s.tables) ~= "table"
    or type(saved.at) ~= "number" or at - saved.at > Tables.KEEP or at < saved.at or type(saved.clock) ~= "number" or saved.clock > self.now() then return false end
  self.s = saved.s
  self.s.tally = self.s.tally or {}
  local now, m = self.now(), self.s.match
  for _, T in pairs(self.s.tables) do T.at = now end
  if m then
    for i in ipairs(m.heard) do m.heard[i] = now end
    if m.midAt then m.midAt = now end
  end
  self.notify("changed")
  return true
end
