-- Arcade: Practice vs Bot. The Training Dummy is a second Session in the
-- same client, joined to the player's by a local line instead of whispers
-- (Main.lua), so Practice plays the very same protocol as a real Duel. This
-- drives the Dummy's Session: it accepts, picks a class at random and picks
-- its cards with the Bot after a short "thinking" pause. In a board game it
-- really thinks: its search is spread over many small steps. In Solitaire Race it plays
-- the deal, one move by Solitaire's Hint at a time (worked out in small steps too), no
-- faster than a person. Pure.
local _, ns = ...

local Rules, Bot, Solitaire = ns.Rules, ns.Bot, ns.Solitaire

local Practice = {}
Practice.__index = Practice
ns.Practice = Practice

-- The Dummy's name: no player can be called that (names hold no "<").
Practice.BOT = "<Training Dummy>"
-- Seconds the Dummy thinks before a Pick: THINK_MIN plus up to THINK_SPREAD.
Practice.THINK_MIN, Practice.THINK_SPREAD = 1, 2
Practice.THINK_MAX = 10 -- seconds a board game's search may take at most (a game may have its own THINK_MAX)
-- Solitaire Race: seconds for a move (MOVE_MIN plus up to MOVE_SPREAD), how often the Dummy
-- overlooks what it could play and draws instead (so it takes about six minutes for a deal,
-- and solves two of three), and how many moves without a better count until it is done.
Practice.MOVE_MIN, Practice.MOVE_SPREAD = 1.5, 1
Practice.OVERLOOK = 0.4
Practice.STUCK = 80

-- session = the Dummy's Session; random = function returning [0, 1).
function Practice.New(session, random)
  return setmetatable({ session = session, random = random or math.random }, Practice)
end

-- One step of the search for the Dummy's plan in a board game, or for its next move in
-- Solitaire Race; true while there is more to do (Main.lua calls it every frame for a few
-- milliseconds).
function Practice:Think()
  local s = self.session
  if s.phase == "race" then return self.race == s.race and s.race:Playing() and self.hint:Step() end
  if s.phase ~= "round" or not s:Game().board or not s:CanPick() then return false end
  if self.duel ~= s.duel then
    -- A bot that remembers something through a match (Gadget Gauntlet: its Tactic) gets a table for it.
    local game = s:Game()
    self.keep = self.keep or {}
    self.duel, self.search = s.duel, game.NewBot(s.duel, s.seat, self.random, game.BOT_KEEPS and self.keep or nil)
  end
  if self.search:Done() then return false end
  self.search:Step()
  return true
end

-- Solitaire Race: the Dummy's next move on its own board, when it is time for one and
-- thought out.
function Practice:_race(now)
  local s, race = self.session, self.session.race
  if self.race ~= race then
    self.race, self.board, self.idle = race, Solitaire.Deal(race.seed, race.draw), 0
    self.hint, self.moveAt = Solitaire.HintSteps(self.board), race.startAt + Practice.MOVE_MIN
  end
  if self:Think() or not race:Playing() or now < self.moveAt then return end
  self.moveAt = now + Practice.MOVE_MIN + self.random() * Practice.MOVE_SPREAD
  local st, home, down = self.board, race.mine.home, race.mine.down
  local hint = self.idle < Practice.STUCK and self.hint.hint
  if hint and #st.stock > 0 and self.random() < Practice.OVERLOOK then hint = { draw = true } end
  if hint and (hint.draw and Solitaire.Draw(st) or hint.from and Solitaire.Move(st, hint.from, hint.n, hint.to)) then
    s:RaceBoard(st)
    while race.safe and Solitaire.StepSafe(st) do s:RaceBoard(st) end
    self.hint = Solitaire.HintSteps(st)
    self.idle = (race.mine.home ~= home or race.mine.down ~= down) and 0 or self.idle + 1
  else
    s:RaceDone()
  end
end

-- Lets the Dummy act if it is its turn (call it as often as Session:Tick).
function Practice:Tick(now)
  local s = self.session
  if s.incoming then
    s:AcceptChallenge()
    return
  end
  if s.phase == "race" then
    self:_race(now)
  elseif s.phase == "class" and not s.mine.lock then
    local order = Rules.CLASS_ORDER
    s:SelectClass(order[math.floor(self.random() * #order) + 1])
    s:LockClass()
  elseif s.phase == "round" and s:CanPick() then
    local thinking = self:Think()
    if not self.pickAt then self.pickAt = now + Practice.THINK_MIN + self.random() * Practice.THINK_SPREAD end
    if s:Game().board then
      if now >= self.pickAt and (not thinking or now >= self.pickAt + (s:Game().THINK_MAX or Practice.THINK_MAX)) then
        self.pickAt = nil
        if not s:Pick(self.search:Choice()) then s:Pick(s:Game().Auto(s.duel, s.seat)) end
      end
    elseif now >= self.pickAt then
      self.pickAt = nil
      local seen = (s:TheyAreOpen() and not s:IAmOpen()) and s.theirs.choice or nil
      s:PickCard(Bot.Pick(s.duel, s.seat, seen, self.random))
    end
  else
    self.pickAt = nil
  end
end
