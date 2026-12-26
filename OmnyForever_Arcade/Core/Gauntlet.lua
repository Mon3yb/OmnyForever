-- Arcade: Gadget Gauntlet, the Wave. Pure rules: a Lane with its Towers and a queue of Creeps goes in, the
-- Wave runs in fixed steps, and out come the Lives it cost and how far the Creeps got.
--
-- Nothing is rolled, and both clients run the same Wave from the two Picks alone. So everything here is exact
-- in Lua 5.1 doubles, as in Core/Sim.lua: only + - * / and sqrt (once, for the length of the Flyer line), the
-- path has only pieces across and down, distances are compared squared, and a step is always 1/60 s. The one
-- number that outlives a Wave, how far the Creeps got, is rounded as the board games round a position.
--
-- A Lane's Towers: towers[spot] = { type = "arrow", level = 1 .. 3 } or nil, spot 1 .. 9.
-- A queue: a list of Creep kinds in the order they enter; a Swarm is one entry and four Creeps.
-- A lane (Gauntlet.Lane): towers (those built, in the order of their Spots, with x, y and cd), spawns and
--   next (the next to enter), creeps (those on the Lane, in the order they entered: kind, hp, max, d, len, x, y,
--   fly, slowUntil, slowBy, crackUntil), steps and t (seconds), leak, through[kind], reach, done.
--   lane.onShot(tower, creep, def), if set, is called for every shot (for the board; the rules do not need it).
local _, ns = ...

local Sim = ns.Sim
local floor, sqrt = math.floor, math.sqrt

local Gauntlet = {}
ns.Gauntlet = Gauntlet

-- The numbers ------------------------------------------------------------------------
-- The only place they stand; the tables of the spec's "Rules" are their source.

local N = {
  LIVES = 20, ROUNDS = 10, START_GOLD = 120, BASE_INCOME = 60, INCOME_STEP = 12,
  HP_STEP = 0.30,     -- a Creep's health grows by this much of its base every Round
  ARMOUR_STEP = 0.15, -- and its armour by this much
  MAX_SEND = 12, SEND_START = 5, -- Creeps a Round: SEND_START + Round, at most MAX_SEND
  PICK_TIME = 60, SELL = 0.5,
  UP_COST = { 0, 1, 1.5 }, -- what level 2 and 3 cost, as a multiple of the Tower's price
  UP_DMG = { 1, 1.8, 3 },  -- damage at level 1, 2, 3
  ENRAGE_ROUND = 8, ENRAGE_EXTRA = 1, -- from this Round a Creep that gets through costs this many more Lives
  STEP = 1 / 60,      -- seconds a step lasts
  FIRST_SPAWN = 0.5, SPAWN_GAP = 0.5, SWARM_GAP = 0.15, -- seconds: before the first Creep, between two, inside a pack

  -- rate: shots a second. air: hits Flyers. splash: radius around the Creep hit. crack: seconds without
  -- armour. slow: speed left by level, for slowTime seconds. pierce: ignores armour.
  TOWERS = {
    arrow = { cost = 40, dmg = 7, rate = 2.5, range = 100, air = true },
    cannon = { cost = 60, dmg = 18, rate = 1, range = 80, splash = 32, crack = 2 },
    frost = { cost = 40, dmg = 1, rate = 1.5, range = 80, splash = 28, slow = { 0.5, 0.4, 0.3 }, slowTime = 1.5, air = true },
    arcane = { cost = 85, dmg = 110, rate = 0.625, range = 100, air = true, pierce = true },
  },
  -- leak: Lives when it gets through. count: Creeps in a pack. fly: takes the Flyer line.
  CREEPS = {
    runner = { cost = 8, hp = 30, armour = 3, speed = 110, leak = 1, income = 1 },
    swarm = { cost = 12, hp = 14, armour = 0, speed = 75, leak = 0.5, income = 1, count = 4 },
    brute = { cost = 25, hp = 90, armour = 7, speed = 50, leak = 2, income = 3 },
    flyer = { cost = 20, hp = 32, armour = 0, speed = 70, leak = 2, income = 2, fly = true },
  },

  WIDTH = 430, HEIGHT = 330, -- a Lane
  PATH = { { 0, 50 }, { 350, 50 }, { 350, 150 }, { 80, 150 }, { 80, 260 }, { 430, 260 } },
  SPOTS = { { 120, 100 }, { 230, 100 }, { 300, 100 }, { 400, 100 }, { 30, 205 }, { 150, 205 }, { 260, 205 }, { 360, 205 }, { 200, 300 } },
  FLY = { 0, 50, 430, 260 }, -- from the portal straight to the workshop
}
Gauntlet.N = N

