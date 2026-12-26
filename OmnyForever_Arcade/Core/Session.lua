-- Arcade: one player's side of a Duel (any game of Games.lua) against one
-- opponent: the Challenge, the start (Class Duel: the class pick), the Rounds with their hidden Picks (Lock, then
-- Show: commit-reveal), the Pick timer, giving up and calling off. Pure: the
-- client is injected (send, now, random, busyReason, notify), so two Sessions
-- joined by a fake whisper line can play a whole Duel in a test.
--
-- Both clients run the same rules on the same Picks; each Lock carries a
-- checksum of the Duel so far, a mismatch calls the Duel off ("desync").
--
-- Whispers can get lost. Whoever waits says his own Pick again, and whoever has
-- moved on already answers that with what the other one is missing. All of it is in
-- "Lost messages" below.
--
-- A game in real time (Games: live) has only Round 0 in common with that: then the
-- Session hands over to its run (Race.lua), passes messages and time on, and gets
-- the result back. All of it is in "Real time" below.
--
-- Fields the UI reads (do not change them from outside):
--   phase      "idle", "challenging", "class", "round", "reveal", "race" (in real time) or "over"
--   opponent   their name; seat = mine (1 = the challenger, 2 = the challenged)
--   game       the game played (or challenged to): its key, with the options set (Setup.lua)
--   incoming   a Challenge to answer: { from, id, game, deadline, rematch } or nil
--   myClass    the class picked (or about to be) for the next Duel
--   duel       the game's state (from the first Round on)
--   mine/theirs  this Round's Picks: { lock, choice, auto, shown } (theirs.choice only once shown)
--   deadline   when my Pick is due (nil while I wait for an open Pick)
--   missed     my Picks in a row the timer made; theirMissed the same for them
--   last       the last revealed Round: { round, picks, before, auto } and what the game's Resolve adds
--   log        Class Duel: every revealed Round in order (a board game's frames would pile up)
--   race       in real time: the run (its fields: Race.lua), also after its end; the player's
--              moves reach it through RaceBoard and RaceDone below
--   result     "win", "loss", "draw" or "calledoff" once over; endReason why
local _, ns = ...

local Rules, Hash, Protocol, Games = ns.Rules, ns.Hash, ns.Protocol, ns.Games

local Session = {}
Session.__index = Session
ns.Session = Session

-- Incoming message handlers by type (filled further down), and the types of a game in real time.
local handlers = {}
local RACE = { RUN = true, FIN = true, MOV = true, GOT = true }

Session.REPLY_TIME = 30 -- seconds to answer a Challenge
Session.WAIT_TIME = 35 -- seconds the challenger waits for an answer
Session.GRACE = 60 -- silence beyond the game's PICK_TIME before the Duel is called off
Session.MAX_MISSED = 3 -- timer Picks in a row that count as giving up
Session.SPAM_WINDOW = 60 -- a new Challenge from the same player this soon after one that was declined, withdrawn or unanswered is declined ("wait")
Session.REPEAT = 3 -- my Pick goes out again after so many seconds without theirs when theirs is due at once
Session.REPEAT_SLOW = 10 -- the same while they may still be thinking
Session.START_WAIT = 35 -- a start without a class pick: seconds without a word from the opponent before it is called off
Session.REMATCH_WINDOW = 300 -- seconds after a Duel a Challenge from the same opponent to the same game counts as a rematch

-- Whether two names are the same player (the game ignores case: a typed
-- "un ravell" whispers "Un Ravell").
local function sameName(a, b)
  return type(a) == "string" and type(b) == "string" and a:lower() == b:lower()
end
Session.SameName = sameName

local function token(random)
  return string.format("%08d", math.floor(random() * 100000000))
end

-- opts: me (own name), send(target, text) (a whisper), now() (seconds),
-- random() ([0, 1)), busyReason() (nil, or why to decline every Challenge:
-- "dnd", "combat", "instance"), expects(from, id) (whether a match of that id is about to begin here:
-- Join), notify(kind, data) (see the end of the file), defaultClass (preselected class key).
function Session.New(opts)
  local s = setmetatable({}, Session)
  s.me, s.send, s.now = opts.me, opts.send, opts.now
  s.random = opts.random or math.random
  s.busyReason = opts.busyReason or function() return nil end
  s.expects = opts.expects or function() return false end
  s.notify = opts.notify or function() end
  s.myClass = Rules.IsClass(opts.defaultClass) and opts.defaultClass or Rules.CLASS_ORDER[1]
  s.phase, s.game = "idle", Games.DEFAULT
  s.lastChallenge = {}
  s.log = {}
  return s
end

-- Free for a new Duel (nothing running, no Challenge sent).
function Session:IsFree() return self.phase == "idle" or self.phase == "over" end
local function isFree(self) return self:IsFree() end

function Session:InDuel()
  return self.phase == "class" or self.phase == "round" or self.phase == "reveal" or self.phase == "race"
end

-- The game played (its functions, see Games.lua).
function Session:Game() return Games.Get(self.game) end

function Session:_sendOpponent(msgType, ...) self.send(self.opponent, Protocol.Encode(msgType, ...)) end

function Session:_changed() self.notify("changed") end

-- Challenge -----------------------------------------------------------------------

-- Challenges target to game (a rematch when it is the last opponent and
-- game). A Challenge from target waiting for an answer is accepted instead.
-- true, or false and why.
function Session:Challenge(target, game)
  game = game or Games.DEFAULT
  if not Games.ForDuel(game) then return false, "no such game" end
  if not isFree(self) then return false, "busy" end
  if type(target) ~= "string" or target == "" then return false, "no target" end
  if sameName(target, self.me) then return false, "self" end
  if self.incoming and sameName(self.incoming.from, target) then return self:AcceptChallenge() end
  if self.incoming then self:DeclineChallenge("busy") end
  -- A rematch keeps the last result on show while it waits for the answer.
  self.rematching = self.phase == "over" and sameName(target, self.opponent) and game == self.game
  if self.rematching then target = self.opponent end
  if not self.rematching then self.duel, self.result, self.endReason, self.last, self.log, self.race = nil, nil, nil, nil, {}, nil end
  self.phase, self.opponent, self.game, self.id = "challenging", target, game, token(self.random)
  self.deadline = self.now() + Session.WAIT_TIME
  self.asked = self.id
  self:_sendOpponent("CHAL", self.id, self.game)
  self:_changed()
  return true
end

-- The Challenge sent is over without a Duel: back to the last result (a
-- rematch) or to nothing.
function Session:_challengeEnded()
  self.phase = self.rematching and "over" or "idle"
  self.rematching = nil
end

function Session:CancelChallenge()
  if self.phase ~= "challenging" then return end
  self:_sendOpponent("CAN", self.id)
  self:_challengeEnded()
  self:_changed()
end

function Session:AcceptChallenge()
  local inv = self.incoming
  if not inv or not isFree(self) then return false, "no challenge" end
  self.incoming = nil
  self.opponent, self.game, self.id, self.seat = inv.from, inv.game, inv.id, 2
  self:_sendOpponent("ACC", self.id)
  self:_begin()
  return true
end

-- Begins a match both sides know of without a Challenge: a pair of a game night (Duels.lua). Both
-- take the same id; seat: mine. false while another one is running.
function Session:Join(opponent, game, id, seat)
  if self:InDuel() or not Games.ForDuel(game) then return false end
  self:CancelChallenge()
  self:DeclineChallenge("busy")
  self.opponent, self.game, self.id, self.seat = opponent, game, id, seat
  self:_begin()
  local ahead = self.ahead
  self.ahead = nil
  if ahead and ahead.id == id and self:InDuel() then handlers.LOCK(self, ahead.from, ahead.fields) end
  return true
end

-- Declines the Challenge waiting for an answer (reason: "declined" by
-- default, "timeout", "busy").
function Session:DeclineChallenge(reason)
  local inv = self.incoming
  if not inv then return end
  self.incoming = nil
  self.lastChallenge[inv.from] = self.now()
  self.send(inv.from, Protocol.Encode("DEC", inv.id, reason or "declined"))
  self:_changed()
end

-- The start --------------------------------------------------------------------------

-- Round 0 (phase "class"): Class Duel's players pick a class, in a board
-- game each client locks its half of the seed at once.
function Session:_begin()
  local now = self.now()
  self.phase, self.round = "class", 0
  self.duel, self.result, self.endReason, self.last, self.log = nil, nil, nil, nil, {}
  self.mine, self.theirs, self.pending = {}, {}, {}
  self.missed, self.theirMissed, self.draft, self.race, self.asked = 0, 0, nil, nil, nil
  self.deadline, self.heard = now + self:Game().PICK_TIME, now
  self.since, self.repeatedAt = now, nil
  self.said = { id = self.id, to = self.opponent, live = self:Game().live }
  self.notify("started", { opponent = self.opponent, seat = self.seat, game = self.game })
  local choose = self:Game().StartChoice
  if choose then self:_lock(choose(self.random), false) end
  self:_changed()
end

function Session:SelectClass(classKey)
  if self.phase ~= "class" or self.mine.lock or not Rules.IsClass(classKey) then return false end
  self.myClass = classKey
  self:_changed()
  return true
end

function Session:LockClass()
  if self.phase ~= "class" or self.mine.lock or not Rules.IsClass(self.myClass) then return false end
  self.notify("picked")
  self:_lock(self.myClass, false)
  return true
end

-- Rounds ------------------------------------------------------------------------------

local function otherSeat(self) return 3 - self.seat end

function Session:IAmOpen() return self.duel ~= nil and self:Game().Open(self.duel, self.seat) end
function Session:TheyAreOpen() return self.duel ~= nil and self:Game().Open(self.duel, otherSeat(self)) end

function Session:_checksum()
  return self.duel and Hash.Of(self:Game().Serialize(self.duel)) or "-"
end

-- Whether my Pick may be shown now: both Locks are in, or the Round is an
-- open one (I pick openly, or I answer an open Pick already shown).
function Session:_mayShow()
  local mine, theirs = self.mine, self.theirs
  if not mine.lock or mine.shown then return false end
  if theirs.lock then return true end
  return self.phase == "round" and (self:IAmOpen() or theirs.choice ~= nil)
end

function Session:_lock(choice, auto)
  local salt = token(self.random)
  self.mine = { choice = choice, salt = salt, lock = Hash.Commit(choice, salt), auto = auto, sum = self:_checksum() }
  self.since = self.now()
  self:_sendOpponent("LOCK", self.id, self.round, self.mine.lock, self.mine.sum)
  if self:_mayShow() then self:_show() end
  self:_changed()
end

function Session:_show()
  local mine = self.mine
  mine.shown = true
  self.said[self.round], self.said[self.round - 2] = mine, nil
  self:_sendOpponent("SHOW", self.id, self.round, mine.choice, mine.salt, mine.auto and "1" or "0")
  self:_tryResolve()
end

-- Whether I may pick now (my Pick is not made, and an open Pick of
-- theirs is shown already).
function Session:CanPick()
  if self.phase ~= "round" or self.mine.lock then return false end
  if self:TheyAreOpen() and not self:IAmOpen() and self.theirs.choice == nil then return false end
  return true
end

-- Picks choice: a card's id, or a board game's encoded plan.
function Session:Pick(choice)
  if not self:CanPick() then return false, "not now" end
  local ok, why = self:Game().CanPlay(self.duel, self.seat, choice)
  if not ok then return false, why end
  self.missed = 0
  self.notify("picked")
  self:_lock(choice, false)
  return true
end
Session.PickCard = Session.Pick

-- The plan as it stands (nil: none): picked when the time runs out, so
-- a player who aimed but did not lock in does not lose the turn.
function Session:SetDraft(choice) self.draft = choice end

-- The Pick of a seat whose turn it is not (games with alternating turns), else nil.
function Session:_idle(seat)
  local idle = self:Game().Idle
  return idle and self.duel and idle(self.duel, seat) or nil
end

-- Gives my Pick more time, while the rules are being read: seconds more, in a Round at most `most` in all
-- (nil: no limit; the other client calls the Duel off after GRACE of silence).
function Session:Delay(seconds, most)
  if self.phase ~= "round" or self.mine.lock or not self.deadline then return end
  local had = self.delayed or 0
  if most then seconds = math.min(seconds, most - had) end
  if seconds <= 0 then return end
  self.delayed, self.deadline = had + seconds, self.deadline + seconds
end

function Session:_startRound()
  local now = self.now()
  self.delayed = nil
  self.phase, self.round = "round", self.duel.round
  self.mine, self.theirs, self.draft = {}, {}, nil
  self.heard = now
  -- Answering an open Pick: the timer starts once it is shown.
  if self:TheyAreOpen() and not self:IAmOpen() then self.deadline = nil else self.deadline = now + self:Game().PICK_TIME end
  local pending = self.pending
  self.pending = {}
  for _, m in ipairs(pending) do handlers[m.type](self, m.from, m.fields) end
  local idle = self:_idle(self.seat)
  if idle and self.phase == "round" and not self.mine.lock then self:_lock(idle, false) end
  self:_changed()
end

function Session:_tryResolve()
  local mine, theirs = self.mine, self.theirs
  if not mine.shown or theirs.choice == nil then return end
  local seat, other = self.seat, otherSeat(self)
  if self.round == 0 then
    local start = {}
    start[seat], start[other] = mine.choice, theirs.choice
    self.duel = self:Game().Start(start[1], start[2])
    if self:Game().live then return self:_startRace() end
    self.notify("dueling", { myClass = mine.choice, theirClass = theirs.choice })
    self:_startRound()
    return
  end
  local picks, auto = {}, {}
  picks[seat], picks[other] = mine.choice, theirs.choice
  auto[seat], auto[other] = mine.auto and true or false, theirs.auto and true or false
  local before = self.duel
  local duel, last = self:Game().Resolve(before, picks)
  last.round, last.picks, last.before, last.auto = before.round, picks, before, auto
  self.last = last
  if not self:Game().board then self.log[#self.log + 1] = last end
  self.duel = duel
  self.phase, self.revealUntil, self.deadline = "reveal", self.now() + self:Game().RevealTime(last), nil
  self.notify("revealed", self.last)
  self:_changed()
end

-- The end ------------------------------------------------------------------------------

function Session:_finish(reason)
  local w = self.duel and self.duel.winner
  self.result = (w == "draw" and "draw") or (w == self.seat and "win") or (w and "loss") or "calledoff"
  self.phase, self.endReason, self.deadline, self.endedAt = "over", reason, nil, self.now()
  local players = self.duel and self.duel.players -- Class Duel's
  local mineP = players and players[self.seat]
  local theirsP = players and players[otherSeat(self)]
  local race = self.race
  if race then
    race.over = true
    self.past = { id = self.id, opponent = self.opponent, race = race, calledOff = not w and (reason or "left") }
  end
  local game = self:Game()
  local detail = self.duel and game.Detail(self.duel, self.seat, { gaveUp = reason ~= nil, usual = game.set == nil, run = race }) or nil
  self.notify("ended", { result = self.result, reason = reason, opponent = self.opponent, game = self:Game().key,
    myClass = mineP and mineP.class, theirClass = theirsP and theirsP.class,
    rounds = self.duel and (self.duel.round - 1) or 0, myHp = mineP and mineP.hp, theirHp = theirsP and theirsP.hp,
    home = race and race.mine.home, theirHome = race and race.theirs.home, secs = race and race.mine.time, detail = detail })
  self:_changed()
end

-- Gives up (reason: "surrender", "afk", "closed"): the opponent wins. Before
-- the first Round (no classes yet) it calls the Duel off instead.
function Session:Surrender(reason)
  if not self:InDuel() then return false end
  if self.phase == "race" then return self.race:GiveUp() end -- over once they know it, a moment later
  -- Already decided (the last Round's reveal): nothing left to give up.
  if self.duel and self.duel.winner then return false end
  reason = reason or "surrender"
  if not self.duel then return self:CallOff(reason) end
  self.said.bye = { "GG", reason }
  self:_sendOpponent("GG", self.id, reason)
  if not self.duel.winner then self.duel = self:Game().Concede(self.duel, self.seat) end
  self:_finish(reason)
  return true
end

-- Ends the Duel without a result (reason: "desync", "cheat", "noresponse", ...).
function Session:CallOff(reason)
  if not self:InDuel() then return false end
  if self.phase == "race" and self.race:Settle() then return true end -- decided already
  self.said.bye = { "BYE", reason or "left" }
  self:_sendOpponent("BYE", self.id, reason)
  self.duel = nil
  self:_finish(reason)
  return true
end

-- Leaves the result behind (the Duel window closes).
function Session:Close()
  if self:InDuel() then return self:Surrender("closed") end
  if self.phase == "over" then
    self.phase = "idle"
    self:_changed()
  end
  return true
end

-- Rematch: a new Challenge to the last opponent (or accepting theirs).
function Session:Rematch()
  if self.phase ~= "over" or not self.opponent then return false end
  return self:Challenge(self.opponent, self.game)
end

-- Lost messages --------------------------------------------------------------------------

-- What I have said this Round once more. As long as nothing came from the challenger
-- in Round 0 it may be the acceptance that was lost.
function Session:_repeat()
  local mine = self.mine
  self.repeatedAt = self.now()
  if self.round == 0 and self.seat == 2 and not self.theirs.lock then self:_sendOpponent("ACC", self.id) end
  if not mine.lock then return end
  self:_sendOpponent("LOCK", self.id, self.round, mine.lock, mine.sum)
  if mine.shown then self:_sendOpponent("SHOW", self.id, self.round, mine.choice, mine.salt, mine.auto and "1" or "0") end
end

-- Waiting for their Pick: says mine again now and then, soon when theirs is due at once
-- (both Locks are in, or a start without a class pick). A start nobody answers is called off.
function Session:_tickRepeat()
  if self.phase ~= "class" and self.phase ~= "round" or self.theirs.choice ~= nil then return end
  local now, byItself = self.now(), self.phase == "class" and self:Game().StartChoice ~= nil
  if byItself and now - self.heard > Session.START_WAIT then return self:CallOff("noresponse") end
  local due = byItself or (self.mine.lock and self.theirs.lock)
  if now - math.max(self.repeatedAt or 0, self.since) >= (due and Session.REPEAT or Session.REPEAT_SLOW) then self:_repeat() end
end

-- A LOCK or SHOW for a Round that is over for me: they miss my Pick of it, or the word that
-- I ended the Duel, so they get it again (their LOCK and SHOW come together: one answer).
-- false when it is for the Round I am in, or the next one.
function Session:_answerPast(from, id, round, msg)
  if id == self.id and sameName(from, self.opponent) then
    if self.phase == "challenging" or not round then return false end
    if self:InDuel() and (self.phase == "race" or round > self.round or (round == self.round and self.phase ~= "reveal")) then return false end
  end
  if id == self.asked then return false end
  local said, now = self.said, self.now()
  if not said or said.id ~= id or not sameName(from, said.to) then
    if self.expects(from, id) then -- they are ahead of me: their Lock is kept for Join
      if msg.type == "LOCK" and round == 0 then self.ahead = { id = id, from = from, fields = msg.fields } end
      return true
    end
    self.send(from, Protocol.Encode("BYE", id, "left")) -- I reloaded, or know nothing of it
    return true
  end
  if said.answeredAt and now - said.answeredAt < 1 then return true end
  said.answeredAt = now
  local pick = not said.live and said[round]
  if pick then
    self.send(from, Protocol.Encode("LOCK", id, round, pick.lock, pick.sum))
    self.send(from, Protocol.Encode("SHOW", id, round, pick.choice, pick.salt, pick.auto and "1" or "0"))
  end
  if said.bye then self.send(from, Protocol.Encode(said.bye[1], id, said.bye[2])) end
  return true
end

-- Real time ------------------------------------------------------------------------------

-- Round 0 is through: both have the seed. Each starts on its own clock.
function Session:_startRace()
  local id, opponent, send = self.id, self.opponent, self.send
  self.phase, self.deadline = "race", nil
  self.race = self:Game().NewRun({
    seed = self.duel.seed, seat = self.seat, now = self.now,
    send = function(msgType, ...) send(opponent, Protocol.Encode(msgType, id, ...)) end,
    changed = function() self:_changed() end,
    theyEnded = function(theirs) self.notify("theyEnded", theirs) end,
    finish = function(winner, reason)
      self.duel.winner = winner
      self:_finish(reason)
    end,
    callOff = function(reason) self:CallOff(reason) end,
  })
  self.notify("racing", self.race)
  self:_changed()
end

-- The player's own board after every single change of it: a move, a draw, Undo, Start over.
-- true, or false and why (Race.lua: Run:Board). The race knows by it the count, the end and
-- the moves without what was undone.
function Session:RaceBoard(st)
  if self.phase ~= "race" then return false, "not now" end
  return self.race:Board(st)
end

-- "Stop here": my count stays as it is; the other wins by passing it.
function Session:RaceDone() return self.phase == "race" and self.race:Done() end

-- A message of a game in real time (or one of Round 0 that comes when I am racing already).
function Session:_receiveRace(from, msgType, f)
  local id, past = f[1], self.past
  if self:InDuel() and sameName(from, self.opponent) and id == self.id then
    if self.phase ~= "race" then -- they started, I have not: _tickRepeat gets me there
      self.heard = self.now()
      return
    end
    if msgType == "LOCK" or msgType == "SHOW" then
      -- They still wait for mine. (Heard racing already: an old message.)
      if not self.race.met and self.now() - (self.repeatedAt or 0) >= Session.REPEAT then self:_repeat() end
      return
    end
    return self.race:Receive(msgType, { unpack(f, 2) })
  end
  if msgType ~= "RUN" and msgType ~= "FIN" then return end
  -- It is over for me, not for them: a message of mine was lost, or I reloaded.
  if past and past.id == id and sameName(from, past.opponent) and not past.calledOff then
    past.race:Remind(msgType, { unpack(f, 2) })
  else
    self.send(from, Protocol.Encode("BYE", id, past and past.id == id and past.calledOff or "left"))
  end
end

-- Incoming messages ---------------------------------------------------------------------

-- Whether a message belongs to the running Duel (its id, from its opponent).
local function ours(self, from, id)
  return sameName(from, self.opponent) and id == self.id
end

-- A whisper from `from` with Omny Arcade's prefix. PING and PONG are not the
-- Session's (the lobby answers them).
function Session:Receive(from, text)
  local msg = Protocol.Decode(text)
  if not msg then return end
  if msg.version ~= Protocol.VERSION then
    if msg.type == "CHAL" then
      self.send(from, Protocol.Encode("DEC", msg.fields[1] or "0", "version"))
    elseif msg.type == "DEC" and msg.fields[2] == "version" then
      handlers.DEC(self, from, { msg.fields[1], "version" })
    end
    return
  end
  local isPick = msg.type == "LOCK" or msg.type == "SHOW"
  if isPick and self:_answerPast(from, msg.fields[1], tonumber(msg.fields[2]), msg) then return end
  -- The opponent may start the next Round while this client still shows the last one (or
  -- waits for a lost message of it): keep its Lock and Show for when this one gets there.
  if isPick and self:InDuel() and self.phase ~= "race" and ours(self, from, msg.fields[1])
    and tonumber(msg.fields[2]) == self.round + 1 then
    self.pending[#self.pending + 1] = { type = msg.type, from = from, fields = msg.fields }
    return
  end
  if RACE[msg.type] or (self.phase == "race" and isPick) then
    return self:_receiveRace(from, msg.type, msg.fields)
  end
  -- My Challenge ended (withdrawn, no answer in time) before the acceptance came.
  if (msg.type == "ACC" or msg.type == "LOCK") and self.asked and msg.fields[1] == self.asked and self.phase ~= "challenging" then
    self.send(from, Protocol.Encode("BYE", self.asked, "late"))
    return
  end
  local handler = handlers[msg.type]
  if handler then handler(self, from, msg.fields) end
end

function handlers.CHAL(self, from, f)
  local id, game = f[1], f[2]
  if not Games.ForDuel(game) then -- a newer client's, or no game for a Duel
    self.send(from, Protocol.Encode("DEC", id, "version"))
    return
  end
  if self:InDuel() and id == self.id and sameName(from, self.opponent) then return end -- delivered twice
  -- We challenged each other at the same moment: the smaller id wins on both sides.
  if self.phase == "challenging" and sameName(from, self.opponent) then
    if id < self.id then
      self:_challengeEnded()
      self.incoming = { from = from, id = id, game = game, deadline = self.now() + Session.REPLY_TIME }
      self:AcceptChallenge()
    end
    return
  end
  if not isFree(self) or (self.incoming and not sameName(self.incoming.from, from)) then
    self.send(from, Protocol.Encode("DEC", id, "busy"))
    return
  end
  -- A rematch (the last opponent and game, soon after the Duel) is not declined for
  -- Do not disturb, combat or an instance; asking too often is.
  local rematch = sameName(from, self.opponent) and game == self.game and self.result ~= nil and self.endedAt ~= nil
    and self.now() - self.endedAt < Session.REMATCH_WINDOW
  local reason = not rematch and self.busyReason()
  if reason then
    self.send(from, Protocol.Encode("DEC", id, reason))
    return
  end
  local last = self.lastChallenge[from]
  if last and self.now() - last < Session.SPAM_WINDOW then
    self.send(from, Protocol.Encode("DEC", id, "wait"))
    return
  end
  self.incoming = { from = from, id = id, game = game, deadline = self.now() + Session.REPLY_TIME, rematch = rematch }
  self.notify("challenged", self.incoming)
  self:_changed()
end

function handlers.ACC(self, from, f)
  if self.phase ~= "challenging" or not ours(self, from, f[1]) then return end
  self.seat, self.opponent = 1, from -- their name as the game writes it
  self:_begin()
end

function handlers.DEC(self, from, f)
  if self.phase ~= "challenging" or not ours(self, from, f[1]) then return end
  self:_challengeEnded()
  self.notify("declined", { from = from, reason = f[2] })
  self:_changed()
end

function handlers.CAN(self, from, f)
  local inv = self.incoming
  if not inv or not sameName(inv.from, from) or inv.id ~= f[1] then return end
  self.incoming = nil
  self.lastChallenge[from] = self.now()
  self.notify("challengeGone", { from = from, reason = "cancelled" })
  self:_changed()
end

function handlers.LOCK(self, from, f)
  if (self.phase ~= "class" and self.phase ~= "round") or not ours(self, from, f[1]) then return end
  if tonumber(f[2]) ~= self.round or self.theirs.lock then return end
  if self.phase == "round" and f[4] ~= self:_checksum() then
    self:CallOff("desync")
    return
  end
  self.theirs.lock, self.heard, self.since = f[3], self.now(), self.now()
  if not self:_idle(otherSeat(self)) then self.notify("theyLocked", { round = self.round }) end
  local early = self.theirs.early
  if early then
    self.theirs.early = nil
    return handlers.SHOW(self, from, early)
  end
  if self:_mayShow() then self:_show() end
  self:_changed()
end

function handlers.SHOW(self, from, f)
  if (self.phase ~= "class" and self.phase ~= "round") or not ours(self, from, f[1]) then return end
  if tonumber(f[2]) ~= self.round or self.theirs.choice ~= nil then return end
  -- A Show that overtook its Lock waits for it.
  if self.theirs.lock == nil then
    self.theirs.early = f
    return
  end
  local choice, salt = f[3], f[4]
  local valid = self.theirs.lock ~= nil and Hash.Commit(choice, salt) == self.theirs.lock
  if valid then
    if self.round == 0 then valid = self:Game().ValidStart(choice)
    else valid = self:Game().CanPlay(self.duel, otherSeat(self), choice) == true end
  end
  if not valid then
    self:CallOff("cheat")
    return
  end
  self.theirs.choice, self.theirs.auto, self.heard = choice, f[5] == "1", self.now()
  if self.round > 0 then self.theirMissed = self.theirs.auto and (self.theirMissed or 0) + 1 or 0 end
  if self.phase == "round" and self:TheyAreOpen() and not self:IAmOpen() and not self.mine.lock then
    self.deadline = self.now() + self:Game().PICK_TIME
    self.notify("openPick", { card = choice })
  end
  if self:_mayShow() then self:_show() else self:_tryResolve() end
  self:_changed()
end

function handlers.GG(self, from, f)
  if not self:InDuel() or not ours(self, from, f[1]) then return end
  if not self.duel then
    self.duel = nil
    self:_finish(f[2])
    return
  end
  if not self.duel.winner then self.duel = self:Game().Concede(self.duel, otherSeat(self)) end
  self:_finish(f[2])
end

function handlers.BYE(self, from, f)
  if not self:InDuel() or not ours(self, from, f[1]) then return end
  self.duel = nil
  self:_finish(f[2])
end

-- Time -------------------------------------------------------------------------------------

-- Moves the timers on: call it often (the UI does a few times a second).
function Session:Tick()
  local now = self.now()
  if self.incoming and now >= self.incoming.deadline then
    local from = self.incoming.from
    self:DeclineChallenge("timeout")
    self.notify("challengeGone", { from = from, reason = "timeout" })
  end
  if self.phase == "challenging" and now >= self.deadline then
    self:_challengeEnded()
    self.notify("declined", { from = self.opponent, reason = "noanswer" })
    self:_changed()
    return
  end
  if self.phase == "race" then self.race:Tick() else self:_tickRepeat() end
  if self.phase == "reveal" and now >= self.revealUntil then
    if self.duel.winner then self:_finish(nil) else self:_startRound() end
    return
  end
  if self.phase == "class" and not self.mine.lock and now >= self.deadline then
    self:_lock(self.myClass, true)
  elseif self.phase == "round" and not self.mine.lock and self.deadline and now >= self.deadline then
    if self.draft and self:Pick(self.draft) then return end
    self.missed = (self.missed or 0) + 1
    if self.missed >= Session.MAX_MISSED then
      self:Surrender("afk")
      return
    end
    self:_lock(self:Game().Auto(self.duel, self.seat), true)
  end
  if (self.phase == "class" or self.phase == "round") and self.theirs.choice == nil
    and now - self.heard > self:Game().PICK_TIME + Session.GRACE then
    self:CallOff("noresponse")
  end
end

-- notify(kind, data) kinds: "changed" (anything the UI shows), "challenged"
-- (incoming), "challengeGone" ({ from, reason }), "declined" ({ from, reason:
-- declined, busy, dnd, combat, instance, timeout, wait, version, noanswer}),
-- "started" (the class pick began: { opponent, seat, game }), "dueling" ({ myClass, theirClass }),
-- "picked" (I have made a Pick myself, not the timer), "theyLocked" ({ round }: their hidden Pick is made), "openPick" ({ card }), "revealed" (last), "ended" ({ result, reason,
-- opponent, myClass, theirClass, rounds, myHp, theirHp, detail (for the Stats: Games' Detail); in real time also home, theirHome, secs }). In real
-- time also "racing" (the run: the countdown began) and "theyEnded" (their { home, down, ended, time }).
