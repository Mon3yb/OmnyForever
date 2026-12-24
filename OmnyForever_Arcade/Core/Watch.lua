-- Arcade: looking on at a match of others in a game night. Out of the turns the two players say
-- (Duels.lua: film) it computes the same match with the same rules, and looks to the game window
-- (UI/GameWindow.lua) like a Session on which one can do nothing: phase "class" (nothing here yet),
-- "round" (waiting for the next turn), "reveal" or "over"; id, game, seat (1), opponent, duel, last,
-- mine, theirs, heard, result; and names, of both. Pure.
local _, ns = ...

local Games = ns.Games

local Watch = { watching = true }
Watch.__index = Watch
ns.Watch = Watch

-- opts: id, game (as in Setup.lua), names ({ first, second }), film ({ [turn] = "pick|pick" }), now().
function Watch.New(opts)
  return setmetatable({ id = opts.id, game = opts.game, names = opts.names, film = opts.film, now = opts.now, phase = "class", round = 0,
    seat = 1, opponent = opts.names[2], mine = {}, theirs = {}, heard = opts.now() }, Watch)
end

function Watch:Game() return Games.Get(self.game) end
function Watch.InDuel() return true end
function Watch.CanPick() return false end

local function picks(self, turn)
  local a, b = (self.film[turn] or ""):match("^([^|]*)|([^|]*)$")
  return a and { a, b } or nil
end

-- Moves on: true when something new is there to see. Whoever comes late is brought up to the last turn at once.
function Watch:Tick()
  local game, now = self:Game(), self.now()
  if self.phase == "over" then return false end
  if self.phase == "reveal" then
    if now < self.revealUntil then return false end
    self.phase, self.round = self.duel.winner and "over" or "round", self.duel.round
    return true
  end
  local turn = self.duel and self.duel.round or 0
  local two = picks(self, turn)
  if not two then return false end
  if turn == 0 then
    if not game.ValidStart(two[1]) or not game.ValidStart(two[2]) then return false end
    self.duel, self.phase = game.Start(two[1], two[2]), "round"
    self.round = self.duel.round
    return true
  end
  for seat = 1, 2 do if game.CanPlay(self.duel, seat, two[seat]) ~= true then return false end end
  local before = self.duel
  local duel, last = game.Resolve(before, two)
  last.round, last.picks, last.before, last.auto = before.round, two, before, {}
  self.last, self.duel, self.phase, self.round = last, duel, "reveal", before.round
  self.revealUntil = now + (self.film[duel.round] and 0 or game.RevealTime(last))
  return true
end

-- The players say it is over (res: 1 or 2 the first or second won, d drawn, x called off) after so many
-- turns; true when that is news here: nothing is left to be shown, somebody gave up.
function Watch:Ended(res, turns)
  if self.phase == "over" or self.phase == "reveal" or (self.phase == "round" and self.round <= turns) or (self.phase == "class" and turns > 0) then return false end
  self.phase, self.res = "over", res
  return true
end

-- Who has won: 1, 2, "draw", nil when it was called off.
function Watch:Winner()
  return self.duel and self.duel.winner or tonumber(self.res) or self.res == "d" and "draw" or nil
end