local TOWERS, CREEPS, PATH, FLY = N.TOWERS, N.CREEPS, N.PATH, N.FLY
local STEP = N.STEP

-- The path as pieces, each across or down, and its length.
local PIECES, PATH_LENGTH = {}, 0
for i = 1, #PATH - 1 do
  local x1, y1, x2, y2 = PATH[i][1], PATH[i][2], PATH[i + 1][1], PATH[i + 1][2]
  local dx, dy = x2 - x1, y2 - y1
  local len = (dx < 0 and -dx or dx) + (dy < 0 and -dy or dy)
  PIECES[i] = { x1 = x1, y1 = y1, x2 = x2, y2 = y2, len = len, start = PATH_LENGTH }
  PATH_LENGTH = PATH_LENGTH + len
end
local FLY_LENGTH = sqrt((FLY[3] - FLY[1]) * (FLY[3] - FLY[1]) + (FLY[4] - FLY[2]) * (FLY[4] - FLY[2]))
Gauntlet.PATH_LENGTH, Gauntlet.FLY_LENGTH = PATH_LENGTH, FLY_LENGTH

-- Where a walking Creep is after d of the path.
function Gauntlet.At(d)
  for _, s in ipairs(PIECES) do
    if d <= s.start + s.len then
      local f = (d - s.start) / s.len
      return s.x1 + (s.x2 - s.x1) * f, s.y1 + (s.y2 - s.y1) * f
    end
  end
  return PATH[#PATH][1], PATH[#PATH][2]
end

-- Where a Flyer is after d of its line.
function Gauntlet.FlyAt(d)
  local f = d / FLY_LENGTH
  return FLY[1] + (FLY[3] - FLY[1]) * f, FLY[2] + (FLY[4] - FLY[2]) * f
end

-- How many Creeps may be sent in a Round; a Swarm pack counts as one.
function Gauntlet.SendLimit(round)
  local n = N.SEND_START + round
  return n > N.MAX_SEND and N.MAX_SEND or n
end

-- No Wave runs longer than this many steps: the last Creep of the longest queue enters, and then crosses
-- slowed all the way by the strongest Frost. Gauntlet.Run stops there; a test holds the Wave to it.
local function longest()
  local slowest = 1
  for _, s in ipairs(TOWERS.frost.slow) do if s < slowest then slowest = s end end
  local worst = 0
  for _, c in pairs(CREEPS) do
    local n = c.count or 1
    local enters = N.FIRST_SPAWN + (N.MAX_SEND - 1) * (N.SPAWN_GAP + (n - 1) * N.SWARM_GAP) + (n - 1) * N.SWARM_GAP
    local crosses = (c.fly and FLY_LENGTH or PATH_LENGTH) / (c.speed * slowest)
    if enters + crosses > worst then worst = enters + crosses end
  end
  return floor(worst / STEP) + 2
end
Gauntlet.MAX_STEPS = longest()

-- The Wave ---------------------------------------------------------------------------

-- A Lane before the first step of its Wave: the Towers on it, the Creeps of queue waiting, the Round's
-- growth of health and armour and its Enrage.
function Gauntlet.Lane(towers, queue, round)
  local spawns, t = {}, N.FIRST_SPAWN
  for _, kind in ipairs(queue) do
    local n = CREEPS[kind].count or 1
    for i = 0, n - 1 do spawns[#spawns + 1] = { t = t + i * N.SWARM_GAP, kind = kind } end
    t = t + N.SPAWN_GAP + (n - 1) * N.SWARM_GAP
  end
  local built = {}
  for spot = 1, #N.SPOTS do
    local tower = towers[spot]
    if tower then
      built[#built + 1] = { spot = spot, type = tower.type, level = tower.level, cd = 0, x = N.SPOTS[spot][1], y = N.SPOTS[spot][2] }
    end
  end
  return {
    towers = built, spawns = spawns, next = 1, creeps = {}, steps = 0, t = 0, round = round,
    health = 1 + N.HP_STEP * (round - 1), armour = 1 + N.ARMOUR_STEP * (round - 1),
    extra = round >= N.ENRAGE_ROUND and N.ENRAGE_EXTRA or 0,
    leak = 0, through = {}, reach = 0, done = #spawns == 0,
  }
end

-- What a Creep counts for how far the Creeps got: a Swarm creep half, every other one 1.
local function weight(def) return def.leak < 1 and def.leak or 1 end

-- One hit of tower (def, damage dmg) on creep c. Armour is taken off unless the shot ignores it or the Creep
-- is cracked; at least 1 damage stays. The crack of this very hit only counts from the next one.
local function hit(lane, tower, def, dmg, c)
  if def.pierce or lane.t < c.crackUntil then
    c.hp = c.hp - dmg
  else
    local left = dmg - CREEPS[c.kind].armour * lane.armour
    c.hp = c.hp - (left > 1 and left or 1)
  end
  if def.crack then c.crackUntil = lane.t + def.crack end
  if def.slow then c.slowUntil, c.slowBy = lane.t + def.slowTime, def.slow[tower.level] end
end

-- One step of 1/60 s: Creeps enter, all walk, every Tower that is ready shoots, the dead leave.
function Gauntlet.Step(lane)
  lane.steps = lane.steps + 1
  lane.t = lane.t + STEP
  local t, creeps = lane.t, lane.creeps

  while lane.next <= #lane.spawns and lane.spawns[lane.next].t <= t do
    local kind = lane.spawns[lane.next].kind
    lane.next = lane.next + 1
    local def = CREEPS[kind]
    local hp = def.hp * lane.health
    creeps[#creeps + 1] = { kind = kind, hp = hp, max = hp, d = 0, len = def.fly and FLY_LENGTH or PATH_LENGTH, fly = def.fly or false,
      x = def.fly and FLY[1] or PATH[1][1], y = def.fly and FLY[2] or PATH[1][2], slowUntil = 0, slowBy = 1, crackUntil = 0 }
  end

  for _, c in ipairs(creeps) do
    local def = CREEPS[c.kind]
    c.d = c.d + def.speed * (t < c.slowUntil and c.slowBy or 1) * STEP
    if c.d >= c.len then -- through
      -- Enrage adds a whole Life, for a Swarm creep half of one.
      lane.leak = lane.leak + def.leak + lane.extra * weight(def)
      -- As the prototype has it: a Creep that got through counts its Lives, not 1 (see ticket 02).
      lane.reach = lane.reach + def.leak
      lane.through[c.kind] = (lane.through[c.kind] or 0) + 1
      c.hp, c.gone = 0, true
    elseif c.fly then
      c.x, c.y = Gauntlet.FlyAt(c.d)
    else
      c.x, c.y = Gauntlet.At(c.d)
    end
  end

  for _, tower in ipairs(lane.towers) do
    tower.cd = tower.cd - STEP
    if tower.cd <= 0 then
      local def = TOWERS[tower.type]
      local range2 = def.range * def.range
      -- The Creep furthest along within range; Frost prefers one that is not slowed yet.
      local best, most = nil, -9
      for _, c in ipairs(creeps) do
        if c.hp > 0 and (def.air or not c.fly) then
          local dx, dy = c.x - tower.x, c.y - tower.y
          if dx * dx + dy * dy <= range2 then
            local along = c.d / c.len
            if def.slow and t < c.slowUntil then along = along - 2 end
            if along > most then best, most = c, along end
          end
        end
      end
      if not best then
        tower.cd = 0
      else
        tower.cd = tower.cd + 1 / def.rate
        local dmg = def.dmg * N.UP_DMG[tower.level]
        if def.splash then
          local splash2, bx, by = def.splash * def.splash, best.x, best.y
          for _, c in ipairs(creeps) do
            if c.hp > 0 and (def.air or not c.fly) then
              local dx, dy = c.x - bx, c.y - by
              if dx * dx + dy * dy <= splash2 then hit(lane, tower, def, dmg, c) end
            end
          end
        else
          hit(lane, tower, def, dmg, best)
        end
        if lane.onShot then lane.onShot(tower, best, def) end
      end
    end
  end

  local n = 0
  for i = 1, #creeps do
    local c = creeps[i]
    creeps[i] = nil
    if c.hp > 0 then
      n = n + 1
      creeps[n] = c
    elseif not c.gone then -- shot: it counts as far as it came
      lane.reach = lane.reach + c.d / c.len * weight(CREEPS[c.kind])
    end
  end
  lane.done = lane.next > #lane.spawns and n == 0
end

-- What a Wave cost and how far it got, once lane.done:
--   lives: Lives lost, rounded down (two Swarm creeps make a Life, a single leftover costs nothing)
--   leak: the same before rounding. through[kind]: how many of each kind got through.
--   reach: the sum of how far every Creep got, for the tie-break. steps: how long the Wave ran.
function Gauntlet.Result(lane)
  local through = {}
  for kind, n in pairs(lane.through) do through[kind] = n end
  return { lives = floor(lane.leak), leak = lane.leak, through = through, reach = Sim.Round(lane.reach), steps = lane.steps }
end

-- A whole Wave at once: the Creeps of queue against towers in Round round.
function Gauntlet.Run(towers, queue, round)
  local lane = Gauntlet.Lane(towers, queue, round)
  while not lane.done and lane.steps < Gauntlet.MAX_STEPS do Gauntlet.Step(lane) end
  return Gauntlet.Result(lane)
end
