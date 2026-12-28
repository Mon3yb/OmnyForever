-- Arcade: Solitaire Race, the game for two in real time. Both players get the same deal
-- (Klondike, drawing one card, from the race pool, so it can be solved) and play it at
-- once. First with all 52 cards home wins; after LIMIT more cards home, then fewer face
-- down, else a draw. Pure.
--
-- Nobody is the host. Each player measures the own time from the own start and ends with
-- one FINAL: solved, time up, done, beaten (the other has decided it) or gave up, with the
-- best count and the time. A Final does not change any more, so two clients that have both
-- Finals judge alike, whatever their clocks say and in whatever order the messages came
-- (Race.Judge). A race is over once I have their Final (a solved one replayed) and they
-- confirmed mine; until then a Final (with the moves) is repeated. The one change allowed:
-- who said "done" may still give up before the race is decided.
--
-- Without that agreement there is no result: after CONFIRM_WAIT the race is called off (not
-- in the Stats) and the other side is told, never decided by a guess.
-- Known limits: a reload in the few seconds between the last Final and its confirmation may
-- leave one side with the result and the other with "called off"; so may a line that goes
-- dead in one direction just then. Only a solver's moves are checked; the time and the count
-- of an unsolved Final are believed.
--
-- On the wire (Protocol.lua): RUN progress and sign of life, FIN + MOV the Final and the
-- moves of a solver, GOT the confirmation.
local _, ns = ...

local Games, Hash, Setup, Sim, Solitaire = ns.Games, ns.Hash, ns.Setup, ns.Sim, ns.Solitaire

local floor, max = math.floor, math.max

local Race = {
  key = "race", name = "Solitaire Race", genre = "Cards", PICK_TIME = 30, live = true, experimental = true,
  blurb = "The same solvable deal for both. First with all 52 cards home wins.",
}
ns.Race = Race

-- The rules in words, for the options set (Setup.lua).
function Race.Rules(set)
  return {
    "Both play the same deal at the same time: Klondike, drawing " .. (set.draw == 3 and "three cards" or "one card") .. ". It can be solved.",
    "The first with all 52 cards home wins.",
    "After " .. set.limit / 60 .. " minutes more cards home win, then fewer cards face down.",
    "Your best count is what stands: Undo and Start over are free and never lower it.",
    "Stop here keeps your count as it is. The other one wins by passing it.",
    "You see how many cards the other has home, never the cards. No Hint and no Hearthstone.",
  }
end
Race.RULES = Race.Rules(Setup.Usual("race"))

Race.COUNTDOWN = 3 -- seconds from both random numbers to the start
Race.LIMIT = 600 -- seconds a race usually lasts at most
Race.SAY_EVERY = 1 -- at most one progress message in so many seconds
Race.SIGN_EVERY = 10 -- a sign of life when nothing changed
Race.SILENCE = 60 -- seconds without a word from the other: called off
Race.REPEAT = 3 -- an unconfirmed Final goes out again after so many seconds (one more per message of moves)
Race.CONFIRM_WAIT = 60 -- seconds a Final may stay unconfirmed, or a solver's moves missing: called off
Race.GIVE_UP_WAIT = 30 -- the same for giving up, while nothing is known of the other's Final
Race.PART = 200 -- characters of the move list in one message (255 bytes at most)
Race.MAX_PARTS = 20
local DOWN = 21 -- cards face down in a new deal

-- The rules -------------------------------------------------------------------------

Race.StartChoice, Race.ValidStart = Sim.StartChoice, Sim.ValidStart

-- Both random numbers of Round 0 choose the deal. Deals.Race takes any whole number.
function Race.Start(choice1, choice2, set)
  return { round = 1, seed = ns.Deals.Race(Sim.Seed(choice1, choice2), set and set.draw) }
end

function Race.Serialize(state) return state.seed .. ";" .. tostring(state.winner or 0) end

function Race.Concede(state, seat) return { round = state.round, seed = state.seed, winner = 3 - seat } end

-- For the scores (Games.lua): how my side ended.
function Race.Detail(_, _, how)
  local mine = how.run.mine
  local solved = mine.ended == "solved"
  return { home = mine.home, solved = solved and 1 or 0, secs = solved and mine.time or nil }
