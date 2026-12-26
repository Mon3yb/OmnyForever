-- Arcade: Boomtown Brawl on the game window's board (see GameWindow.lua).
local _, ns = ...

local Boom, Sim = ns.Boom, ns.Sim
local floor, sqrt = math.floor, math.sqrt

local Board = {}
ns.Boards = ns.Boards or {}
ns.Boards.boom = Board

local SEA, COLS = Boom.SEA, Boom.COLS
local ICON = { ball = "INV_Misc_Bomb_08", chicken = "Spell_Magic_PolymorphChicken", sheep = "Spell_Nature_Polymorph",
  fish = "INV_Misc_Head_Murloc_01", minnow = "INV_Misc_Head_Murloc_01", gnome = "INV_Misc_Head_Gnome_01", mole = "INV_Pick_02" }
local SHORT = { ball = "Ball", chicken = "Chicken", sheep = "Sheep", fish = "Murlocs", gnome = "Gnome", mole = "Mole" }
local WHITE, AMBER, DARK, WATER = { 1, 1, 1 }, { 1, 0.88, 0.54 }, { 0.16, 0.15, 0.19 }, { 0.56, 0.82, 1 }
local RED = ns.GameWindow.THEM

function Board.Reset(v)
  local aim = v.state.aim[v.seat]
  v.plan = { ammo = "ball", roll = 0, x = aim[1], y = aim[2] }
end

function Board.Key(v)
  return v.state.round .. (v.play and "play" .. (v.scratch.booms or 0) or "")
end

function Board.Back(v, g)
  for i = 0, 57 do
    local f = i / 57
    g:Rect(-20, -20 + i * 8, 680, 8, { 0.16 + 0.59 * f, 0.14 + 0.30 * f, 0.32 + 0.03 * f }, 1, 1)
  end
  local h = v.play and v.scratch.h or v.state.h
  -- The ground, columns of the same height in one piece.
  local from = 0
  for c = 1, COLS do
    if c == COLS or h[c] ~= h[from] then
      if h[from] > 0 then
        g:Rect(from * 4, SEA - h[from], (c - from) * 4, h[from], { 0.42, 0.30, 0.20 }, 1, 3)
        g:Rect(from * 4, SEA - h[from], (c - from) * 4, math.min(5, h[from]), { 0.44, 0.61, 0.29 }, 1, 4)
      end
      from = c
    end
  end
  g:Rect(-20, SEA, 680, 60, { 0.14, 0.31, 0.49 }, 1, 5)
  -- My last shot, to aim by.
  if not v.play and v.last and v.last.after == v.state then
    for i = 1, #v.last.frames, 6 do
      for _, b in ipairs(v.last.frames[i]) do
        if b[4] == v.seat then g:Rect(b[1] - 1, b[2] - 1, 3, 3, WHITE, 0.4, 6) end
      end
    end
  end
end

local function gun(v, g, seat, col, y, hp, ax, ay)
  local x = col * 4 + 2
  if hp <= 0 then return g:Icon("INV_Misc_Bone_HumanSkull_01", x, math.min(430, y), 26, 10, { round = true }) end
  local fill, edge = v.Colors(seat)
  local d = sqrt(ax * ax + ay * ay)
  if d == 0 then d = 1 end
  g:Line(x, y - 6, x + ax / d * 22, y - 6 + ay / d * 22, 9, DARK, 1, 9)
  g:Disc(x, y - 2, 12, fill, 1, 10)
  g:Ring(x, y - 2, 13, edge, 1, 11)
  g:Rect(x - 21, y + 13, 42, 6, DARK, 1, 12)
  g:Rect(x - 20, y + 14, 40 * hp / (v.state.health or Boom.HP), 4, edge, 1, 13)
end

function Board.Draw(v, g)
  local st, f = v.state, v.frame
  local now = GetTime()
  for k = 0, 13 do g:Rect((k * 53 + now * 25) % 700 - 30, SEA + 5 + (k % 3) * 8, 22, 2, { 0.31, 0.53, 0.72 }, 1, 7) end
  local wind = st.wind
  if wind == 0 then
    g:Text("No wind", 320, 20, 15, WHITE)
  else
    g:Text("Wind " .. math.abs(wind), 320, 20, 15, WHITE)
    g:Arrow(320 + (wind > 0 and 42 or -42), 20, 12, wind > 0 and "right" or "left", WHITE, 1, 27)
    for k = 0, 5 do g:Rect((k * 113 + now * 20 * wind) % 680 - 20, 45 + k * 21, 8 + math.abs(wind) * 5, 2, WHITE, 0.35, 7) end
  end
  if v.play then
    if not f then return end
    for seat = 1, 2 do
      local c = f.guns[seat]
      local sunk = v.play.over and v.last.after.guns[seat].hp <= 0
      local aim = v.last.after.aim[seat]
      gun(v, g, seat, c.col, v.play.started and c.y or SEA - st.h[c.col] - 8, sunk and 0 or c.hp, aim[1], aim[2])
    end
    if v.play.started and not v.play.over then
      for _, b in ipairs(f) do
        if b[3] == "ball" then g:Disc(b[1], b[2] - 2, 6, DARK, 1, 15); g:Ring(b[1], b[2] - 2, 7, WHITE, 0.6, 16)
        else g:Icon(ICON[b[3]], b[1], b[2] - 5, b[3] == "minnow" and 14 or 22, 15, { round = true, flip = b[5] < 0 }) end
      end
    end
    return
  end
  for seat = 1, 2 do
    -- Only on the state it was made for: once the Duel is over or called off, the plan is
    -- from the turn before, and that turn may have moved the cannon.
    local c, aim, plan = st.guns[seat], st.aim[seat], seat == v.seat and st == v.planned and v.plan or nil
    local col = plan and plan.roll and Boom.Rolled(st, seat, plan.roll) or c.col
    local ax, ay = plan and plan.x or aim[1], plan and plan.y or aim[2]
    gun(v, g, seat, col, SEA - st.h[col] - 8, c.hp, ax, ay)
    if plan and plan.x and c.hp > 0 and not st.winner then
      local x, y = Boom.Muzzle(st.h, col)
      g:Line(x, y, x + ax, y + ay, 2, WHITE, 0.7, 14)
      g:Text(floor(sqrt(ax * ax + ay * ay) / Boom.POWER * 100 + 0.5) .. "%", x + ax, y + ay - 12, 13, WHITE)
      for i, dot in ipairs(Boom.Preview(st, seat, plan, 34)) do
        if i % 4 == 0 then g:Rect(dot[1] - 2, dot[2] - 2, 4, 4, AMBER, 1, 15) end
      end
    end
  end
