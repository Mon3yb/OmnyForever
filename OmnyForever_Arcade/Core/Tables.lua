-- Arcade: the game night: two to ten players come together first, wherever they are, then they decide what to
-- play, round after round, and the seats outlast every game. Somebody starts it and is its host: the
-- host picks the games, everybody else may suggest one. Whoever is in plays every round without being
-- asked again, until taking a break; before each round there are some seconds for that. A game for everybody has
-- room for so many (five, Crazy Murlocs for all ten): with more, the host draws up who plays (lineup), the rest look on and are first next time. Training
-- Dummies fill up, one client plays them; they make room for players. Pure: the client is injected, so five of them can
-- play a whole evening in a test.
--
-- Two kinds of games: those for everybody (Tables.GAMES: GroupRace.lua, Middle.lua, Murlocs.lua), and
-- the games for two (Games.lua), played in pairs while the others watch (Duels.lua).
--
-- Messages go to those with a seat by name (Line.lua picks whispers or the party's channel). They get lost, overtake
-- each other and only so many come through, so every message is a full state, never a change: a newer one takes the
-- place of an older one still waiting to go out (the same key), and a lost one is made good by the next.
--
-- Who may come: with access "g" (the usual) my group, which hears of the night, and my friends; with "i" only
-- whom the host has invited. The id is long enough that nobody guesses it.
--
--   NIT|id|epoch|host|round|game|who|state|hash|secret|secs|pairs|name~number~wins,...|rev|access|part
--        the host: everything about the night, now and then again. host: the seat; game as in Setup.lua (with ";v15" behind it: Tables.MARKED), "-"
--        none yet; who plays a game for two: p pairs, s winner stays, "-" as usual; state o (open), c (the
--        next round is called, starts in secs), r (running, first card in secs), g (gone); pairs of the
--        running round: Duels.lua. The number of a seat: digits (in), "-" (has not said so for this
--        round yet), w (no room in this round: looks on), x (has a break), c (in combat), a (away), d (in a Challenge); wins "-": has left, but is
--        still in the running round. rev grows with every change: of the same round the smaller one is old news.
--        part: "1.1", or of a long list of seats "1.2", "2.2": the same otherwise, and read when all are here
--   NIS|id|round|number|wish|rev|level   every guest: my number for this round, the game I suggest ("-"), and the last rev I
--        have, so the host says it again only to whoever lacks something. round 0: I would like to come. level: Tables.LEVEL
--        (up to 0.10 there was none, and those clients play by other rules: neither side reads the other's NIT or NIS)
--   NIU|id                     I leave
--   NIQ|id|why                 the host to somebody who would like to come: full, private
--   what the games say: GroupRace.lua, Middle.lua, Murlocs.lua, Duels.lua
--
-- A fair deal: the host lays the hash of a secret number open, every seat adds a number, the
-- secret comes with the start. The deal is their sum, so nobody can choose it (Hash.lua is no
-- cryptography: it keeps honest players honest).
--
-- The host may go: then the next seat is host. That is said by the leaving one, or taken over after
-- a silence. Every new host counts the epoch up; a higher one wins, so an old host who comes back
-- (a reload) sees that and is a guest.
--
-- All that is known lies in self.s, plain data, so a reload does not throw anybody out
-- (Export, Restore):
--   tables   { [id] = { id, epoch, host, mine, round, game (text, nil), key, set, who, state ("open", "call",
--            "run", "gone"), hash, secret, callAt, startAt, pairs, access, rev, seats = { { name, num, wins, left, at (last
--            heard; the host's), rev (what they have; the host's) } }, at (last heard), saidAt, blank (I have asked for a
--            seat and know nothing of the night yet); the host's: guests { [name] = true } (may come), kicked { [name] =
--            true }, out { [name] = times } (told that they have no seat any more) } }
--   at       the id of the night I am in, nil: none; joinAt, had (I have had a seat); num { id, round, num }
--            my number; said: my last NIS; wish: the game I suggest; wishes { [name] = game }; levels { [name] = Tables.LEVEL of their client }
--   out      why I sit out: "x" (I said so), "idle" (I did nothing for a whole round), nil
--   match    the round played, watched or shown last:
--            { id, table, round, game, key, set, names, me (my seat; nil: I only watch), host0 (whose client plays the
--              dummies), seed, startAt, over, overAt, quit (I gave up), quitAt, acted (I did something),
--              hands = { [seat] = the cards of the seats this client plays: mine, and the dummies },
--              heard = { [seat] = when } } and what its game adds
--   waits    how often who had to look on tonight, by name: they play before the others
--   tally    rounds won tonight by name;  hist: who has met whom (Duels.lua)
--   rounds   the rounds I have seen end tonight, the last one first: { { round, key, winners = { name, ... },
--            cards (put down in it, where they are counted) } }
local _, ns = ...

local Games, Hash, Protocol, Setup, Session = ns.Games, ns.Hash, ns.Protocol, ns.Setup, ns.Session
local floor, max, min = math.floor, math.max, math.min

local Tables = {}
Tables.__index = Tables
ns.Tables = Tables

Tables.SEATS = 10 -- in a night
Tables.ROOM = 5 -- and in a round of a game for everybody that does not say otherwise (its ROOM)
Tables.LEVEL = 17 -- what this Arcade's nights know, said with every NIS
Tables.NEEDS = { hooligans = 12, murlocs = 15, gauntlet = 17 } -- key -> the level a game needs; the others need none
Tables.DRAG_NEEDS = 13 -- and a Solitaire with "Drag only"
Tables.MARKED = 15 -- a game that needs this or more goes out with its level (";v15"): an older Arcade knows a game of that name, and plays another
Tables.CALL = 5 -- seconds to say "a break" before a round
Tables.ROUNDS = 20 -- so many rounds of tonight are remembered
Tables.COUNTDOWN = 3 -- seconds from the start to the first card
Tables.BEAT = 10 -- the host says the night again after so many seconds
Tables.NUDGE = 2 -- and so often to whoever has not confirmed the last change
Tables.FORGET = 90 -- a night of others not heard of for so long is gone
Tables.TAKE_OVER, Tables.NEXT_SEAT = 35, 5 -- seconds of silence until the next seat is host, and the one after it
Tables.PATIENCE = 60 -- so much longer while the host fights, or while I hear nobody else either: it may be my own line
Tables.SAY_AGAIN = 20 -- a guest's sign of life
Tables.ASK = 45 -- a guest without a word for so long is not in the next round
Tables.DROP = 180 -- and loses the seat after so long
Tables.FIGHT = 900 -- the same for a guest who was in combat: no messages go out of a boss fight
Tables.GONE = 35 -- a player without a word for so long is out of the round
Tables.KEEP = 60 -- a reload may take so many seconds
Tables.MAX = 255 -- bytes of a message
Tables.KEPT = 20 -- so many nights of others are known at most
local JOIN_WAIT = 15 -- seconds without a seat before I give up
local HANG = 5 -- so long without a tick: the client itself was away
local IDLE = 20 -- a round shorter than that says nothing about who is away

Tables.GAMES = {} -- key -> a game for everybody (GroupRace.lua, Middle.lua, Murlocs.lua)
Tables.ORDER = { "murlocs", "group", "demon" }
Tables.PAIRS = { "boom", "hockey", "shove", "hooligans", "gauntlet", "tictactoe", "cards" } -- the games for two a night can play

local STATE = { open = "o", call = "c", run = "r", gone = "g" }
local STATE_OF = { o = "open", c = "call", r = "run", g = "gone" }
local OUT = { x = true, c = true, a = true, d = true } -- the numbers of a seat that sits out

-- opts: me (my name), now(), random() ([0, 1)), say(key, text, names, public, all) (to the players of these names; an
-- unsent one of the same key is replaced; public: my group may hear it; all: my whole group shall), room(names, public)
-- (how many such messages may go out at once now), status() (why I cannot play now: "c", "a", "d" as above, nil),
-- member(name) (whether somebody is in my group), friend(name) (whether it is a friend of mine), locked() (whether
-- messages are locked now: a boss fight) and notify(kind, data):
--   "changed"; "opened" (a night of my group, for the first time); "refused" (its id: the host does not let me in); "note" ({ text, bad });
--   "call" (a round is called), "begin" (it), "over" (it); "take" ({ seat, card }: a card of mine lies in the
--   middle), "late" (too late); "duel" and "giveup" (my match of a round in pairs: Duels.lua)
function Tables.New(opts)
  return setmetatable({ me = opts.me, now = opts.now, random = opts.random, send = opts.say, room = opts.room or function() return 10 end,
    status = opts.status or function() end, member = opts.member or function() end,
    friend = opts.friend or function() end, locked = opts.locked or function() end,
    notify = opts.notify or function() end, heardAt = {}, parts = {}, s = { tables = {}, tally = {}, wishes = {}, levels = {}, hist = {}, rounds = {}, waits = {} } }, Tables)
end

local same = Session.SameName

-- Everybody with a seat in T, or in the round m, but me and the dummies.
local function audience(self, T, m)
  local list, has = {}, { [self.me:lower()] = true }
  local function add(name)
    if not has[name:lower()] and not Tables.IsDummy(name) then has[name:lower()], list[#list + 1] = true, name end
  end
  for _, seat in ipairs(T and T.seats or {}) do add(seat.name) end
  for _, name in ipairs(m and m.names or {}) do add(name) end
  return list
end
-- Whether my group may hear what is said in T.
local function public(T) return T ~= nil and T.access ~= "i" end

-- What a game says to everybody at the table; who only watches a round says none of it but WNT.
function Tables:Say(key, msgType, ...)
  local m = self.s.match
  if not m or (not m.me and msgType ~= "WNT") then return end
  local T = self.s.tables[m.table]
  self.send(key, Protocol.Encode(msgType, ...), audience(self, T, m), public(T))
end
-- The same to one seat of the round alone.
function Tables:SayTo(seat, key, msgType, ...)
  local m = self.s.match
  if m.me and seat ~= m.me and not Tables.IsDummy(m.names[seat]) then self.send(key, Protocol.Encode(msgType, ...), { m.names[seat] }) end
end
-- How many messages to everybody at the table may go out at once now, and to how many players each goes.
function Tables:Room()
  local m = self.s.match
  local T = m and self.s.tables[m.table]
  return self.room(audience(self, T, m), public(T))
end
function Tables:Listeners()
  local m = self.s.match
  return #audience(self, m and self.s.tables[m.table], m)
end

-- A line for the player, shown for a few seconds.
function Tables:Tell(text, bad)
  self.note = { text = text, bad = bad, at = self.now() }
  self.notify("note", self.note)
end

local function number(self) return string.format("%d", floor(self.random() * 10000)) end
local function plain(name) return (name:gsub("[<>]", "")) end

function Tables.IsDummy(name) return name:sub(1, 1) == "<" end
-- Whether text can stand on a seat: a player's name, or a dummy's as AddDummy makes it.
local function isSeatName(text) return Protocol.IsName(text) or text:find("^<Dummy [1-9]>$") ~= nil end
function Tables.SeatOf(T, name)
  for i, seat in ipairs(T and T.seats or {}) do if same(seat.name, name) then return i end end
end
local function seatNamed(T, name) return T.seats[Tables.SeatOf(T, name) or 0] end
local function isIn(seat) return seat.num:match("^%d") ~= nil end

-- The game behind a key: one for everybody, or a game for two played in pairs. nil: none a night can play.
function Tables.GameOf(key)
  if Tables.GAMES[key] then return Tables.GAMES[key] end
  for _, k in ipairs(Tables.PAIRS) do if k == key then return ns.Duels end end
end
function Tables.GameName(key) return (Tables.GAMES[key] or Games.Get(key)).name end

-- How many may play one round of a game.
function Tables.RoomFor(key)
  local game = Tables.GAMES[key]
  return game and (game.ROOM or Tables.ROOM) or Tables.SEATS
end

function Tables.Ready(T)
  local n = 0
  for _, seat in ipairs(T.seats) do if isIn(seat) then n = n + 1 end end
  return n
end
-- Whether a game for two is played by all pairs at once ("p") or the winner stays ("s"). Below four
-- there is one match at a time anyway, and the winner stays unless it was set otherwise.
function Tables.Who(T) return T.who or (#T.seats >= 4 and "p" or "s") end

function Tables:Table() return self.s.at and self.s.tables[self.s.at] or nil end
function Tables:Match() return self.s.match end
function Tables:Game() return self.s.match and Tables.GameOf(self.s.match.key) end
-- Whether a round is on for me: not when I only watch, nor any more once I gave it up or my match is
-- over; it goes on for the others.
function Tables:Playing()
  local m = self.s.match
  if m == nil or m.over or m.quit or not m.me then return false end
  local busy = self:Game().Busy
  return not busy or busy(m)
end
-- Why I sit out ("x", "idle", "c", "a", "d"), nil when I play.
function Tables:Out() return self.s.out or self.status() end

-- The nights of others and mine, the ones with a free seat first.
function Tables:List()
  local list = {}
  for _, T in pairs(self.s.tables) do if T.state ~= "gone" and not T.blank then list[#list + 1] = T end end
  table.sort(list, function(a, b)
    local fa, fb = #a.seats < Tables.SEATS, #b.seats < Tables.SEATS
    if fa ~= fb then return fa end
    if a.host ~= b.host then return a.host < b.host end
    return a.id < b.id
  end)
  return list
end

-- The names of those who suggest the game of key.
function Tables:Wishes(key)
  local T, list = self:Table(), {}
  for _, seat in ipairs(T and T.seats or {}) do
    if self.s.wishes[seat.name:lower()] == key and not seat.left then list[#list + 1] = seat.name end
  end
  return list
end

-- The host ----------------------------------------------------------------------------------

-- The night as one message, or several when the seats do not fit into one: { text, ... }, all alike but for the seats.
local function encode(T, secs, rev)
  local running, game = T.state == "run", T.game or "-"
  if (Tables.NEEDS[T.key] or 0) >= Tables.MARKED then game = game .. ";v" .. Tables.NEEDS[T.key] end
  local function one(list, part, parts)
    return Protocol.Encode("NIT", T.id, T.epoch, Tables.SeatOf(T, T.host) or 1, T.round, game, T.who or "-", STATE[T.state],
      running and "-" or T.hash, running and T.secret or "-", secs, running and T.pairs or "-", list, rev, T.access or "g", part .. "." .. parts)
  end
  local room = Tables.MAX - #one("", 1, 1)
  local lists = { "" }
  for _, seat in ipairs(T.seats) do
    local text = seat.name .. "~" .. seat.num .. "~" .. (seat.left and "-" or seat.wins)
    local last = lists[#lists]
    if last == "" then lists[#lists] = text
    elseif #last + 1 + #text <= room then lists[#lists] = last .. "," .. text
    else lists[#lists + 1] = text end
  end
  for i, list in ipairs(lists) do lists[i] = one(list, i, #lists) end
  return lists
end

-- The night as I know it, to everybody with a seat, and to my group when it is open to that; names: only to these.
local function sayTable(self, T, names)
  local now = self.now()
  local at = T.state == "call" and T.callAt or T.state == "run" and T.startAt
  local body = table.concat(encode(T, 0, 0))
  if body ~= T.body then T.body, T.rev = body, (T.rev or 0) % 999999 + 1 end
  if not names then T.saidAt, T.nudgedAt = now, now end
  for i, text in ipairs(encode(T, at and max(0, floor(at - now + 0.5)) or 0, T.rev)) do
    self.send("NIT" .. T.id .. (i > 1 and "." .. i or ""), text, names or audience(self, T), public(T), not names and public(T))
  end
end

local function setTally(self, T)
  local tally = {}
  for _, seat in ipairs(T.seats) do if seat.wins > 0 then tally[seat.name] = seat.wins end end
  self.s.tally = tally
end

-- My answer for the next round: my number, or why I sit out. The number stays the same all round.
local function answer(self, T)
  local s, out = self.s, self:Out() or T.stale and "x"
  if out then return out == "idle" and "x" or out end
  if not s.num or s.num.id ~= T.id or s.num.round ~= T.round then s.num = { id = T.id, round = T.round, num = number(self) } end
  return s.num.num
end

-- A round to come: a new secret, and everybody has to answer again (the clients do that by themselves).
local function fresh(self, T)
  T.state, T.pairs, T.callAt, T.startAt = "open", nil, nil, nil
  T.secret = string.format("%08d", floor(self.random() * 100000000))
  T.hash = Hash.Of(T.secret)
  for i = #T.seats, 1, -1 do
    local seat = T.seats[i]
    if seat.left then table.remove(T.seats, i)
    elseif same(seat.name, self.me) then seat.num = answer(self, T)
    elseif Tables.IsDummy(seat.name) then seat.num = number(self)
    elseif isIn(seat) or seat.num == "w" then seat.num = "-" end
  end
end

-- Starts a game night; a game (a text of Setup.lua) may be picked at once; access: "g" (the usual) or "i". false when
-- I am in one.
function Tables:Open(game, access)
  local key, set = Setup.Read(game)
  if self:Table() or self:Playing() or (game and not (key and Tables.GameOf(key))) then return false end
  local s, id = self.s, nil
  repeat id = string.format("%d%04d", 1000 + floor(self.random() * 9000), floor(self.random() * 10000)) until not s.tables[id]
  local T = { id = id, epoch = 1, host = self.me, mine = true, game = game, key = key, set = set, state = "open", round = 1,
    access = access == "i" and "i" or "g", guests = {}, kicked = {}, out = {}, seats = { { name = self.me, num = "-", wins = 0 } }, at = self.now() }
  s.tables[id], s.at, s.had, s.match, s.out, s.wish = T, id, true, nil, nil, nil
  s.tally, s.hist, s.wishes, s.levels, s.rounds, s.waits, self.note = {}, {}, {}, {}, {}, {}, nil
  fresh(self, T)
  sayTable(self, T)
  self.notify("changed")
  return true
end

-- The night I host; pausing: only when no round is running, open: nor called.
local function mine(self, pausing, open)
  local T = self:Table()
  return T and T.mine and T.state ~= "gone" and not (pausing and T.state == "run") and not (open and T.state == "call") and T or nil
end

-- The level a game with its options (a text of Setup.lua) needs.
function Tables.Needs(game)
  local key, set = Setup.Read(game)
  return max(Tables.NEEDS[key] or 0, set and set.move == 1 and Tables.DRAG_NEEDS or 0)
end

-- The same game with cards moved by clicks too, for an older Arcade; what I choose next follows. nil when it is that already.
local function withClicks(game)
  local key, set = Setup.Read(game)
  if not set or set.move ~= 1 then return nil end
  set.move = 0
  Setup.Choose(key, "move", 0)
  return Setup.Text(key, set)
end

-- Who in my night keeps the game (its key or a text of Setup.lua) from being picked: the names whose Arcade is too old for it, and those whose
-- answer has not come yet. An older client takes no NIT that names a game it does not know: it would go deaf, and
-- take the night over because it hears nothing of the host.
function Tables:Lacking(game)
  local old, unheard, T, needs = {}, {}, self:Table(), Tables.Needs(game)
  for _, seat in ipairs(needs > 0 and T and T.seats or {}) do
    if not seat.left and not Tables.IsDummy(seat.name) and not same(seat.name, self.me) then
      local level = self.s.levels[seat.name:lower()]
      if not level then unheard[#unheard + 1] = seat.name elseif level < needs then old[#old + 1] = seat.name end
    end
  end
  return old, unheard
end

local function tooOld(self, key, name)
  self:Tell(plain(name) .. " has an older Arcade, without " .. Tables.GameName(key) .. ".", true)
end
local function noDrag(self, name) self:Tell(plain(name) .. " has an older Arcade, without \"Drag only\": clicks move cards too.", true) end

-- The game as my night can play it, nil when somebody is in the way: it says who.
local function fitting(self, game)
  local old, unheard = self:Lacking(game)
  if not old[1] and not unheard[1] then return game end
  local clicks = withClicks(game)
  if clicks then -- the game goes on without that option
    if old[1] then noDrag(self, old[1])
    else self:Tell("No answer from " .. plain(unheard[1]) .. " yet, so no \"Drag only\" for now.", true) end
    return fitting(self, clicks)
  end
  if old[1] then tooOld(self, (Setup.Read(game)), old[1])
  else self:Tell("No answer from " .. plain(unheard[1]) .. " yet. Try again in a moment.", true) end
end

-- Somebody whose Arcade is too old for the game picked is here: it makes way, or goes on with clicks.
local function makeWay(self, T, name)
  local clicks = withClicks(T.game)
  if clicks then
    noDrag(self, name)
    T.game, T.key, T.set = clicks, Setup.Read(clicks)
  else
    tooOld(self, T.key, name)
    T.game, T.key, T.set = nil, nil, nil
  end
end

-- The next game with its options (a text of Setup.lua). It is only picked, not started. Once a round is called
-- its game, options and players stay as they are.
function Tables:Pick(game)
  local T, key = mine(self, true, true), Setup.Read(game)
  if not T or not key or not Tables.GameOf(key) then return false end
  if game == T.game then return true end
  game = fitting(self, game)
  if not game then return false end
  for name, wish in pairs(self.s.wishes) do if wish == key then self.s.wishes[name] = nil end end
  T.game, T.key, T.set = game, Setup.Read(game)
  sayTable(self, T)
  self.notify("changed")
  return true
end

-- Who plays a game for two: "p" (all pairs at once), "s" (winner stays).
function Tables:SetWho(who)
  local T = mine(self, true, true)
  if not T or T.who == who then return end
  T.who = who
  sayTable(self, T)
  self.notify("changed")
end

-- Who may come without an invitation: "g" my group and my friends, "i" nobody.
function Tables:SetAccess(access)
  local T = mine(self)
  if not T or T.access == access or (access ~= "g" and access ~= "i") then return end
  if access == "i" then for _, seat in ipairs(T.seats) do T.guests[seat.name:lower()] = true end end
  T.access = access
  sayTable(self, T)
  self.notify("changed")
end

-- name may come (invited), or not any more.
function Tables:Admit(name, on)
  local T, key = mine(self), name:lower()
  if not T then return false end
  T.guests[key] = on and true or nil
  if on then T.kicked[key] = nil end
  return true
end

-- Whether my night would let name in: a member of the group, a friend, or somebody invited.
function Tables:Admits(name)
  local T, key = mine(self), name:lower()
  if not T or T.kicked[key] then return false end
  return T.guests[key] or T.access ~= "i" and (self.member(name) == true or self.friend(name) == true) or false
end

-- Tells name of my night, when it is open to them: a friend has just asked for me.
function Tables:ShowTo(name)
  local T = mine(self)
  if T and T.access ~= "i" and not T.kicked[name:lower()] and self.friend(name) == true and not self.member(name) then sayTable(self, T, { name }) end
end

function Tables:AddDummy()
  local T = mine(self, false, true)
  if not T or #T.seats >= Tables.SEATS then return false end
  local i = 1
  while Tables.SeatOf(T, "<Dummy " .. i .. ">") do i = i + 1 end
  T.seats[#T.seats + 1] = { name = "<Dummy " .. i .. ">", num = T.state == "run" and "-" or number(self), wins = 0 }
  sayTable(self, T)
  self.notify("changed")
  return true
end

-- Whether a seat belongs to the running round: then it keeps its place until that is over.
local function inRound(T, seat) return T.state == "run" and isIn(seat) end

-- A dummy goes for a player when all seats are taken. Whether there is a seat now.
local function makeSeat(T)
  if #T.seats < Tables.SEATS then return true end
  for i = #T.seats, 1, -1 do
    if Tables.IsDummy(T.seats[i].name) and not inRound(T, T.seats[i]) then
      table.remove(T.seats, i)
      return true
    end
  end
  return false
end

local function removeSeat(self, T, i)
  local name = T.seats[i].name
  if not Tables.IsDummy(name) then T.out[name] = 3 end
  if inRound(T, T.seats[i]) then T.seats[i].left = true else table.remove(T.seats, i) end
  sayTable(self, T)
  self.notify("changed")
end

-- Takes a player or a dummy out of my night.
function Tables:Remove(name)
  local T = mine(self, false, true)
  local i = Tables.SeatOf(T, name)
  if i and not same(name, self.me) then
    T.guests[name:lower()], T.kicked[name:lower()] = nil, true
    removeSeat(self, T, i)
  end
end

-- Whether a round can be called: two who are in, or will be (they have not answered yet), not dummies alone.
function Tables.CanStart(T)
  local n, human = 0, false
  for _, seat in ipairs(T.seats) do
    if not OUT[seat.num] and not seat.left then n, human = n + 1, human or not Tables.IsDummy(seat.name) end
  end
  return T.key ~= nil and T.state == "open" and n >= 2 and human
end

-- Whether it can begin: the same of those who are in now.
local function enough(T)
  for _, seat in ipairs(T.seats) do if isIn(seat) and not Tables.IsDummy(seat.name) then return Tables.Ready(T) >= 2 end end
  return false
end

-- Who plays the next round of T among those who are in or will be: { [name] = true }, and how many. Whoever had to look
-- on more often comes first, players before dummies, then by seat. Somebody new counts like the one who has waited most.
function Tables:Lineup(T)
  local list, waits, most = {}, self.s.waits, 0
  for i, seat in ipairs(T.seats) do
    if not OUT[seat.num] and not seat.left and (T.state ~= "call" or isIn(seat)) then list[#list + 1] = { name = seat.name, at = i, waits = waits[seat.name] } end
    most = max(most, waits[seat.name] or 0)
  end
  local function rank(x) return (Tables.IsDummy(x.name) and 100000 or 0) - 100 * (x.waits or most) + x.at end
  table.sort(list, function(a, b) return rank(a) < rank(b) end)
  local plays, n = {}, min(#list, T.key and Tables.RoomFor(T.key) or Tables.SEATS)
  for i = 1, n do plays[list[i].name] = true end
  return plays, n
end

local begin -- a round on this client; further down

local function run(self, T)
  if not enough(T) then
    T.state, T.callAt = "open", nil
    self:Tell("Not enough players for this round.", true)
  else
    local plays = self:Lineup(T)
    for _, seat in ipairs(T.seats) do if isIn(seat) and not plays[seat.name] then seat.num = "w" end end
    if Tables.GameOf(T.key).duel then T.pairs = ns.Duels.Pairs(T, self.s.hist) end
    T.state, T.callAt, T.startAt = "run", nil, self.now() + Tables.COUNTDOWN
  end
  sayTable(self, T) -- before the first word of the game
  if T.state == "run" then begin(self, T) end
  self.notify("changed")
end

local function call(self, T, secs)
  T.state, T.callAt = "call", self.now() + secs
  for _, seat in ipairs(T.seats) do seat.late = nil end
  sayTable(self, T)
  self.notify("call", T)
  self.notify("changed")
end

-- Calls the next round. It starts some seconds later with everybody who has not taken a break; at once
-- when there is nobody else to say it.
function Tables:Start()
  local T = mine(self, true)
  if not T or not Tables.CanStart(T) then return false end
  local game = fitting(self, T.game) -- the host before me may have picked it with an older Arcade
  if not game then return false end
  T.game, T.key, T.set = game, Setup.Read(game)
  local asked = false -- somebody who may still say so
  for _, seat in ipairs(T.seats) do
    if not same(seat.name, self.me) and not Tables.IsDummy(seat.name) and not OUT[seat.num] then asked = true end
  end
  if (not asked or Tables.CALL == 0) and enough(T) then run(self, T) else call(self, T, Tables.CALL) end
  return true
end

-- Calls it off.
function Tables:StopCall()
  local T = mine(self, true)
  if not T or T.state ~= "call" then return end
  T.state, T.callAt = "open", nil
  sayTable(self, T)
  self.notify("changed")
end

-- The round is over, the next one can be called.
local function nextRound(self, T)
  T.round = T.round + 1
  fresh(self, T)
  sayTable(self, T)
end

-- Another host ----------------------------------------------------------------------------------

-- The other players of a night: whoever could be host.
local function others(T, me)
  local list = {}
  for _, seat in ipairs(T.seats) do
    if not seat.left and not Tables.IsDummy(seat.name) and not same(seat.name, me) then list[#list + 1] = seat.name end
  end
  return list
end

-- name is host from now on; leaving: and I go. Said again up to four times, until the new one is heard.
local function handTo(self, T, name, leaving)
  local i = Tables.SeatOf(T, self.me)
  T.epoch, T.host, T.mine, T.at = T.epoch + 1, name, false, self.now()
  if T.state == "call" then T.state, T.callAt = "open", nil end
  if leaving then
    if inRound(T, T.seats[i]) then T.seats[i].left = true else table.remove(T.seats, i) end
  end
  sayTable(self, T)
  self.s.passing = { id = T.id, epoch = T.epoch, left = 4, at = self.now() }
end

-- Makes somebody else the host. false when that is nobody who could be.
function Tables:MakeHost(name)
  local T = mine(self)
  local seat = T and seatNamed(T, name)
  if not seat or seat.left or same(name, self.me) or Tables.IsDummy(name) then return false end
  handTo(self, T, seat.name, false)
  self.notify("changed")
  return true
end

-- I am the host now: named by the last one, or because that one is silent (the epoch is counted up already).
local function reign(self, T)
  T.mine, T.host, T.blank, T.stale = true, self.me, nil, nil
  T.guests, T.kicked, T.out = {}, {}, {}
  for _, seat in ipairs(T.seats) do
    seat.at, seat.rev = self.now(), nil
    T.guests[seat.name:lower()] = true
  end
  local m, old = self.s.match, T.game and self:Lacking(T.game) or {}
  if old[1] and T.state ~= "run" then makeWay(self, T, old[1]) end -- else they take no NIT of mine
  if T.state ~= "run" then
    T.round = T.round + 1 -- only the old host knows the secret of this one
    fresh(self, T)
    sayTable(self, T)
  elseif not m or m.id ~= T.id .. "." .. T.round or m.over then nextRound(self, T)
  else sayTable(self, T) end
  self.notify("changed")
end

local function takeOver(self, T)
  local seat = seatNamed(T, T.host)
  if seat and not inRound(T, seat) then seat.num = "-" end
  self:Tell("No word from " .. plain(T.host) .. " any more. You pick the games now.")
  T.epoch = T.epoch + 1
  reign(self, T)
end

-- Everybody else -------------------------------------------------------------------------------

-- Comes to a night I have been invited to: host has told me its id, the rest comes with the first answer. game: what is
-- picked there, for the eye. As Sit.
function Tables:Await(id, host, game)
  local s, key, set = self.s, Setup.Read(game)
  if not s.tables[id] then
    if s.at or self:Playing() then return false, "busy" end
    s.tables[id] = { id = id, epoch = 0, host = host, round = 0, state = "open", hash = "-", seats = { { name = host, num = "-", wins = 0 } },
      game = key and game, key = key, set = key and set, at = self.now(), blank = true }
  end
  return self:Sit(id)
end

-- Comes to a night. false and why when that is not possible.
function Tables:Sit(id)
  local T, s = self.s.tables[id], self.s
  if not T or T.state == "gone" or T.mine then return false, "gone" end
  if s.at == id then return true end
  if s.at or self:Playing() then return false, "busy" end
  local seat, dummy = seatNamed(T, self.me), false
  for _, other in ipairs(T.seats) do dummy = dummy or Tables.IsDummy(other.name) end
  if not seat and not dummy and #T.seats >= Tables.SEATS then return false, "full" end
  s.at, s.joinAt, s.had, s.out, s.said, s.wish, s.passing, s.stale = id, self.now(), seat ~= nil and not seat.left, nil, nil, nil, nil, nil
  s.wishes, s.levels, s.hist, s.rounds, s.waits, self.note = {}, {}, {}, {}, {}, nil
  setTally(self, T)
  self:_answer(T)
  self.notify("changed")
  return true
end

-- Tells whether I play the next round, and what I would like: everybody, or only the host (what the others know already).
function Tables:_answer(T, hostOnly)
  local num, wish, now = answer(self, T), self.s.wish or "-", self.now()
  local said = self.s.said
  self.s.said = { round = T.round, num = num, wish = wish, at = now, all = hostOnly and said and said.all or now }
  self.confirm = nil
  self.send(hostOnly and "NISh" or "NIS", Protocol.Encode("NIS", T.id, T.round, num, wish, T.rev or 0, Tables.LEVEL), hostOnly and { T.host } or audience(self, T), public(T))
end

local function sayLeft(self, T) self.send("NIU", Protocol.Encode("NIU", T.id), audience(self, T), public(T)) end

-- Sits out from the next round on, or is back.
function Tables:SitOut(on)
  if not self:Table() then return end
  self.s.out = on and "x" or nil
  self:Tick()
  self.notify("changed")
end

-- Suggests the game of key to the host; once more takes that back.
function Tables:Wish(key)
  local T, s = self:Table(), self.s
  if not T or T.mine or not Tables.GameOf(key) then return end
  s.wish = s.wish ~= key and key or nil
  s.wishes[self.me:lower()] = s.wish
  self:Tick()
  self.notify("changed")
end

-- Leaves the night (and gives up the round). A host hands it to the next seat; without one it ends.
function Tables:Leave()
  local T, s = self:Table(), self.s
  if self:Playing() then self:Quit() end
  s.at, s.out, s.wish, s.said = nil, nil, nil, nil
  if T and T.mine then
    local heir = others(T, self.me)[1]
    if heir then handTo(self, T, heir, true)
    else
      T.state, T.left = "gone", 3 -- said three times
      sayTable(self, T)
    end
  elseif T then
    sayLeft(self, T)
    if T.blank then s.tables[T.id] = nil end
    local i = Tables.SeatOf(T, self.me) -- so that I can come back at once
    if i and not inRound(T, T.seats[i]) then table.remove(T.seats, i) end
  end
  self.notify("changed")
end

-- Ends the night I host for everybody.
function Tables:End()
  local T, s = mine(self), self.s
  if not T then return end
  if self:Playing() then self:Quit() end
  s.at, s.out, s.wish, s.said = nil, nil, nil, nil
  T.state, T.left = "gone", 3
  sayTable(self, T)
  self.notify("changed")
end

-- Who is host when I leave, nil: nobody, then the night ends.
function Tables:Heir()
  local T = mine(self)
  return T and others(T, self.me)[1]
end

-- Out of the night without a word to anybody: it is gone, or I am not in it any more.
function Tables:_off(why, bad)
  local s, T = self.s, self:Table()
  if T and T.blank then s.tables[T.id] = nil end
  s.at, s.out, s.wish, s.said = nil, nil, nil, nil
  self:Tell(why, bad)
  self.notify("changed")
end

-- I am in no group any more: the nights of others I am not in are out of reach. Where I have a seat I keep it.
function Tables:GroupLeft()
  local s = self.s
  for id, T in pairs(s.tables) do
    if not T.mine and s.at ~= id and self.friend(T.host) ~= true then s.tables[id] = nil end
  end
  self.notify("changed")
end

-- A round ----------------------------------------------------------------------------------------

function begin(self, T)
  local s, now = self.s, self.now()
  if T.hash ~= "-" and Hash.Of(T.secret) ~= T.hash then return self:_off("Called off: the deal was changed after you had agreed.", true) end
  if s.match and not s.match.over then s.match.over, s.match.overAt = true, now end -- I have missed how it ended
  local seed, names, heard, me, host0, human = tonumber(T.secret), {}, {}, nil, nil, nil
  local most = 0 -- who has waited how often: everybody keeps that, for anybody may be host next
  for _, n in pairs(s.waits) do most = max(most, n) end
  for _, seat in ipairs(T.seats) do
    if isIn(seat) or seat.num == "w" then s.waits[seat.name] = (s.waits[seat.name] or most) + (seat.num == "w" and 1 or 0) end
    if isIn(seat) then
      local i = #names + 1
      seed, names[i], heard[i] = seed + tonumber(seat.num), seat.name, now
      if same(seat.name, self.me) then me = i end
      if same(seat.name, T.host) then host0 = i end
      if not human and not Tables.IsDummy(seat.name) then human = i end
    end
  end
  host0 = host0 or human or 1 -- a host who sits out: the first player's client plays the dummies
  local m = { id = T.id .. "." .. T.round, table = T.id, round = T.round, game = T.game, key = T.key, set = T.set, names = names, me = me,
    host0 = host0, seed = seed, startAt = T.startAt, heard = heard, hands = {}, over = false, pairs = T.pairs, who = Tables.Who(T) }
  s.match, s.wish, s.wishes, self.note = m, nil, {}, nil
  local game = Tables.GameOf(T.key)
  for i, name in ipairs(names) do
    if i == me or (host0 == me and Tables.IsDummy(name)) then m.hands[i] = game.Hand(m, i) end
  end
  game.Begin(self, m)
  self.notify("begin", m)
  self.notify("changed")
end

-- The round is decided for this client; the host's opens the next one at once.
function Tables:Finished()
  local s, m = self.s, self.s.match
  if m.over then return end
  m.over, m.overAt = true, self.now()
  local T = s.tables[m.table]
  if T and self:Table() == T then
    ns.Duels.Remember(s.hist, m)
    local game = Tables.GameOf(m.key)
    local entry = { round = m.round, key = m.key, winners = {}, cards = game.Cards and game.Cards(m) or nil }
    for _, x in ipairs(self:Standings()) do if x.place == 1 and not x.gone then entry.winners[#entry.winners + 1] = x.name end end
    table.insert(s.rounds, 1, entry)
    s.rounds[Tables.ROUNDS + 1] = nil
    if T.round == m.round then -- else the host has counted it already
      for _, x in ipairs(self:Standings()) do
        local seat = seatNamed(T, x.name)
        if x.place == 1 and not x.gone and seat and not seat.left then seat.wins = min(99, seat.wins + 1) end
      end
      setTally(self, T)
    end
    local played = m.me and (not m.pairs or m.pair) -- who has a break has nothing to do
    if played and not m.acted and not m.quit and self:Elapsed() > IDLE and others(T, self.me)[1] then
      s.out = "idle"
      self:Tell("You did nothing for a whole round, so you take a break until you are back.", true)
    end
  end
  self.notify("over", m)
  if T and T.mine and T.state == "run" and T.round == m.round then nextRound(self, T) end
  self.notify("changed")
end

-- Seconds without a word from the client that plays a seat (host0's plays the dummies).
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
  if not m or not m.me or m.over or self.now() < m.startAt then return false end
  local done = self:Game().Act(self, m, m.me, action, ...)
  if done then
    m.acted = true
    self.notify("changed")
  end
  return done
end

function Tables:Quit()
  local m = self.s.match
  if not self:Playing() then return end
  m.startAt = min(m.startAt, self.now())
  self:Act("quit")
  m.quit, m.quitAt = true, self.now()
  self.notify("changed")
end

-- Messages --------------------------------------------------------------------------------------

local receive = {}
Tables.TYPES = { NIT = true, NIS = true, NIU = true, NIQ = true, RES = true, WAT = true, WNT = true, TRN = true, PUT = true, MID = true, CRZ = true }

-- A message (from: who, never myself; the fields of Protocol.Decode).
function Tables:Receive(from, msgType, f)
  if same(from, self.me) then return end
  if Tables.SeatOf(self:Table(), from) then self.heardAt[from:lower()] = self.now() end
  if receive[msgType] then return receive[msgType](self, from, f) end
  local m = self.s.match
  if not m or f[1] ~= m.id then return end
  local game = Tables.GameOf(m.key)
  for i, name in ipairs(m.names) do
    if same(name, from) then
      m.heard[i] = self.now()
      return game.Receive(self, m, i, msgType, f)
    end
  end
  if game.Asked and Tables.SeatOf(self.s.tables[m.table], from) then game.Asked(self, m, msgType, f) end -- by somebody who only watches
end

local function whole(text, limit)
  local n = text:match("^%d+$") and #text <= 6 and tonumber(text)
  return n and n <= limit and n or nil
end

local function readSeats(roster)
  local seats = {}
  for part in (roster .. ","):gmatch("([^,]*),") do
    local name, num, wins = part:match("^([^~]+)~([^~]+)~([^~]+)$")
    if not name or #seats == Tables.SEATS or not (num:match("^%d%d?%d?%d?$") or num == "-" or num == "w" or OUT[num]) or not (wins == "-" or whole(wins, 99))
      or not isSeatName(name) or Tables.SeatOf({ seats = seats }, name) then return nil end
    seats[#seats + 1] = { name = name, num = num, wins = tonumber(wins) or 0, left = wins == "-" or nil }
  end
  return seats
end

-- The fields of a whole night, when the last of its parts has come; nil before.
local function assemble(self, from, f)
  local part, parts = f[15]:match("^(%d)%.(%d)$")
  part, parts = tonumber(part), tonumber(parts)
  if not part or part < 1 or part > parts then return nil end
  local key = from:lower()
  if parts == 1 then
    self.parts[key] = nil
    return f
  end
  local head = f[1] .. "." .. f[2] .. "." .. f[4] .. "." .. f[13] .. "." .. parts
  local p, n = self.parts[key], 0
  if not p or p.head ~= head then
    for _ in pairs(self.parts) do n = n + 1 end
    if n > 50 then self.parts = {} end
    p = { head = head }
    self.parts[key] = p
  end
  p[part] = f[12]
  local whole = { unpack(f) }
  for i = 1, parts do if not p[i] then return nil end end
  whole[12] = table.concat(p, ",")
  return whole
end

-- A night out of a message, nil when it is none.
local function read(self, f)
  local now, state, seats = self.now(), STATE_OF[f[7]], readSeats(f[12])
  local T = { id = f[1], epoch = whole(f[2], 999999), round = whole(f[4], 999999), state = state, hash = f[8], secret = f[9], at = now, seats = seats,
    rev = whole(f[13], 999999), access = (f[14] == "g" or f[14] == "i") and f[14] or nil }
  local host, secs = seats and seats[whole(f[3], Tables.SEATS) or 0], whole(f[10], 99)
  if not T.id:match("^%d%d%d%d%d%d%d%d$") or not T.rev or not T.access or not T.epoch or not T.round or not state or not host or Tables.IsDummy(host.name) or not secs then return nil end
  T.host = host.name
  if f[5] ~= "-" then
    local game, level = f[5]:match("^(.+);v(%d%d?%d?)$")
    level = tonumber(level or 0)
    T.game = game or f[5]
    T.key, T.set = Setup.Read(T.game)
    if not T.key or not Tables.GameOf(T.key) or level > Tables.LEVEL then return nil end
    -- The host's Arcade is older than this game as I know it: we would not play the same one.
    T.stale = (Tables.NEEDS[T.key] or 0) >= Tables.MARKED and level < Tables.NEEDS[T.key] or nil
  end
  T.who = (f[6] == "p" or f[6] == "s") and f[6] or nil
  if state == "call" then
    if not T.key then return nil end
    T.callAt = now + secs
  end
  if state == "run" then
    T.startAt = now + min(secs, Tables.COUNTDOWN)
    if not T.key or not T.secret:match("^%d%d%d%d%d%d%d%d$") or not enough(T) then return nil end
    if Tables.GameOf(T.key).duel then
      if not ns.Duels.Read(f[11], Tables.Ready(T)) then return nil end
      T.pairs = f[11]
    end
  elseif not T.hash:match("^%x+$") then return nil end
  return T
end

-- Room for one more night of from, who is its host. A client hosts one at a time, so an older one has ended
-- without my hearing it; true when there was one. Beyond Tables.KEPT the one not heard of for the longest goes.
local function makeRoom(self, from)
  local s, others, replaced, last = self.s, 0, false, nil
  for id, T in pairs(s.tables) do
    if not T.mine and s.at ~= id then
      if same(T.host, from) then s.tables[id], replaced = nil, true
      else
        others = others + 1
        if not last or T.at < last.at or (T.at == last.at and id < last.id) then last = T end
      end
    end
  end
  if others >= Tables.KEPT then s.tables[last.id] = nil end
  return replaced
end

function receive.NIT(self, from, f)
  f = assemble(self, from, f)
  local T, s = f and read(self, f), self.s
  if not T then return end
  local id, old = T.id, s.tables[T.id]
  if not old then -- of my group, or of a friend: nobody else has anything to tell me that I did not ask for
    if not same(from, T.host) then return end
    if not (self.member(from) == true or self.friend(from) == true) then
      local seat = seatNamed(T, self.me) -- I have left, and they have not heard it
      if seat and not seat.left and T.state ~= "gone" and self.now() - (self.upAt or -100) > 2 then
        self.upAt = self.now()
        self.send("NIU", Protocol.Encode("NIU", id), { from })
      end
      return
    end
  elseif T.epoch < old.epoch then -- an old host who does not know it yet
    if old.mine and self.now() - old.saidAt > 1 then sayTable(self, old) end
    return
  elseif T.epoch > old.epoch then -- another host: only the last one or somebody with a seat can say so, however long it was quiet
    local seat = seatNamed(old, from)
    if not same(from, old.host) and (not seat or seat.left) then return end
  else
    if not same(from, old.host) then -- two took over at the same moment: the seat further ahead is it
      local theirs, known = Tables.SeatOf(old, from), Tables.SeatOf(old, old.host)
      if not same(from, T.host) or not theirs or (known and known < theirs) then return end
    elseif T.round < old.round or (T.round == old.round and same(T.host, old.host) and T.rev < (old.rev or 0)) then return
    elseif T.round == old.round and same(T.host, old.host) and old.hash ~= "-" then
      if T.hash == "-" then T.hash = old.hash elseif T.hash ~= old.hash then return end -- a round's hash never changes
    end
  end
  if T.state == "gone" then
    s.tables[id] = nil
    if s.at == id then self:_off(plain(from) .. " ended the game night.") end
    self.notify("changed")
    return
  end
  if old and old.round == T.round then -- one clock, although every message rounds it
    for _, k in ipairs({ "callAt", "startAt" }) do if T[k] and old[k] and math.abs(T[k] - old[k]) < 2 then T[k] = old[k] end end
  end
  if same(T.host, self.me) then
    if s.at ~= id or (old and old.mine) then return end -- handed to me, but I have left
    s.tables[id] = T
    self:Tell("You pick the games now.")
    return reign(self, T)
  end
  local again = (not old or old.blank) and makeRoom(self, from)
  s.tables[id] = T
  if not old and not again and self.member(from) == true then self.notify("opened", T) end
  if s.at == id then
    self.confirm = true
    if old and not same(old.host, T.host) then self:Tell(plain(T.host) .. " picks the games now.") end
    self:_myTable(T, old)
  end
  self.notify("changed")
end

-- News of the night I am in.
function Tables:_myTable(T, old)
  local s, m, seat = self.s, self.s.match, seatNamed(T, self.me)
  if seat and not seat.left then s.had = true
  elseif s.had then return self:_off("You no longer have a seat in that game night.")
  end
  setTally(self, T)
  if T.stale and not s.stale then self:Tell(plain(T.host) .. " has an older Arcade: you sit out while " .. Tables.GameName(T.key) .. " is on.", true) end
  s.stale = T.stale
  if T.stale then return end
  if T.state == "run" then
    if m and m.id == T.id .. "." .. T.round then return end
    if seat and isIn(seat) and s.num and s.num.id == T.id and s.num.round == T.round and s.num.num ~= seat.num then
      return self:_off("Called off: your number was changed.", true)
    end
    return begin(self, T)
  end
  if T.state == "call" and not (old and old.state == "call" and old.round == T.round) then self.notify("call", T) end
end

function receive.NIS(self, from, f)
  local T, s, num, wish, rev = self.s.tables[f[1]], self.s, f[3], f[4], whole(f[5], 999999)
  if not T or T.state == "gone" or not (num:match("^%d%d?%d?%d?$") or OUT[num]) then return end
  if s.at == T.id then s.levels[from:lower()] = whole(f[6], 999) end
  if s.at == T.id and Tables.SeatOf(T, from) then
    wish = wish:match("^%l+$") and Tables.GameOf(wish) and wish or nil
    if s.wishes[from:lower()] ~= wish then
      s.wishes[from:lower()] = wish
      self.notify("changed")
    end
  end
  if not T.mine then return end
  local seat = seatNamed(T, from)
  if not seat or seat.left then
    -- Too old for the game picked: it makes way while nothing has begun, else they are told the night is full, a word they know.
    local lacks = T.key and (s.levels[from:lower()] or 0) < Tables.Needs(T.game)
    local why = not self:Admits(from) and "private" or (lacks and T.state ~= "open" or not seat and not makeSeat(T)) and "full"
    if why then
      if T.out[from] or self.now() - (T.refusedAt or -100) < 1 then return end
      T.refusedAt = self.now()
      return self.send("NIQ", Protocol.Encode("NIQ", T.id, why), { from })
    end
    if lacks then makeWay(self, T, from) end
    T.guests[from:lower()], T.out[from], T.dirty = true, nil, true
    if seat then seat.left = nil -- back before the round they left is over: they look on, and play the next one
    else
      seat = { name = from, num = "-", wins = 0, late = T.state == "call" or nil } -- a called round goes on without them
      T.seats[#T.seats + 1] = seat
    end
  end
  seat.at = self.now()
  if rev and tonumber(f[2]) == T.round then seat.rev = rev end
  if T.state == "run" then -- the numbers of a running round do not change
    if not isIn(seat) and seat.num ~= num and OUT[num] then seat.num, T.dirty = num, true end
  elseif tonumber(f[2]) ~= T.round then T.dirty = true -- they do not know this round yet
  elseif seat.num ~= num and not (seat.late and T.state == "call") then seat.num, T.dirty = num, true end
end

function receive.NIU(self, from, f)
  local T = self.s.tables[f[1]]
  local i = T and T.mine and Tables.SeatOf(T, from)
  if not i or T.seats[i].left then return end
  local name = T.seats[i].name
  removeSeat(self, T, i)
  T.out[name] = nil -- they know
end

-- The host has no seat for me.
function receive.NIQ(self, from, f)
  local T, s = self:Table(), self.s
  if not T or T.id ~= f[1] or not same(from, T.host) or s.had or (seatNamed(T, self.me) and not seatNamed(T, self.me).left) then return end
  self.notify("refused", T.id)
  self:_off(f[2] == "full" and "The game night is full." or plain(T.host) .. "'s game night is only for players who are invited.", true)
end

-- Time --------------------------------------------------------------------------------------------

-- The host's part: who is still there, the call, and saying it all again.
local function tickHost(self, T, now)
  if T.state == "gone" then
    if now - T.saidAt >= 1 then
      T.left = T.left - 1
      if T.left <= 0 then self.s.tables[T.id] = nil else sayTable(self, T) end
    end
    return
  end
  if T.state ~= "run" then
    local own, num = seatNamed(T, self.me), answer(self, T)
    if own.num ~= num then own.num, T.dirty = num, true end
  end
  for i = #T.seats, 1, -1 do
    local seat = T.seats[i]
    if not seat.left and not same(seat.name, self.me) and not Tables.IsDummy(seat.name) then
      seat.at = seat.at or now
      if now - seat.at > (seat.num == "c" and Tables.FIGHT or Tables.DROP) then removeSeat(self, T, i)
      elseif now - seat.at > Tables.ASK and seat.num ~= "-" and seat.num ~= "c" and T.state ~= "run" then seat.num, T.dirty = "-", true end
    end
  end
  if T.state == "call" and now >= T.callAt then return run(self, T) end
  if now - (T.outAt or -100) >= 1.5 and next(T.out) then
    T.outAt = now
    local names = {}
    for name in pairs(T.out) do names[#names + 1] = name end
    for _, name in ipairs(names) do T.out[name] = T.out[name] > 1 and T.out[name] - 1 or nil end
    sayTable(self, T, names)
  end
  local since = now - T.saidAt
  if (T.dirty and since >= 0.5) or since >= Tables.BEAT then
    local news = T.dirty
    T.dirty = nil
    sayTable(self, T)
    if news then self.notify("changed") end
  elseif now - T.nudgedAt >= Tables.NUDGE then
    local behind = {}
    for _, seat in ipairs(T.seats) do
      if not seat.left and seat.at and now - seat.at < Tables.GONE and (seat.rev or 0) < T.rev and not Tables.IsDummy(seat.name)
        and not same(seat.name, self.me) then behind[#behind + 1] = seat.name end
    end
    T.nudgedAt = now
    if behind[1] then sayTable(self, T, behind) end
  end
end

local function tickGuest(self, T, now)
  local s, i = self.s, Tables.SeatOf(T, self.me)
  local seat = T.seats[i or 0]
  if s.at ~= T.id then
    if now - T.at > Tables.FORGET then
      s.tables[T.id] = nil
      self.notify("changed")
    elseif seat and not seat.left and now - (self.upAt or -100) > 2 then
      self.upAt = now -- they still think I am in
      sayLeft(self, T)
    end
    return
  end
  if not seat or seat.left then
    if now - (s.joinAt or 0) > JOIN_WAIT then return self:_off("No answer from " .. plain(T.host) .. ": you have no seat.") end
  else
    local ahead, company, heard = 0, false, false
    for n, other in ipairs(T.seats) do
      if n ~= i and not other.left and not same(other.name, T.host) and not Tables.IsDummy(other.name) then
        if n < i then ahead = ahead + 1 end
        company, heard = true, heard or (self.heardAt[other.name:lower()] or 0) > T.at
      end
    end
    local host = seatNamed(T, T.host)
    local patient = company and not heard or host and host.num == "c" and T.state ~= "run"
    if now - T.at > Tables.TAKE_OVER + Tables.NEXT_SEAT * ahead + (patient and Tables.PATIENCE or 0) then return takeOver(self, T) end
  end
  local num, said = answer(self, T), s.said
  local known = seat and (seat.num == num or T.state == "run")
  if not said or said.round ~= T.round or said.num ~= num or said.wish ~= (s.wish or "-") or now - said.all >= Tables.SAY_AGAIN then self:_answer(T)
  elseif not known and now - said.at >= 2 or (self.confirm and now - said.at >= 0.3) then self:_answer(T, true) end
end

-- Nobody counts as silent for a time this client was away itself.
local function nobodySilent(self)
  local s, now = self.s, self.now()
  for _, T in pairs(s.tables) do
    T.at = now
    for _, seat in ipairs(T.seats) do seat.at = seat.at and now end
  end
  local m = s.match
  if not m then return end
  for i in ipairs(m.heard) do m.heard[i] = now end
  if m.midAt then m.midAt = now end
end

-- Moves everything on: call it often.
function Tables:Tick()
  local s, now = self.s, self.now()
  if self.locked() then self.lockedAt = now end -- a boss fight: nothing gets through, and for a moment afterwards
  if now - (self.tickedAt or now) > HANG or now - (self.lockedAt or -100) < 3 then nobodySilent(self) end -- or a loading screen
  self.tickedAt = now
  local ids = {}
  for id in pairs(s.tables) do ids[#ids + 1] = id end
  for _, id in ipairs(ids) do
    local T = s.tables[id]
    if T and T.mine then tickHost(self, T, now) elseif T then tickGuest(self, T, now) end
  end
  local pass = s.passing
  if pass and now - pass.at >= 1 then
    local T = s.tables[pass.id]
    if pass.left > 0 and T and not T.mine and T.epoch == pass.epoch and T.at <= pass.at then -- the new one has said nothing yet
      pass.left, pass.at = pass.left - 1, now
      sayTable(self, T)
    else s.passing = nil end
  end
  local m = s.match
  if not m then return end
  if not m.over and not m.me then -- nobody is left to tell me how it ended
    local quiet = true
    for i, name in ipairs(m.names) do if not Tables.IsDummy(name) and self:Silent(m, i) < 2 * Tables.GONE then quiet = false end end
    if quiet then return self:Finished() end
  end
  ns.Dummies.Tick(self, m)
  self:Game().Tick(self, m)
end

-- A reload --------------------------------------------------------------------------------------------

-- What to keep over a reload (nil: nothing), with the time on the server's clock.
function Tables:Export(at)
  if not self.s.at and not self:Playing() then return nil end
  return { v = 5, at = at, me = self.me, clock = self.now(), s = self.s }
end

-- Goes on with it. false when it is too old or not mine. Nobody counts as silent for the time I was away.
function Tables:Restore(saved, at)
  if type(saved) ~= "table" or saved.v ~= 5 or saved.me ~= self.me or type(saved.s) ~= "table" or type(saved.s.tables) ~= "table"
    or type(saved.at) ~= "number" or at - saved.at > Tables.KEEP or at < saved.at or type(saved.clock) ~= "number" or saved.clock > self.now() then return false end
  self.s = saved.s
  local s, now, m = self.s, self.now(), saved.s.match
  s.levels = s.levels or {}
  s.tally, s.wishes, s.hist, s.rounds, s.waits = s.tally or {}, s.wishes or {}, s.hist or {}, s.rounds or {}, s.waits or {}
  s.said = nil -- tell everybody: there may be another host by now
  nobodySilent(self)
  if m then
    local game = Tables.GameOf(m.key)
    if not game then s.match = nil elseif game.Restored then game.Restored(self, m) end
  end
  self.notify("changed")
  return true
end
