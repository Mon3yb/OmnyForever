-- Arcade: Boomtown Brawl. Two cannons on a mirrored island that crumbles; both
-- fire at the same moment. No health or no ground left under the wheels loses.
-- Pure.
--
-- State: { round, h[0..159] (ground height per 4 px column), guns[seat] = { col, hp },
--   aim[seat] = { x, y } (the last one), wind (-5..5), hands[seat] = { ammo, ... }, seed, winner }
-- Shot (a Pick decoded): { ammo, roll, x, y }, x to the right, y down.
local _, ns = ...

local Sim = ns.Sim
local floor, sqrt, min, max = math.floor, math.sqrt, math.min, math.max

local Boom = { ROUNDS = 12 }
ns.Boom = Boom

local G, WIND, VMAX, BACK = 0.06, 0.0027, 7.5, 0.035
local MAX_STEPS = 1100
Boom.SEA, Boom.COLS, Boom.HP = 440, 160, 100
Boom.POWER, Boom.ROLL = 150, 6 -- the longest drag, the most steps to roll
local SEA, COLS = Boom.SEA, Boom.COLS

Boom.AMMO = {
  ball = { name = "Cannonball", tip = "Flies, lands, booms. Always in your hand." },
  chicken = { name = "Boomerang Chicken", tip = "Pulls back towards you all the time. Overshoot to hit from behind; too weak and it comes home." },
  sheep = { name = "Walking Sheep", tip = "Lands, then walks on until it meets a cannon. Turns around at steep walls." },
  fish = { name = "Murloc Cluster", tip = "Splits into five small murlocs at the highest point." },
  gnome = { name = "Bouncing Gnome", tip = "Bounces twice, explodes at the third landing." },
  mole = { name = "Mole Bomb", tip = "Little damage, huge hole. A cannon whose ground is gone sinks." },
}
local EXTRA = { "chicken", "sheep", "fish", "gnome", "mole" }
local BLAST = { -- radius, damage
  ball = { 30, 36 }, chicken = { 30, 36 }, gnome = { 30, 36 }, fish = { 30, 36 },
  sheep = { 32, 42 }, mole = { 48, 14 }, minnow = { 15, 13 },
}

local function ground(h, x)
  local c = floor(x / 4)
  return SEA - ((c < 0 or c >= COLS) and 0 or h[c])
end
Boom.Ground = ground

