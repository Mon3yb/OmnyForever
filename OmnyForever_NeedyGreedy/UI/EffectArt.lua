-- NeedyGreedy: how a Roll Effect is drawn: the item flight (the item flies
-- into the bag button, off its rim, or on to the Winner) and the candle (the
-- one of the logo, it comes up behind the action bars and pulls a face).
-- Everything is a texture that one Tick a frame moves: nothing is clickable
-- or protected, so it may play in combat. Which effect plays when and where:
-- UI/Effects.lua.
-- Coordinates: UIParent units from its bottom left corner, y up; degrees
-- clockwise. The images and sounds are made by docs/media.py.
local _, ns = ...

local Art = {}
ns.EffectArt = Art

local MEDIA = "Interface\\AddOns\\OmnyForever_NeedyGreedy\\Media\\"
local WHITE = "Interface\\Buttons\\WHITE8X8"
local GOLD, BAD, GREY = ns.Style.COLOR.accent, { 1, 0.55, 0.47 }, { 0.66, 0.71, 0.78 }
local HEAD_COLOR = { win = GOLD, luck = GOLD, close = BAD, tie = BAD, one = GREY }

-- Tweens ------------------------------------------------------------------------

local now, tasks, coins = 0, {}, {}

local function linear(u) return u end
local function easeOut(u) return 1 - (1 - u) * (1 - u) end
local function easeIn(u) return u * u end

