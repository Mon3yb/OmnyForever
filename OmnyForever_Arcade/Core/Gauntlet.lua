-- Arcade: Gadget Gauntlet. Pure rules, in two parts.
-- The Wave: a Lane with its Towers and a queue of Creeps goes in, the Wave runs in fixed steps, and out come
-- the Lives it cost and how far the Creeps got.
-- The match (below the Wave): a state, a Pick each Round, both Picks resolved into the next state, a winner at
-- the end; what Core/Games.lua asks of a board game.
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
--
-- State: { round, speed (of the Waves shown, an option), p[1..2], winner }, a player:
--   { lives, gold, income (what the Creeps sent so far add to every Round's gold), reach (how far my Creeps got
--     in total, for the tie-break), towers[spot] = { type, level, old, fresh } (gold spent on it in earlier
--     Rounds and in this one), sent (the queue of the last Round) }
-- A plan (a Pick decoded): { acts = { { spot, build = type } | { spot, up = true } | { spot, sell = true } },
--   queue = { kind, ... } }. As text: two characters an act, the Spot and a letter (a c f x: build Arrow, Cannon,
--   Frost, Arcane; u: upgrade; s: sell), then "/", then a letter a Creep (r s b y: Runner, Swarm, Brute, Flyer):
--   "1a1u4s/rrsb". "/" is the empty plan.
local _, ns = ...

local Sim = ns.Sim
local floor, sqrt = math.floor, math.sqrt

local Gauntlet = {}
ns.Gauntlet = Gauntlet

-- The numbers ------------------------------------------------------------------------
-- The only place they stand; the tables of the spec's "Rules" are their source.

