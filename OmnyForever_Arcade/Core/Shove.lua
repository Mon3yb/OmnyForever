-- Arcade: Shove Off. Both players flick all their pieces at once, hidden, on a
-- round arena over lava; the last team standing wins the arena, two arenas win
-- the Duel. Rule of thumb for the tools: none takes a piece's move away from
-- its owner, none rolls dice, both hands are open. Pure.
--
-- State: { round (turn of the Duel), turn (turn in this arena), wins = { n, n },
--   R (radius), pieces[1..8] = { team (seat), kind, x, y, alive }, tools[seat] =
--   { tool, ... }, kegs = { { x, y }, ... }, kodo = { axis, at, dir }, seed, winner }
-- Plan (a Pick decoded): { aims = { [id] = { x, y } }, tool = { kind, target or x, y } }
local _, ns = ...

local Sim = ns.Sim
local floor, sqrt, min = math.floor, math.sqrt, math.min

local Shove = { WINS = 2 }
ns.Shove = Shove

local DT, DEC, REST = 1 / 60, 160, 0.85
local KODO_R, KODO_V, KEG_R, TOP_SPEED = 28, 400, 12, 750
local BLAST = 430
local MAX_STEPS, KODO_START = 1200, 30
Shove.START_R, Shove.BLAST_R, Shove.KODO_R = 200, 110, KODO_R

Shove.KIND = { -- mass, radius, how far a full drag slides
  T = { name = "Tauren", m = 3, r = 25, reach = 150 },
  D = { name = "Dwarf", m = 2, r = 19, reach = 200 },
  G = { name = "Gnome", m = 1, r = 14, reach = 290 },
}
Shove.TOOLS = {
  boots = { name = "Rocket Boots", side = "own", tip = "One of yours slides twice as far as you drag it. The circle shows where it would stop." },
  shield = { name = "Divine Shield", side = "own", tip = "One of yours cannot be moved this turn, by anything. It cannot move either." },
  sheep = { name = "Explosive Sheep", side = "own", tip = "One of yours explodes at its first touch. The ring shows the blast. It does not care about teams." },
  charge = { name = "Charge", side = "own", tip = "One of yours stops dead at its first hit and passes on all its momentum. Safe near the edge." },
  poly = { name = "Polymorph", side = "enemy", tip = "An enemy piece is as light as a gnome this turn. It still moves as its owner planned." },
  keg = { name = "Powder Keg", side = "spot", tip = "Put a keg on a free spot. It stays there until something touches it. Kegs set off other kegs." },
}
Shove.TOOL_ORDER = { "boots", "shield", "sheep", "charge", "poly", "keg" }
local START = { { "T", -88, 0 }, { "D", -112, -66 }, { "D", -112, 66 }, { "G", -150, 0 } }

local function lane(o)
  local axis = Sim.Next(o) < 0.5 and "x" or "y"
  local at = Sim.Int(o, 200) - 100
  return { axis = axis, at = at, dir = Sim.Next(o) < 0.5 and 1 or -1 }
