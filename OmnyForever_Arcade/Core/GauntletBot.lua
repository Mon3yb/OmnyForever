-- Arcade: Gadget Gauntlet, the Training Dummy's planner. Pure.
-- A port of the prototype's bot (.scratch/arcade-gadget-gauntlet/prototype.html: threatWaves, defenceCost,
-- greedyDefence, structuredSends, topSends, predictDefence, smartPick, DIFFS, TACTICS), which was tuned in
-- many bot matches; what it does is meant, so change it only with a balance run (tests/gauntlet_bot_spec.lua).
--
-- Defence: the bot tests its Lane against a few concrete Waves (a full one of each Creep, what the other sent
-- last Round, one mixed) and adds, one step at a time, the Tower or upgrade that lowers the loss most per gold
-- in the real Wave. Attack: it tries a set of sends against the other's Lane and takes, together with how many
-- of the defence steps to pay for, what scores best in Lives, Income and gold kept.
-- It only ever sees the state before the Round, never the other's Pick.
--
-- Chance is the bot's alone (the game rolls nothing): every draw comes from the random function it is given
-- ([0, 1)), so a seeded one gives the same Picks again.
--
-- A Pick takes some hundred Waves, far more than a frame has room for. So the planning runs as a coroutine
-- that rests every Bot.CHUNK steps of a Wave: :Step() is one such piece.
local _, ns = ...

local Gauntlet = ns.Gauntlet
local N = Gauntlet.N
local TOWERS, CREEPS = N.TOWERS, N.CREEPS
local floor, ceil, concat = math.floor, math.ceil, table.concat

local Bot = {}
Gauntlet.Bot = Bot

Bot.CHUNK = 24 -- steps of a Wave in one :Step()
-- Until this Round the bot reckons Income as if the match ended with it (most do, around it); from it on, to
-- the last Round there can be. Measured: reckoning to Round 15 from the start makes it send far too much early.
Bot.PLAN_ROUNDS = 10

-- In the order the prototype goes through them; it decides between two steps or sends of the same worth.
local KINDS = { "runner", "swarm", "brute", "flyer" }
local TYPES = { "arrow", "cannon", "frost", "arcane" }
local MARK = { arrow = "a", cannon = "c", frost = "f", arcane = "x", runner = "r", swarm = "s", brute = "b", flyer = "y" }
local TOP = #N.UP_DMG -- the highest level of a Tower

-- noise: how loosely it picks (gold of score). maxSteps: Tower steps a Round. sends: mixed sends tried.
-- blind: only expects last Round's send and one mixed Wave. lazy: how often it builds nothing.
-- predict: aims at the Lane the other will probably have. counter: also expects what would hurt it most now.
-- struct: tries shaped sends. guard: never accepts a Wave that could kill it. skip: Tactics it never draws.
Bot.DIFFS = {
  easy = { label = "Easy", noise = 220, maxSteps = 1, sends = 4, blind = true, lazy = 0.35 },
  normal = { label = "Normal", noise = 20, maxSteps = 8, sends = 12 },
  hard = { label = "Hard", noise = 0, maxSteps = 8, sends = 24, predict = true, counter = true, struct = true, guard = true, skip = { turtle = true } },
}
Bot.DIFF_ORDER = { "easy", "normal", "hard" }
Bot.USUAL = "normal"

-- off: what Lives taken are worth. inc: what Income is worth. defW: what gold in Towers is worth.
-- pref: a liking for a Creep, as a share of its price.
Bot.TACTICS = {
  balanced = { name = "Balanced" },
  rusher = { name = "Rusher", off = 1.5, inc = 0.6 },
  banker = { name = "Banker", off = 0.6, inc = 1.6 },
  turtle = { name = "Turtle", off = 0.5, defW = 1.4 },
  airraid = { name = "Air Raid", pref = { flyer = 0.6 } },
  stampede = { name = "Stampede", pref = { brute = 0.6 } },
  flood = { name = "Flood", pref = { swarm = 0.6, runner = 0.3 } },
}
Bot.TACTIC_ORDER = { "balanced", "rusher", "banker", "turtle", "airraid", "stampede", "flood" }