end

-- Whether count a ({ home, down }) is better than b.
function Race.Better(a, b)
  if a.home ~= b.home then return a.home > b.home end
  return a.down < b.down
end

-- The winner (1, 2 or "draw") of two Finals { ended, home, down, time }, and why the race
-- ended: "surrender", "solved", "done" or "time".
function Race.Judge(one, two)
  local function better(a, b) -- true, false, nil for alike
    if (a.ended == "gaveup") ~= (b.ended == "gaveup") then return b.ended == "gaveup" end
    if a.ended == "gaveup" then return nil end
    if (a.ended == "solved") ~= (b.ended == "solved") then return a.ended == "solved" end
    if a.ended == "solved" then
      if a.time == b.time then return nil end
      return a.time < b.time
    end
    if Race.Better(a, b) then return true elseif Race.Better(b, a) then return false end
  end
  local first = better(one, two)
  local function either(ended) return one.ended == ended or two.ended == ended end
  local why = either("gaveup") and "surrender" or either("solved") and "solved" or either("done") and "done" or "time"
  return first == nil and "draw" or first and 1 or 2, why
end

-- Moves as text -----------------------------------------------------------------------
-- One character per move: where from and where to is enough, how many cards and which suit
-- follow from the board. Draws in a row are put together (16, 8, 4, 2, 1).

local CODE, MOVE = {}, {} -- "t3t5" -> character, character -> { from, to } or { draws }
do
  local at = 32
  local function add(key, move)
    at = at + 1
    CODE[key], MOVE[string.char(at)] = string.char(at), move
  end
  for _, n in ipairs({ 1, 2, 4, 8, 16 }) do add("draw" .. n, { draws = n }) end
  add("wf", { from = { "w" } })
  for to = 1, 7 do add("wt" .. to, { from = { "w" }, to = { "t", to } }) end
  for c = 1, 7 do
    add("t" .. c .. "f", { from = { "t", c } })
    for to = 1, 7 do
      if to ~= c then add("t" .. c .. "t" .. to, { from = { "t", c }, to = { "t", to } }) end
    end
  end
  for s = 1, 4 do
    for to = 1, 7 do add("f" .. s .. "t" .. to, { from = { "f", s }, to = { "t", to } }) end
  end
  assert(at < 124) -- "|" separates the fields of a message
end

