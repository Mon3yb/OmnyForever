-- Arcade: Tauren Air Hockey. Each turn both flick one of their three Tauren at
-- once, hidden; the puck is a chicken that afterwards runs away from the
-- nearest Tauren, into a goal if need be. Three goals win. Pure.
--
-- State: { round, score = { n, n }, p[1..6] = { x, y } (1-3 seat 1, left; 4-6 seat 2),
--   c = { x, y } (the chicken), winner }
-- Flick (a Pick decoded): { p (1..6), x, y } or false (nobody flicked).
local _, ns = ...

local Sim = ns.Sim
local floor, sqrt, min, abs = math.floor, math.sqrt, math.min, math.abs

-- The rink in px: L, R, T, B its walls, G1 .. G2 the mouth of a goal.
local Hockey = { GOALS = 3, ROUNDS = 16, REACH = 340, L = 40, R = 600, T = 65, B = 405, G1 = 160, G2 = 310,
  CREASE = 80, TAUREN_R = 22, CHICKEN_R = 11 }
ns.Hockey = Hockey

local L, R, T, B, G1, G2 = Hockey.L, Hockey.R, Hockey.T, Hockey.B, Hockey.G1, Hockey.G2
local CREASE, TR, CR = Hockey.CREASE, Hockey.TAUREN_R, Hockey.CHICKEN_R
local DT, DEC, WALL = 1 / 60, 160, 0.82
local MIDX, MIDY = 320, 235
local MAX_STEPS = 1200

local START = { { 190, 235 }, { 120, 145 }, { 120, 325 }, { 450, 235 }, { 520, 145 }, { 520, 325 } }
local function kickoff(st)
  st.p = {}
  for i, p in ipairs(START) do st.p[i] = { p[1], p[2] } end
  st.c = { MIDX, MIDY }
end

-- set: the options chosen before the game (Setup.lua).
function Hockey.Start(_, _, set)
  local st = { round = 1, score = { 0, 0 }, goals = set and set.goals, rounds = set and set.rounds }
  kickoff(st)
  return st
end

function Hockey.Need(st) return st.goals or Hockey.GOALS end

function Hockey.Seat(id) return id <= 3 and 1 or 2 end

function Hockey.Encode(flick) return flick and string.format("%d:%d,%d", flick.p, flick.x, flick.y) or "-" end

function Hockey.Decode(text)
  if text == "-" then return false end
  local p, x, y = tostring(text):match("^([1-6]):([^,]+),([^,]+)$")
  x, y = Sim.Whole(x, 400), Sim.Whole(y, 400)
  if not p or not x or not y then return nil end
  return { p = tonumber(p), x = x, y = y }
end

function Hockey.CanPlay(_, seat, text)
  local f = Hockey.Decode(text)
  if f == nil then return false, "malformed" end
  if f == false then return true end
  if Hockey.Seat(f.p) ~= seat then return false, "not your Tauren" end
  if f.x * f.x + f.y * f.y > (Hockey.REACH + 1) * (Hockey.REACH + 1) then return false, "too far" end
  return true
end

function Hockey.Auto() return "-" end

