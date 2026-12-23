-- Arcade: Practice vs Bot. The Training Dummy is a second Session in the
-- same client, joined to the player's by a local line instead of whispers
-- (Main.lua), so Practice plays the very same protocol as a real Duel. This
-- drives the Dummy's Session: it accepts, picks a class at random and picks
-- its cards with the Bot after a short "thinking" pause. In a physics game it
-- really thinks: its search is spread over many small steps. Pure.
local _, ns = ...

local Rules, Bot = ns.Rules, ns.Bot

local Practice = {}
Practice.__index = Practice
ns.Practice = Practice

-- The Dummy's name: no player can be called that (names hold no "<").
Practice.BOT = "<Training Dummy>"
-- Seconds the Dummy thinks before a Pick: THINK_MIN plus up to THINK_SPREAD.
Practice.THINK_MIN, Practice.THINK_SPREAD = 1, 2
Practice.THINK_MAX = 10 -- seconds a physics game's search may take at most

-- session = the Dummy's Session; random = function returning [0, 1).
function Practice.New(session, random)
  return setmetatable({ session = session, random = random or math.random }, Practice)
end

-- One step of the search for the Dummy's plan in a physics game; true while
-- there is more to do (Main.lua calls it every frame for a few milliseconds).
function Practice:Think()
  local s = self.session
  if s.phase ~= "round" or not s:Game().physics or not s:CanPick() then return false end
  if self.duel ~= s.duel then
    self.duel, self.search = s.duel, s:Game().NewBot(s.duel, s.seat, self.random)
  end
  if self.search:Done() then return false end
  self.search:Step()
  return true
end

-- Lets the Dummy act if it is its turn (call it as often as Session:Tick).
function Practice:Tick(now)
  local s = self.session
  if s.incoming then
    s:AcceptChallenge()
    return
  end
  if s.phase == "class" and not s.mine.lock then
    local order = Rules.CLASS_ORDER
    s:SelectClass(order[math.floor(self.random() * #order) + 1])
    s:LockClass()
  elseif s.phase == "round" and s:CanPick() then
    local thinking = self:Think()
    if not self.pickAt then self.pickAt = now + Practice.THINK_MIN + self.random() * Practice.THINK_SPREAD end
    if s:Game().physics then
      if now >= self.pickAt and (not thinking or now >= self.pickAt + Practice.THINK_MAX) then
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