end
local function card(o) return Shove.TOOL_ORDER[Sim.Int(o, #Shove.TOOL_ORDER) + 1] end

-- need: the arenas that win the match, nil: Shove.WINS.
local function arena(o, round, wins, need)
  local st = { round = round, turn = 1, wins = { wins[1], wins[2] }, need = need, R = Shove.START_R, pieces = {}, kegs = {} }
  for team = 1, 2 do
    for _, s in ipairs(START) do
      st.pieces[#st.pieces + 1] = { team = team, kind = s[1], x = team == 1 and s[2] or -s[2], y = s[3], alive = true }
    end
  end
  local a, b = card(o), card(o)
  while b == a do b = card(o) end
  st.tools = { { a, b }, { a, b } }
  st.kodo = lane(o)
  st.seed = o.s
  return st
end

-- set: the options chosen before the game (Setup.lua).
function Shove.Start(a, b, set) return arena({ s = Sim.Seed(a, b) }, 1, { 0, 0 }, set and set.wins) end

function Shove.Need(st) return st.need or Shove.WINS end

-- The radius after this turn.
function Shove.NextR(st) return st.turn >= 2 and floor(st.R * 0.88) or st.R end

-- "now" (the kodo runs this turn), "next" or nil.
function Shove.KodoWhen(st) return st.turn % 3 == 0 and "now" or st.turn % 3 == 2 and "next" or nil end

-- Whether a keg can stand at x, y.
function Shove.Free(st, x, y)
  if x * x + y * y >= (st.R - 14) * (st.R - 14) then return false end
  for _, p in ipairs(st.pieces) do
    local far = Shove.KIND[p.kind].r + 26
    if p.alive and (p.x - x) * (p.x - x) + (p.y - y) * (p.y - y) <= far * far then return false end
  end
  for _, k in ipairs(st.kegs) do
    if (k.x - x) * (k.x - x) + (k.y - y) * (k.y - y) <= 900 then return false end
  end
  return true
end

local function has(list, v)
  for i, x in ipairs(list) do if x == v then return i end end
end

-- Picks ----------------------------------------------------------------------------------

function Shove.Encode(plan)
  local aims = {}
  for id = 1, 8 do
    local a = plan.aims[id]
    if a then aims[#aims + 1] = string.format("%d:%d,%d", id, a[1], a[2]) end
  end
  local t, tool = plan.tool, ""
  if t then tool = t.kind == "keg" and string.format("keg,%d,%d", t.x, t.y) or string.format("%s,%d", t.kind, t.target) end
  return table.concat(aims, ";") .. "/" .. tool
end

-- The plan in a Pick's text, nil when it is malformed.
function Shove.Decode(text)
  local aimText, toolText = tostring(text):match("^([^/]*)/([^/]*)$")
  if not aimText then return nil end
  local plan = { aims = {} }
  for _, part in ipairs(Sim.Split(aimText, ";")) do
    local id, x, y = part:match("^([1-8]):([^,]+),([^,]+)$")
    id, x, y = tonumber(id), Sim.Whole(x, 400), Sim.Whole(y, 400)
    if not id or not x or not y or plan.aims[id] then return nil end
    plan.aims[id] = { x, y }
  end
  if toolText ~= "" then
    local f = Sim.Split(toolText, ",")
    if f[1] == "keg" then
      local x, y = Sim.Whole(f[2], 400), Sim.Whole(f[3], 400)
      if not x or not y or #f ~= 3 then return nil end
      plan.tool = { kind = "keg", x = x, y = y }
    else
      local target = Sim.Whole(f[2], 8)
      if not Shove.TOOLS[f[1]] or not target or target < 1 or #f ~= 2 then return nil end
      plan.tool = { kind = f[1], target = target }
    end
  end
  return plan
end

-- Whether seat may make this Pick now: true, or false and why.
function Shove.CanPlay(st, seat, text)
  local plan = Shove.Decode(text)
  if not plan then return false, "malformed" end
  for id, a in pairs(plan.aims) do
    local p = st.pieces[id]
    if p.team ~= seat or not p.alive then return false, "not your piece" end
    local reach = Shove.KIND[p.kind].reach + 1
    if a[1] * a[1] + a[2] * a[2] > reach * reach then return false, "too far" end
  end
  local t = plan.tool
  if t then
    if not has(st.tools[seat], t.kind) then return false, "no such tool" end
    local side = Shove.TOOLS[t.kind].side
    if side == "spot" then
      if not Shove.Free(st, t.x, t.y) then return false, "not free" end
    else
      local p = st.pieces[t.target]
      if not p.alive or (p.team == seat) ~= (side == "own") then return false, "wrong target" end
    end
  end
  return true
end

function Shove.Auto() return "/" end -- no plan in time: nobody moves

-- The turn -------------------------------------------------------------------------------

local FX = { boots = 2, shield = 3, sheep = 4, charge = 5, poly = 6 }
Shove.FX = { [2] = "boots", [3] = "shield", [4] = "sheep", [5] = "charge", [6] = "poly" } -- a frame's piece codes (0 gone, 1 plain)

-- Plays one turn with the plans of both seats. record: keep frames and events
-- (a bot's trials do without). Returns the next state and what happened:
-- { frames, events, arenaWinner (seat, 0 = nobody), photo (both fell in the same turn) }.
function Shove.Simulate(st, plans, record)
  local o = { s = st.seed }
  local events, frames = {}, {}
  local s = 1
  local function event(k, e)
    if not record then return end
    e = e or {}
    e.k, e.s = k, s
    events[#events + 1] = e
  end

  local P, n = {}, #st.pieces
  for i, p in ipairs(st.pieces) do
    local kind = Shove.KIND[p.kind]
    P[i] = { id = i, team = p.team, kind = p.kind, x = p.x, y = p.y, alive = p.alive, vx = 0, vy = 0, r = kind.r,
      im = 1 / kind.m, reach = kind.reach, ax = 0, ay = 0 }
    local a = p.alive and plans[p.team].aims[i]
    if a then P[i].ax, P[i].ay = a[1], a[2] end
  end
  local kegs = {}
  for i, k in ipairs(st.kegs) do kegs[i] = { x = k.x, y = k.y } end

  -- Tools: own ones first, then what the enemy does to a piece.
  local used = { plans[1].tool, plans[2].tool }
  for seat = 1, 2 do
    local u = used[seat]
    if u and u.kind == "keg" then
      kegs[#kegs + 1] = { x = u.x, y = u.y }
    elseif u and Shove.TOOLS[u.kind].side == "own" then
      local p = P[u.target]
      p.fx = u.kind
      if u.kind == "shield" then p.im, p.ax, p.ay = 0, 0, 0 end
      if u.kind == "boots" then p.reach, p.ax, p.ay = p.reach * 2, p.ax * 2, p.ay * 2 end
    end
  end
  for seat = 1, 2 do
    local u = used[seat]
    if u and u.kind == "poly" then
      local p = P[u.target]
      if p.fx == "shield" then event("immune", { p = p.id, x = p.x, y = p.y }) else p.im, p.poly = 1, true end
    end
  end
  for i = 1, n do
    local p = P[i]
    local d = sqrt(p.ax * p.ax + p.ay * p.ay)
    if p.alive and d >= 1 then
      local v = sqrt(2 * DEC * min(d, p.reach))
      p.vx, p.vy = p.ax / d * v, p.ay / d * v
    end
  end

  local kodo
  if st.turn % 3 == 0 then
    kodo = { axis = st.kodo.axis, at = st.kodo.at, pos = -330 * st.kodo.dir, v = KODO_V * st.kodo.dir }
  end
  local function kodoAt()
    if kodo.axis == "x" then return kodo.pos, kodo.at end
    return kodo.at, kodo.pos
  end

  -- An explosion at x, y; src: the piece that blew up (nil: a keg).
  local function blast(x, y, src)
    event("boom", { x = x, y = y })
    for i = 1, n do
      local q = P[i]
      if q.alive and q ~= src and q.im > 0 then
        local dx, dy = q.x - x, q.y - y
        local d = sqrt(dx * dx + dy * dy)
        if d < Shove.BLAST_R then
          if d == 0 then dx, d = 1, 1 end
          local f = BLAST * (1 - d / Shove.BLAST_R) * q.im
          q.vx, q.vy = q.vx + dx / d * f, q.vy + dy / d * f
          q.hit = src and src.id or "keg"
        end
      end
    end
    for _, k in ipairs(kegs) do
      if not k.gone and not k.fuse and (k.x - x) * (k.x - x) + (k.y - y) * (k.y - y) < Shove.BLAST_R * Shove.BLAST_R then
        k.fuse = s + 9
      end
    end
  end
  local function explode(p, nx, ny)
    p.fx = nil
    blast(p.x, p.y, p)
    p.vx, p.vy = -nx * 260 * p.im, -ny * 260 * p.im
  end

  local function collide(a, b)
    local dx, dy = b.x - a.x, b.y - a.y
    local dd, rr = dx * dx + dy * dy, a.r + b.r
    if dd >= rr * rr then return end
    local im = a.im + b.im
    if im == 0 then return end
    local d = sqrt(dd)
    if d == 0 then dx, d = 1, 1 end
    local nx, ny = dx / d, dy / d
    local pen = (rr - d) / im
    a.x, a.y = a.x - nx * pen * a.im, a.y - ny * pen * a.im
    b.x, b.y = b.x + nx * pen * b.im, b.y + ny * pen * b.im
    local vn = (b.vx - a.vx) * nx + (b.vy - a.vy) * ny
    if vn >= 0 then return end
    if vn < -25 then event("bonk", { v = -vn, x = a.x + nx * a.r, y = a.y + ny * a.r }) end
    a.hit, b.hit = b.id, a.id
    local c, t
    if a.fx == "charge" and b.im > 0 then c, t = a, b elseif b.fx == "charge" and a.im > 0 then c, t = b, a end
    if c then
      local m = t.im / c.im
      t.vx, t.vy = t.vx + c.vx * m, t.vy + c.vy * m
      c.vx, c.vy, c.fx = 0, 0, nil
      event("charge", { x = c.x, y = c.y })
    else
      local j = -(1 + REST) * vn / im
      a.vx, a.vy = a.vx - nx * j * a.im, a.vy - ny * j * a.im
      b.vx, b.vy = b.vx + nx * j * b.im, b.vy + ny * j * b.im
    end
    if a.fx == "sheep" then explode(a, nx, ny) end
    if b.fx == "sheep" then explode(b, -nx, -ny) end
  end

  local function trample(a)
    local kx, ky = kodoAt()
    local dx, dy, rr = a.x - kx, a.y - ky, a.r + KODO_R
    local dd = dx * dx + dy * dy
    if dd >= rr * rr then return end
    if a.im == 0 then
      if not kodo.turned then
        kodo.v, kodo.turned = -kodo.v, true
        event("kodoback", { x = a.x, y = a.y })
      end
      return
    end
    local d = sqrt(dd)
    if d == 0 then dx, d = 1, 1 end
    local nx, ny = dx / d, dy / d
    local vn = (a.vx - (kodo.axis == "x" and kodo.v or 0)) * nx + (a.vy - (kodo.axis == "x" and 0 or kodo.v)) * ny
    a.x, a.y = a.x + nx * (rr - d), a.y + ny * (rr - d)
    if vn < 0 then
      a.vx, a.vy, a.hit = a.vx - 1.5 * vn * nx, a.vy - 1.5 * vn * ny, "kodo"
      event("bonk", { v = 400, x = a.x, y = a.y })
      if a.fx == "sheep" then explode(a, -nx, -ny) end
    end
  end

  local kegView = {}
  for _, k in ipairs(kegs) do kegView[#kegView + 1] = { k.x, k.y } end
  local R2 = st.R * st.R
  while s <= MAX_STEPS do
    local moving, kodoRuns = false, kodo and not kodo.gone and s > KODO_START
    for i = 1, n do
      local p = P[i]
      if p.alive then
        local v = sqrt(p.vx * p.vx + p.vy * p.vy)
        if v <= DEC * DT then
          p.vx, p.vy = 0, 0
        else
          local f = (v > TOP_SPEED and TOP_SPEED or v - DEC * DT) / v
          p.vx, p.vy = p.vx * f, p.vy * f
          moving = true
        end
        p.x, p.y = p.x + p.vx * DT, p.y + p.vy * DT
      end
    end
    if kodoRuns then
      kodo.pos = kodo.pos + kodo.v * DT
      if kodo.pos > 335 or kodo.pos < -335 then kodo.gone, kodoRuns = true, false end
    end
    local kegGone = false
    for _, k in ipairs(kegs) do
      if not k.gone then
        local hit = k.fuse and s >= k.fuse
        for i = 1, n do
          local p = P[i]
          local rr = p.r + KEG_R
          if p.alive and (p.x - k.x) * (p.x - k.x) + (p.y - k.y) * (p.y - k.y) < rr * rr then hit = true end
        end
        if kodoRuns then
          local kx, ky = kodoAt()
          if (kx - k.x) * (kx - k.x) + (ky - k.y) * (ky - k.y) < 1600 then hit = true end
        end
        if hit then
          k.gone, kegGone, moving = true, true, true
          blast(k.x, k.y, nil)
        elseif k.fuse then
          moving = true
        end
      end
    end
    for i = 1, n do
      local a = P[i]
      if a.alive then
        for j = i + 1, n do
          if P[j].alive then collide(a, P[j]) end
        end
        if kodoRuns then trample(a) end
      end
    end
    for i = 1, n do
      local p = P[i]
      if p.alive and p.x * p.x + p.y * p.y > R2 then
        p.alive, p.fell = false, s
        event("fall", { p = i, by = p.hit, x = p.x, y = p.y })
      end
    end
    if record then
      if kegGone then
        kegView = {}
        for _, k in ipairs(kegs) do
          if not k.gone then kegView[#kegView + 1] = { k.x, k.y } end
        end
      end
      local f = { kegs = kegView }
      for i = 1, n do
        local p = P[i]
        f[#f + 1] = p.x
        f[#f + 1] = p.y
        f[#f + 1] = not p.alive and 0 or p.poly and FX.poly or FX[p.fx] or 1
        if p.alive then
          local v, d = p.vx * p.vx + p.vy * p.vy, st.R - sqrt(p.x * p.x + p.y * p.y)
          if d < 13 and v > 9 and v < 6400 and p.x * p.vx + p.y * p.vy > 0 then f.slow = true end
        end
      end
      if kodoRuns then
        f.kx, f.ky = kodoAt()
        f.kdir = kodo.axis == "y" and 1 or kodo.v > 0 and 1 or -1
      end
      frames[#frames + 1] = f
    end
    if not moving and not (kodo and not kodo.gone) then break end
    s = s + 1
  end

  -- The edge breaks off.
  s = s + 1
  local nextR = Shove.NextR(st)
  for i = 1, n do
    local p = P[i]
    if p.alive and p.x * p.x + p.y * p.y > nextR * nextR then
      p.alive, p.fell = false, s
      event("fall", { p = i, crumble = true, x = p.x, y = p.y })
    end
  end

  local next = { round = st.round + 1, turn = st.turn + 1, wins = { st.wins[1], st.wins[2] }, need = st.need, R = nextR, pieces = {}, kegs = {},
    tools = { {}, {} }, kodo = st.kodo }
  local left, last = { 0, 0 }, { -1, -1 }
  for i = 1, n do
    local p = P[i]
    next.pieces[i] = { team = p.team, kind = p.kind, x = Sim.Round(p.x), y = Sim.Round(p.y), alive = p.alive }
    if p.alive then left[p.team] = left[p.team] + 1 end
    if p.fell and p.fell > last[p.team] then last[p.team] = p.fell end
  end
  for _, k in ipairs(kegs) do
    if not k.gone and k.x * k.x + k.y * k.y < nextR * nextR then next.kegs[#next.kegs + 1] = { x = k.x, y = k.y } end
  end
  for seat = 1, 2 do
    local gone = used[seat] and has(st.tools[seat], used[seat].kind)
    for i, t in ipairs(st.tools[seat]) do
      if i ~= gone then table.insert(next.tools[seat], t) end
    end
  end
  for i = 1, n do
    local p = P[i]
    if p.fell and #next.tools[p.team] < 4 then table.insert(next.tools[p.team], card(o)) end
  end
  if kodo then next.kodo = lane(o) end
  next.seed = o.s

  local arenaWinner
  if left[1] == 0 or left[2] == 0 then
    arenaWinner = left[1] > 0 and 1 or left[2] > 0 and 2 or last[1] > last[2] and 1 or last[2] > last[1] and 2 or 0
  end
  return next, { frames = frames, events = events, arenaWinner = arenaWinner, photo = left[1] == 0 and left[2] == 0 }
end

-- Resolves a turn of the Duel. The state after a won arena is a fresh one;
-- last.after is the old arena as the turn left it.
function Shove.Resolve(st, picks)
  local next, last = Shove.Simulate(st, { Shove.Decode(picks[1]), Shove.Decode(picks[2]) }, true)
  last.lead, last.tail, last.after = 0.6, last.arenaWinner and 2.2 or 0.9, next
  local w = last.arenaWinner
  if w then
    if w > 0 then next.wins[w] = next.wins[w] + 1 end
    if w > 0 and next.wins[w] >= Shove.Need(st) then
      next.winner = w
    else
      next = arena({ s = next.seed }, next.round, next.wins, next.need)
    end
  end
  return next, last
end

function Shove.Serialize(st)
  local out = { st.round, st.turn, st.R, st.wins[1], st.wins[2], st.seed, st.kodo.axis, st.kodo.at, st.kodo.dir }
  for _, p in ipairs(st.pieces) do
    out[#out + 1] = string.format("%s%d,%d", p.alive and "a" or "x", p.x * 1024, p.y * 1024)
  end
  for _, k in ipairs(st.kegs) do out[#out + 1] = string.format("k%d,%d", k.x, k.y) end
  for seat = 1, 2 do out[#out + 1] = table.concat(st.tools[seat], ",") end
  return table.concat(out, ";")
end

-- The bot -----------------------------------------------------------------------------------

local function randomPlan(st, seat, random, withTool)
  local mine, theirs = {}, {}
  for i, p in ipairs(st.pieces) do
    if p.alive then table.insert(p.team == seat and mine or theirs, i) end
  end
  local plan = { aims = {} }
  for _, id in ipairs(mine) do
    local p, z, x, y = st.pieces[id], random(), nil, nil
    if z < 0.55 then
      local q, f = st.pieces[theirs[floor(random() * #theirs) + 1]], 1 + random() * 0.9
      x, y = (q.x - p.x) * f + (random() - 0.5) * 24, (q.y - p.y) * f + (random() - 0.5) * 24
    elseif z < 0.8 then
      x, y = -p.x * random() + (random() - 0.5) * 60, -p.y * random() + (random() - 0.5) * 60
    elseif z < 0.9 then
      x, y = (random() - 0.5) * 200, (random() - 0.5) * 200
    end
    if x then plan.aims[id] = { Sim.Cut(x, y, Shove.KIND[p.kind].reach) } end
  end
  local hand = st.tools[seat]
  if withTool and #hand > 0 and random() < 0.5 then
    local kind = hand[floor(random() * #hand) + 1]
    local list = Shove.TOOLS[kind].side == "own" and mine or theirs
    local id = list[floor(random() * #list) + 1]
    if kind == "keg" then
      local x = floor(st.pieces[id].x + (random() - 0.5) * 160)
      local y = floor(st.pieces[id].y + (random() - 0.5) * 160)
      if Shove.Free(st, x, y) then plan.tool = { kind = kind, x = x, y = y } end
    else
      plan.tool = { kind = kind, target = id }
    end
  end
  return plan
end

-- Tries random plans in the real simulation against three guesses of what the
-- enemy does (it never sees the enemy's Pick).
function Shove.NewBot(st, seat, random, tries)
  local guesses = {}
  for i = 1, 3 do guesses[i] = randomPlan(st, 3 - seat, random) end
  local search = Sim.Search(tries or 45, function() return randomPlan(st, seat, random, true) end, function(plan)
    local v = plan.tool and -18 or 0
    for _, g in ipairs(guesses) do
      local next = Shove.Simulate(st, seat == 1 and { plan, g } or { g, plan })
      for _, p in ipairs(next.pieces) do
        if p.alive then
          v = v + (p.team == seat and 1 or -1) * (100 - 25 * sqrt(p.x * p.x + p.y * p.y) / next.R)
        end
      end
    end
    return v
  end)
  function search.Choice(self) return Shove.Encode(self.best or { aims = {} }) end
  return search
end