-- The text of steps (a list of "draw" and "t3t5", "wf", "f2t1").
function Race.Pack(steps)
  local out, i = {}, 1
  while steps[i] do
    local draws = 0
    while steps[i + draws] == "draw" do draws = draws + 1 end
    i = i + max(draws, 1)
    if draws == 0 then out[#out + 1] = CODE[steps[i - 1]] end
    for _, n in ipairs({ 16, 8, 4, 2, 1 }) do
      while draws >= n do
        out[#out + 1] = CODE["draw" .. n]
        draws = draws - n
      end
    end
  end
  return table.concat(out)
end

local function play(st, move)
  for _ = 1, move.draws or 0 do -- each as many cards as the deal draws
    if not Solitaire.Draw(st) then return false end
  end
  if move.draws then return true end
  local pile = Solitaire.Pile(st, move.from)
  local top = pile[#pile]
  if not top then return false end
  local to = move.to or { "f", top.s }
  for n = 1, #pile do -- at most one part of a column fits
    if Solitaire.Move(st, move.from, n, to) then return true end
  end
  return false
end

-- Plays the moves in text on the deal of seed (drawing 1 or 3): the board after them, nil when
-- one is not allowed.
function Race.Replay(seed, text, draw)
  local st = Solitaire.Deal(seed, draw)
  for i = 1, #text do
    local move = MOVE[text:sub(i, i)]
    if not move or not play(st, move) then return nil end
  end
  return st
end

-- The board -----------------------------------------------------------------------------

local PILES = { "stock", "w", "f1", "f2", "f3", "f4", "t1", "t2", "t3", "t4", "t5", "t6", "t7" }
local function piles(st)
  local list = { st.stock, st.waste }
  for s = 1, 4 do list[2 + s] = st.found[s] end
  for c = 1, 7 do list[6 + c] = st.tab[c] end
  return list
end

-- What is on the board (without moves and Hearthstone), and the size of every pile.
local function read(st)
  local out, sizes = {}, {}
  for i, pile in ipairs(piles(st)) do
    local t = {}
    for j, card in ipairs(pile) do t[j] = (card.up and "" or "-") .. string.char(64 + (card.s - 1) * 13 + card.r) end
    out[i], sizes[i] = table.concat(t), #pile
  end
  return table.concat(out, "/"), sizes
end

-- The step that led from pile sizes a to b (drawing 1 or 3), nil when it was not a single one.
local function step(a, b, draw)
  local from, to
  for i = 1, #PILES do
    if b[i] < a[i] then
      if from then return nil end
      from = i
    elseif b[i] > a[i] then
      if to then return nil end
      to = i
    end
  end
  if not from or not to then return nil end
  local n = a[from] - b[from]
  if from == 1 and to == 2 and n == math.min(draw, a[1]) or from == 2 and to == 1 and b[2] == 0 and n > 0 and a[1] == 0 then return "draw" end
  local into = PILES[to]:sub(1, 1)
  if n > 1 and (from <= 6 or into == "f") then return nil end -- only parts of columns move together
  local key = PILES[from] .. (into == "f" and "f" or PILES[to])
  return CODE[key] and key or nil
end

-- One player's side of a running race ------------------------------------------------------
-- Fields the UI reads (do not change them from outside):
--   seed, draw     of the deal: Solitaire.Deal(race.seed, race.draw)
--   safe           whether safe cards go home by themselves (for both; the board's business)
--   startAt        when it starts (the time of now()); limit = seconds it lasts
--   mine, theirs   { home, down: the best count so far, ended: nil while playing, then
--                  "solved", "time", "done", "beaten" or "gaveup", time: seconds until then }
--   settled        both Finals are in, the other's confirmation is on its way
--   heard          when the last message came

local Run = {}
Run.__index = Run

local LETTER = { solved = "s", time = "t", done = "d", beaten = "b", gaveup = "g" }
local ENDED = {}
for ended, letter in pairs(LETTER) do ENDED[letter] = ended end

-- opts: seed, set (the options, Setup.lua; nil: the usual), seat (mine), now(), send(type, ...) (to the opponent, the Duel's id added),
-- changed(), theyEnded(theirs), finish(winner, reason), callOff(reason).
function Race.NewRun(opts)
  local now, set = opts.now(), opts.set or Setup.Usual("race")
  local run = setmetatable({ seed = opts.seed, draw = set.draw, safe = set.safe == 1, dragOnly = set.move == 1, seat = opts.seat, limit = set.limit, startAt = now + Race.COUNTDOWN,
    mine = { home = 0, down = DOWN }, theirs = { home = 0, down = DOWN },
    now = opts.now, send = opts.send, out = opts, heard = now, parts = {} }, Run)
  -- Every board seen, with the one before it and the step between: from any of them a
  -- way leads back to the deal, without what was undone.
  local text, sizes = read(Solitaire.Deal(opts.seed, set.draw))
  run.boards, run.board, run.sizes = { [text] = {} }, text, sizes
  run.deal = Hash.Of(text):sub(1, 6)
  run:_say(now)
  return run
end

function Run:Countdown() return max(0, self.startAt - self.now()) end
function Run:Elapsed() return max(0, self.now() - self.startAt) end
function Run:Left() return max(0, self.limit - self:Elapsed()) end
-- Whether my moves count: started, and I have not ended.
function Run:Playing() return self.now() >= self.startAt and not self.mine.ended and not self.over end

-- My board after every change of it: a move, a draw, Undo, Start over (one call each; a card
-- that turns up belongs to its move). True when it was taken; false and why ("not now", or
-- "not one move": more than one step from the last board, which the other could not replay).
function Run:Board(st)
  if not self:Playing() then return false, "not now" end
  if self:Elapsed() >= self.limit then
    self:_end("time")
    return false, "not now"
  end
  local text, sizes = read(st)
  if not self.boards[text] then
    local key = step(self.sizes, sizes, self.draw)
    if not key then return false, "not one move" end
    self.boards[text] = { before = self.board, step = key }
  end
  self.board, self.sizes = text, sizes
  local count = { home = Solitaire.Home(st), down = Solitaire.Down(st) }
  if Race.Better(count, self.mine) then
    self.mine.home, self.mine.down, self.unsaid = count.home, count.down, true
    if count.home == 52 then self:_end("solved") else self:_weigh() end
    self.out.changed()
  end
  return true
end

-- "Stop here": my count stays as it is.
function Run:Done()
  if not self:Playing() then return false end
  self:_end("done")
  self.out.changed()
  return true
end

-- Surrender. Not once it is decided for me (solved, or both Finals are known).
function Run:GiveUp()
  local ended = self.mine.ended
  if self.over or self.settled or ended == "solved" or ended == "gaveup" then return false end
  self:_end("gaveup")
  self.out.changed()
  return true
end

-- My Final ------------------------------------------------------------------------------

-- The steps from the deal to my board.
function Run:_steps()
  local back, steps = {}, {}
  local b = self.boards[self.board]
  while b.before do
    back[#back + 1] = b.step
    b = self.boards[b.before]
  end
  for i = #back, 1, -1 do steps[#steps + 1] = back[i] end
  return steps
end

function Run:_end(ended)
  local now, mine, elapsed = self.now(), self.mine, math.min(self:Elapsed(), self.limit)
  if elapsed == self.limit and ended ~= "gaveup" then ended = "time" end -- too late for anything else
  mine.ended, mine.time = ended, floor(elapsed * 100) / 100
  self.moves = ended == "solved" and Race.Pack(self:_steps()) or ""
  self.endedAt, self.confirmed = now, false
  self:_sendFinal()
  self:_weigh()
end

function Run:_sendFinal()
  local mine = self.mine
  local parts = math.ceil(#self.moves / Race.PART)
  self.send("FIN", LETTER[mine.ended], mine.home, mine.down, string.format("%d", mine.time * 100 + 0.5), parts)
  for i = 1, parts do
    self.send("MOV", i, parts, self.moves:sub((i - 1) * Race.PART + 1, i * Race.PART))
  end
  self.repeatAt = self.now() + Race.REPEAT + parts
end

function Run:_confirm() -- their Final, and which one of mine they should know
  self.send("GOT", LETTER[self.theirs.ended], LETTER[self.mine.ended] or "-")
end

-- What their Final means for mine, and whether the race is over.
function Run:_weigh()
  local mine, theirs = self.mine, self.theirs
  if self.over or not self.checked then return end
  if not mine.ended then
    -- Solved: my own clock may still be short of their time, then I can still be first.
    if theirs.ended == "gaveup" or (theirs.ended == "solved" and self:Elapsed() > theirs.time)
      or (theirs.ended ~= "solved" and Race.Better(mine, theirs)) then
      return self:_end("beaten")
    end
    return
  end
  if not self.settled then self.settled = self.now() end
  -- They named another Final of theirs than the one I have: it is on its way.
  if self.confirmed and (self.named == "-" or self.named == LETTER[theirs.ended]) then self:Settle() end
end

-- Ends the race with the result of both Finals: once it is confirmed, or because this client
-- goes (a reload). False when there is none.
function Run:Settle()
  if self.over or not self.settled then return false end
  local mine, theirs = self.mine, self.theirs
  self.over = true
  if self.seat == 1 then self.out.finish(Race.Judge(mine, theirs)) else self.out.finish(Race.Judge(theirs, mine)) end
  return true
end

function Run:_callOff(reason)
  self.over = true
  self.out.callOff(reason)
end

-- Messages ------------------------------------------------------------------------------

local function whole(text, limit)
  local n = type(text) == "string" and text:match("^%d+$") and #text <= 6 and tonumber(text)
  return n and n <= limit and n or nil
end

function Run:_say(now)
  self.saidAt, self.unsaid = now, false
  self.send("RUN", self.deal, self.mine.home, self.mine.down)
end

local receive = {}

-- A message of the opponent's (its fields without the Duel's id).
function Run:Receive(msgType, f)
  if self.over then return end
  self.heard = self.now()
  receive[msgType](self, f)
end

function receive.RUN(self, f)
  self.met = true -- they have my random number: they are in the race too
  if f[1] ~= self.deal then return self:_callOff("desync") end -- another deal than mine
  local count = { home = whole(f[2], 52), down = whole(f[3], DOWN) }
  local theirs = self.theirs
  if theirs.ended or not count.home or not count.down or not Race.Better(count, theirs) then return end
  theirs.home, theirs.down = count.home, count.down
  self.out.changed()
end

function receive.FIN(self, f)
  self.met = true
  local theirs, ended = self.theirs, ENDED[f[1]]
  if theirs.ended and (ended == theirs.ended or ended ~= "gaveup") then -- said again: my GOT was lost
    if self.checked then self:_confirm() end
    return
  end
  local home, down, time, parts = whole(f[2], 52), whole(f[3], DOWN), whole(f[4], self.limit * 100), whole(f[5], Race.MAX_PARTS)
  if not ended or not home or not down or not time or not parts or (ended == "solved") ~= (home == 52)
    or (ended == "solved") ~= (parts > 0) then
    return self:_callOff("cheat")
  end
  theirs.home, theirs.down, theirs.ended, theirs.time, theirs.parts = home, down, ended, time / 100, parts
  self.checked, self.claimedAt = ended ~= "solved", self.now()
  if self.checked then self:_known() else self:_check() end
  if not self.over then self.out.changed() end
end

function receive.MOV(self, f)
  local i = whole(f[1], Race.MAX_PARTS)
  if self.checked or not i or #f[3] == 0 then return end
  self.parts[i] = f[3]
  self:_check()
end

-- Replays a solver's moves once all parts are here.
function Run:_check()
  if self.theirs.ended ~= "solved" then return end
  for i = 1, self.theirs.parts do
    if not self.parts[i] then return end
  end
  local st = Race.Replay(self.seed, table.concat(self.parts, "", 1, self.theirs.parts), self.draw)
  if not st or not Solitaire.Won(st) then return self:_callOff("cheat") end
  self.checked = true
  self:_known()
end

-- Their Final is here and checked: mine may follow from it, then it is confirmed.
function Run:_known()
  self.out.theyEnded(self.theirs)
  local mine = self.mine.ended
  if not mine then self:_weigh() end
  self:_confirm()
  if mine then self:_weigh() end
end

function receive.GOT(self, f)
  if self.mine.ended and f[1] == LETTER[self.mine.ended] then
    self.confirmed, self.named = true, f[2]
    self:_weigh()
  end
end

-- After the race: the opponent says the Final again, so my confirmation was lost (mine is
-- there: without that I would not be through). Giving up after the Final I judged by cannot
-- count any more; any other Final is an old message.
function Run:Remind(msgType, f)
  if msgType ~= "FIN" then return end
  if f[1] == LETTER[self.theirs.ended] then self:_confirm()
  elseif f[1] == LETTER.gaveup then self.send("BYE", "unconfirmed") end
end

-- Time ------------------------------------------------------------------------------------

-- Whether the agreement on the result takes too long.
function Run:_overdue(now)
  local mine = self.mine
  if self.settled then return now - self.settled >= Race.CONFIRM_WAIT end
  if mine.ended == "gaveup" then return now - self.endedAt >= Race.GIVE_UP_WAIT end
  return mine.ended and not self.confirmed and now - self.endedAt >= Race.CONFIRM_WAIT
    or self.theirs.ended and not self.checked and now - self.claimedAt >= Race.CONFIRM_WAIT
end

function Run:Tick()
  if self.over then return end
  local now, mine = self.now(), self.mine
  if not mine.ended then
    if self:Elapsed() >= self.limit then
      self:_end("time")
      self.out.changed()
    else
      self:_weigh()
    end
  end
  if self.over then return end
  if now - self.heard > Race.SILENCE then return self:_callOff("noresponse") end
  if self:_overdue(now) then return self:_callOff("unconfirmed") end
  if mine.ended and not self.confirmed and now >= self.repeatAt then self:_sendFinal() end
  if now - self.saidAt >= (self.unsaid and not mine.ended and Race.SAY_EVERY or Race.SIGN_EVERY) then self:_say(now) end
end

Games.Add(Race)
