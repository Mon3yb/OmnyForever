-- Arcade: what the physics games share. Both clients compute a turn from the
-- two Picks alone, so everything here is exact in Lua 5.1 doubles: only
-- + - * / and sqrt, no trigonometry, an own random sequence, positions
-- rounded to 1/1024 between turns. Pure.
local _, ns = ...

local Sim = {}
ns.Sim = Sim

local floor, sqrt = math.floor, math.sqrt

Sim.SLOW = 0.3 -- speed of a frame marked slow (a piece teetering on the edge)

-- The next number in [0, 1) of the sequence o ({ s = 1 .. 2147483646 }).
function Sim.Next(o)
  o.s = (o.s * 16807) % 2147483647
  return o.s / 2147483647
end

function Sim.Int(o, n) return floor(Sim.Next(o) * n) end -- 0 .. n-1

-- The Pick both make before the first Round of a physics game: a random number
-- each. Together they are the seed, so neither player chooses it.
function Sim.StartChoice(random) return string.format("%d", floor(random() * 2147483646)) end
function Sim.ValidStart(choice)
  return type(choice) == "string" and choice:match("^%d+$") ~= nil and #choice <= 10 and tonumber(choice) <= 2147483646
end
function Sim.Seed(a, b) return (tonumber(a) + tonumber(b)) % 2147483646 + 1 end

-- (x, y) shortened to length max, in whole numbers.
function Sim.Cut(x, y, max)
  local d = sqrt(x * x + y * y)
  local f = d > max and max / d or 1
  return floor(x * f + 0.5), floor(y * f + 0.5)
end

function Sim.Round(v) return floor(v * 1024 + 0.5) / 1024 end

-- A whole number out of a Pick's text, nil when it is not one or beyond +-limit.
function Sim.Whole(text, limit)
  if type(text) ~= "string" or not text:match("^%-?%d%d?%d?%d?$") then return nil end
  local n = tonumber(text)
  if n < -limit or n > limit then return nil end
  return n
end

-- The parts of text between sep (one character); {} for "".
function Sim.Split(text, sep)
  local out = {}
  if text == "" then return out end
  for part in (text .. sep):gmatch("([^" .. sep .. "]*)" .. sep) do out[#out + 1] = part end
  return out
end

-- Playback ---------------------------------------------------------------------------
-- A revealed turn is a list of frames (1/60 s each; one marked slow runs at
-- Sim.SLOW of the speed). lead / tail: seconds before the first and after the
-- last frame.

local function lasts(frame) return frame.slow and 1 / (60 * Sim.SLOW) or 1 / 60 end

function Sim.Duration(last)
  local t = 0
  for _, f in ipairs(last.frames) do t = t + lasts(f) end
  return last.lead + t + last.tail
end

-- A playback of last, moved on by :Advance(seconds). .index is the frame to
-- draw (1 before the start), .started once the lead is over, .over after the
-- last frame, .done after the tail. onEvent(event) for each event passed.
function Sim.Playback(last, onEvent)
  local p = { last = last, wait = last.lead, index = 1, left = 0, nextEvent = 1, rest = last.tail }
  function p.Fire(self)
    local events = last.events
    while events[self.nextEvent] and (self.over or events[self.nextEvent].s <= self.index) do
      local e = events[self.nextEvent]
      self.nextEvent = self.nextEvent + 1
      if onEvent then onEvent(e) end
    end
  end
  function p.Advance(self, dt)
    if not self.started then
      self.wait = self.wait - dt
      if self.wait > 0 then return end
      self.started, dt = true, -self.wait
      self:Fire()
    end
    self.left = self.left + dt
    while not self.over do
      local f = last.frames[self.index]
      local need = f and lasts(f) or 0
      if self.left < need then break end
      self.left = self.left - need
      if self.index >= #last.frames then self.over = true else self.index = self.index + 1 end
      self:Fire()
    end
    if self.over then
      self.rest = self.rest - self.left
      self.left = 0
      if self.rest <= 0 then self.done = true end
    end
  end
  return p
end

-- A bot's search in small steps, so the game does not stutter: tries times
-- propose(best, i) -> choice (nil: skip), score(choice) -> number. bot:Step()
-- does one; bot.best is the best so far.
function Sim.Search(tries, propose, score)
  local bot = { i = 0, top = -math.huge }
  function bot.Step(self)
    if self.i >= tries then return end
    self.i = self.i + 1
    local c = propose(self.best, self.i)
    if not c then return end
    local v = score(c)
    if v > self.top then self.top, self.best = v, c end
  end
  function bot.Done(self) return self.i >= tries end
  return bot
end