end

function Board.Down(v, x, y) Board.Move(v, x, y) end

function Board.Move(v, x, y)
  local plan = v.plan
  local mx, my = Boom.Muzzle(v.state.h, v.state.guns[v.seat].col + plan.roll)
  local ax, ay = Sim.Cut(x - mx, y - my, Boom.POWER)
  if ax * ax + ay * ay > 144 then plan.x, plan.y = ax, ay end
end

function Board.Tools(v)
  local plan, list = v.plan, {}
  local function roll(n)
    local to = plan.roll + n
    list[#list + 1] = { text = n < 0 and "<< Roll" or "Roll >>", width = 62, tip = "Up to 6 steps before you fire.",
      off = Boom.Rolled(v.state, v.seat, to) == nil, click = function()
        plan.roll = to
        v.Changed()
      end }
  end
  roll(-2)
  for _, ammo in ipairs(v.state.hands[v.seat]) do
    list[#list + 1] = { text = SHORT[ammo], icon = ICON[ammo], width = 84, on = plan.ammo == ammo,
      tip = Boom.AMMO[ammo].name .. ": " .. Boom.AMMO[ammo].tip, click = function()
        plan.ammo = ammo
        v.Changed()
      end }
  end
  roll(2)
  return list
end

function Board.Choice(v) return Boom.Encode(v.plan) end
function Board.Hint() return "Drag from your cannon to aim, pick your ammo, roll if you want to dodge." end
function Board.Tip(v) return Boom.AMMO[v.plan.ammo].name .. ": " .. Boom.AMMO[v.plan.ammo].tip end

function Board.Score(v)
  local function health(seat)
    local hp = v.state.guns[seat].hp
    if v.play and v.play.started and v.frame then hp = v.frame.guns[seat].hp end
    if v.play and v.play.over then hp = v.last.after.guns[seat].hp end
    return hp .. " health"
  end
  return health(v.seat), "Turn " .. v.state.round .. " of " .. (v.state.rounds or Boom.ROUNDS), health(3 - v.seat)
end

function Board.Event(v, e)
  local c = v.canvas
  if e.k == "boom" then
    v.scratch.h, v.scratch.booms = e.h, (v.scratch.booms or 0) + 1
    v.Sound("boom")
    c:Shake(e.r / 3)
    c:Burst(e.x, e.y, e.r, AMBER, e.r / 3)
  elseif e.k == "hit" then
    local own = e.seat == e.by
    c:Float((own and "OWN GOAL -" or "-") .. e.damage, e.x, e.y - 34, own and AMBER or RED)
    if e.by ~= 0 then
      v.Say(v.Whose(e.by, "shot") .. " hit " .. (own and "its own cannon" or v.Whose(e.seat, "cannon"):gsub("^Your", "your")) .. " for " .. e.damage .. ".")
    end
  elseif e.k == "clang" then
    v.Sound("clang")
    c:Float("CLANG", e.x, e.y - 20, AMBER)
    v.Say("The shots hit each other in mid-air.")
  elseif e.k == "splash" then
    v.Sound("splash")
    c:Float("SPLASH", e.x, 420, WATER)
    c:Burst(e.x, 436, 14, WATER, 6)
  elseif e.k == "gone" then c:Float("GOODBYE", e.x, 60, WHITE)
  elseif e.k == "split" then
    v.Sound("pop")
    c:Float("MRGLGL", e.x, e.y, { 0.56, 0.88, 0.78 })
  elseif e.k == "land" then v.Sound("bonk")
  elseif e.k == "sunk" then
    v.Sound("splash")
    c:Float("SUNK", e.x, 400, WATER)
    c:Burst(e.x, 436, 30, WATER, 9)
    v.Say(v.Whose(e.seat, "cannon") .. " had no ground left and sank.")
  end
end