local function deal(o, extra)
  local hand, seen = { "ball" }, {}
  while #hand < (extra and 4 or 3) do
    local a = EXTRA[Sim.Int(o, #EXTRA) + 1]
    if not seen[a] then
      seen[a] = true
      hand[#hand + 1] = a
    end
  end
  return hand
end
local function wind(o) return Sim.Int(o, 11) - 5 end

-- set: the options chosen before the game (Setup.lua).
function Boom.Start(a, b, set)
  local o = { s = Sim.Seed(a, b) }
  local pt = { [0] = 0, 60, 90 }
  for i = 3, 7 do pt[i] = 50 + Sim.Int(o, 110) end
  pt[8] = 110 + Sim.Int(o, 120)
  local h = {}
  for i = 0, 79 do
    local k, f = floor(i / 10), (i % 10) / 10
    h[i] = pt[k] + (pt[k + 1] - pt[k]) * f
    h[COLS - 1 - i] = h[i]
  end
  for _ = 1, 4 do
    local g = {}
    for i = 0, COLS - 1 do
      g[i] = (i > 0 and i < COLS - 1) and (h[i - 1] + h[i] * 2 + h[i + 1]) / 4 or h[i]
    end
    h = g
  end
  for i = 0, COLS - 1 do h[i] = floor(h[i]) end
  local flat = h[16]
  for i = 13, 19 do h[i], h[COLS - 1 - i] = flat, flat end
  local hp = set and set.health or Boom.HP
  local st = { round = 1, h = h, rounds = set and set.rounds, health = set and set.health, guns = { { col = 16, hp = hp }, { col = COLS - 17, hp = hp } },
    aim = { { 70, -70 }, { -70, -70 } } }
  st.wind = wind(o)
  local hand = deal(o)
  st.hands = { hand, { hand[1], hand[2], hand[3] } }
  st.seed = o.s
  return st
end

-- The column seat's cannon stands on after rolling n, nil when it can't.
function Boom.Rolled(st, seat, n)
  local c = st.guns[seat].col + n
  if n == 0 then return c end
  if n < -Boom.ROLL or n > Boom.ROLL or c <= 2 or c >= COLS - 3 or st.h[c] <= 0 then return nil end
  return c
end

function Boom.Muzzle(h, col) return col * 4 + 2, SEA - h[col] - 16 end

-- The speed a drag gives.
local function speed(shot)
  local d = sqrt(shot.x * shot.x + shot.y * shot.y)
  local v = min(d, Boom.POWER) / Boom.POWER * VMAX
  return shot.x / d * v, shot.y / d * v
end

-- The first n points of a shot's flight, for the aiming aid.
function Boom.Preview(st, seat, shot, n)
  local out = {}
  if shot.x == 0 and shot.y == 0 then return out end
  local x, y = Boom.Muzzle(st.h, Boom.Rolled(st, seat, shot.roll) or st.guns[seat].col)
  local vx, vy = speed(shot)
  local dir = shot.x < 0 and -1 or 1
  for i = 1, n do
    vy, vx = vy + G, vx + st.wind * WIND
    if shot.ammo == "chicken" then vx = vx - dir * BACK end
    x, y = x + vx, y + vy
    out[i] = { x, y }
  end
  return out
end

-- Picks ------------------------------------------------------------------------------------

function Boom.Encode(shot) return string.format("%s,%d,%d,%d", shot.ammo, shot.roll, shot.x, shot.y) end

function Boom.Decode(text)
  local f = Sim.Split(tostring(text), ",")
  local roll, x, y = Sim.Whole(f[2], Boom.ROLL), Sim.Whole(f[3], 200), Sim.Whole(f[4], 200)
  if #f ~= 4 or not Boom.AMMO[f[1]] or not roll or not x or not y or (x == 0 and y == 0) then return nil end
  return { ammo = f[1], roll = roll, x = x, y = y }
end

function Boom.CanPlay(st, seat, text)
  local shot = Boom.Decode(text)
  if not shot then return false, "malformed" end
  local held
  for _, a in ipairs(st.hands[seat]) do held = held or a == shot.ammo end
  if not held then return false, "no such ammo" end
  if not Boom.Rolled(st, seat, shot.roll) then return false, "can't roll there" end
  if shot.x * shot.x + shot.y * shot.y > (Boom.POWER + 1) * (Boom.POWER + 1) then return false, "too strong" end
  return true
end

-- No shot in time: the last aim again, with a cannonball.
function Boom.Auto(st, seat) return Boom.Encode({ ammo = "ball", roll = 0, x = st.aim[seat][1], y = st.aim[seat][2] }) end

-- The turn ------------------------------------------------------------------------------------

-- shots[seat] may be false: that cannon does not fire (a bot's trials).
-- Returns the next state and { frames, events, lastBoom (x of the last explosion), photo }.
function Boom.Simulate(st, shots, record)
  local s = 1
  local events, frames, lastBoom = {}, {}, nil
  local function event(k, e)
    if not record then return end
    e.k, e.s = k, s
    events[#events + 1] = e
  end
  local h, guns, shells = {}, {}, {}
  for i = 0, COLS - 1 do h[i] = st.h[i] end
  for seat = 1, 2 do
    local g, shot = st.guns[seat], shots[seat]
    guns[seat] = { col = shot and Boom.Rolled(st, seat, shot.roll) or g.col, hp = g.hp }
  end
  for seat = 1, 2 do
    local shot = shots[seat]
    if shot then
      local x, y = Boom.Muzzle(h, guns[seat].col)
      local vx, vy = speed(shot)
      shells[#shells + 1] = { seat = seat, kind = shot.ammo, x = x, y = y, vx = vx, vy = vy,
        dir = shot.x < 0 and -1 or 1, age = 0, n = 0 }
    end
  end
  local function gunY(g) return SEA - h[g.col] - 8 end

  local function explode(x, y, r, damage, by)
    lastBoom = x
    for c = max(0, floor((x - r) / 4)), min(COLS - 1, floor((x + r) / 4)) do
      local dx = c * 4 + 2 - x
      if dx * dx < r * r then
        local e = sqrt(r * r - dx * dx)
        local gone = min(SEA, y + e) - max(SEA - h[c], y - e)
        if gone > 0 then h[c] = max(0, h[c] - floor(gone)) end
      end
    end
    local copy
    if record then
      copy = {}
      for i = 0, COLS - 1 do copy[i] = h[i] end
    end
    event("boom", { x = x, y = y, r = r, h = copy })
    for seat = 1, 2 do
      local g = guns[seat]
      if g.hp > 0 then
        local gx, y2 = g.col * 4 + 2, gunY(g)
        local dx, dy = gx - x, y2 - y
        local d, reach = sqrt(dx * dx + dy * dy), r + 14
        if d < reach then
          local f = min(1, 1.6 * (1 - d / reach))
          local hit = max(1, floor(damage * f))
          g.hp = max(0, g.hp - hit)
          if g.hp == 0 then g.out = s end
          g.col = max(0, min(COLS - 1, g.col + floor(5 * f) * (dx < 0 and -1 or 1)))
          event("hit", { seat = seat, by = by, damage = hit, x = gx, y = y2 })
        end
      end
    end
  end

  while s <= MAX_STEPS and #shells > 0 do
    local flying = {}
    for _, b in ipairs(shells) do
      local done, lost = false, false
      b.age = b.age + 1
      if b.walk then
        local nx = b.x + b.dir * 1.3
        local ny = ground(h, nx)
        if ground(h, b.x) - ny > 12 then
          b.dir, b.n = -b.dir, b.n + 1
          if b.n > 4 then b.walk = 999 end
        else
          b.x, b.y = nx, min(ny, b.y + 6)
        end
        b.walk = b.walk + 1
        if ground(h, b.x) >= SEA then
          lost = true
          event("splash", { x = b.x })
        elseif b.walk > 230 then
          done = true
        end
      else
        local rising = b.vy < 0
        b.vy, b.vx = b.vy + G, b.vx + st.wind * WIND
        if b.kind == "chicken" then b.vx = b.vx - b.dir * BACK end
        b.x, b.y = b.x + b.vx, b.y + b.vy
        if b.kind == "fish" and rising and b.vy >= 0 then
          lost = true
          for i = -2, 2 do
            flying[#flying + 1] = { seat = b.seat, kind = "minnow", x = b.x, y = b.y, vx = b.vx + i * 0.45, vy = b.vy,
              dir = b.dir, age = 99, n = 0 }
          end
          event("split", { x = b.x, y = b.y })
        elseif b.x < -160 or b.x > 800 then
          lost = true
          event("gone", { x = b.x })
        else
          local gy = ground(h, b.x)
          if b.y >= gy then
            if gy >= SEA then
              lost = true
              event("splash", { x = b.x })
            elseif b.kind == "sheep" then
              b.walk, b.dir, b.y = 1, b.vx < 0 and -1 or 1, gy
              event("land", { x = b.x, y = b.y })
            elseif b.kind == "gnome" and b.n < 2 then
              b.n = b.n + 1
              local slope = (ground(h, b.x + 6) - ground(h, b.x - 6)) / 12
              local l = sqrt(1 + slope * slope)
              local nx, ny = slope / l, -1 / l
              local vn = b.vx * nx + b.vy * ny
              if vn < 0 then b.vx, b.vy = b.vx - 1.7 * vn * nx, b.vy - 1.7 * vn * ny end
              b.y = gy - 1
              event("land", { x = b.x, y = b.y })
            else
              done = true
            end
          end
        end
      end
      if not done and not lost then
        for seat = 1, 2 do
          local g = guns[seat]
          local dx, dy = g.col * 4 + 2 - b.x, gunY(g) - b.y
          if g.hp > 0 and (seat ~= b.seat or b.age > 45) and dx * dx + dy * dy < 300 then done = true end
        end
      end
      if done then
        local e = BLAST[b.kind]
        explode(b.x, b.y, e[1], e[2], b.seat)
      elseif not lost then
        flying[#flying + 1] = b
      end
    end
    -- Shots meeting in the air.
    for i = 1, #flying do
      local a = flying[i]
      for j = i + 1, #flying do
        local b = flying[j]
        if a.seat ~= b.seat and not a.walk and not b.walk and not a.met and not b.met
          and (a.x - b.x) * (a.x - b.x) + (a.y - b.y) * (a.y - b.y) < 200 then
          a.met, b.met = true, true
          event("clang", { x = a.x, y = a.y })
          explode(a.x, a.y, 26, 30, 0)
        end
      end
    end
    shells = {}
    for _, b in ipairs(flying) do
      if not b.met then shells[#shells + 1] = b end
    end
    if record then
      local f = { guns = {} }
      for seat = 1, 2 do f.guns[seat] = { col = guns[seat].col, hp = guns[seat].hp, y = gunY(guns[seat]) } end
      for _, b in ipairs(shells) do f[#f + 1] = { b.x, b.y, b.kind, b.seat, b.dir } end
      frames[#frames + 1] = f
    end
    s = s + 1
  end
  for seat = 1, 2 do
    local g = guns[seat]
    if g.hp > 0 and h[g.col] <= 0 then
      g.hp, g.out = 0, s
      event("sunk", { seat = seat, x = g.col * 4 + 2 })
    end
  end

  local o = { s = st.seed }
  local next = { round = st.round + 1, h = h, rounds = st.rounds, health = st.health, guns = {}, aim = {}, hands = {} }
  for seat = 1, 2 do
    next.guns[seat] = { col = guns[seat].col, hp = guns[seat].hp }
    local shot = shots[seat]
    next.aim[seat] = shot and { shot.x, shot.y } or st.aim[seat]
  end
  next.wind = wind(o)
  local a, b = guns[1].hp, guns[2].hp
  next.hands[1] = deal(o, a < b)
  next.hands[2] = deal(o, b < a)
  next.seed = o.s
  local photo = a <= 0 and b <= 0
  if photo then
    next.winner = guns[1].out > guns[2].out and 1 or guns[2].out > guns[1].out and 2 or "draw"
  elseif a <= 0 then
    next.winner = 2
  elseif b <= 0 then
    next.winner = 1
  elseif st.round >= (st.rounds or Boom.ROUNDS) then
    next.winner = a > b and 1 or b > a and 2 or "draw"
  end
  return next, { frames = frames, events = events, lastBoom = lastBoom, photo = photo }
end

function Boom.Resolve(st, picks)
  local next, last = Boom.Simulate(st, { Boom.Decode(picks[1]), Boom.Decode(picks[2]) }, true)
  last.lead, last.tail, last.after = 0.7, 1.2, next
  return next, last
end

function Boom.Serialize(st)
  local out = { st.round, st.wind, st.seed }
  for seat = 1, 2 do
    local g, aim = st.guns[seat], st.aim[seat]
    out[#out + 1] = string.format("%d,%d,%d,%d,%s", g.col, g.hp, aim[1], aim[2], table.concat(st.hands[seat], ","))
  end
  for i = 0, COLS - 1 do out[#out + 1] = st.h[i] end
  return table.concat(out, ";")
end

-- The bot: random shots, then small changes to the best one, tried against a
-- cannon that stands still; its hand shakes a little when it fires.
function Boom.NewBot(st, seat, random, tries)
  local rolls, dir, other = { 0, 0, -4, 4, 6, -6 }, seat == 1 and 1 or -1, 3 - seat
  local hand = st.hands[seat]
  local search = Sim.Search(tries or 75, function(best, i)
    local ammo, roll, x, y
    if best and i % 3 == 0 then
      ammo, roll = best.ammo, best.roll
      x, y = Sim.Cut(best.x + (random() - 0.5) * 14, best.y + (random() - 0.5) * 14, Boom.POWER)
    else
      ammo, roll = hand[floor(random() * #hand) + 1], rolls[floor(random() * 6) + 1]
      x, y = Sim.Cut(dir * (20 + random() * 120), -(20 + random() * 120), Boom.POWER)
      if not Boom.Rolled(st, seat, roll) then roll = 0 end
    end
    if x == 0 and y == 0 then return nil end
    return { ammo = ammo, roll = roll, x = x, y = y }
  end, function(shot)
    local next, last = Boom.Simulate(st, seat == 1 and { shot, false } or { false, shot })
    local dealt = st.guns[other].hp - next.guns[other].hp
    local v = dealt * 2 - (st.guns[seat].hp - next.guns[seat].hp) * 3
    if dealt == 0 then v = v - (last.lastBoom and math.abs(last.lastBoom - st.guns[other].col * 4) / 20 or 40) end
    return v
  end)
  function search.Choice(self)
    local b = self.best
    if not b then return Boom.Auto(st, seat) end
    local x, y = Sim.Cut(b.x + (random() - 0.5) * 13, b.y + (random() - 0.5) * 13, Boom.POWER)
    if x == 0 and y == 0 then y = -1 end
    return Boom.Encode({ ammo = b.ammo, roll = b.roll, x = x, y = y })
  end
  return search
end