-- The Tactic of a match at difficulty diff, from rnd in [0, 1). Hard never plays Turtle.
function Bot.DrawTactic(diff, rnd)
  local skip, pool = Bot.DIFFS[diff].skip or {}, {}
  for _, key in ipairs(Bot.TACTIC_ORDER) do
    if not skip[key] then pool[#pool + 1] = key end
  end
  return pool[floor(rnd * #pool) + 1]
end

-- Small helpers ------------------------------------------------------------------------

local function fill(kind, n)
  local q = {}
  for i = 1, n do q[i] = kind end
  return q
end

local function copyTowers(towers)
  local out = {}
  for spot, t in pairs(towers) do out[spot] = { type = t.type, level = t.level } end
  return out
end

local function shuffle(list, random)
  for i = #list, 2, -1 do
    local j = floor(random() * i) + 1
    list[i], list[j] = list[j], list[i]
  end
end

-- One Wave of queue against towers, in the game's own steps. The same Lane and queue are asked for again
-- and again while a Pick is planned, so every Wave is run once and kept.
local function simulate(ctx, towers, queue)
  local key = {}
  for spot = 1, #N.SPOTS do
    local t = towers[spot]
    key[spot] = t and MARK[t.type] .. t.level or "-"
  end
  local n = #key
  for i, kind in ipairs(queue) do key[n + i] = MARK[kind] end
  key = concat(key)
  local known = ctx.waves[key]
  if known then return known end

  local lane = Gauntlet.Lane(towers, queue, ctx.round)
  local pause, chunk = ctx.pause, Bot.CHUNK
  while not lane.done and lane.steps < Gauntlet.MAX_STEPS do
    Gauntlet.Step(lane)
    if pause and lane.steps % chunk == 0 then pause() end
  end
  ctx.steps, ctx.runs = ctx.steps + lane.steps, ctx.runs + 1
  known = { leak = lane.leak, reach = lane.reach }
  ctx.waves[key] = known
  return known
end

-- A mixed send for up to budget gold and cap Creeps: some kinds left out, the rest drawn by weight, each
-- kind in one block.
local function randomQueue(budget, random, cap)
  local w, total, any = {}, 0, false
  for i = 1, #KINDS do
    w[i] = random() < 0.5 and 0 or 0.2 + random()
    any = any or w[i] > 0
  end
  if not any then w[floor(random() * #KINDS) + 1] = 1 end
  for i = 1, #KINDS do total = total + w[i] end
  local counts, n, tries = {}, 0, 0
  while tries < 40 and n < cap do
    tries = tries + 1
    local r, kind = random() * total, KINDS[1]
    for i = 1, #KINDS do
      r = r - w[i]
      if r <= 0 then kind = KINDS[i] break end
    end
    if CREEPS[kind].cost <= budget then
      budget, counts[kind], n = budget - CREEPS[kind].cost, (counts[kind] or 0) + 1, n + 1
    end
  end
  local order, q = { 1, 2, 3, 4 }, {}
  shuffle(order, random)
  for _, i in ipairs(order) do
    for _ = 1, counts[KINDS[i]] or 0 do q[#q + 1] = KINDS[i] end
  end
  return q
end

-- Defence ------------------------------------------------------------------------------

-- The Waves the bot expects from opp: a full one of each Creep, last Round's, one mixed.
local function threatWaves(ctx, opp)
  local cap, budget, out = Gauntlet.SendLimit(ctx.round), floor(opp.gold * 0.9), {}
  for _, kind in ipairs(KINDS) do
    local n = floor(budget / CREEPS[kind].cost)
    if n > cap then n = cap end
    if n > 0 then out[#out + 1] = fill(kind, n) end
  end
  if opp.sent and #opp.sent > 0 then out[#out + 1] = opp.sent end
  out[#out + 1] = randomQueue(budget, ctx.random, cap)
  return out
end

-- What towers lose against threats: between the average and the worst Wave. v also counts how far the
-- Creeps shot came, so a step that almost helps still shows.
local function defenceCost(ctx, towers, threats)
  local sv, wv, sl, wl = 0, 0, 0, 0
  for _, q in ipairs(threats) do
    local wave = simulate(ctx, towers, q)
    local v = wave.leak + 0.15 * wave.reach
    sv, sl = sv + v, sl + wave.leak
    if v > wv then wv = v end
    if wave.leak > wl then wl = wave.leak end
  end
  local n = #threats > 0 and #threats or 1
  return { v = (sv / n + wv) / 2, leak = (sl / n + wl) / 2, worst = wl }
end

-- Up to maxSteps Tower steps for me against threats, each the one that helps most per gold. Written into
-- def as it goes (so that a bot stopped early has what was found so far):
--   def.base, def.baseWorst: the loss as the Lane stands. def.steps[i] = { act, spent (gold up to and with
--   this step), leak, worst (the loss after it) }
local function greedyDefence(ctx, me, threats, maxSteps, def)
  local towers, random = copyTowers(me.towers), ctx.random
  local cur, spent = defenceCost(ctx, towers, threats), 0
  def.base, def.baseWorst, def.steps = cur.leak, cur.worst, {}
  for _ = 1, maxSteps or 8 do
    if cur.leak <= 0.2 then break end
    local left, empty, cands = me.gold - spent, {}, {}
    for spot = 1, #N.SPOTS do
      local t = towers[spot]
      if not t then
        empty[#empty + 1] = spot
      elseif t.level < TOP and Gauntlet.UpCost(t) <= left then
        cands[#cands + 1] = { spot = spot, up = true, cost = Gauntlet.UpCost(t) }
      end
    end
    shuffle(empty, random)
    for _, type in ipairs(TYPES) do
      if type ~= me.ban and TOWERS[type].cost <= left then
        for i = 1, #empty < 4 and #empty or 4 do
          cands[#cands + 1] = { spot = empty[i], build = type, cost = TOWERS[type].cost }
        end
      end
    end
    local best, bestGain, bestCost = nil, 0, nil
    for _, c in ipairs(cands) do
      if c.up then towers[c.spot].level = towers[c.spot].level + 1 else towers[c.spot] = { type = c.build, level = 1 } end
      local dc = defenceCost(ctx, towers, threats)
      if c.up then towers[c.spot].level = towers[c.spot].level - 1 else towers[c.spot] = nil end
      local gain = (cur.v - dc.v) / c.cost
      if gain > bestGain then best, bestGain, bestCost = c, gain, dc end
    end
    if not best then break end
    if best.up then towers[best.spot].level = towers[best.spot].level + 1 else towers[best.spot] = { type = best.build, level = 1 } end
    spent, cur = spent + best.cost, bestCost
    def.steps[#def.steps + 1] = {
      act = best.up and { spot = best.spot, up = true } or { spot = best.spot, build = best.build },
      spent = spent, leak = cur.leak, worst = cur.worst,
    }
  end
  return def
end

-- What only Hard does ------------------------------------------------------------------

-- Sends with a shape, for all, most and a third of gold: a Wave of one Creep, or one kind in front and
-- another behind.
local function structuredSends(gold, cap)
  local out = {}
  for _, f in ipairs({ 1, 0.6, 0.35 }) do
    local b = floor(gold * f)
    for _, kind in ipairs(KINDS) do
      local n = floor(b / CREEPS[kind].cost)
      if n > cap then n = cap end
      if n > 0 then out[#out + 1] = fill(kind, n) end
    end
    for _, a in ipairs(KINDS) do
      for _, c in ipairs(KINDS) do
        if a ~= c then
          local na = floor(b / 2 / CREEPS[a].cost)
          if na > floor(cap / 2) then na = floor(cap / 2) end
          local nc = floor((b - na * CREEPS[a].cost) / CREEPS[c].cost)
          if nc > cap - na then nc = cap - na end
          if na > 0 and nc > 0 then
            local q = fill(a, na)
            for _ = 1, nc do q[#q + 1] = c end
            out[#out + 1] = q
          end
        end
      end
    end
  end
  return out
end

-- The k sends of from that would hurt target most as its Lane stands now.
local function topSends(ctx, from, target, k)
  local scored = {}
  for i, q in ipairs(structuredSends(floor(from.gold * 0.9), Gauntlet.SendLimit(ctx.round))) do
    local leak = simulate(ctx, target.towers, q).leak
    if leak > 0 then scored[#scored + 1] = { q = q, leak = leak, i = i } end
  end
  table.sort(scored, function(a, b)
    if a.leak ~= b.leak then return a.leak > b.leak end
    return a.i < b.i
  end)
  local out = {}
  for i = 1, #scored < k and #scored or k do out[i] = scored[i].q end
  return out
end

-- opp's Lane as it will probably look after this Round's building: it plans like a bot, with half its gold.
local function predictDefence(ctx, opp, me)
  local towers = copyTowers(opp.towers)
  local def = greedyDefence(ctx, opp, threatWaves(ctx, me), 8, {})
  local budget = opp.gold * 0.5
  for _, st in ipairs(def.steps) do
    if st.spent > budget then break end
    if st.act.up then towers[st.act.spot].level = towers[st.act.spot].level + 1 else towers[st.act.spot] = { type = st.act.build, level = 1 } end
  end
  return towers
end

-- The Pick ------------------------------------------------------------------------------

-- Of the defence steps and sends found so far, the pair that scores best; a plan of Gauntlet.Encode.
local function choose(job)
  local cfg, me, opp, random = job.cfg, job.me, job.opp, job.ctx.random
  local def, sends = job.def, job.sends
  local steps = def.steps or {}
  if job.forgot then steps = {} end
  if #sends == 0 then sends = { { q = {}, cost = 0, income = 0, liking = 0, raw = 0 } } end
  local off, inc, defW, noise = cfg.off or 1, cfg.inc or 1, cfg.defW or 1, cfg.noise or 0
  local last = job.ctx.round < Bot.PLAN_ROUNDS and Bot.PLAN_ROUNDS or N.ROUNDS
  local left, hit = last - job.ctx.round, cfg.predict and 0.85 or 0.7
  local best, bestScore = nil, -1e9
  for i = 0, #steps do
    local st = steps[i]
    local spent, worst, myLoss = st and st.spent or 0, st and st.worst or def.baseWorst or 0, st and st.leak or def.base or 0
    for _, sd in ipairs(sends) do
      local goldLeft = me.gold - spent - sd.cost
      if goldLeft >= 0 then
        local score = (sd.raw * hit * off - myLoss) * 15 + sd.income * left * 0.7 * inc
          + (left > 0 and goldLeft * 0.85 + spent * 0.75 * defW or 0) + sd.liking
        if me.lives - (cfg.guard and worst or myLoss) <= 0 then score = score - 1000 end
        if opp.lives - sd.raw <= 0 then score = score + 300 end
        if noise > 0 then score = score + (random() - 0.5) * 2 * noise end
        if score > bestScore then best, bestScore = { n = i, q = sd.q }, score end
      end
    end
  end
  local plan = { acts = {}, queue = {} }
  for i = 1, best.n do plan.acts[i] = steps[i].act end
  for i, kind in ipairs(best.q) do plan.queue[i] = kind end
  return plan
end

-- The whole planning of one Pick; job.plan when it is through.
local function think(job)
  local ctx, cfg, me, opp = job.ctx, job.cfg, job.me, job.opp
  local random, cap = ctx.random, Gauntlet.SendLimit(ctx.round)

  local threats = threatWaves(ctx, opp)
  if cfg.blind then -- only the last two: last Round's send, if there was one, and the mixed Wave
    local last = {}
    for i = #threats > 1 and #threats - 1 or 1, #threats do last[#last + 1] = threats[i] end
    threats = last
  end
  if cfg.counter then
    for _, q in ipairs(topSends(ctx, opp, me, 3)) do threats[#threats + 1] = q end
  end
  local aim = cfg.predict and predictDefence(ctx, opp, me) or opp.towers
  greedyDefence(ctx, me, threats, cfg.maxSteps, job.def)
  if cfg.lazy and random() < cfg.lazy then job.forgot = true end -- an easy bot sometimes forgets to build

  local pref, sends = cfg.pref or {}, job.sends
  local function add(q)
    local cost, income, liking = 0, 0, 0
    for _, kind in ipairs(q) do
      local c = CREEPS[kind]
      cost, income, liking = cost + c.cost, income + c.income, liking + (pref[kind] or 0) * c.cost
    end
    sends[#sends + 1] = { q = q, cost = cost, income = income, liking = liking, raw = #q > 0 and simulate(ctx, aim, q).leak or 0 }
  end
  add({})
  for _, kind in ipairs(KINDS) do
    local n = floor(me.gold / CREEPS[kind].cost)
    if n > cap then n = cap end
    if n > 0 then add(fill(kind, n)) end
    if n > 2 then add(fill(kind, ceil(n / 2))) end
  end
  if cfg.struct then
    for _, q in ipairs(structuredSends(me.gold, cap)) do add(q) end
  end
  for _ = 1, cfg.sends or 16 do add(randomQueue(floor(me.gold * (0.2 + 0.8 * random())), random, cap)) end

  job.plan = choose(job)
end

-- A view of a player for the planner: what it reads, and never the state itself.
local function view(p, ban)
  return { gold = p.gold, lives = p.lives, towers = p.towers, sent = p.sent, ban = ban }
end

-- keep: what the bot remembers through a match, a table of whoever plays it (Core/Practice.lua): .difficulty
-- (Bot.USUAL when none is set), .tactic (drawn in the first Round it plans, unless set) and, for tests, .ban
-- (a Tower it may not build).
local function newJob(st, seat, random, keep, pause)
  keep = keep or {}
  keep.difficulty = Bot.DIFFS[keep.difficulty] and keep.difficulty or Bot.USUAL
  if not Bot.TACTICS[keep.tactic] then keep.tactic = Bot.DrawTactic(keep.difficulty, random()) end
  local cfg = {}
  for k, v in pairs(Bot.DIFFS[keep.difficulty]) do cfg[k] = v end
  for k, v in pairs(Bot.TACTICS[keep.tactic]) do cfg[k] = v end
  return {
    cfg = cfg, me = view(st.p[seat], keep.ban), opp = view(st.p[3 - seat]), def = {}, sends = {},
    ctx = { round = st.round, random = random, pause = pause, waves = {}, steps = 0, runs = 0 },
  }
end

-- seat's Pick in st at once (tests, the balance run): its text, and { steps, runs }: how many steps of a
-- Wave and how many Waves it took.
function Bot.Pick(st, seat, random, keep)
  local job = newJob(st, seat, random, keep)
  think(job)
  return Gauntlet.Encode(job.plan), { steps = job.ctx.steps, runs = job.ctx.runs }
end

-- The bot of Core/Games.lua: :Step() plans a little further, :Done(), :Choice() is the Pick. Asked before it
-- is through, it picks from what it has found so far.
function Gauntlet.NewBot(st, seat, random, keep)
  local job = newJob(st, seat, random or math.random, keep, coroutine.yield)
  local run = coroutine.create(think)
  local bot = { job = job }
  function bot.Done() return coroutine.status(run) == "dead" end
  function bot.Step()
    if coroutine.status(run) == "dead" then return end
    local ok, err = coroutine.resume(run, job)
    if not ok then error(err, 0) end
  end
  function bot.Choice()
    return Gauntlet.Encode(job.plan or choose(job))
  end
  return bot
end

-- The bot remembers its difficulty and Tactic through a match (Core/Practice.lua hands NewBot its table).
Gauntlet.BOT_KEEPS = true
-- Seconds the Dummy may plan before it has to pick from what it has. A Pick is some hundred Waves (Hard:
-- about half a million steps), more than the ten seconds the other games get; a Round is planned for 45 s
-- or more anyway. A first value, to be tried in game.
Gauntlet.THINK_MAX = 40
