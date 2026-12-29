local H = require("harness")
local ns = H.loadAll()
local G, Sim = ns.Gauntlet, ns.Sim
local N = G.N

print("Gadget Gauntlet: the Wave")

-- Towers by Spot: lane({ "arrow", nil, "frost" }, { 2, nil, 1 }); level 1 where none is given.
local function towers(types, levels)
  local out = {}
  for spot = 1, #N.SPOTS do
    if types[spot] then out[spot] = { type = types[spot], level = levels and levels[spot] or 1 } end
  end
  return out
end

local function times(kind, n)
  local q = {}
  for i = 1, n do q[i] = kind end
  return q
end

-- Runs a Wave step by step and notes every shot: { tower, creep, hp of the creep after it, step }.
local function watch(built, queue, round)
  local lane, shots = G.Lane(built, queue, round), {}
  lane.onShot = function(tower, creep) shots[#shots + 1] = { tower = tower, creep = creep, hp = creep.hp, step = lane.steps } end
  while not lane.done do G.Step(lane) end
  return shots, lane
end

local function near(a, b) return math.abs(a - b) < 1e-9 end

H.test("the numbers are the spec's: Towers, Creeps, the Send limit, the path", function()
  local T, C = N.TOWERS, N.CREEPS
  H.eq({ T.arrow.cost, T.arrow.dmg, T.arrow.rate, T.arrow.range }, { 40, 7, 2.5, 100 })
  H.eq({ T.cannon.cost, T.cannon.dmg, T.cannon.rate, T.cannon.range, T.cannon.splash, T.cannon.crack, T.cannon.air }, { 60, 18, 1, 80, 32, 2 })
  H.eq({ T.frost.cost, T.frost.dmg, T.frost.rate, T.frost.range, T.frost.splash, T.frost.slow, T.frost.slowTime }, { 40, 1, 1.5, 80, 28, { 0.5, 0.4, 0.3 }, 1.5 })
  H.eq({ T.arcane.cost, T.arcane.dmg, T.arcane.rate, T.arcane.range, T.arcane.pierce }, { 85, 110, 0.625, 100, true })
  H.eq({ C.runner.cost, C.runner.hp, C.runner.armour, C.runner.speed, C.runner.leak, C.runner.income }, { 8, 30, 3, 110, 1, 1.5 })
  H.eq({ C.swarm.cost, C.swarm.hp, C.swarm.armour, C.swarm.speed, C.swarm.leak, C.swarm.income, C.swarm.count }, { 12, 14, 0, 75, 0.5, 1.5, 4 })
  H.eq({ C.brute.cost, C.brute.hp, C.brute.armour, C.brute.speed, C.brute.leak, C.brute.income }, { 25, 90, 7, 50, 2, 4.5 })
  H.eq({ C.flyer.cost, C.flyer.hp, C.flyer.armour, C.flyer.speed, C.flyer.leak, C.flyer.income, C.flyer.fly }, { 20, 32, 0, 70, 2, 3, true })
  H.eq({ N.LIVES, N.ROUNDS, N.START_GOLD, N.BASE_INCOME, N.INCOME_STEP, N.ENRAGE_ROUND, #N.SPOTS }, { 20, 15, 120, 60, 12, 8, 9 })
  local limits = {}
  for round = 1, N.ROUNDS do limits[round] = G.SendLimit(round) end
  H.eq(limits, { 6, 7, 8, 9, 10, 11, 12, 13, 14, 15, 16, 17, 18, 19, 20 })
  H.eq(N.MAX_SEND, G.SendLimit(N.ROUNDS))
  H.eq(G.PATH_LENGTH, 1180)
  H.eq(G.FLY_LENGTH * G.FLY_LENGTH, 430 * 430 + 210 * 210)
  H.eq({ G.At(0) }, { 0, 50 })
  H.eq({ G.At(400) }, { 350, 100 })
  H.eq({ G.At(1180) }, { 430, 260 })
  H.eq({ G.FlyAt(G.FLY_LENGTH / 2) }, { 215, 155 })
end)

H.test("the same input gives the same result, step by step as at once", function()
  local built = towers({ "arrow", "cannon", "frost", "arcane", "arrow", "cannon", "frost", "arcane", "arrow" }, { 1, 2, 3, 1, 2, 3, 1, 2, 3 })
  local queue = { "brute", "swarm", "flyer", "runner", "brute", "swarm", "flyer", "runner", "brute", "swarm", "flyer", "runner" }
  local one, two = G.Run(built, queue, 9), G.Run(built, queue, 9)
  H.eq(one, two)
  local _, lane = watch(built, queue, 9)
  H.eq(G.Result(lane), one)
  H.eq({ built[1], #queue }, { { type = "arrow", level = 1 }, 12 }, "the input is left as it was")
end)

-- Expected: makeLane and stepLane of the prototype at 1/60 s, run in a browser on 2026-12-26
-- (leak, reach, steps, kinds through). The port gives the same doubles; reach is rounded in the result.
H.test("fixed Waves end as in the prototype", function()
  local cases = {
    { towers({ "arrow", "cannon" }), { "runner", "runner", "runner", "brute", "swarm" }, 1,
      0, 1.9052966101694904, 857, {} },
    { towers({ nil, "cannon", "frost", nil, nil, "arcane", "arrow" }, { nil, 2, 2, nil, nil, 1, 3 }),
      { "swarm", "swarm", "brute", "flyer", "runner", "flyer", "brute", "swarm" }, 5,
      0, 3.0306721977364308, 1268, {} },
    { towers({ "arrow", "cannon", "frost", "arcane", "arrow", "cannon", "frost", "arcane", "arrow" }, { 1, 2, 3, 1, 2, 3, 1, 2, 3 }),
      { "brute", "swarm", "flyer", "runner", "brute", "swarm", "flyer", "runner", "brute", "swarm", "flyer", "runner" }, 9,
      0, 5.0589216318831784, 1079, {} },
    { towers({ "arrow", nil, "frost", nil, nil, "arrow", "cannon" }, { 2 }), { "runner", "swarm", "runner", "swarm", "brute", "flyer", "runner" }, 2,
      0, 3.2945979653199662, 1214, {} },
    { towers({ "arrow" }), { "runner", "swarm", "brute", "flyer", "swarm", "runner" }, 3,
      9, 9.5677966101694913, 1533, { brute = 1, flyer = 1, runner = 2, swarm = 6 } },
    { towers({ "arrow", "cannon" }), { "brute", "brute", "swarm", "swarm", "swarm", "flyer", "flyer", "runner", "runner", "runner", "runner", "brute" }, 8,
      30, 18.382415254237287, 1857, { brute = 3, flyer = 2, runner = 4, swarm = 7 } },
    { towers({ nil, "frost", nil, nil, nil, "arcane" }, { nil, 1, nil, nil, nil, 2 }), { "swarm", "swarm", "swarm", "brute", "runner", "flyer", "swarm" }, 6,
      4.5, 8.4185217780572632, 1470, { swarm = 9 } },
    { towers({ nil, nil, nil, nil, nil, nil, nil, "arrow" }), { "swarm", "swarm" }, 4,
      2.5, 3.6694915254237288, 1058, { swarm = 5 } },
  }
  for i, c in ipairs(cases) do
    H.eq(G.Run(c[1], c[2], c[3]), { lives = math.floor(c[4]), leak = c[4], reach = Sim.Round(c[5]), steps = c[6], through = c[7] }, "Wave " .. i)
  end
end)

H.test("Creeps enter in queue order, half a second apart, a pack close together", function()
  local lane = G.Lane({}, { "runner", "swarm", "brute" }, 1)
  local entered = {}
  while not lane.done do
    local before = #lane.creeps
    G.Step(lane)
    -- nothing leaves in the first seconds, so a longer list is a Creep that entered
    if lane.steps < 200 and #lane.creeps > before then entered[#entered + 1] = { lane.creeps[#lane.creeps].kind, lane.steps } end
  end
  H.eq(#entered, 6)
  H.eq({ entered[1][1], entered[2][1], entered[5][1], entered[6][1] }, { "runner", "swarm", "swarm", "brute" })
  local gaps = {}
  for i = 2, 6 do gaps[i - 1] = entered[i][2] - entered[i - 1][2] end
  H.ok(math.abs(entered[1][2] - 30) <= 1, "the first after half a second: " .. entered[1][2])
  for i, want in ipairs({ 30, 9, 9, 9, 30 }) do H.ok(math.abs(gaps[i] - want) <= 1, "gap " .. i .. ": " .. gaps[i]) end
end)

H.test("armour is taken off every hit and at least 1 damage stays; Arcane ignores it", function()
  local shots = watch(towers({ "arrow" }), { "runner" }, 1)
  H.eq(shots[1].hp, 30 - (7 - 3))
  shots = watch(towers({ "arrow" }), { "brute" }, 1)
  H.eq({ shots[1].hp, shots[2].hp }, { 89, 88 }, "7 damage against 7 armour")
  shots = watch(towers({ "arrow" }, { 3 }), { "brute" }, 1)
  H.eq(shots[1].hp, 90 - (21 - 7), "level 3 triples the damage before the armour")
  shots = watch(towers({ "arcane" }), { "brute" }, 1)
  H.eq({ #shots, shots[1].hp }, { 1, 90 - 110 })
end)

H.test("health grows 30 % and armour 15 % of their base each Round", function()
  local shots = watch(towers({ "arrow" }), { "runner" }, 3)
  H.ok(near(shots[1].creep.max, 30 * 1.6))
  H.ok(near(shots[1].hp, 30 * 1.6 - (7 - 3 * 1.3)), shots[1].hp)
  shots = watch(towers({ "arcane" }), { "brute" }, 10)
  H.ok(near(shots[1].creep.max, 90 * 3.7))
  H.ok(near(shots[1].hp, 90 * 3.7 - 110), "and Arcane still takes its whole damage")
end)

H.test("a Cannon cracks armour for 2 s: the next hits take their whole damage", function()
  local shots = watch(towers({ "cannon" }), { "brute" }, 1)
  H.eq({ shots[1].hp, shots[2].hp, shots[3].hp }, { 90 - 11, 90 - 11 - 18, 90 - 11 - 18 - 18 })
  H.ok(math.abs(shots[2].step - shots[1].step - 60) <= 1, "one shot a second")
end)

H.test("an Arrow shoots a cracked Creep without its armour", function()
  -- Spot 1 and Spot 2 both reach the first piece of the path between x = 144 and 182
  local shots = watch(towers({ "cannon", "arrow" }), { "brute" }, 1)
  local full, cut = 0, 0
  local hp = 90
  for _, s in ipairs(shots) do
    local took = hp - s.hp
    hp = s.hp
    if s.tower.type == "arrow" then
      if took == 7 then full = full + 1 elseif took == 1 then cut = cut + 1 else error("an Arrow took " .. took) end
    end
  end
  H.ok(full > 0, "some shots inside the crack")
  H.ok(cut > 0, "some after it")
end)

H.test("Frost slows to 50 / 40 / 30 % by level for 1.5 s, Flyers too", function()
  for level, speed in ipairs({ 0.5, 0.4, 0.3 }) do
    local lane, creep, at = G.Lane(towers({ "frost" }, { level }), { "brute" }, 1), nil, nil
    lane.onShot = function(_, c) creep, at = creep or c, at or lane.steps end
    while not creep do G.Step(lane) end
    local d = creep.d
    G.Step(lane)
    H.ok(near(creep.d - d, 50 * speed / 60), "level " .. level)
    H.eq(creep.hp, 89, "almost no damage")
    for _ = 1, 30 do G.Step(lane) end -- still inside the Frost's range, shot again 40 steps after the first
    H.ok(lane.steps - at < 40)
    d = creep.d
    G.Step(lane)
    H.ok(near(creep.d - d, 50 * speed / 60), "still slow after half a second")
  end
  -- out of range the slow runs out 1.5 s after the last shot
  local lane, slow, d = G.Lane(towers({ nil, nil, nil, "frost" }), { "runner" }, 1), nil, 0
  lane.onShot = function() slow = 0 end
  while not lane.done do
    G.Step(lane)
    local c = lane.creeps[1]
    if c then
      if slow and near(c.d - d, 110 * 0.5 / 60) then slow = slow + 1 end
      d = c.d
    end
  end
  H.ok(slow and math.abs(slow - 90) <= 1, "slow steps after the last shot: " .. tostring(slow))
  local shots = watch(towers({ "frost" }), { "flyer" }, 1)
  H.ok(#shots > 0 and shots[1].creep.fly and shots[1].creep.slowUntil > 0, "a Flyer is slowed")
end)

H.test("Frost prefers a Creep that is not slowed yet", function()
  local shots = watch(towers({ "frost" }), { "runner", "runner" }, 1)
  H.ok(shots[1].creep ~= shots[2].creep, "the second shot goes to the Runner behind")
  H.ok(shots[1].creep.d > shots[2].creep.d or shots[1].creep.gone, "though the first is further along")
  -- an Arrow keeps shooting the one furthest along
  shots = watch(towers({ "arrow" }), { "runner", "runner" }, 1)
  H.ok(shots[1].creep == shots[2].creep)
end)

H.test("a Cannon's splash hits every Creep around the one it shot at", function()
  local lane, hurt = G.Lane(towers({ "cannon" }), { "swarm" }, 1), nil
  lane.onShot = function()
    if hurt then return end
    hurt = 0
    for _, c in ipairs(lane.creeps) do if c.hp < c.max then hurt = hurt + 1 end end
  end
  while not lane.done do G.Step(lane) end
  H.ok(hurt >= 3, "one shot hurt " .. tostring(hurt))
  -- Runners walk 55 apart, further than the splash of 32: one at a time
  lane, hurt = G.Lane(towers({ "cannon" }), { "runner", "runner" }, 1), nil
  lane.onShot = function()
    if hurt then return end
    hurt = 0
    for _, c in ipairs(lane.creeps) do if c.hp < c.max then hurt = hurt + 1 end end
  end
  while not lane.done do G.Step(lane) end
  H.eq(hurt, 1)
end)

H.test("Flyers fly the straight line, and a Cannon cannot hit them", function()
  local built = towers(times("cannon", 9), times(3, 9))
  local shots, lane = watch(built, times("flyer", 3), 1)
  H.eq({ #shots, lane.through }, { 0, { flyer = 3 } })
  H.eq(G.Run(built, times("flyer", 3), 1).lives, 6)
  -- its splash on a walking Creep leaves a Flyer beside it alone
  shots = watch(towers({ "cannon" }), { "flyer", "brute", "flyer", "flyer", "flyer", "flyer" }, 1)
  for _, s in ipairs(shots) do H.eq(s.creep.kind, "brute") end
  local lane2 = G.Lane({}, { "flyer" }, 1)
  for _ = 1, 200 do G.Step(lane2) end
  local c = lane2.creeps[1]
  H.eq({ c.fly, c.len == G.FLY_LENGTH }, { true, true })
  H.ok(near((c.y - 50) * 430, c.x * 210), "on the line from the portal to the workshop")
  -- 478.5 at 70 a second against 1180 at 75: the Flyer is through long before a Swarm
  H.ok(G.Run({}, { "flyer" }, 1).steps < G.Run({}, { "swarm" }, 1).steps / 2)
end)

H.test("Lives: a Creep that gets through costs its Lives; from Round 8 Enrage adds one more every Round, half for a Swarm creep", function()
  local lives = {}
  for _, kind in ipairs({ "runner", "swarm", "brute", "flyer" }) do
    lives[#lives + 1] = { G.Run({}, { kind }, 7).lives, G.Run({}, { kind }, 8).lives, G.Run({}, { kind }, 10).lives }
  end
  H.eq(lives, { { 1, 2, 4 }, { 2, 4, 8 }, { 2, 3, 5 }, { 2, 3, 5 } })
  H.eq({ G.Enrage(1), G.Enrage(7), G.Enrage(8), G.Enrage(9), G.Enrage(15) }, { 0, 0, 1, 2, 8 })
  H.eq(G.Run({}, { "runner" }, 15).lives, 9)
  local r = G.Run({}, { "swarm", "runner", "flyer" }, 8)
  H.eq({ r.lives, r.leak, r.through }, { 9, 9, { swarm = 4, runner = 1, flyer = 1 } })
end)

H.test("a single leftover Swarm creep costs nothing; the Lives of a Wave are rounded down", function()
  local r = G.Run(towers({ "arrow" }), { "swarm" }, 3)
  H.eq({ r.through, r.leak, r.lives }, { { swarm = 1 }, 0.5, 0 })
  r = G.Run(towers({ nil, nil, nil, nil, nil, nil, nil, "arrow" }), { "swarm", "swarm" }, 4)
  H.eq({ r.through, r.leak, r.lives }, { { swarm = 5 }, 2.5, 2 }, "five make two Lives")
  -- with Enrage the single one is a whole Life
  H.eq({ G.Run(towers({ "arrow" }, { 2 }), { "swarm" }, 7).lives, G.Run(towers({ "arrow" }, { 2 }), { "swarm" }, 8).lives }, { 0, 1 })
end)

H.test("the result says how far the Creeps got: a part of the way for one shot, a Swarm creep counts half", function()
  -- shot at once by an Arcane next to the portal: about a tenth of the way
  local r = G.Run(towers({ "arcane" }), { "runner" }, 1)
  H.eq({ r.lives, r.through }, { 0, {} })
  H.ok(r.reach > 0.02 and r.reach < 0.2, r.reach)
  H.eq(r.reach * 1024, math.floor(r.reach * 1024), "rounded to 1/1024")
  -- through: its Lives (as the prototype counts), a Swarm creep half
  H.eq({ G.Run({}, { "runner" }, 1).reach, G.Run({}, { "swarm" }, 1).reach, G.Run({}, { "brute" }, 1).reach, G.Run({}, { "flyer" }, 9).reach },
    { 1, 2, 2, 2 })
  -- a pack shot on the way counts half of how far each came
  local pack = G.Run(towers({ "arrow", "arrow", "arrow", "arrow", "arrow", "arrow", "arrow", "arrow", "arrow" }, times(3, 9)), { "swarm" }, 1)
  H.eq(pack.lives, 0)
  H.ok(pack.reach > 0 and pack.reach < 4 * 0.5 * 0.5, pack.reach)
end)

H.test("an empty queue ends at once", function()
  local lane = G.Lane(towers({ "arrow", "frost" }), {}, 5)
  H.eq(lane.done, true)
  H.eq(G.Run(towers({ "arrow", "frost" }), {}, 5), { lives = 0, leak = 0, reach = 0, steps = 0, through = {} })
end)

H.test("the longest possible Wave ends within Gauntlet.MAX_STEPS", function()
  H.eq(G.MAX_STEPS, 5322) -- 20 Brutes, the last entering after 10 s, at 30 % of 50 over 1180: 88.7 s
  local frost = towers(times("frost", 9), times(3, 9))
  local longest = 0
  for _, kind in ipairs({ "runner", "swarm", "brute", "flyer" }) do
    for round = 1, 10, 9 do
      local lane = G.Lane(frost, times(kind, N.MAX_SEND), round)
      while not lane.done and lane.steps < G.MAX_STEPS do G.Step(lane) end
      H.ok(lane.done, kind .. " in Round " .. round)
      if lane.steps > longest then longest = lane.steps end
    end
  end
  H.eq(longest, 4626) -- Brutes; the Frosts do not reach all of the path
  local plain = G.Run({}, times("swarm", N.MAX_SEND), 10).steps
  H.ok(plain > 1800 and plain < 2200, "without Frost a Wave of 20 packs is about 2000 steps: " .. plain)
end)
