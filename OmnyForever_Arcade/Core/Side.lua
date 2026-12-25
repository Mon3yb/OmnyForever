-- Arcade: the side games, played beside something else, a move now and then, over days: Five in a Row and
-- Tic-Tac-Toe between two players anywhere. Pure over the saved data: the clock, the messages and the client's
-- locks are injected, so two clients can play each other in a test over a server that loses things.
--
-- A game is a series of boards against one player (at most one for each game and player):
--   id, game (the text of Setup.lua: "five", "five;d1", "tictactoe"), who, class (of who, when known),
--   seat (mine: 1 invited, 2 was invited), phase, moves = { field, ... } of the running board, s = { boards seat 1 won,
--   boards seat 2 won, drawn } before it, resigned (the seat that gave the board up), counted (so many boards are in
--   the Stats), at (the server's time of the last change), draft (a field: chosen, not sent), reason (why it ended),
--   news (something has happened that the player has not looked at)
-- phase: "i" an invitation, mine (seat 1) or to me (seat 2)   "p" playing, also between two boards
--        "o" somebody says we have a game I know nothing of   "d" they have declined   "c" they have closed it
-- Of a game that is gone a tombstone stays ({ id, who, phase "d" or "c", reason, at, told }): it answers whoever
-- still has the game, else every message of theirs would bring it back.
--
-- One message, always the whole of it (Protocol.lua): SG|id|game|phase|n|moves|want|x
--   phase i, p, r1, r2 (that seat has given the board up), d, c, v (I do not know this game); n moves;
--   want 1: tell me what you have, 0: this is the answer; x: the sender's seat and s ("2.1.0.4"), of d, c, v the reason
-- What comes in is played through the rules, then the two states become one (merge):
--   the later board wins; on the same one the longer list, when the other is its beginning; when they part the one
--   who did not make that move is right, for only its maker can have sent it; a board that is over by its moves is
--   not given up any more. Both sides come to the same.
-- A client goes on to the next board only when the other one is known to have the end of this one, so nobody is ever
-- told of a board without knowing how the one before it ended (unless saved data were lost: then the other's count).
-- A move goes out only when the other one is known to have the state before it (sure).
local _, ns = ...

local Five, Protocol, Session = ns.Five, ns.Protocol, ns.Session
local floor, max, min = math.floor, math.max, math.min

local Side = {}
Side.__index = Side
ns.Side = Side

Side.NEEDS = "0.7.0" -- the first version that has them
Side.MAX = 4 -- games of mine at once
Side.WAITING = 5 -- invitations to me at once
Side.INVITE_EVERY = 60 -- seconds before the same player may invite to the same game again
Side.DRAFT = 3 -- seconds a move can be undone
Side.GRACE = 0.8 -- and before that begins anew after a fight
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

-- Whether text names a side game this version knows.
function Side.Knows(text) return Five.KINDS[text] ~= nil end
function Side.Key(text) return text:match("^%l+") end

-- Whether version ("0.7.1") has the side games; nil when it is unknown.
function Side.HasThem(version)
  if not version then return nil end
  local function number(text)
    local a, b, c = text:match("^(%d+)%.(%d+)%.?(%d*)")
    return a and tonumber(a) * 1e6 + tonumber(b) * 1e3 + (tonumber(c) or 0) or 0
  end
  return number(version) >= number(Side.NEEDS)
end

-- What is saved -----------------------------------------------------------------------------------------

local function boardOf(g) return g.s[1] + g.s[2] + g.s[3] + 1 end

local function replay(g) return Five.Replay(g.game, Five.First(boardOf(g)), g.moves) end

local function whole(n) return type(n) == "number" and n >= 0 and n % 1 == 0 end

local LIVE = { i = true, p = true, o = true }

-- A saved game as it can be played on, nil when it cannot.
local function mended(g, time)
  if type(g) ~= "table" or type(g.id) ~= "string" or type(g.who) ~= "string" or not Side.Knows(g.game) or (g.seat ~= 1 and g.seat ~= 2)
    or not LIVE[g.phase] or type(g.moves) ~= "table" or type(g.s) ~= "table"
    or not (whole(g.s[1]) and whole(g.s[2]) and whole(g.s[3])) or not replay(g) then return nil end
  g.counted, g.at = tonumber(g.counted) or 0, min(tonumber(g.at) or 0, time)
  if type(g.draft) ~= "number" then g.draft = nil end
  if g.resigned ~= 1 and g.resigned ~= 2 then g.resigned = nil end
  return g
end

-- opts: me (my full name), db (OmnyArcadeDB; kept in it: side[me]), now() (seconds), time() (the server's),
--   random() ([0, 1)), cast(name, key, make) and forget(name, key) (Line.lua), hold() (a fight or a lock: drafts wait),
--   may(name) (nil, or why nobody may invite me now: "dnd", or "ignored": then nothing is said)
--   notify(kind, game): "changed", "invited", "answered" (they have accepted), "refused", "moved" (their move, or how the
--     board ended by it), "closed", "restored" (their copy knew more than mine)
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
-- tries, since (when I first asked), answer (they want to hear), saidAt, draftAt (when the draft goes out),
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
  return Protocol.Encode("SG", id, g.game, g.resigned and "r" .. g.resigned or g.phase, #g.moves, Five.Pack(g.moves), want,
    table.concat({ g.seat, g.s[1], g.s[2], g.s[3] }, "."))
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

function Side:MyMove(g) return g.phase == "p" and not self:Result(g) and self:Board(g).turn == g.seat end

-- The series from my side: won, lost, drawn; a board that is over counts already.
function Side:Series(g)
  local w, l, d = g.s[g.seat], g.s[3 - g.seat], g.s[3]
  local result = self:Result(g)
  return w + (result == "win" and 1 or 0), l + (result == "loss" and 1 or 0), d + (result == "draw" and 1 or 0)
end

-- What the running board is called in the Stats (the id of its result).
function Side:ResultId(g) return g.id .. "." .. boardOf(g) end

-- A finished board goes into the Stats: when both have it, or when the game goes. Never twice.
function Side:_count(g)
  local result, board = self:Result(g), boardOf(g)
  if not result or g.counted >= board or (g.phase ~= "p" and g.phase ~= "c") then return end
  g.counted = board
  local key, detail = Side.Key(g.game), {}
  if result == "win" and not g.resigned then
    -- Tic-Tac-Toe counts the marks of both, as it does as a Duel; Five in a Row my stones, on the usual board.
    if key == "tictactoe" then detail.turns = #g.moves
    elseif g.game == key then detail.stones = floor((#g.moves + (self:Board(g).first == g.seat and 1 or 0)) / 2) end
  end
  self.result({ game = key, text = g.game, opponent = g.who, result = result, rounds = #g.moves, detail = detail,
    id = self:ResultId(g), gaveUp = g.resigned ~= nil or nil })
end

-- The seat's place in s that a finished board adds to.
function Side:_slot(g)
  local winner = self:_winner(g)
  return winner == "draw" and 3 or winner
end

-- The board of the series after this one.
function Side:_next(g)
  self:_count(g)
  local slot = self:_slot(g)
  g.s[slot] = g.s[slot] + 1
  g.moves, g.resigned, g.draft, g.at = {}, nil, nil, self.time()
  local r = self:_run(g)
  r.st, r.draftAt, r.nextAt = nil, nil, nil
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
function Side:CanResign(g) return g.phase == "p" and not self:Result(g) and #g.moves > 0 and Side.Key(g.game) == "five" end

-- Gives the board up; the series stays.
function Side:Resign(id)
  local g = self:Find(id)
  if not g or not self:CanResign(g) then return false end
  g.resigned, g.draft, g.news, g.at = g.seat, nil, nil, self.time()
  self:_run(g).draftAt = nil
  self:_tell(g)
  self.notify("changed", g)
  return true
end

-- Whether the next board can begin: this one is over, and they know how.
function Side:CanGoOn(g) return g.phase == "p" and self:Result(g) ~= nil and self:_run(g).sure == true and boardOf(g) < BOARDS end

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
  g.moves[#g.moves + 1] = g.draft
  g.draft, g.news, g.at = nil, nil, self.time()
  r.st, r.draftAt, r.nextAt = nil, nil, nil
  self:_tell(g)
  self.notify("changed", g)
end

-- A click on a field: the draft goes there; on the draft itself: it is sent.
function Side:Click(id, field)
  local g = self:Find(id)
  if not g or not self:MyMove(g) then return false end
  field = Five.Landing(self:Board(g), field)
  if not field then return false end
  local r = self:_run(g)
  if g.draft == field and r.sure then
    self:_commit(g)
    return true
  end
  g.draft, g.news = field, nil
  r.draftAt = r.sure and not self.held and self.now() + Side.DRAFT or nil
  self.notify("changed", g)
  return true
end

function Side:Undo(id)
  local g = self:Find(id)
  if not g or not g.draft then return false end
  g.draft, self:_run(g).draftAt = nil, nil
  self.notify("changed", g)
  return true
end

-- How much of the draft's time is left, 1 to 0; nil while it does not run.
function Side:DraftLeft(g)
  local at = self:_run(g).draftAt
  return at and max(0, min(1, (at - self.now()) / Side.DRAFT)) or nil
end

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
  if self.hold() then self.held = now + Side.GRACE
  elseif self.held and now >= self.held then self.held = nil end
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
    if g.draft then
      if self.held or not r.sure then r.draftAt = nil
      elseif not r.draftAt then
        r.draftAt = now + Side.DRAFT
        self.notify("changed", g)
      elseif now >= r.draftAt then self:_commit(g) end
    end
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
  m.seat, m.s, m.moves = tonumber(seat), { tonumber(a), tonumber(b), tonumber(c) }, Five.Unpack(f[5])
  if not m.moves or tostring(#m.moves) ~= f[4] or boardOf(m) > BOARDS then return nil end
  local st = replay(m)
  if not st or (m.phase == "i" and (#m.moves > 0 or boardOf(m) > 1)) then return nil end
  if st.winner then m.resigned = nil end
  return m
end

local function equal(a, b)
  if a.s[1] ~= b.s[1] or a.s[2] ~= b.s[2] or a.s[3] ~= b.s[3] or a.resigned ~= b.resigned or #a.moves ~= #b.moves then return false end
  for i = 1, #a.moves do if a.moves[i] ~= b.moves[i] then return false end end
  return true
end

local function copy(list) return { unpack(list) } end

-- Makes one state out of g and theirs. What happened: nil (nothing), "moved" or "restored".
function Side:_merge(g, m)
  local mine, theirs = boardOf(g), boardOf(m)
  if theirs < mine then return nil end
  local function take() g.moves, g.resigned, self:_run(g).st = copy(m.moves), m.resigned, nil end
  if theirs == mine + 1 and self:Result(g) and m.s[self:_slot(g)] == g.s[self:_slot(g)] + 1 then
    self:_next(g) -- they have gone on to the next board
    take()
    return "moved"
  end
  if theirs > mine or m.s[1] > g.s[1] or (m.s[1] == g.s[1] and m.s[2] > g.s[2]) then
    -- Boards I know nothing of: my saved data were older. They stay out of the Stats: I have not seen them.
    g.s, g.counted = copy(m.s), max(g.counted, theirs - 1)
    take()
    return "restored"
  elseif m.s[1] ~= g.s[1] or m.s[2] ~= g.s[2] then return nil end
  local first, given, part, what = Five.First(mine), g.resigned, nil, nil
  for i = 1, min(#g.moves, #m.moves) do if not part and g.moves[i] ~= m.moves[i] then part = i end end
  local more = not part and #m.moves > #g.moves
  if more or (part and Five.Mover(first, part) == g.seat) then
    what = (part or #m.moves > #g.moves + 1 or Five.Mover(first, #m.moves) == g.seat) and "restored" or "moved"
    take()
  end
  -- Given up by one, or by both at the same moment: then the one who has invited did it.
  g.resigned = given and m.resigned and min(given, m.resigned) or given or m.resigned
  if self:Board(g).winner then g.resigned = nil end
  return what or (g.resigned ~= given and "moved") or nil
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
    table.insert(self.games, i, g)
    self:_tell(g)
    return self.notify("answered", g)
  elseif not old and g then -- mine stays; if they do not know it any more they hear of it now, and may drop it
    if not self:_run(g).ask then self:_ask(g) end
    return
  end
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
  r.sure, r.ask, r.at, r.draftAt, r.answer = true, nil, nil, nil, m.want or nil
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
  if m.phase == "p" then what = self:_merge(g, m) or what end
  if m.phase == g.phase and equal(g, m) then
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
    if g.draft and (what == "restored" or not self:MyMove(g) or Five.Landing(self:Board(g), g.draft) ~= g.draft) then g.draft, r.draftAt = nil, nil end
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

-- The games whose next move is mine, in their order.
function Side:MyMoves()
  local list = {}
  for _, g in ipairs(self.games) do if self:MyMove(g) then list[#list + 1] = g end end
  return list
end