-- Plays one turn. Returns the next state and { frames, events, goal (the seat
-- that scored), cx, cy (where the chicken ended) }.
function Hockey.Simulate(st, flicks, record)
  local events, frames, s, goal, last = {}, {}, 1, nil, nil
  local function event(k, e)
    if not record then return end
    e = e or {}
    e.k, e.s = k, s
    events[#events + 1] = e
  end
  local all = {}
  for i = 1, 6 do all[i] = { x = st.p[i][1], y = st.p[i][2], vx = 0, vy = 0, r = TR, im = 1 / 3, dec = DEC } end
  local C = { x = st.c[1], y = st.c[2], vx = 0, vy = 0, r = CR, im = 1.6, dec = 60 }
  all[7] = C
  local function snap(flee)
    if not record then return end
    local f = { cx = C.x, cy = C.y, flee = flee }
    for i = 1, 6 do
      f[#f + 1] = all[i].x
      f[#f + 1] = all[i].y
    end
    frames[#frames + 1] = f
  end
  for seat = 1, 2 do
    local f = flicks[seat]
    local d = f and sqrt(f.x * f.x + f.y * f.y) or 0
    if d >= 1 then
      local v = sqrt(2 * DEC * min(d, Hockey.REACH))
      all[f.p].vx, all[f.p].vy = f.x / d * v, f.y / d * v
    end
  end

  local function walls(o)
    local mouth = o == C and o.y > G1 and o.y < G2
    local hit = 0
    if not mouth then
      if o.x < L + o.r then
        hit, o.x = abs(o.vx), L + o.r
        if o.vx < 0 then o.vx = -o.vx * WALL end
      end
      if o.x > R - o.r then
        hit, o.x = abs(o.vx), R - o.r
        if o.vx > 0 then o.vx = -o.vx * WALL end
      end
    end
    if o.y < T + o.r then
      hit, o.y = abs(o.vy), T + o.r
      if o.vy < 0 then o.vy = -o.vy * WALL end
    end
    if o.y > B - o.r then
      hit, o.y = abs(o.vy), B - o.r
      if o.vy > 0 then o.vy = -o.vy * WALL end
    end
    if hit > 60 then event("wall", { v = hit }) end
    if o == C and (o.x < L - 4 or o.x > R + 4) then goal = o.x < L and 2 or 1 end
  end

  local function collide(a, b, ia)
    local dx, dy = b.x - a.x, b.y - a.y
    local dd, rr = dx * dx + dy * dy, a.r + b.r
    if dd >= rr * rr then return end
    local d = sqrt(dd)
    if d == 0 then dx, d = 1, 1 end
    local nx, ny, im = dx / d, dy / d, a.im + b.im
    local pen = (rr - d) / im
    a.x, a.y = a.x - nx * pen * a.im, a.y - ny * pen * a.im
    b.x, b.y = b.x + nx * pen * b.im, b.y + ny * pen * b.im
    local vn = (b.vx - a.vx) * nx + (b.vy - a.vy) * ny
    if vn >= 0 then return end
    local j = -1.9 * vn / im
    a.vx, a.vy = a.vx - nx * j * a.im, a.vy - ny * j * a.im
    b.vx, b.vy = b.vx + nx * j * b.im, b.vy + ny * j * b.im
    if b == C then last = Hockey.Seat(ia) end
    if vn < -25 then event(b == C and "cluck" or "bonk", { v = -vn, x = (a.x + b.x) / 2, y = (a.y + b.y) / 2 }) end
  end

  while s <= MAX_STEPS and not goal do
    local moving = false
    for i = 1, 7 do
      local o = all[i]
      local v = sqrt(o.vx * o.vx + o.vy * o.vy)
      if v <= o.dec * DT then
        o.vx, o.vy = 0, 0
      else
        local f = min(900, v - o.dec * DT) / v
        o.vx, o.vy = o.vx * f, o.vy * f
        moving = true
      end
      o.x, o.y = o.x + o.vx * DT, o.y + o.vy * DT
      walls(o)
      if goal then break end
    end
    if not goal then
      for i = 1, 6 do
        for j = i + 1, 7 do collide(all[i], all[j], i) end
      end
    end
    snap()
    if not moving then break end
    s = s + 1
  end

  local shot = goal ~= nil
  if not goal then
    -- Out of the creases, then the chicken runs from the nearest Tauren.
    local to, any = {}, false
    local far = CREASE + TR - 6
    for i = 1, 6 do
      local o = all[i]
      local gx = o.x < MIDX and L or R
      local dx, dy = o.x - gx, o.y - MIDY
      if dx * dx + dy * dy < far * far then to[i], any = gx + (gx == L and far or -far), true end
    end
    if any then
      event("crease")
      for step = 0, 23 do
        for i = 1, 6 do
          if to[i] then all[i].x = all[i].x + (to[i] - all[i].x) / (24 - step) end
        end
        s = s + 1
        snap()
      end
    end
    local near, best
    for i = 1, 6 do
      local o = all[i]
      local d = (o.x - C.x) * (o.x - C.x) + (o.y - C.y) * (o.y - C.y)
      if not best or d < best then near, best = o, d end
    end
    local d = sqrt(best)
    if d > 0 and d < 150 then
      local ux, uy = (C.x - near.x) / d, (C.y - near.y) / d
      event("flee", { x = C.x, y = C.y })
      for _ = 1, 32 do
        local x, y, blocked = C.x + ux * 1.4, C.y + uy * 1.4, false
        for i = 1, 6 do
          local o = all[i]
          local now = (o.x - C.x) * (o.x - C.x) + (o.y - C.y) * (o.y - C.y)
          local new = (o.x - x) * (o.x - x) + (o.y - y) * (o.y - y)
          if new < (TR + CR) * (TR + CR) and new < now then blocked = true end
        end
        if blocked or goal then break end
        C.x, C.y = x, y
        walls(C)
        s = s + 1
        snap(true)
      end
    end
  end

  local next = { round = st.round + 1, score = { st.score[1], st.score[2] }, goals = st.goals, rounds = st.rounds, p = {}, c = { Sim.Round(C.x), Sim.Round(C.y) } }
  for i = 1, 6 do next.p[i] = { Sim.Round(all[i].x), Sim.Round(all[i].y) } end
  if goal then
    next.score[goal] = next.score[goal] + 1
    event("goal", { seat = goal, own = shot and last ~= nil and last ~= goal, walked = not shot, x = C.x, y = C.y })
    kickoff(next)
  end
  local a, b = next.score[1], next.score[2]
  if a >= Hockey.Need(st) then
    next.winner = 1
  elseif b >= Hockey.Need(st) then
    next.winner = 2
  elseif st.round >= (st.rounds or Hockey.ROUNDS) and a ~= b then
    next.winner = a > b and 1 or 2
  end
  return next, { frames = frames, events = events, goal = goal, cx = C.x, cy = C.y }
end

function Hockey.Resolve(st, picks)
  local next, last = Hockey.Simulate(st, { Hockey.Decode(picks[1]), Hockey.Decode(picks[2]) }, true)
  last.lead, last.tail, last.after = 0.5, last.goal and 1.8 or 0.5, next
  return next, last
end

-- For the scores (Games.lua): my goals, and how clear a win it was.
function Hockey.Detail(st, seat)
  local mine, theirs = st.score[seat], st.score[3 - seat]
  return { goals = mine, margin = st.winner == seat and mine > theirs and mine - theirs or nil }
end

function Hockey.Serialize(st)
  local out = { st.round, st.score[1], st.score[2], string.format("%d,%d", st.c[1] * 1024, st.c[2] * 1024) }
  for i = 1, 6 do out[#out + 1] = string.format("%d,%d", st.p[i][1] * 1024, st.p[i][2] * 1024) end
  return table.concat(out, ";")
end

local function randomFlick(st, seat, random)
  local i = (seat - 1) * 3 + floor(random() * 3) + 1
  local px, py = st.p[i][1], st.p[i][2]
  local dx, dy = (seat == 1 and R or L) - st.c[1], MIDY + (random() - 0.5) * 100 - st.c[2]
  local d, z, x, y = sqrt(dx * dx + dy * dy), random(), nil, nil
  if d == 0 then d = 1 end
  if z < 0.65 then -- behind the chicken, towards the goal
    local k = 1.1 + random() * 1.8
    x = (st.c[1] - dx / d * 26 - px) * k + (random() - 0.5) * 16
    y = (st.c[2] - dy / d * 26 - py) * k + (random() - 0.5) * 16
  elseif z < 0.85 then -- back to guard
    x, y = (seat == 1 and 120 or 520) - px + (random() - 0.5) * 60, MIDY + (random() - 0.5) * 120 - py
  else
    x, y = (random() - 0.5) * 500, (random() - 0.5) * 300
  end
  x, y = Sim.Cut(x, y, Hockey.REACH)
  return { p = i, x = x, y = y }
end

-- Like Shove Off's bot: random flicks against three guesses of the enemy's.
function Hockey.NewBot(st, seat, random, tries)
  local other = 3 - seat
  local guesses = { false, randomFlick(st, other, random), randomFlick(st, other, random) }
  local search = Sim.Search(tries or 40, function() return randomFlick(st, seat, random) end, function(flick)
    local v = 0
    for i = 1, 3 do
      local g = guesses[i]
      local _, last = Hockey.Simulate(st, seat == 1 and { flick, g } or { g, flick })
      if last.goal == seat then
        v = v + 700
      elseif last.goal then
        v = v - 900
      else
        v = v + (seat == 1 and 1 or -1) * (last.cx - MIDX)
      end
    end
    return v
  end)
  function search.Choice(self) return Hockey.Encode(self.best or false) end
  return search
end
