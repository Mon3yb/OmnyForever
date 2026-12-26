-- Arcade: the side games, played beside something else, a move now and then, over days: Five in a Row and
-- Tic-Tac-Toe between two players anywhere. Pure over the saved data: the clock, the messages and the client's
-- locks are injected, so two clients can play each other in a test over a server that loses things.
--
-- A game is a series of boards against one player (at most one for each game and player):
--   id, game (the text of Setup.lua: "five", "five;n4", "zeppelins", "tictactoe"), who, class (of who, when known),
--   seat (mine: 1 invited, 2 was invited), phase, moves = { field, ... } of the running board, s = { boards seat 1 won,
--   boards seat 2 won, drawn } before it, resigned (the seat that gave the board up), counted (so many boards are in
--   the Stats), at (the server's time of the last change), draft (a field: played here, but it cannot go out yet), reason (why it ended),
--   news (something has happened that the player has not looked at)
-- In Zeppelin Hunt a turn is three shots, so the draft is a list of up to three fields and the whole salvo goes
-- out at once; a click on a field of the draft takes that shot back. A half salvo does not survive a reload.
-- Zeppelin Hunt has seven more, all of them for the running board (Core/Zeppelins.lua): salt (my map, secret),
--   ready (it is locked in and may not be changed any more), lock (theirs, "-" until they are ready),
--   told (their answers to my shots), down (those of their zeppelins that I have shot down), open (their salt, once their board is over), cheat (why it did not fit)
-- phase: "i" an invitation, mine (seat 1) or to me (seat 2)   "p" playing, also between two boards
--        "o" somebody says we have a game I know nothing of   "d" they have declined   "c" they have closed it
-- Of a game that is gone a tombstone stays ({ id, who, phase "d" or "c", reason, at, told }): it answers whoever
-- still has the game, else every message of theirs would bring it back.
--
-- One message, always the whole of it (Protocol.lua): SG|id|game|phase|n|moves|want|x
--   phase i, p, r1, r2 (that seat has given the board up), d, c, v (I do not know this game); n moves;
--   want 1: tell me what you have, 0: this is the answer; x: the sender's seat and s ("2.1.0.4"), of d, c, v the reason
--   In Zeppelin Hunt the moves are "<shots>~<answers>~<lock>~<salt>~<has>~<down>": both players' shots in one list, the
--   sender's answers to the receiver's shots, and at the end the zeppelins that are down by them ("-" none), the lock on the sender's map ("-" while it is not locked in) and,
--   once the board is over, the salt with the map in it ("-" before). has: what the sender has of the
--   receiver, the first four signs of their lock, with a "+" behind them when their salt is there too, else "-".
--   Without it nobody would know whether a lock or a salt has arrived; and a lock that is not mine tells me that
--   I have lost my map. An older client does not know the game and answers "version", as for any other.
-- What comes in is played through the rules, then the two states become one (merge):
--   the later board wins; on the same one the longer list, when the other is its beginning; when they part the one
--   who did not make that move is right, for only its maker can have sent it; a board that is over by its moves is
--   not given up any more. Both sides come to the same.
-- A client goes on to the next board only when the other one is known to have the end of this one, so nobody is ever
-- told of a board without knowing how the one before it ended (unless saved data were lost: then the other's count).
-- A move goes out only when the other one is known to have the state before it (sure).
local _, ns = ...

local Five, Protocol, Session, Zeppelins = ns.Five, ns.Protocol, ns.Session, ns.Zeppelins
local floor, max, min = math.floor, math.max, math.min

local Side = {}
Side.__index = Side
ns.Side = Side

Side.NEEDS = "0.8.0" -- the first version that has them as they are now
Side.LATER = "0.10.0" -- and the first with options for Five in a Row
Side.PLACED = "0.11.0" -- and with fleets that everybody places
Side.HUNT = "zeppelins;v2" -- the text of Zeppelin Hunt; without the end it was the one of 0.10.0, which drew the maps
Side.MAX = 4 -- games of mine at once
Side.WAITING = 5 -- invitations to me at once
Side.INVITE_EVERY = 60 -- seconds before the same player may invite to the same game again
Side.NEXT = 3 -- seconds a finished board of Tic-Tac-Toe stays
Side.REPEAT = { 5, 30, 120 } -- then only when something happens
Side.APART = 2 -- seconds between the first words of several games after a login
Side.ANSWERS = 0.5 -- seconds between two messages about the same game when one is an answer
Side.CHECKING = 5 -- so long "Checking with Bob" is said
Side.DAYS = 7 -- without a move, then the game is gone
Side.TOMBS, Side.TOMB_DAYS = 50, 30
local DAY = 86400
local BOARDS = 9999 -- more than anybody plays; keeps the message short

local same = Session.SameName

function Side.Key(text) return text:match("^%l+") end
local function hunt(game) return Side.Key(game) == "zeppelins" end

-- The board of a game's text, nil for one this version has not got.
function Side.KindOf(text)
  if type(text) ~= "string" then return nil end
  if hunt(text) then return (text == Side.HUNT or text == "zeppelins") and Zeppelins.KIND or nil end
  return Five.Kind(text)
end

-- Whether text names a side game this version knows.
function Side.Knows(text) return Side.KindOf(text) ~= nil and text ~= "zeppelins" end

-- The first version that can play that game.
function Side.Since(text) return hunt(text) and Side.PLACED or text:find(";", 1, true) and Side.LATER or Side.NEEDS end

-- Whether version ("0.7.1") has the side games, or the one of that text; nil when the version is unknown.
function Side.HasThem(version, text)
  if not version then return nil end
  local function number(text)
    local a, b, c = text:match("^(%d+)%.(%d+)%.?(%d*)")
    return a and tonumber(a) * 1e6 + tonumber(b) * 1e3 + (tonumber(c) or 0) or 0
  end
  return number(version) >= number(text and Side.Since(text) or Side.NEEDS)
end

-- What is saved -----------------------------------------------------------------------------------------

local function boardOf(g) return g.s[1] + g.s[2] + g.s[3] + 1 end

-- The board of a state, played through the rules. Zeppelin Hunt knows two readings: blind, which only says
-- that every move is a shot and whose it was (that never needs a fleet, so both clients read it alike), and
-- the one its owner sees, with its own map and what it has been told of its own shots.
local function blind(game, first, moves)
  if not hunt(game) then return Five.Replay(game, first, moves) end
  return Zeppelins.Replay(first, moves, {})
end

-- The fields of a draft: none, the one stone, or the shots of the salvo clicked so far.
local function drafted(g)
  if g.draft == nil then return {} end
  return hunt(g.game) and g.draft or { g.draft }
end

-- Where a click on field puts a stone or a shot, nil when it is no move. A field already in the draft is none.
local function landing(game, st, field, draft)
  for _, at in ipairs(draft or {}) do if at == field then return nil end end
  if hunt(game) then return Zeppelins.Landing(st, field) end
  return Five.Landing(st, field)
end

-- Whether the draft is a whole move that can go out: a stone, or a salvo of three (fewer only when the sky
-- holds no more field for me).
local function ripe(g, st, seat)
  local draft = drafted(g)
  if not hunt(g.game) then return draft[1] ~= nil end
  return #draft >= Zeppelins.SALVO or (draft[1] ~= nil and #st.shots[seat] + #draft >= Zeppelins.FIELDS)
end

local function replay(g)
  local first = Five.First(boardOf(g))
  if not hunt(g.game) then return Five.Replay(g.game, first, g.moves) end
  return Zeppelins.Replay(first, g.moves,
    { seat = g.seat, fleet = g.salt and Zeppelins.Fleet(g.salt) or nil, told = g.told or "" })
end

local function whole(n) return type(n) == "number" and n >= 0 and n % 1 == 0 end

local LIVE = { i = true, p = true, o = true }

-- A saved game as it can be played on, nil when it cannot.
local function mended(g, time)
  if type(g) ~= "table" or type(g.id) ~= "string" or type(g.who) ~= "string" or not Side.Knows(g.game) or (g.seat ~= 1 and g.seat ~= 2)
    or not LIVE[g.phase] or type(g.moves) ~= "table" or type(g.s) ~= "table"
    or not (whole(g.s[1]) and whole(g.s[2]) and whole(g.s[3])) then return nil end
  if hunt(g.game) then
    g.draft = nil -- a salvo that is only half clicked is not worth saving
    if not Zeppelins.Fleet(g.salt) then g.salt, g.ready = nil, nil end
    if type(g.told) ~= "string" or type(g.down) ~= "string" then g.told, g.down = "", "" end
    if type(g.lock) ~= "string" then g.lock = nil end
    if type(g.open) ~= "string" then g.open = nil end
    g.ready, g.cheat = g.salt ~= nil and g.ready == true or nil, nil
    if not g.ready then g.moves = {} end -- nobody shoots before my map is locked in
  end
  if not replay(g) then return nil end
  g.counted, g.at = tonumber(g.counted) or 0, min(tonumber(g.at) or 0, time)
  if type(g.draft) ~= "number" and not hunt(g.game) then g.draft = nil end
  if g.resigned ~= 1 and g.resigned ~= 2 then g.resigned = nil end
  return g
end

-- opts: me (my full name), db (OmnyArcadeDB; kept in it: side[me]), now() (seconds), time() (the server's),
--   random() ([0, 1)), cast(name, key, make) and forget(name, key) (Line.lua), hold() (messages are locked: moves wait as a draft),
--   may(name) (nil, or why nobody may invite me now: "dnd", or "ignored": then nothing is said)
--   notify(kind, game): "changed", "invited", "answered" (they have accepted), "refused", "moved" (their move, or how the
--     board ended by it), "closed", "restored" (their copy knew more than mine)
--     and for Zeppelin Hunt, called off: "cheated" (their map does not fit what they said), "lost" (a map is gone)
--   result({ game, text, opponent, result, rounds (stones on the board), detail, id, gaveUp }): a board that counts, once
function Side.New(opts)
  local function no() end
  local self = setmetatable({ me = opts.me, db = opts.db, now = opts.now, time = opts.time, random = opts.random, cast = opts.cast,
    forget = opts.forget or no, hold = opts.hold or no, may = opts.may or no, notify = opts.notify or no, result = opts.result or no,
    run = {}, invitedAt = {} }, Side)
  if type(self.db.side) ~= "table" then self.db.side = {} end
  local saved = type(self.db.side[self.me]) == "table" and self.db.side[self.me] or {}
  local mine = { games = {}, gone = {} }
  self.db.side[self.me] = mine
  self.games, self.gone = mine.games, mine.gone
  local time, now = self.time(), self.now()
  for _, t in ipairs(type(saved.gone) == "table" and saved.gone or {}) do
    if type(t) == "table" and type(t.id) == "string" and type(t.who) == "string" and Side.Knows(t.game) and (t.phase == "c" or t.phase == "d")
      and time - (tonumber(t.at) or 0) < Side.TOMB_DAYS * DAY then self.gone[#self.gone + 1] = t end
  end
  for _, g in ipairs(type(saved.games) == "table" and saved.games or {}) do
    if mended(g, time) then self.games[#self.games + 1] = g
    elseif type(g) == "table" and type(g.id) == "string" and type(g.who) == "string" then self:_tomb(g, g.phase == "d" and "d" or "c", nil, true) end
  end
  self:_expire()
  local n = 0
  for _, g in ipairs(self.games) do
    n = n + 1
    self:_ask(g, now + n * Side.APART)
  end
  for _, t in ipairs(self.gone) do
    if not t.told and time - t.at < Side.DAYS * DAY then
      n = n + 1
      self:_ask(t, now + n * Side.APART)
    end
  end
  return self
end

-- What is not saved of a game: sure (they have what I have), ask (I want to hear that), at (when it is said again),
-- tries, since (when I first asked), answer (they want to hear), saidAt,
-- nextAt (when the next board comes), st (the board as played)
function Side:_run(g)
  local r = self.run[g.id] or {}
  self.run[g.id] = r
  return r
end

-- They have to tell what they have; said first at at.
function Side:_ask(g, at)
  local r = self:_run(g)
  at = at or self.now()
  r.sure, r.ask, r.at, r.tries, r.since = false, true, at, 0, at
end

local function find(list, id) for i, x in ipairs(list) do if x.id == id then return x, i end end end

function Side:Find(id) return (find(self.games, id)) end

-- My game with name of that kind (key), nil when there is none.
function Side:With(name, key)
  for _, g in ipairs(self.games) do if same(g.who, name) and Side.Key(g.game) == key then return g end end
end

-- Messages --------------------------------------------------------------------------------------------------

-- The message about id as things are when it goes out; nil when there is nothing to say any more.
function Side:Text(id)
  local want = self.run[id] and self.run[id].ask and 1 or 0
  local g = self:Find(id)
  if not g then
    local t = find(self.gone, id)
    return t and Protocol.Encode("SG", id, t.game, t.phase, 0, "-", want, t.reason or "-")
  end
  if g.phase == "d" or g.phase == "c" then return Protocol.Encode("SG", id, g.game, g.phase, 0, "-", 0, "-") end
  if g.phase == "o" then return nil end
  return Protocol.Encode("SG", id, g.game, g.resigned and "r" .. g.resigned or g.phase, #g.moves, self:_moves(g), want,
    table.concat({ g.seat, g.s[1], g.s[2], g.s[3] }, "."))
end

-- The moves field. Zeppelin Hunt puts three more things in it: what I answer to their shots (only I can),
-- the lock on my map, and my salt once my board is over, so they can check every answer I gave; and what I
-- have of theirs.
function Side:_moves(g)
  if not hunt(g.game) then return Five.Pack(g.moves) end
  local st = self:Board(g)
  local fleet, shots = g.salt and Zeppelins.Fleet(g.salt), st.shots[3 - g.seat]
  local answers, down = fleet and Zeppelins.Answers(fleet, shots) or "", fleet and Zeppelins.Down(fleet, shots) or ""
  return table.concat({ Zeppelins.Pack(g.moves), Zeppelins.PackAnswers(answers),
    g.ready and Zeppelins.Lock(g.salt) or "-", self:Result(g) and g.salt or "-",
    g.lock and g.lock ~= "-" and g.lock:sub(1, 4) .. (g.open and "+" or "") or "-", down == "" and "-" or down }, "~")
end

-- Zeppelin Hunt: what they say they have of me (has) when everything I have said is there.
function Side:_given(g)
  return g.ready and Zeppelins.Lock(g.salt):sub(1, 4) .. (self:Result(g) and "+" or "") or "-"
end

function Side:_say(g)
  local r, now = self:_run(g), self.now()
  r.answer, r.saidAt = nil, now
  if r.ask then
    r.tries = (r.tries or 0) + 1
    r.at = Side.REPEAT[r.tries] and now + Side.REPEAT[r.tries]
  end
  local id = g.id
  self.cast(g.who, "SG" .. id, function() return self:Text(id) end)
end

-- A state of mine they do not have yet.
function Side:_tell(g)
  self:_ask(g)
  self:_say(g)
end

-- The board ----------------------------------------------------------------------------------------------------

-- The running board as played (Five.lua).
function Side:Board(g)
  local r = self:_run(g)
  if not r.st then r.st = replay(g) end
  return r.st
end

-- Who won the board, "draw", nil while it goes on.
function Side:_winner(g) return self:Board(g).winner or (g.resigned and 3 - g.resigned) end

-- How the board ended for me: "win", "loss", "draw"; nil while it goes on.
function Side:Result(g)
  local winner = self:_winner(g)
  return winner and (winner == "draw" and "draw" or winner == g.seat and "win" or "loss") or nil
end

function Side:MyMove(g)
  if g.phase ~= "p" or self:Result(g) or self:Board(g).turn ~= g.seat then return false end
  return not hunt(g.game) or (g.ready == true and g.lock ~= nil and g.lock ~= "-")
end

-- Whether something has to be done by me: a move, or a map to lock in.
function Side:Due(g) return self:MyMove(g) or self:Placing(g) end

-- Zeppelin Hunt before the first shot: my map is drawn but not locked in, so it can still be changed.
function Side:Placing(g) return hunt(g.game) and g.phase == "p" and not g.ready and self:Result(g) == nil end

-- My map is in and theirs is not: nobody shoots yet.
function Side:Waits4Map(g)
  return hunt(g.game) and g.phase == "p" and g.ready == true and (g.lock == nil or g.lock == "-") and self:Result(g) == nil
end

-- A map of my own, drawn afresh, or the fleet I have placed: only before it is locked in.
function Side:Shuffle(id, fleet)
  local g = self:Find(id)
  if not g or not self:Placing(g) then return false end
  g.salt, self:_run(g).st = fleet and Zeppelins.SaltOf(fleet, self.random) or Zeppelins.Salt(self.random), nil
  self.notify("changed", g)
  return true
end

-- Locks my map in; from now on it can be shown but not changed, and the other one may shoot.
function Side:Ready(id)
  local g = self:Find(id)
  if not g or not self:Placing(g) then return false end
  g.ready, g.at, self:_run(g).st = true, self.time(), nil
  self:_tell(g)
  self.notify("changed", g)
  return true
end

-- The series from my side: won, lost, drawn; a board that is over counts already.
function Side:Series(g)
  local w, l, d = g.s[g.seat], g.s[3 - g.seat], g.s[3]
  local result = self:Result(g)
  return w + (result == "win" and 1 or 0), l + (result == "loss" and 1 or 0), d + (result == "draw" and 1 or 0)
end

-- What the running board is called in the Stats (the id of its result).
function Side:ResultId(g) return g.id .. "." .. boardOf(g) end

-- Zeppelin Hunt: whether their map is open and every answer they gave has been found true. A board whose map
-- was never opened counts for nobody: a client that says nothing shall not win by it.
function Side:Checked(g) return not hunt(g.game) or (g.open ~= nil and not g.cheat) end

-- A finished board goes into the Stats: when both have it, or when the game goes. Never twice.
function Side:_count(g)
  if not self:Checked(g) then return end -- first: a board that was called off may not even be playable
  local result, board = self:Result(g), boardOf(g)
  if not result or g.counted >= board or (g.phase ~= "p" and g.phase ~= "c") then return end
  g.counted = board
  local key, detail = Side.Key(g.game), {}
  if result == "win" and not g.resigned then
    -- Tic-Tac-Toe counts the marks of both, as it does as a Duel; Five in a Row my stones.
    if key == "tictactoe" then detail.turns = #g.moves
    elseif key == "zeppelins" then detail.salvos = Zeppelins.Salvos(self:Board(g).shots[g.seat])
    elseif Side.KindOf(g.game).need == 5 then -- four in a row takes fewer, and would spoil the record
      detail.stones = floor((#g.moves + (self:Board(g).first == g.seat and 1 or 0)) / 2)
    end
  end
  self.result({ game = key, text = g.game, opponent = g.who, result = result, rounds = #g.moves, detail = detail,
    id = self:ResultId(g), gaveUp = g.resigned ~= nil or nil })
end

-- The seat's place in s that a finished board adds to.
function Side:_slot(g)
  local winner = self:_winner(g)
  return winner == "draw" and 3 or winner
end

-- Zeppelin Hunt: a map of my own for the board that begins, not locked in yet.
function Side:_map(g)
  if not hunt(g.game) then return end
  g.salt, g.ready, g.lock, g.told, g.down, g.open, g.cheat = Zeppelins.Salt(self.random), nil, nil, "", "", nil, nil
end

-- The board of the series after this one.
function Side:_next(g)
  self:_count(g)
  local slot = self:_slot(g)
  g.s[slot] = g.s[slot] + 1
  g.moves, g.resigned, g.draft, g.at = {}, nil, nil, self.time()
  self:_map(g)
  local r = self:_run(g)
  r.st, r.nextAt = nil, nil
end

-- Games that go -------------------------------------------------------------------------------------------------

-- Leaves a tombstone. told: they need not hear of it (they know, or will ask).
function Side:_tomb(g, phase, reason, told)
  local t = { id = g.id, who = g.who, game = Side.Knows(g.game) and g.game or "five", phase = phase, reason = reason, at = self.time(), told = told or nil }
  table.insert(self.gone, 1, t)
  for i = #self.gone, Side.TOMBS + 1, -1 do
    self.run[self.gone[i].id] = nil
    table.remove(self.gone, i)
  end
  return t
end

-- Takes a game out of the list without a trace.
function Side:_remove(g)
  local _, i = find(self.games, g.id)
  if i then table.remove(self.games, i) end
  self.run[g.id] = nil
  self.forget(g.who, "SG" .. g.id)
  return i
end

-- Ends a game here; what is finished in it still counts.
function Side:_bury(g, phase, reason, told)
  self:_count(g)
  self:_remove(g)
  local t = self:_tomb(g, phase, reason, told)
  if not told then self:_tell(t) end
  return t
end

function Side:_expire()
  for i = #self.games, 1, -1 do
    local g = self.games[i]
    if self.time() - g.at >= Side.DAYS * DAY then self:_bury(g, "c", "old", true) end
  end
end

-- What the player does ------------------------------------------------------------------------------------------

-- Whether g waits for a word of mine: an invitation to me, or a game I know nothing of.
function Side:Waits(g) return g.phase == "o" or (g.phase == "i" and g.seat == 2) end

local function ended(g) return g.phase == "d" or g.phase == "c" end

-- How many games of mine there are; those that others have ended make room for new ones.
function Side:Active()
  local n = 0
  for _, g in ipairs(self.games) do if not self:Waits(g) and not ended(g) then n = n + 1 end end
  return n
end

function Side:HasRoom() return self:Active() < Side.MAX end

function Side:_makeRoom()
  if not self:HasRoom() then return false end
  local n = 0
  for i = #self.games, 1, -1 do
    local g = self.games[i]
    if not self:Waits(g) then n = n + 1 end
  end
  for i = #self.games, 1, -1 do
    local g = self.games[i]
    if n >= Side.MAX and ended(g) then
      self:_bury(g, g.phase, nil, true)
      n = n - 1
    end
  end
  return true
end

local LETTERS = "abcdefghijklmnopqrstuvwxyz0123456789"

-- Whether name is one of my own characters: both can never be online together.
function Side:Mine(name)
  for who in pairs(self.db.side) do if type(who) == "string" and same(who, name) then return true end end
  return false
end

-- Invites name to a game (its text). The game; nil and why: "self", "full", or "exists" and the game there is.
function Side:Invite(name, text, class)
  if self:Mine(name) then return nil, "self" end
  if text == "zeppelins" then text = Side.HUNT end
  local g = self:With(name, Side.Key(text))
  if g and ended(g) then
    self:_bury(g, g.phase, nil, true)
    g = nil
  end
  if g and self:Waits(g) then
    local ok, why = self:Accept(g.id)
    return ok and g or nil, why
  end
  if g then return nil, "exists", g end
  if not self:_makeRoom() then return nil, "full" end
  local id = ""
  for _ = 1, 8 do
    local i = floor(self.random() * #LETTERS) + 1
    id = id .. LETTERS:sub(i, i)
  end
  g = { id = id, game = text, who = name, class = class, seat = 1, phase = "i", moves = {}, s = { 0, 0, 0 }, counted = 0, at = self.time() }
  self:_map(g)
  self.games[#self.games + 1] = g
  self:_tell(g)
  self.notify("changed", g)
  return g
end

-- Says yes to an invitation, or goes on with a game I had lost. false and "full" when there is no room.
function Side:Accept(id)
  local g = self:Find(id)
  if not g or not self:Waits(g) then return false end
  if not self:_makeRoom() then return false, "full" end
  if hunt(g.game) and not g.salt then self:_map(g) end
  g.phase, g.news, g.at = "p", nil, self.time()
  self:_tell(g)
  self.notify("changed", g)
  return true
end

-- Declines, withdraws, drops or closes: the game is gone here, and they hear of it.
function Side:Close(id)
  local g = self:Find(id)
  if not g then return false end
  self:_bury(g, g.phase == "i" and g.seat == 2 and "d" or "c", nil, ended(g))
  self.notify("changed", g)
  return true
end

-- A board of Five in a Row can be given up; one of Tic-Tac-Toe is not worth it.
function Side:CanResign(g)
  local key = Side.Key(g.game)
  return g.phase == "p" and not self:Result(g) and #g.moves > 0 and (key == "five" or key == "zeppelins")
end

-- Gives the board up; the series stays.
function Side:Resign(id)
  local g = self:Find(id)
  if not g or not self:CanResign(g) then return false end
  g.resigned, g.draft, g.news, g.at = g.seat, nil, nil, self.time()
  self:_tell(g)
  self.notify("changed", g)
  return true
end

-- Whether the next board can begin: this one is over, and they know how.
function Side:CanGoOn(g)
  return g.phase == "p" and self:Result(g) ~= nil and self:Checked(g) and self:_run(g).sure == true and boardOf(g) < BOARDS
end

-- "Play again": the next board of the series. (Tic-Tac-Toe does so by itself.)
function Side:Again(id)
  local g = self:Find(id)
  if not g or not self:CanGoOn(g) then return false end
  self:_next(g)
  g.news = nil
  self:_tell(g)
  self.notify("changed", g)
  return true
end

function Side:_commit(g)
  local r = self:_run(g)
  for _, field in ipairs(drafted(g)) do g.moves[#g.moves + 1] = field end
  g.draft, g.news, g.at = nil, nil, self.time()
  r.st, r.nextAt = nil, nil
  self:_tell(g)
  self.notify("changed", g)
end

-- Everything that is drafted and whole goes out, if it may.
function Side:_maySend(g)
  if not ripe(g, self:Board(g), g.seat) then return end
  if self:_run(g).sure and not self.hold() then self:_commit(g) end
end

-- A click on a field: the move is made, at once. Only while messages are locked, or until the other side has confirmed the
-- state before it (after a login), it waits as a draft; until then a click elsewhere takes its place.
-- Zeppelin Hunt drafts the whole salvo: three shots are one move, and a click on one of them takes it back.
function Side:Click(id, field)
  local g = self:Find(id)
  if not g or not self:MyMove(g) then return false end
  if hunt(g.game) then
    local draft, took = g.draft or {}, false
    for i, at in ipairs(draft) do
      if at == field then
        table.remove(draft, i)
        took = true
        break
      end
    end
    if not took then
      if ripe(g, self:Board(g), g.seat) then return false end -- full, and waiting to go out
      if not landing(g.game, self:Board(g), field, draft) then return false end
      draft[#draft + 1] = field
    end
    g.draft, g.news = draft[1] and draft or nil, nil
    self:_maySend(g)
    if self:Find(id) and g.draft then self.notify("changed", g) end
    return true
  end
  field = landing(g.game, self:Board(g), field)
  if not field then return false end
  g.draft, g.news = field, nil
  self:_maySend(g)
  if g.draft then self.notify("changed", g) end
  return true
end

-- The shots of the salvo that are clicked but not out yet.
function Side:Draft(g) return drafted(g) end

function Side:Seen(id)
  local g = self:Find(id)
  if g then g.news = nil end
end

-- What there is to say about the line to them: "checking" (just asked), "waiting" (no answer so far), nil: all is well.
function Side:State(g)
  local r = self:_run(g)
  if r.sure or g.phase == "o" or ended(g) then return nil end
  return self.now() - (r.since or 0) < Side.CHECKING and "checking" or "waiting"
end

-- Everything that is due: call it often.
function Side:Tick()
  local now = self.now()
  self.held = self.hold() and true or nil
  if now >= (self.expireAt or 0) then
    self.expireAt = now + 60
    self:_expire()
  end
  for _, g in ipairs(self.games) do
    local r = self:_run(g)
    if Side.Key(g.game) == "tictactoe" and self:CanGoOn(g) then
      r.nextAt = r.nextAt or now + Side.NEXT
      if now >= r.nextAt then
        self:_next(g)
        self.notify("changed", g)
      end
    end
    if g.draft and r.sure and not self.held and ripe(g, self:Board(g), g.seat) then self:_commit(g) end
  end
  for _, list in ipairs({ self.games, self.gone }) do
    for _, g in ipairs(list) do
      local r = self.run[g.id]
      if r and ((r.ask and r.at and now >= r.at) or (r.answer and now - (r.saidAt or -100) >= Side.ANSWERS)) then self:_say(g) end
    end
  end
end

-- name is there (heard, or a list shows them online): what they have not confirmed is said again.
function Side:Nudge(name)
  local now = self.now()
  for _, list in ipairs({ self.games, self.gone }) do
    for _, g in ipairs(list) do
      local r = self.run[g.id]
      if r and r.ask and same(g.who, name) and now - (r.saidAt or -100) >= Side.REPEAT[1] then r.at, r.tries = now, 0 end
    end
  end
end

-- Whether somebody has not confirmed something yet.
function Side:Asking()
  for _, g in ipairs(self.games) do if self:_run(g).ask then return true end end
  return false
end

-- After a lock or a loading screen messages of theirs may be lost: every game is asked for once more.
function Side:Resync()
  local n = 0
  for _, g in ipairs(self.games) do
    if g.phase == "i" or g.phase == "p" then
      local r = self:_run(g)
      r.ask, r.at, r.tries, n = true, self.now() + n * Side.APART, 0, n + 1
    end
  end
end

-- What comes in ---------------------------------------------------------------------------------------------------

local ENDS = { d = true, c = true, v = true }

-- The moves field of Zeppelin Hunt: the shots, the sender's answers to mine, their lock, at the end their
-- salt, and what they have of mine. How many answers there are follows from the shots: they answer every one of mine they know of.
local function readHunt(m, field, n)
  local shots, answers, lock, salt, has, down = field:match("^([^~]*)~([^~]*)~([^~]*)~([^~]*)~([^~]*)~([^~]*)$")
  if not shots then return false end
  m.moves = Zeppelins.Unpack(shots)
  if not m.moves or tostring(#m.moves) ~= n or boardOf(m) > BOARDS then return false end
  local st = Zeppelins.Replay(Five.First(boardOf(m)), m.moves, {})
  if not st then return false end
  m.told = Zeppelins.UnpackAnswers(answers, #st.shots[3 - m.seat])
  if lock ~= "-" and not (#lock == 16 and lock:match("^%x+$")) then return false end
  if salt ~= "-" and not (#salt == Zeppelins.SALT and salt:match("^[a-z0-9]+$")) then return false end
  if has ~= "-" and not has:match("^%x%x%x%x%+?$") then return false end
  if not m.told then return false end
  m.down = down ~= "-" and down or ""
  if not Zeppelins.IsDown(m.down, select(2, m.told:gsub("s", ""))) then return false end
  m.has, m.lock, m.salt = has, lock, salt ~= "-" and salt or nil
  return m.told ~= nil
end

-- The fields of SG as { id, game, phase, resigned, moves, want, seat, s, reason }, nil when they cannot be one.
-- known is false for a game this version does not have; the rest is not read then.
local function read(f)
  local m = { id = f[1], game = f[2], phase = f[3], want = f[6] == "1", known = Side.Knows(f[2]) }
  if not m.id:match("^%w+$") or #m.id > 12 or #m.game > 24 or not m.game:match("^%l[%l%d;]*$") or not f[6]:match("^[01]$") then return nil end
  if ENDS[m.phase] then
    m.reason = f[7]:match("^%l+$") and #f[7] <= 12 and f[7] or nil
    return m
  end
  if m.phase == "r1" or m.phase == "r2" then m.phase, m.resigned = "p", tonumber(m.phase:sub(2)) end
  if m.phase ~= "i" and m.phase ~= "p" then return nil end
  if not m.known then return m end
  local seat, a, b, c = f[7]:match("^([12])%.(%d+)%.(%d+)%.(%d+)$")
  if not seat or #a > 4 or #b > 4 or #c > 4 then return nil end
  m.seat, m.s = tonumber(seat), { tonumber(a), tonumber(b), tonumber(c) }
  if hunt(m.game) then
    if not readHunt(m, f[5], f[4]) then return nil end
  else
    m.moves = Five.Unpack(f[5])
    if not m.moves or tostring(#m.moves) ~= f[4] or boardOf(m) > BOARDS then return nil end
  end
  local st = blind(m.game, Five.First(boardOf(m)), m.moves)
  if not st or (m.phase == "i" and (#m.moves > 0 or boardOf(m) > 1)) then return nil end
  m.st = st
  if st.winner then m.resigned = nil end
  return m
end

local function equal(a, b)
  if a.s[1] ~= b.s[1] or a.s[2] ~= b.s[2] or a.s[3] ~= b.s[3] or a.resigned ~= b.resigned or #a.moves ~= #b.moves then return false end
  for i = 1, #a.moves do if a.moves[i] ~= b.moves[i] then return false end end
  -- Zeppelin Hunt: and everything of theirs I keep is what they have just said.
  if hunt(a.game) and ((a.told or "") ~= (b.told or "") or (a.down or "") ~= (b.down or "") or (a.lock or "-") ~= (b.lock or "-") or a.open ~= b.salt) then return false end
  return true
end

local function copy(list) return { unpack(list) } end

-- Makes one state out of g and theirs. What happened: nil (nothing), "moved" or "restored".
-- Afterwards a board of Zeppelin Hunt may be none (Board is nil), by shots nobody can have made: see _hunted.
function Side:_merge(g, m)
  local mine, theirs = boardOf(g), boardOf(m)
  if theirs < mine then return nil end
  local function take()
    g.moves, g.resigned, self:_run(g).st = copy(m.moves), m.resigned, nil
    -- Their answers belong to their list of shots; without a map of my own there are no shots of theirs to take.
    if hunt(g.game) then g.told, g.down = g.ready and m.told or "", g.ready and m.down or "" end
    if hunt(g.game) and not g.ready then g.moves = {} end
  end
  if theirs == mine + 1 and self:Result(g) and m.s[self:_slot(g)] == g.s[self:_slot(g)] + 1 then
    self:_next(g) -- they have gone on to the next board
    take()
    return "moved"
  end
  if theirs > mine or m.s[1] > g.s[1] or (m.s[1] == g.s[1] and m.s[2] > g.s[2]) then
    -- Boards I know nothing of: my saved data were older. They stay out of the Stats: I have not seen them.
    g.s, g.counted = copy(m.s), max(g.counted, theirs - 1)
    self:_map(g)
    take()
    return "restored"
  elseif m.s[1] ~= g.s[1] or m.s[2] ~= g.s[2] then return nil end
  local given, part, what = g.resigned, nil, nil
  for i = 1, min(#g.moves, #m.moves) do if not part and g.moves[i] ~= m.moves[i] then part = i end end
  local more = not part and #m.moves > #g.moves
  if more or (part and m.st.by[part] == g.seat) then
    local turn = hunt(g.game) and Zeppelins.SALVO or 1 -- so many are one move
    what = (part or #m.moves > #g.moves + turn or m.st.by[#m.moves] == g.seat) and "restored" or "moved"
    take()
  end
  -- Given up by one, or by both at the same moment: then the one who has invited did it.
  g.resigned = given and m.resigned and min(given, m.resigned) or given or m.resigned
  local st = self:Board(g)
  if st and st.winner then g.resigned = nil end
  return what or (g.resigned ~= given and "moved") or nil
end

-- What Zeppelin Hunt takes besides the shots: their lock, the answers they owe me and, at the end, their salt,
-- which has to fit both. false and why when it does not, then nobody has won anything: "lost" (one of us has lost
-- the map, with the newest saved data: mine is not the one they know, or theirs not the one I know), "lock" (the
-- map they open is not the one they had locked in) or "answers" (it does not fit what they have answered).
function Side:_hunted(g, m)
  if not hunt(g.game) or m.phase ~= "p" then return true end
  for i = 1, 3 do if g.s[i] ~= m.s[i] then return true end end -- a late word about another board
  local r = self:_run(g)
  if m.has ~= "-" and not (g.ready and Zeppelins.Lock(g.salt):sub(1, 4) == m.has:sub(1, 4)) then return false, "lost" end
  if m.lock ~= "-" then
    if g.lock and g.lock ~= "-" and g.lock ~= m.lock then return false, "lost" end
    g.lock = m.lock
  end
  if g.ready then
    local told, more = g.told or "", m.told
    local n = min(#told, #more)
    local down, fell = g.down or "", m.down
    local k = min(#down, #fell)
    if told:sub(1, n) ~= more:sub(1, n) or down:sub(1, k) ~= fell:sub(1, k) then return false, "answers" end
    if #more > n then g.told, g.down, r.st = more, fell, nil end
  end
  local st = self:Board(g)
  if not st then return false, "answers" end -- shots after the end
  if m.salt and not g.open then
    local ok, why = Zeppelins.Checks(g.lock or "-", m.salt, st.shots[g.seat], g.told or "", g.down)
    if not ok then return false, why end
    g.open = m.salt
  end
  return true
end

-- An answer to somebody about a game there is nothing of here; one a second at most, whoever asks.
function Side:_reply(from, m, phase)
  local now = self.now()
  if now - (self.repliedAt or -100) < 1 then return end
  self.repliedAt = now
  self.cast(from, "SG" .. m.id, function() return Protocol.Encode("SG", m.id, m.game, phase, 0, "-", 0, "-") end)
end

-- Whether from may put one more thing in front of me: an invitation, or a game I do not know.
function Side:_mayCome(from, key)
  local now, waiting = self.now(), 0
  for who, at in pairs(self.invitedAt) do if now - at >= Side.INVITE_EVERY then self.invitedAt[who] = nil end end
  for _, g in ipairs(self.games) do if self:Waits(g) then waiting = waiting + 1 end end
  if waiting >= Side.WAITING or self.invitedAt[from:lower() .. key] then return false end
  self.invitedAt[from:lower() .. key] = now
  return true
end

-- A message about a game that is not in my list.
function Side:_unknown(from, m)
  if ENDS[m.phase] then
    if m.want then self:_reply(from, m, "c") end
    return
  end
  local why, key = self.may(from), Side.Key(m.game)
  if why == "ignored" then return end
  if not m.known then return self:_reply(from, m, "v") end
  if self:Mine(from) then return end
  local g = self:With(from, key)
  local old = g and (ended(g) or self:Waits(g)) and g
  if not old and g and g.phase == "i" and m.phase == "i" and m.id < g.id then
    -- Both have invited: the smaller id stays, and who has it need not accept any more.
    local i = self:_remove(g)
    g = { id = m.id, game = m.game, who = g.who, class = g.class, seat = 2, phase = "p", moves = {}, s = { 0, 0, 0 }, counted = 0, at = self.time(), news = true }
    self:_map(g)
    table.insert(self.games, i, g)
    self:_tell(g)
    return self.notify("answered", g)
  elseif not old and g then -- mine stays; if they do not know it any more they hear of it now, and may drop it
    if not self:_run(g).ask then self:_ask(g) end
    return
  end
  -- A map of mine the saved data no longer have cannot be drawn afresh: the shots that were answered would
  -- answer differently. Such a game is over here, and they hear that.
  if m.known and m.phase == "p" and hunt(m.game) then return self:_reply(from, m, "c") end
  if (why and m.phase == "p") or not self:_mayCome(from, key) then return end
  if old then self:_bury(old, ended(old) and old.phase or "c", nil, true) end -- something newer is there
  if why then
    self:_run(self:_tomb({ id = m.id, who = from, game = m.game }, "d", why, true)).answer = true
    return
  end
  g = { id = m.id, game = m.game, who = from, seat = 3 - m.seat, phase = m.phase == "i" and "i" or "o", moves = m.moves, s = m.s,
    resigned = m.resigned, at = self.time(), news = true }
  self:_foreign(g)
  self.games[#self.games + 1] = g
  self:_run(g).sure, self:_run(g).answer = true, m.want and m.phase == "i" or nil
  self.notify("invited", g)
end

-- What of a game I know only from them is not counted: every finished board, for perhaps it was counted before.
function Side:_foreign(g) g.counted = boardOf(g) - (self:Result(g) and 0 or 1) end

-- They have ended the game.
function Side:_ended(g, m)
  if ended(g) then
    self:_run(g).answer = m.want or nil
    return
  end
  if self:Waits(g) then -- withdrawn, or dropped there too
    self:_run(self:_bury(g, "c", nil, true)).answer = m.want or nil
    return self.notify("closed", g)
  end
  local refused, r = g.phase == "i", self:_run(g)
  self:_count(g)
  g.phase, g.reason, g.draft, g.news = refused and "d" or "c", m.phase == "v" and "version" or m.reason, nil, true
  r.sure, r.ask, r.at, r.answer = true, nil, nil, m.want or nil
  self.notify(refused and "refused" or "closed", g)
end

-- The fields of a message SG that from has whispered.
function Side:Receive(from, fields)
  local m = read(fields)
  if not m then return end
  local t = find(self.gone, m.id)
  if t then
    if not same(t.who, from) then return end
    local r = self:_run(t)
    if ENDS[m.phase] then t.told, r.ask, r.at = true, nil, nil end
    if m.want or not ENDS[m.phase] then r.answer = true end
    return
  end
  local g = self:Find(m.id)
  if not g then return self:_unknown(from, m) end
  if not same(g.who, from) then return end
  if ENDS[m.phase] then return self:_ended(g, m) end
  if m.game ~= g.game or m.seat == g.seat then return end
  local r = self:_run(g)
  if ended(g) then
    r.answer = true
    return
  end
  if g.phase == "o" then -- the newest of what they have
    if m.phase == "p" and boardOf(m) >= boardOf(g) then
      g.moves, g.s, g.resigned, r.st = m.moves, m.s, m.resigned, nil
      self:_foreign(g)
    end
    return
  end
  local what
  if m.phase == "p" and g.phase == "i" then
    g.phase = "p"
    what = g.seat == 1 and "answered" or "restored"
  end
  if m.phase == "p" then
    what = self:_merge(g, m) or what
    -- The maps do not fit what was said of them: the game is called off, and nothing of this board counts.
    local straight, why = self:_hunted(g, m)
    if not straight then
      g.cheat, g.news = why, true
      self:_bury(g, "c", why == "lost" and "lost" or "cheat")
      return self.notify(why == "lost" and "lost" or "cheated", g)
    end
  end
  if m.phase == g.phase and equal(g, m) and (not hunt(g.game) or m.has == self:_given(g)) then
    r.sure, r.ask, r.at = true, nil, nil
    r.answer = r.answer or m.want or nil
    self:_count(g)
  elseif not r.ask then
    self:_ask(g) -- they know less than I thought
  elseif m.want then
    r.answer = true
  end
  if what then
    g.at, g.news = self.time(), true
    -- A draft that is no move any more goes.
    if g.draft then
      local keep = what ~= "restored" and self:MyMove(g)
      for _, at in ipairs(drafted(g)) do keep = keep and landing(g.game, self:Board(g), at) == at end
      if not keep then g.draft = nil end
    end
  end
  self.notify(what or "changed", g)
end

-- For the lists ---------------------------------------------------------------------------------------------------

-- The games of my other characters: { owner, who, class, game }.
function Side:Elsewhere()
  local list, time = {}, self.time()
  for owner, saved in pairs(self.db.side) do
    if type(saved) == "table" and type(owner) == "string" and not same(owner, self.me) then
      for _, g in ipairs(type(saved.games) == "table" and saved.games or {}) do
        if type(g) == "table" and type(g.who) == "string" and Side.Knows(g.game) and (g.phase == "p" or g.phase == "i")
          and time - (tonumber(g.at) or 0) < Side.DAYS * DAY then
          list[#list + 1] = { owner = owner, who = g.who, class = g.class, game = g.game }
        end
      end
    end
  end
  table.sort(list, function(a, b) return a.owner .. a.who .. a.game < b.owner .. b.who .. b.game end)
  return list
end

-- The games I have to do something in (Due), in their order.
function Side:MyMoves()
  local list = {}
  for _, g in ipairs(self.games) do if self:Due(g) then list[#list + 1] = g end end
  return list
end