-- Calls fn(u) every frame from `delay` on, u running 0..1 over `dur`.
local function tween(delay, dur, fn, ease)
  tasks[#tasks + 1] = { at = now + delay, dur = dur, fn = fn, ease = ease or easeOut }
end
local function after(delay, fn) tween(delay, 0, function() fn() end) end

local function mix(a, b, u) return a + (b - a) * u end

-- The value at u of evenly spaced keys { { a, b, ... }, ... }.
local function keys(list, u)
  local p = u * (#list - 1)
  local i = math.min(#list - 1, math.floor(p) + 1)
  local a, b, t, r = list[i], list[i + 1], p - (i - 1), {}
  for k = 1, #a do r[k] = mix(a[k], b[k], t) end
  return unpack(r)
end

-- Sprites -------------------------------------------------------------------------

local layers, used, free = {}, {}, {}

local function makeLayers()
  local top = CreateFrame("Frame", nil, UIParent)
  top:SetAllPoints(UIParent)
  top:SetFrameStrata("DIALOG")
  layers.top = top
  -- The light behind the candle, not cut off.
  local back = CreateFrame("Frame", nil, UIParent)
  back:SetAllPoints(UIParent)
  back:SetFrameStrata("BACKGROUND")
  back:SetFrameLevel(1)
  layers.back = back
  -- The candle stands behind the action bars and is cut off at its foot.
  local clip = CreateFrame("Frame", nil, UIParent)
  clip:SetFrameStrata("BACKGROUND")
  clip:SetFrameLevel(5)
  clip:SetClipsChildren(true)
  layers.clip = clip
  layers.low = CreateFrame("Frame", nil, clip)
  layers.low:SetAllPoints(clip)
end

local function sprite(layer, file, sub, color, add)
  local pool = free[layer] or {}
  free[layer] = pool
  local t = table.remove(pool) or layers[layer]:CreateTexture(nil, "ARTWORK")
  t.layer = layer
  t:SetDrawLayer("ARTWORK", sub or 0)
  t:SetTexture(file)
  t:SetTexCoord(0, 1, 0, 1)
  t:SetVertexColor(color and color[1] or 1, color and color[2] or 1, color and color[3] or 1)
  t:SetBlendMode(add and "ADD" or "BLEND")
  t:SetRotation(0)
  t:SetAlpha(0)
  t:Show()
  used[t] = true
  return t
end

-- Centre x, y; turned clockwise by `deg`.
local originX, originY = {}, {}
local function place(t, x, y, w, h, deg, alpha)
  t:ClearAllPoints()
  t:SetPoint("CENTER", layers[t.layer], "BOTTOMLEFT", x - (originX[t.layer] or 0), y - (originY[t.layer] or 0))
  t:SetSize(math.max(0.01, w), math.max(0.01, h))
  t:SetRotation(-math.rad(deg or 0))
  t:SetAlpha(math.max(0, math.min(1, alpha or 1)))
end

local function release(t)
  if not used[t] then return end
  used[t] = nil
  t:Hide()
  table.insert(free[t.layer], t)
end

local labels = {}
local function label(slot, size)
  local fs = labels[slot]
  if not fs then
    fs = layers.top:CreateFontString(nil, "OVERLAY")
    labels[slot] = fs
  end
  fs:SetFont(STANDARD_TEXT_FONT, size, "OUTLINE")
  fs:ClearAllPoints()
  fs:SetAlpha(0)
  fs:Show()
  return fs
end

-- Coins and sparks ------------------------------------------------------------------

local function rain(n, x, y, spread, up)
  for _ = 1, n do
    coins[#coins + 1] = { t = sprite("top", MEDIA .. "coin", 5), x = x + (math.random() - 0.5) * spread * 0.6, y = y,
      vx = (math.random() - 0.5) * spread, vy = 120 + math.random() * up, r = 5 + math.random() * 5, a = math.random() * 6 }
  end
end

local function moveCoins(dt)
  for i = #coins, 1, -1 do
    local c = coins[i]
    c.vy = c.vy - 700 * dt
    c.x, c.y, c.a = c.x + c.vx * dt, c.y + c.vy * dt, c.a + 9 * dt
    if c.y < -20 then
      release(c.t)
      table.remove(coins, i)
    else
      place(c.t, c.x, c.y, math.max(2.4, math.abs(math.cos(c.a)) * c.r * 2), c.r * 2)
    end
  end
end

local function burst(delay, p, n)
  after(delay, function()
    for i = 1, n do
      local s, a = sprite("top", MEDIA .. "spark", 6, GOLD), i / n * 2 * math.pi
      tween(0, 0.52, function(u)
        place(s, p[1] + math.cos(a) * 46 * u, p[2] + math.sin(a) * 46 * u, mix(12, 4, u), mix(12, 4, u), 0, 1 - u)
        if u == 1 then release(s) end
      end)
    end
  end)
end

-- Item flight -------------------------------------------------------------------------

-- The headline and its small line, right-aligned at x or left of it.
local function flightLabel(d, delay, x, y)
  local color = HEAD_COLOR[d.kind]
  local fs = label("flight", 18)
  fs:SetPoint("BOTTOMRIGHT", layers.top, "BOTTOMLEFT", x, y)
  fs:SetTextColor(color[1], color[2], color[3])
  fs:SetText(d.head .. "  |cffffffff" .. d.sub .. "|r")
  tween(delay, 0.16, function(u) fs:SetAlpha(u) end)
  tween(delay + 1.5, 0.3, function(u) fs:SetAlpha(1 - u); fs:SetShown(u < 1) end)
end

-- where: { from, bag, who = { x, y }, width }
local function flight(kind, d, where, quiet)
  local from, bag, who = where.from, where.bag, where.who
  local side = bag[1] > where.width / 2 and 1 or -1 -- the bag right or left of the middle
  local function by(dx, dy) return { bag[1] + side * dx, bag[2] + dy } end
  local edge = sprite("top", WHITE, 2, d.quality)
  local icon = sprite("top", d.icon, 3)
  icon:SetTexCoord(0.07, 0.93, 0.07, 0.93)
  local function item(x, y, s, deg)
    place(edge, x, y, 52 * s, 52 * s, deg)
    place(icon, x, y, 48 * s, 48 * s, deg)
  end
  local function gone(delay) after(delay, function() release(edge); release(icon) end) end
  local function arc(delay, dur, a, b, h, s0, s1, spin, ease)
    tween(delay, dur, function(u)
      item(mix(a[1], b[1], u), mix(a[2], b[2], u) + 4 * h * u * (1 - u), mix(s0, s1, u), spin * u)
    end, ease or linear)
  end
  local function say(delay, x, y) if not quiet then flightLabel(d, delay, x, y) end end
  local textX = side == 1 and math.min(where.width - 12, bag[1] + 24) or bag[1] + 320
  local up = { from[1], from[2] + 46 }
  tween(0, 0.22, function(u) item(from[1], from[2] + 46 * u, mix(0.2, 1.25, u), 0) end)

  if kind == "win" then
    arc(0.26, 0.62, up, bag, 150, 1.25, 0.6, 360, easeIn)
    gone(0.88)
    burst(0.88, bag, 16)
    after(0.88, function() rain(26, bag[1] - side * 10, bag[2] + 10, 190, 230) end)
    say(0.88, textX, bag[2] + 78)
    return 2.8
  elseif kind == "luck" then
    local one, two = by(-213, 64), by(-133, 58)
    arc(0.26, 0.42, up, one, 40, 1.25, 1, -40, easeIn)
    arc(0.68, 0.30, one, two, 34, 1, 0.9, 50)
    arc(0.98, 0.36, two, bag, 30, 0.9, 0.6, 90)
    gone(1.36)
    burst(1.36, bag, 8)
    say(1.36, textX, bag[2] + 78)
    return 3.2
  elseif kind == "close" then
    local rim, back = by(-24, 34), by(-120, 64)
    arc(0.26, 0.60, up, rim, 150, 1.25, 0.85, 300, easeIn)
    arc(0.86, 0.42, rim, back, 70, 0.85, 0.9, -120)
    arc(1.28, 0.42, back, who, 30, 0.9, 0.35, 0, easeIn)
    gone(1.70)
    burst(1.70, who, 8)
    say(0.87, textX, bag[2] + 148)
    return 3
  elseif kind == "tie" then
    local mine = by(-70, 60)
    local left, right = sprite("top", d.icon, 3), sprite("top", d.icon, 3)
    left:SetTexCoord(0.07, 0.5, 0.07, 0.93)
    right:SetTexCoord(0.5, 0.93, 0.07, 0.93)
    after(0.42, function() release(edge); release(icon) end)
    local a, b = { up[1] - 15, up[2] }, { up[1] + 15, up[2] }
    tween(0.42, 0.52, function(u)
      place(left, mix(a[1], mine[1], u), mix(a[2], mine[2], u), 30, 60)
      place(right, mix(b[1], who[1], u), mix(b[2], who[2], u), mix(30, 14, u), mix(60, 28, u), 0, 1 - math.max(0, u - 0.9) * 10)
    end)
    tween(1.35, 0.42, function(u) place(left, mix(mine[1], who[1], u), mix(mine[2], who[2], u), mix(30, 14, u), mix(60, 28, u)) end, easeIn)
    after(1.80, function() release(left); release(right) end)
    burst(1.79, who, 8)
    say(0.95, textX, bag[2] + 148)
    return 3
  end
  -- A 1: it drops at your feet, then leaves for the winner.
  local floor = { from[1], from[2] - 70 }
  tween(0.26, 0.25, function(u) item(up[1], mix(up[2], floor[2], u), mix(1.25, 1.1, u), 8 * u) end, easeIn)
  tween(0.51, 0.18, function(u) item(floor[1], floor[2] + 40 * u * (1 - u), 1.1, 8) end, linear)
  arc(1.25, 0.62, floor, who, 60, 1.1, 0.35, 300, easeIn)
  gone(1.88)
  burst(1.88, who, 8)
  say(0.47, floor[1] - 40, floor[2] - 8)
  return 3
end

-- Candle ---------------------------------------------------------------------------------

local FACE = { win = "happy", luck = "gasp", close = "sad", tie = "flat", one = "sad" }

-- foot: { x, y }, the middle of the candle's foot; k: its size (1 = 200 high).
local function candle(kind, d, foot, k)
  local color = HEAD_COLOR[kind]
  local clip = layers.clip
  clip:ClearAllPoints()
  clip:SetPoint("BOTTOMLEFT", UIParent, "BOTTOMLEFT", foot[1] - 400 * k, foot[2])
  clip:SetSize(800 * k, 620 * k)
  originX.low, originY.low = foot[1] - 400 * k, foot[2]

  local glow = sprite("back", MEDIA .. "glow", 0, nil, true)
  local body = sprite("low", MEDIA .. "body", 1)
  local face = sprite("low", MEDIA .. FACE[kind], 2)
  local f1 = sprite("low", MEDIA .. "flame", 3)
  local f2 = kind == "tie" and sprite("low", MEDIA .. "flame", 3) or nil
  local smokes = {}

  -- The pose, written by the tweens below and drawn once a frame.
  local rise, hop, lean, sx, sy = -210, 0, 0, 1, 1
  local flame = { x = 0, w = 1, h = 1, deg = 0, alpha = 1 }
  local other = { x = 0, w = 1, h = 1, deg = 0, alpha = 1 }
  local shine = 0

  -- A point `lx, ly` of the candle (from its foot) on the screen.
  local function at(lx, ly)
    lx, ly = lx * sx, ly * sy
    local a = math.rad(-lean)
    return foot[1] + (lx * math.cos(a) - ly * math.sin(a)) * k, foot[2] + (lx * math.sin(a) + ly * math.cos(a) + rise + hop) * k
  end
  local function part(t, lx, ly, w, h)
    local x, y = at(lx, ly)
    place(t, x, y, w * sx * k, h * sy * k, lean)
  end
  local function drawFlame(t, f, flicker)
    local h = f.h * (1 + flicker)
    local x, y = at(f.x, 146)
    local a = math.rad(-(lean + f.deg))
    place(t, x - math.sin(a) * 28 * h * k, y + math.cos(a) * 28 * h * k, 56 * f.w * k, 56 * h * k, lean + f.deg, f.alpha)
  end
  local function draw()
    part(body, 0, 54, 80, 200)
    part(face, 0, 86, 32, 32)
    local flicker = math.sin(now * 23) * 0.035 + math.sin(now * 37) * 0.025
    drawFlame(f1, flame, flicker)
    if f2 then drawFlame(f2, other, -flicker) end
    local x, y = at(0, 165)
    local size = 520 * (0.5 + shine * 0.8) * k
    place(glow, x, y, size, size, 0, shine * 0.8)
  end

  local function burn(delay, dur, list)
    tween(delay, dur, function(u) flame.w, flame.h, flame.deg = keys(list, u) end, linear)
  end
  local function light(delay, dur, list)
    local l = {}
    for i, v in ipairs(list) do l[i] = { v } end
    tween(delay, dur, function(u) shine = keys(l, u) end, linear)
  end
  local function smoke(delay)
    for i = 0, 3 do
      after(delay + i * 0.11, function()
        local s = sprite("low", MEDIA .. "smoke", 4)
        smokes[#smokes + 1] = s
        local dx, dy = (i % 2 == 1 and 1 or -1) * (6 + i * 4), 50 + i * 16
        tween(0, 1, function(u)
          local x, y = at(dx * u, 154 + dy * u)
          place(s, x, y, mix(16, 38, u) * k, mix(16, 38, u) * k, 0, 0.7 * (1 - u))
        end)
      end)
    end
  end

  tween(0, 0.24, function(u) rise = mix(-210, 12, u) end)
  tween(0.24, 0.08, function(u) rise = mix(12, 0, u) end)
  if kind == "win" then
    burn(0.35, 1.3, { { 1, 1, 0 }, { 1.7, 2.9, 0 }, { 1.4, 2.2, 5 }, { 1.7, 2.7, -5 }, { 1.5, 2.3, 4 }, { 1.6, 2.6, 0 } })
    light(0.3, 1.2, { 0.3, 1, 0.8, 1, 0.85 })
    tween(0.42, 0.7, function(u) hop = keys({ { 0 }, { 16 }, { 0 }, { 10 }, { 0 } }, u) end, linear)
    after(0.42, function() rain(26, foot[1], foot[2] + 200 * k, 240, 260) end)
  elseif kind == "luck" then
    burn(0.3, 1.5, { { 1, 1, 0 }, { 0.5, 0.4, 20 }, { 0.7, 0.6, -20 }, { 0.3, 0.25, 10 }, { 0.35, 0.3, 0 }, { 1.4, 1.9, 0 }, { 1.2, 1.5, 0 } })
    light(0.3, 1.5, { 0.3, 0.1, 0.15, 0.05, 0.05, 0.8, 0.6 })
  elseif kind == "close" then
    burn(0.32, 1.3, { { 1, 1, 0 }, { 1.1, 1.5, 28 }, { 1.1, 1.4, 32 }, { 0.5, 0.4, 12 }, { 0.4, 0.35, 6 } })
    light(0.32, 1.3, { 0.4, 0.5, 0.4, 0.1 })
    tween(1.1, 0.7, function(u) lean = 7 * u end)
    after(1.2, function() face:SetTexture(MEDIA .. "squint") end)
  elseif kind == "tie" then
    local function split(f, x, last)
      tween(0.33, 0.45, function(u) f.x, f.w, f.h = x * u, mix(1, 0.8, u), mix(1, 0.8, u) end)
      tween(1.38, 0.45, function(u) f.w, f.h, f.alpha = mix(0.8, last, u), mix(0.8, last, u), last < 0.5 and 1 - u or 1 end)
    end
    split(flame, -17, 0.05)
    split(other, 17, 1.1)
    light(0.33, 1.5, { 0.4, 0.5, 0.5, 0.3 })
    smoke(1.6)
  else
    burn(0.36, 0.52, { { 1, 1, 0 }, { 0.9, 0.7, -18 }, { 1.1, 0.9, 18 }, { 0, 0, 0 } })
    light(0.36, 0.5, { 0.4, 0.3, 0 })
    smoke(0.82)
    after(0.85, function() face:SetTexture(MEDIA .. "shock") end)
    tween(0.9, 0.5, function(u) sx, sy = mix(1, 1.06, u), mix(1, 0.9, u) end)
  end
  tween(2.45, 0.36, function(u) rise, shine = mix(0, -420, u), shine * (1 - u) end, easeIn)
  tween(0, 2.82, draw, linear) -- after the tweens above, so it draws what they set
  after(2.84, function()
    release(glow); release(body); release(face); release(f1)
    if f2 then release(f2) end
    for _, s in ipairs(smokes) do release(s) end
  end)

  -- Its text: left of it, or right where there is no room.
  local left = foot[1] > 260
  local h, s = label("head", 22), label("sub", 14)
  local x, y = foot[1] + (left and -46 or 46) * k, foot[2] + 128 * k
  h:SetPoint(left and "BOTTOMRIGHT" or "BOTTOMLEFT", layers.top, "BOTTOMLEFT", x, y)
  s:SetPoint(left and "TOPRIGHT" or "TOPLEFT", layers.top, "BOTTOMLEFT", x, y - 3)
  h:SetTextColor(color[1], color[2], color[3])
  h:SetText(d.head)
  s:SetTextColor(1, 1, 1)
  s:SetText(d.sub)
  tween(0.33, 0.16, function(u) h:SetAlpha(u); s:SetAlpha(u) end)
  tween(2.45, 0.25, function(u) h:SetAlpha(1 - u); s:SetAlpha(1 - u); h:SetShown(u < 1); s:SetShown(u < 1) end)
  return 3
end

-- Running --------------------------------------------------------------------------------------

-- Ends whatever plays, at once.
function Art.Stop()
  tasks, coins = {}, {}
  local all = {}
  for t in pairs(used) do all[#all + 1] = t end
  for _, t in ipairs(all) do release(t) end
  for _, fs in pairs(labels) do fs:SetAlpha(0); fs:Hide() end
end

-- Plays effect d { kind, head, sub, icon, quality = { r, g, b } } instead of
-- the one that plays. mode: RollEffect.MODES; where: { from, bag, who = the
-- points { x, y } the item starts at, the bag button and the Winner, width =
-- the screen's }; foot: the middle of the candle's foot; size: the candle's
-- (1 = 200 high). Returns the seconds it takes.
function Art.Play(d, mode, where, foot, size)
  if not layers.top then makeLayers() end
  Art.Stop()
  local kind = d.kind
  local withCandle = mode == "candle" or (mode == "both" and (kind == "win" or kind == "one"))
  local len = 0
  if mode ~= "candle" then len = flight(kind, d, where, withCandle) end
  if withCandle then len = math.max(len, candle(kind, d, foot, size)) end
  return len
end

-- The sound file of a kind.
function Art.Sound(kind) return MEDIA .. kind .. ".ogg" end

function Art.Running() return #tasks > 0 or #coins > 0 end

-- Moves everything on by dt seconds (once a frame while Running).
function Art.Tick(dt)
  now = now + dt
  local list, keep = tasks, {}
  tasks = {}
  for _, t in ipairs(list) do
    if now >= t.at then
      local u = t.dur > 0 and math.min(1, (now - t.at) / t.dur) or 1
      t.fn(t.ease(u))
      if u < 1 then keep[#keep + 1] = t end
    else
      keep[#keep + 1] = t
    end
  end
  for _, t in ipairs(tasks) do keep[#keep + 1] = t end -- started by the ones above
  tasks = keep
  moveCoins(dt)
end
