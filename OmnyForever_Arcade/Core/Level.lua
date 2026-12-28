-- Arcade: experience (XP), levels, frames and feats: how much somebody has played, and the few things worth a
-- gold icon. Everything here is a function of the scores as Others.lua has them ({ games, solo, daily }), so
-- every client reckons it alike and nobody has to be believed. Pure.
-- A level opens ornament only (frames), never a game, an option or a normal icon.
local _, ns = ...

local floor, max, min = math.floor, math.max, math.min

local Level = {}
ns.Level = Level

-- What a game is worth: { lost or drawn, won }. The keys are the Stats' (a game not in here gives nothing).
Level.WORTH = {
  tictactoe = { 2, 2 }, five = { 15, 18 }, zeppelins = { 15, 18 },
  cards = { 20, 24 }, murlocs = { 20, 24 }, demon = { 20, 24 },
  boom = { 25, 30 }, hockey = { 25, 30 }, shove = { 25, 30 }, hooligans = { 25, 30 }, gauntlet = { 25, 30 },
  race = { 30, 36 }, group = { 30, 36 },
}
Level.SOLVED = 5 -- a Solitaire or a Daily solved
Level.MAX = 999 -- nobody is shown a higher one, whatever they say

function Level.Worth(game, result)
  local worth = Level.WORTH[game]
  return worth and worth[result == "win" and 2 or 1] or 0
end

-- What so many results { w, l, d } are worth at the most: every one in full. It is also what results from before
-- there was any XP are credited with.
function Level.Credit(game, r)
  local worth = Level.WORTH[game]
  return worth and r.w * worth[2] + (r.l + r.d) * worth[1] or 0
end

-- Whether a result came about too early to be worth anything, for anybody: somebody gave up before the third
-- turn, in a game without turns within the first minute. how: { gaveUp, rounds (turns played) or secs }.
function Level.Early(how)
  if not how.gaveUp then return false end
  if how.secs then return how.secs < 60 end
  return (how.rounds or 0) < 2
end

-- All XP of some scores. Records from 0.6.0 have no xp of their own: they count in full.
function Level.Total(scores)
  local sum, solved = 0, 0
  for game, r in pairs(scores.games or {}) do
    local most = Level.Credit(game, r)
    sum = sum + min(r.xp or most, most)
  end
  for _, r in pairs(scores.solo or {}) do solved = solved + (r.won or 0) end
  local daily = scores.daily
  return sum + Level.SOLVED * (solved + (daily and (daily.all or daily.solved) or 0))
end

-- Levels ----------------------------------------------------------------------------------------------

local FIRST, MORE, FLAT = 50, 30, 20 -- the first step; each one is that much longer, up to that level

-- XP from a level to the next.
function Level.Step(level) return FIRST + MORE * (min(level, FLAT) - 1) end

-- XP it takes to reach a level.
function Level.To(level)
  local n = min(level, FLAT) - 1
  return n * FIRST + MORE * n * (n - 1) / 2 + max(0, level - FLAT) * Level.Step(FLAT)
end

-- The level of so much XP, how much of the next step is done, and how long that is.
function Level.Of(xp)
  local level = 1
  while level < FLAT and xp >= Level.To(level + 1) do level = level + 1 end
  if level == FLAT then level = min(Level.MAX, FLAT + floor((xp - Level.To(FLAT)) / Level.Step(FLAT))) end
  local step = Level.Step(level)
  return level, min(step, xp - Level.To(level)), step
end

-- Frames, by number from 0 on (that is how they travel): add new ones at the end only.
Level.FRAMES = {
  [0] = { name = "Plain", level = 1 }, { name = "Bronze", level = 5 }, { name = "Silver", level = 10 },
  { name = "Gold", level = 15 }, { name = "Midway", level = 20 },
}

-- The frame a level has opened last, and the next one ({ name, level }, nil: there is none).
function Level.Frame(level)
  local best = 0
  while Level.FRAMES[best + 1] and Level.FRAMES[best + 1].level <= level do best = best + 1 end
  return best, Level.FRAMES[best + 1]
end

-- Feats -----------------------------------------------------------------------------------------------

-- The games of the All-Rounder. Gadget Gauntlet is left out, so the feat means the same on every client.
local TWO = { "shove", "boom", "hockey", "tictactoe", "cards", "race", "five" }

local function of(scores, game, field) return scores.games[game] and scores.games[game][field] end
local function yes(test) return test and 1 or 0 end
local function atMost(n, most) return yes(n ~= nil and n <= most) end

-- { key, name (its title, too), text (how to earn it), need, have(scores) }. They read what the scores have anyway.
Level.FEATS = {
  { key = "allround", name = "All-Rounder", text = "Win each of the games for two, Five in a Row included, Zeppelin Hunt not.", need = #TWO, have = function(s)
    local n = 0
    for _, game in ipairs(TWO) do n = n + yes((of(s, game, "w") or 0) > 0) end
    return n
  end },
  { key = "lava", name = "Lavaproof", text = "Win Shove Off in 6 turns or fewer.", need = 1, have = function(s) return atMost(of(s, "shove", "turns"), 6) end },
  { key = "fuse", name = "Short Fuse", text = "Win Boomtown Brawl in 3 turns or fewer.", need = 1, have = function(s) return atMost(of(s, "boom", "turns"), 3) end },
  { key = "farmer", name = "Chicken Farmer", text = "Score 50 goals in Tauren Air Hockey.", need = 50, have = function(s) return of(s, "hockey", "goals") or 0 end },
  { key = "five", name = "Five Alive", text = "Win Five in a Row with 12 stones or fewer.", need = 1, have = function(s) return atMost(of(s, "five", "stones"), 12) end },
  { key = "cat", name = "Cat's Game", text = "Draw 25 boards of Tic-Tac-Toe.", need = 25, have = function(s) return of(s, "tictactoe", "d") or 0 end },
  { key = "king", name = "Murloc King", text = "Win 10 rounds of Crazy Murlocs.", need = 10, have = function(s) return of(s, "murlocs", "w") or 0 end },
  { key = "sheep", name = "Mrgl... what?", text = "Forget Mrgl! 10 times.", need = 10, have = function(s) return of(s, "murlocs", "forgot") or 0 end },
  { key = "tamer", name = "Demon Tamer", text = "Empty 10 Demons in Racing Demon.", need = 10, have = function(s) return of(s, "demon", "emptied") or 0 end },
  { key = "hands", name = "Quick Hands", text = "Solve the deal of a Solitaire Race in under 4 minutes.", need = 1, have = function(s)
    return yes(min(of(s, "race", "secs") or 240, of(s, "group", "secs") or 240) < 240)
  end },
  { key = "legs", name = "Eight Legs", text = "Solve Spider with four suits.", need = 1, have = function(s) return yes(s.solo.s4 ~= nil and s.solo.s4.won > 0) end },
  { key = "par", name = "On Par", text = "Solve a Daily at par or better.", need = 1, have = function(s) return yes(s.daily ~= nil and s.daily.best <= 0) end },
  { key = "sport", name = "Good Sport", text = "Lose 50 games.", need = 50, have = function(s)
    local n = 0
    for _, r in pairs(s.games) do n = n + r.l end
    return n
  end },
}

-- { [key] = true } of the feats these scores are enough for.
function Level.Feats(scores)
  local earned = {}
  for _, feat in ipairs(Level.FEATS) do if feat.have(scores) >= feat.need then earned[feat.key] = true end end
  return earned
end