local N = {
  LIVES = 20, ROUNDS = 15, -- ROUNDS: the last one there can be; Enrage ends nearly every match before it
  START_GOLD = 120, BASE_INCOME = 60, INCOME_STEP = 12,
  HP_STEP = 0.30,     -- a Creep's health grows by this much of its base every Round
  ARMOUR_STEP = 0.15, -- and its armour by this much
  MAX_SEND = 20, SEND_START = 5, -- Creeps a Round: SEND_START + Round, at most MAX_SEND (the last Round's)
  PICK_TIME = 60, SELL = 0.5,
  MAX_ACTS = 36,      -- actions in a Pick: four a Spot (sell, build, upgrade twice)
  WAVE_SPEED = 2,     -- how fast a Wave is shown, when nothing else is set (Setup.lua)
  FAST_AFTER = 12, FAST = 4, -- a Wave shown for this many seconds plays the rest this many times faster
  SHOW_AFTER = 1.5,   -- seconds a Round stays on the board after its Waves, to read what it cost
  UP_COST = { 0, 1, 1.5 }, -- what level 2 and 3 cost, as a multiple of the Tower's price
  UP_DMG = { 1, 1.8, 3 },  -- damage at level 1, 2, 3
  ENRAGE_ROUND = 8, ENRAGE_EXTRA = 1, -- from this Round a Creep that gets through costs this many more Lives,
                                      -- and as many more again with every Round after it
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
    runner = { cost = 8, hp = 30, armour = 3, speed = 110, leak = 1, income = 1.5 },
    swarm = { cost = 12, hp = 14, armour = 0, speed = 75, leak = 0.5, income = 1.5, count = 4 },
    brute = { cost = 25, hp = 90, armour = 7, speed = 50, leak = 2, income = 4.5 },
    flyer = { cost = 20, hp = 32, armour = 0, speed = 70, leak = 2, income = 3, fly = true },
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

-- The Lives a Creep that gets through costs more in Round round: none before Enrage, then one more each Round.
function Gauntlet.Enrage(round)
  return round >= N.ENRAGE_ROUND and (round - N.ENRAGE_ROUND + 1) * N.ENRAGE_EXTRA or 0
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
    extra = Gauntlet.Enrage(round),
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
      -- Enrage adds whole Lives, for a Swarm creep half as many.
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

-- The match --------------------------------------------------------------------------

local TOWER_OF = { a = "arrow", c = "cannon", f = "frost", x = "arcane" }
local CREEP_OF = { r = "runner", s = "swarm", b = "brute", y = "flyer" }
local LETTER = {}
for letter, kind in pairs(TOWER_OF) do LETTER[kind] = letter end
for letter, kind in pairs(CREEP_OF) do LETTER[kind] = letter end

local function newPlayer()
  return { lives = N.LIVES, gold = N.START_GOLD, income = 0, reach = 0, towers = {}, sent = {} }
end

local function copyPlayer(p)
  local out = { lives = p.lives, gold = p.gold, income = p.income, reach = p.reach, towers = {}, sent = p.sent }
  for spot, t in pairs(p.towers) do out.towers[spot] = { type = t.type, level = t.level, old = t.old, fresh = t.fresh } end
  return out
end

-- Round 0 is a random number each, as for every board game; nothing here is rolled, so they are not used.
-- set: the options chosen before the game (Setup.lua).
function Gauntlet.Start(_, _, set)
  return { round = 1, speed = set and set.speed or N.WAVE_SPEED, p = { newPlayer(), newPlayer() } }
end

-- What the next level of tower costs, and what selling it gives: half of what was spent on it in earlier
-- Rounds and all of what was spent in this one.
function Gauntlet.UpCost(tower) return floor(TOWERS[tower.type].cost * N.UP_COST[tower.level + 1] + 0.5) end
function Gauntlet.SellValue(tower) return floor(tower.old * N.SELL) + tower.fresh end

-- The gold a player gets after Round round. Income counts in halves; half a gold is not paid out.
function Gauntlet.Gold(player, round) return floor(N.BASE_INCOME + N.INCOME_STEP * round + player.income) end

function Gauntlet.Encode(plan)
  local out = {}
  for _, a in ipairs(plan.acts) do out[#out + 1] = a.spot .. (a.build and LETTER[a.build] or a.up and "u" or "s") end
  out[#out + 1] = "/"
  for _, kind in ipairs(plan.queue) do out[#out + 1] = LETTER[kind] end
  return table.concat(out)
end

-- The plan of a Pick's text; nil when it is none.
function Gauntlet.Decode(text)
  if type(text) ~= "string" then return nil end
  local acts, queue = text:match("^([^/]*)/([^/]*)$")
  if not acts or #acts % 2 == 1 then return nil end
  local plan = { acts = {}, queue = {} }
  for i = 1, #acts, 2 do
    local spot, what = acts:sub(i, i + 1):match("^(%d)([acfxus])$")
    spot = tonumber(spot)
    if not spot or spot < 1 or spot > #N.SPOTS then return nil end
    plan.acts[#plan.acts + 1] = { spot = spot, build = TOWER_OF[what], up = what == "u" or nil, sell = what == "s" or nil }
  end
  for i = 1, #queue do
    local kind = CREEP_OF[queue:sub(i, i)]
    if not kind then return nil end
    plan.queue[i] = kind
  end
  return plan
end

-- The plan as the Session keeps it while the time runs (SetDraft): its text, or nil for an empty one, so that
-- a player who planned nothing counts as having missed the Round.
function Gauntlet.Draft(plan)
  return (plan.acts[1] or plan.queue[1]) and Gauntlet.Encode(plan) or nil
end

-- player after plan in Round round: the actions in their order, then the Creeps paid for and waiting in
-- .queue. nil and why when the plan cannot be played.
function Gauntlet.Apply(player, plan, round)
  if #plan.acts > N.MAX_ACTS then return nil, "too many actions" end
  if #plan.queue > Gauntlet.SendLimit(round) then return nil, "too many Creeps" end
  local p = copyPlayer(player)
  for _, a in ipairs(plan.acts) do
    local tower, cost = p.towers[a.spot], 0
    if a.build then
      if tower then return nil, "Spot taken" end
      cost = TOWERS[a.build].cost
      p.towers[a.spot] = { type = a.build, level = 1, old = 0, fresh = cost }
    elseif not tower then
      return nil, "no Tower there"
    elseif a.up then
      if tower.level >= #N.UP_DMG then return nil, "no level above " .. #N.UP_DMG end
      cost = Gauntlet.UpCost(tower)
      tower.level, tower.fresh = tower.level + 1, tower.fresh + cost
    else
      cost = -Gauntlet.SellValue(tower)
      p.towers[a.spot] = nil
    end
    if cost > p.gold then return nil, "not enough gold" end
    p.gold = p.gold - cost
  end
  for _, kind in ipairs(plan.queue) do
    if CREEPS[kind].cost > p.gold then return nil, "not enough gold" end
    p.gold = p.gold - CREEPS[kind].cost
  end
  p.queue = plan.queue
  return p
end

function Gauntlet.CanPlay(st, seat, text)
  local plan = Gauntlet.Decode(text)
  if not plan then return false, "malformed" end
  local after, why = Gauntlet.Apply(st.p[seat], plan, st.round)
  if not after then return false, why end
  return true
end

function Gauntlet.Auto() return "/" end

local EMPTY = { acts = {}, queue = {} }

-- Who has won once a Round is settled: a player at 0 Lives or below, or the last Round played. More Lives
-- win, then whose Creeps got further in total, else it is a Draw.
local function winner(a, b, round)
  if a.lives > 0 and b.lives > 0 and round < N.ROUNDS then return nil end
  if a.lives ~= b.lives then return a.lives > b.lives and 1 or 2 end
  if a.reach ~= b.reach then return a.reach > b.reach and 1 or 2 end
  return "draw"
end

-- Plays one Round: both Picks, both Waves, then Lives, Income and gold. Returns the next state and
-- { round, planned[seat] (the player with the Pick applied: towers, queue, gold), waves[seat] (Gauntlet.Result
-- of the Wave on seat's Lane, the other's Creeps), steps (of the longer Wave), speed, after }.
function Gauntlet.Resolve(st, picks)
  local round, planned = st.round, {}
  for seat = 1, 2 do
    local plan = Gauntlet.Decode(picks[seat])
    planned[seat] = plan and Gauntlet.Apply(st.p[seat], plan, round) or Gauntlet.Apply(st.p[seat], EMPTY, round)
  end
  local waves = {
    Gauntlet.Run(planned[1].towers, planned[2].queue, round),
    Gauntlet.Run(planned[2].towers, planned[1].queue, round),
  }
  local next = { round = round + 1, speed = st.speed, p = {} }
  for seat = 1, 2 do
    local p = copyPlayer(planned[seat])
    p.lives = p.lives - waves[seat].lives
    p.reach = p.reach + waves[3 - seat].reach
    p.sent = planned[seat].queue
    for _, kind in ipairs(p.sent) do p.income = p.income + CREEPS[kind].income end
    for _, tower in pairs(p.towers) do tower.old, tower.fresh = tower.old + tower.fresh, 0 end
    p.gold = p.gold + Gauntlet.Gold(p, round)
    next.p[seat] = p
  end
  next.winner = winner(next.p[1], next.p[2], round)
  local steps = waves[1].steps > waves[2].steps and waves[1].steps or waves[2].steps
  return next, { round = round, planned = planned, waves = waves, steps = steps, speed = st.speed, after = next }
end

-- How long a Wave of steps is shown at speed: its length, and what comes after FAST_AFTER seconds of showing
-- at FAST times that speed. Only the showing; the Wave itself is the same at every speed.
function Gauntlet.ShowTime(steps, speed)
  local t = steps * STEP / speed
  return t > N.FAST_AFTER and N.FAST_AFTER + (t - N.FAST_AFTER) / N.FAST or t
end

-- A Round is shown for as long as its longer Wave, and a moment more: so the Lives it cost can be read, also
-- when nobody sent a Creep.
function Gauntlet.RevealTime(last) return Gauntlet.ShowTime(last.steps, last.speed) + N.SHOW_AFTER end

-- Showing a Round ----------------------------------------------------------------------
-- Both Waves of a resolved Round once more, step by step as the board shows them. Nothing of a Wave is kept
-- from Resolve but its result, so the Lanes are made again from both Picks and run to the same end.

-- show: { last, lanes[seat] (the Wave on seat's Lane, a lane of Gauntlet.Lane), speed, shown (seconds so far),
--   pos (seconds of the Waves played), steps, ends (shown when the Round has been shown: RevealTime at the
--   agreed speed), fast (the rest runs FAST times faster), over (both Waves have ended), done }
function Gauntlet.Show(last)
  local lanes = {}
  for seat = 1, 2 do lanes[seat] = Gauntlet.Lane(last.planned[seat].towers, last.planned[3 - seat].queue, last.round) end
  return { last = last, lanes = lanes, speed = last.speed, shown = 0, pos = 0, steps = 0, fast = false,
    ends = Gauntlet.RevealTime(last), over = last.steps == 0, done = false }
end

-- dt seconds more of it. speed, if given and another than so far (only against the Training Dummy), holds from
-- now on, and the end moves with it. Every step is one of Gauntlet.Step, however fast it is shown.
function Gauntlet.Advance(show, dt, speed)
  local last = show.last
  if speed and speed ~= show.speed and not show.over then
    show.speed = speed
    local rest = (last.steps * STEP - show.pos) / speed -- seconds the Waves still take at this speed
    local slow = N.FAST_AFTER - show.shown
    if slow < 0 then slow = 0 end
    show.ends = show.shown + (rest > slow and slow + (rest - slow) / N.FAST or rest) + N.SHOW_AFTER
  end
  if not show.over then
    local slow = N.FAST_AFTER - show.shown -- of dt, what is still shown at the plain speed
    if slow < 0 then slow = 0 elseif slow > dt then slow = dt end
    show.pos = show.pos + (slow + (dt - slow) * N.FAST) * show.speed
  end
  show.shown = show.shown + dt
  if not show.over then
    local want = floor(show.pos / STEP + 0.000001)
    if want > last.steps or show.shown >= show.ends - N.SHOW_AFTER then want = last.steps end
    while show.steps < want do
      show.steps = show.steps + 1
      for seat = 1, 2 do
        local lane = show.lanes[seat]
        if lane.steps < last.waves[seat].steps then Gauntlet.Step(lane) end
      end
    end
    show.over = show.steps >= last.steps
  end
  show.fast = not show.over and show.shown >= N.FAST_AFTER
  show.done = show.shown >= show.ends
end

-- For the scores (Games.lua): the Rounds a win took and the Lives left in it. One the other gave away is
-- neither. The options only set times, so a win with other ones counts like any.
function Gauntlet.Detail(st, seat, how)
  local won = st.winner == seat and not how.gaveUp
  return { rounds = won and st.round - 1 or nil, lives = won and st.p[seat].lives or nil }
end

function Gauntlet.Serialize(st)
  local out = { st.round }
  for seat = 1, 2 do
    local p = st.p[seat]
    out[#out + 1] = string.format("%d,%d,%d,%d", p.lives, p.gold, p.income * 2, p.reach * 1024)
    local spots = {}
    for spot = 1, #N.SPOTS do
      local t = p.towers[spot]
      spots[spot] = t and string.format("%s%d.%d.%d", LETTER[t.type], t.level, t.old, t.fresh) or "-"
    end
    out[#out + 1] = table.concat(spots, ",")
  end
  return table.concat(out, ";")
end
