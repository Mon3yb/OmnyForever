-- Arcade: Gadget Gauntlet on the game window's board (see GameWindow.lua): a Round is planned, then both
-- Waves are shown.
-- Both Lanes side by side, mine on the left: the path, nine Spots, the portal the Creeps come out of and the
-- workshop behind its wooden spikes. Under them what a Pick is made of: the chosen Spot (build, upgrade,
-- sell) and the Creeps to send, with their queue. All of it is drawn on the canvas and clicked there; only
-- Reset plan and Lock in are buttons of the window.
--
-- v.plan: { acts, queue (a plan of Core/Gauntlet.lua), after (my player with it applied), sel (the Spot chosen) }.
-- Nothing of it leaves the client before Lock in.
--
-- After both Picks the Waves run on both Lanes at once (Board.Playback). They are not kept as frames: the
-- board runs the rules' own steps again while it shows them (Gauntlet.Show), so many a frame as the speed asks
-- for, and ends where Resolve ended. Creeps are plain shapes in the colours of the send buttons: a Runner a
-- disc, a Swarm creep a small one, a Brute a square, a Flyer an arrowhead.
local _, ns = ...

local Gauntlet = ns.Gauntlet
local N = Gauntlet.N
local floor, sin, cos = math.floor, math.sin, math.cos

local Board = {}
ns.Boards = ns.Boards or {}
ns.Boards.gauntlet = Board

Board.TURN = "Round" -- what the window calls a turn of this game
Board.TOOLS_ALWAYS = true -- the speed buttons, against the Training Dummy, also while a Wave runs

-- Where things are, in the canvas's px. A Lane is drawn at S of the rules' size.
local S = 0.72
local LANE_W, LANE_H = N.WIDTH * S, N.HEIGHT * S
local LX, LY = { 6, 634 - LANE_W }, 40
local PY = 284 -- top of the two panels under the Lanes
local PX, PW = 6, 240 -- the Spot's panel
local QX, QW = 252, 382 -- the Creeps' panel
local PH = 180
local SPOT_R = 15 * S
local HIT_R = 16 -- a click this near a Spot means it

local TOWER_ORDER = { "arrow", "cannon", "frost", "arcane" }
local CREEP_ORDER = { "runner", "swarm", "brute", "flyer" }
local TOWER = {
  arrow = { name = "Arrow", icon = "INV_Weapon_Bow_07", color = { 0.85, 0.70, 0.35 }, text = "Fast, light shots. Hits Flyers." },
  cannon = { name = "Cannon", icon = "INV_Misc_Bomb_05", color = { 0.79, 0.45, 0.29 }, text = "Splash, cracks armour. Ground only." },
  frost = { name = "Frost", icon = "Spell_Frost_FrostNova", color = { 0.50, 0.77, 0.91 }, text = "Slows a group, Flyers too." },
  arcane = { name = "Arcane", icon = "Spell_Arcane_StarFire", color = { 0.73, 0.55, 0.96 }, text = "Heavy shot, ignores armour. Hits Flyers." },
}
local CREEP = {
  runner = { name = "Runner", icon = "INV_Gizmo_RocketBoot_01", color = { 0.94, 0.82, 0.29 } },
  swarm = { name = "Swarm", icon = "INV_Misc_Gear_01", color = { 0.56, 0.83, 0.35 } },
  brute = { name = "Brute", icon = "Ability_Mount_Kodo_01", color = { 0.66, 0.66, 0.71 } },
  flyer = { name = "Flyer", icon = "Ability_Hunter_Pet_Owl", color = { 0.44, 0.69, 1 } },
}
local HEART, SWORD, PLATE, COIN = "Suit_heart", "INV_Sword_04", "INV_Chest_Plate01", "INV_Misc_Coin_01"

local BG, GROUND, PATH_C, PANEL = { 0.105, 0.09, 0.075 }, { 0.17, 0.14, 0.11 }, { 0.35, 0.29, 0.22 }, { 0.165, 0.137, 0.11 }
local BUTTON, HOVER = { 0.23, 0.19, 0.15 }, { 0.31, 0.26, 0.20 }
local WHITE, CREAM, DIM, INK = { 1, 1, 1 }, { 0.92, 0.87, 0.80 }, { 0.64, 0.58, 0.50 }, { 0.105, 0.09, 0.075 }
local GOLD, GREEN, BLUE, VIOLET, PALE = { 0.94, 0.76, 0.29 }, { 0.44, 0.86, 0.44 }, { 0.44, 0.69, 1 }, { 0.60, 0.39, 0.90 }, { 0.96, 0.92, 1 }
local HEART_RED = { 0.88, 0.34, 0.29 }
local BLACK, HEALTH, SLOWED, CRACKED = { 0, 0, 0 }, { 0.44, 0.86, 0.44 }, { 0.50, 0.77, 0.91 }, { 1, 0.60, 0.29 }
-- A Creep's size in the rules' px (the prototype's), and how long a shot, a splash and a Life lost stay (s).
local CREEP_R = { runner = 5, swarm = 3, brute = 8, flyer = 6 }
local SHOT_FOR, SPLASH_FOR, HURT_FOR = 0.09, 0.18, 0.5
local MAX_FX = 80 -- on a Lane at once; what comes on top is not drawn
local SPEEDS = { 1, 2, 4 }
local EMPTY, EDGE = { 0.12, 0.10, 0.08 }, { 0.42, 0.35, 0.27 }
local STONE, WOOD, WOOD_LIGHT, WOOD_DARK = { 0.42, 0.38, 0.35 }, { 0.54, 0.37, 0.21 }, { 0.73, 0.54, 0.33 }, { 0.43, 0.29, 0.15 }
local WALL, ROOF, CHIMNEY, DOOR, SMOKE = { 0.48, 0.35, 0.23 }, { 0.71, 0.32, 0.23 }, { 0.35, 0.25, 0.19 }, { 0.105, 0.08, 0.06 }, { 0.78, 0.75, 0.71 }
local RED = ns.GameWindow.THEM
local ROUND = { round = true }
local FADED = { round = true, alpha = 0.35 }

-- A point of Lane i (1: mine, on the left) in px.
local function at(i, x, y) return LX[i] + x * S, LY + y * S end

-- The path's pieces with the way each runs, for the arrows on it.
local PIECES, PATH_LENGTH = {}, Gauntlet.PATH_LENGTH
do
  local start = 0
  for k = 1, #N.PATH - 1 do
    local x1, y1, x2, y2 = N.PATH[k][1], N.PATH[k][2], N.PATH[k + 1][1], N.PATH[k + 1][2]
    local way = x2 > x1 and "right" or x2 < x1 and "left" or y2 > y1 and "down" or "up"
    start = start + math.abs(x2 - x1) + math.abs(y2 - y1)
    PIECES[k] = { x1 = x1, y1 = y1, x2 = x2, y2 = y2, way = way, to = start }
  end
end

-- For the smoke test and whoever wants to click: the middle of a Spot of Lane i, of a row of the Spot's
-- panel (an empty Spot: the four Towers; a Tower: 2 upgrade, 3 sell), of a send button and of a queued Creep.
local function rowBox(n) return PX + 4, PY + 22 + (n - 1) * 37, PW - 8, 35 end -- four end 21 px above the panel's edge
local function sendBox(n) return QX + 4 + (n - 1) * 95, PY + 22, 91, 80 end
-- Queued Creeps stand in one row: up to twelve as large as ever, more of them closer and smaller.
local function chipStep(limit) return limit > 12 and floor(372 / limit) or 31 end
local function chipBox(n, limit)
  local step = chipStep(limit or 12)
  return QX + 6 + (n - 1) * step, PY + 108, step - 5 > 26 and 26 or step - 2, 26
end
local function middle(x, y, w, h) return x + w / 2, y + h / 2 end
function Board.Spot(i, spot) return at(i, N.SPOTS[spot][1], N.SPOTS[spot][2]) end
function Board.Row(n) return middle(rowBox(n)) end
function Board.Send(n) return middle(sendBox(n)) end
function Board.Chip(n, limit) return middle(chipBox(n, limit)) end

-- The plan ---------------------------------------------------------------------------

-- Whether my plan for the Round on the board is being made (or is made and waits for the other's).
local function planning(v)
  return v.me ~= nil and v.planned ~= nil and v.planned == v.state and not v.play and not v.state.winner
    and v.plan ~= nil and v.plan.acts ~= nil
end

-- The player of seat as the board shows it: mine with my plan applied, both with their Picks once those are
-- open, else as the Round began.
local function player(v, seat)
  if v.play then return v.play.last.planned[seat] end
  if seat == v.seat and planning(v) and v.plan.after then return v.plan.after end
  return v.state.p[seat]
end

-- The plan becomes acts and queue if that can be played; else it stays as it is.
local function replan(v, acts, queue)
  local after = Gauntlet.Apply(v.planned.p[v.seat], { acts = acts, queue = queue }, v.planned.round)
  if not after then return false end
  v.plan.acts, v.plan.queue, v.plan.after = acts, queue, after
  return true
end

local function with(list, item)
  local out = {}
  for i, x in ipairs(list) do out[i] = x end
  out[#out + 1] = item
  return out
end

local function build(v, spot, kind) return replan(v, with(v.plan.acts, { spot = spot, build = kind }), v.plan.queue) end
local function upgrade(v, spot) return replan(v, with(v.plan.acts, { spot = spot, up = true }), v.plan.queue) end

-- A Tower built this Round is taken back out of the plan with its upgrades: that gives all its gold back and
-- keeps the Pick short. One from an earlier Round loses this Round's upgrades the same way and is then sold.
local function sell(v, spot)
  local acts, built, kept = v.plan.acts, nil, {}
  for i, a in ipairs(acts) do if a.spot == spot and a.build then built = i end end
  for i, a in ipairs(acts) do
    local gone = a.spot == spot and ((built and i >= built) or (not built and a.up))
    if not gone then kept[#kept + 1] = a end
  end
  if not built then kept[#kept + 1] = { spot = spot, sell = true } end
  return replan(v, kept, v.plan.queue)
end

local function send(v, kind) return replan(v, v.plan.acts, with(v.plan.queue, kind)) end
local function unsend(v, n)
  local queue = {}
  for i, kind in ipairs(v.plan.queue) do if i ~= n then queue[#queue + 1] = kind end end
  return replan(v, v.plan.acts, queue)
end

function Board.Reset(v) v.plan = { acts = {}, queue = {} } end
function Board.Key() return "lanes" end

-- What can be clicked under the Lanes right now: { what, kind, n, x, y, w, h, off (greyed), cost or gain }.
local function controls(v)
  local list, plan = {}, v.plan
  local p, live = player(v, v.seat), v.canPlan
  local function add(c, x, y, w, h)
    c.x, c.y, c.w, c.h = x, y, w, h
    list[#list + 1] = c
  end
  if plan.sel then
    local tower = p.towers[plan.sel]
    if not tower then
      for n, kind in ipairs(TOWER_ORDER) do
        local cost = N.TOWERS[kind].cost
        add({ what = "build", kind = kind, cost = cost, off = not live or cost > p.gold }, rowBox(n))
      end
    else
      if tower.level < #N.UP_DMG then
        local cost = Gauntlet.UpCost(tower)
        add({ what = "up", cost = cost, off = not live or cost > p.gold }, rowBox(2))
      end
      add({ what = "sell", gain = Gauntlet.SellValue(tower), off = not live }, rowBox(3))
    end
  end
  local full = #plan.queue >= Gauntlet.SendLimit(v.planned.round)
  for n, kind in ipairs(CREEP_ORDER) do
    add({ what = "send", kind = kind, off = not live or full or N.CREEPS[kind].cost > p.gold }, sendBox(n))
  end
  local limit = Gauntlet.SendLimit(v.planned.round)
  for n, kind in ipairs(plan.queue) do add({ what = "chip", kind = kind, n = n, off = not live }, chipBox(n, limit)) end
  return list
end

local function inside(c, x, y) return x >= c.x and x < c.x + c.w and y >= c.y and y < c.y + c.h end

function Board.Down(v, x, y)
  if not planning(v) then return end
  local plan = v.plan
  for spot = 1, #N.SPOTS do
    local sx, sy = Board.Spot(1, spot)
    if (sx - x) * (sx - x) + (sy - y) * (sy - y) < HIT_R * HIT_R then
      plan.sel = spot
      return
    end
  end
  for _, c in ipairs(controls(v)) do
    if inside(c, x, y) then
      if c.off then return end
      if c.what == "build" then build(v, plan.sel, c.kind)
      elseif c.what == "up" then upgrade(v, plan.sel)
      elseif c.what == "sell" then sell(v, plan.sel)
      elseif c.what == "send" then send(v, c.kind)
      else unsend(v, c.n) end
      return
    end
  end
  if y < PY then plan.sel = nil end -- a click beside the Spots lets go of the chosen one
end

function Board.Move() end

-- How fast the Waves are shown: what both agreed on, or, against the Training Dummy, what I last chose in
-- this match.
local pace = {}
local function speedOf(v)
  local agreed = v.state and v.state.speed or N.WAVE_SPEED
  if not v.practice then return agreed end
  if pace.id ~= v.id then pace.id, pace.speed = v.id, agreed end
  return pace.speed
end

-- Against the Training Dummy: how fast the Waves are shown, also to be changed while one runs. Then Reset plan.
function Board.Tools(v)
  local list = {}
  if v.practice and v.state and not v.state.winner then
    local now = speedOf(v)
    for _, speed in ipairs(SPEEDS) do
      list[#list + 1] = { text = "x" .. speed, width = 34, on = speed == now,
        tip = "How fast the Waves are shown. Yours to change against the Training Dummy, also while one runs.",
        click = function()
          pace.id, pace.speed = v.id, speed
          ns.GameWindow.Refresh()
        end }
    end
  end
  local plan = v.plan
  if v.canPlan and plan and plan.acts then
    list[#list + 1] = { text = "Reset plan", width = 90, tip = "Puts this Round back to its start: nothing built, nothing sent.",
      off = not (plan.acts[1] or plan.queue[1]), click = function()
        Board.Reset(v)
        v.Changed()
      end }
  end
  return list
end

-- Lock in may send an empty plan (save the gold), but an empty one kept for when the time runs out counts
-- as a missed Round: the Session gets nil for it.
function Board.Choice(v) return v.plan.acts and Gauntlet.Encode(v.plan) or nil end
function Board.Draft(v) return v.plan.acts and Gauntlet.Draft(v.plan) or nil end

-- "Round 3: You lost 2 Lives, Bob lost none."
local function lost(v, last)
  local function part(seat, none)
    local n = last.waves[seat].lives
    return v.Name(seat) .. " lost " .. (n == 0 and none or n == 1 and "1 Life" or n .. " Lives")
  end
  return "Round " .. last.round .. ": " .. part(v.seat, "no Lives") .. ", " .. part(3 - v.seat, "none") .. "."
end

-- Short: the window adds "<name> has locked in." to it on the same line.
function Board.Hint() return "Build on your Spots, send Creeps down the other Lane." end
function Board.Tip(v)
  if v.last and v.last.after == v.state then return lost(v, v.last) end
  return "Each Creep sent raises your Income. Plans stay hidden until both lock in. Unspent gold is kept."
end

function Board.Score(v)
  local st = v.state
  local round = st.winner and st.round - 1 or st.round
  -- No "of 15": the match goes on until somebody has no Lives left, and Round 15 is rarely reached.
  local enrage = Gauntlet.Enrage(round)
  return "", "Round " .. round .. (enrage > 0 and "   ENRAGE +" .. enrage or ""), ""
end

-- Both Waves of a Round, shown as they run: .show is the rules' own (Gauntlet.Show, its lanes by seat), .fx
-- by seat what flashes on a Lane: { x1, y1, x2, y2 } a shot, { x, y, r } a splash, { hurt } a Life lost; each
-- with color, ttl and life (seconds left, and of how many).
function Board.Playback(v, last)
  local show = Gauntlet.Show(last)
  local p = { last = last, index = 1, show = show, fx = { {}, {} }, over = false, done = false }
  local function flash(seat, f, life)
    local list = p.fx[seat]
    if #list >= MAX_FX then return end
    f.ttl, f.life = life, life
    list[#list + 1] = f
  end
  for seat = 1, 2 do
    show.lanes[seat].onShot = function(tower, creep, def)
      local color = TOWER[tower.type].color
      flash(seat, { x1 = tower.x, y1 = tower.y, x2 = creep.x, y2 = creep.y, color = color }, SHOT_FOR)
      if def.splash then flash(seat, { x = creep.x, y = creep.y, r = def.splash, color = color }, SPLASH_FOR) end
    end
  end
  function p.Advance(self, dt)
    self.started = true
    for seat = 1, 2 do
      local list, n = self.fx[seat], 0
      for i = 1, #list do
        local f = list[i]
        list[i] = nil
        f.ttl = f.ttl - dt
        if f.ttl > 0 then
          n = n + 1
          list[n] = f
        end
      end
    end
    local lives = { floor(show.lanes[1].leak), floor(show.lanes[2].leak) }
    Gauntlet.Advance(show, dt, v.practice and speedOf(v) or nil)
    for seat = 1, 2 do
      if floor(show.lanes[seat].leak) > lives[seat] then flash(seat, { hurt = true, color = RED }, HURT_FOR) end
    end
    if show.over and not self.over then
      self.over = true
      v.Say(lost(v, last))
    end
    -- Against the Training Dummy the Round ends when this showing does, whatever speed was agreed.
    if v.practice and v.RevealIn then v.RevealIn(show.ends - show.shown) end
    self.done = show.done
  end
  return p
end

function Board.Event() end

-- The still part ---------------------------------------------------------------------

local function rect(g, i, x, y, w, h, color, z)
  local px, py = at(i, x, y)
  g:Rect(px, py, w * S, h * S, color, 1, z)
end

-- The workshop the Creeps must not reach, behind a row of wooden spikes.
local function workshop(g, i)
  local ex, ey = N.WIDTH, N.PATH[#N.PATH][2]
  local function stake(x, y, h)
    rect(g, i, x - 2.5, y - h, 5, h, WOOD, 5)
    local px, py = at(i, x, y - h - 3)
    g:Arrow(px, py, 7, "up", WOOD_LIGHT, 1, 6)
  end
  for k = 0, 3 do
    stake(ex - 62 + k * 7, ey - 15, 13 + (k % 2) * 3)
    stake(ex - 62 + k * 7, ey + 36, 13 + ((k + 1) % 2) * 3)
  end
  rect(g, i, ex - 66, ey - 22, 29, 2, WOOD_DARK, 6)
  rect(g, i, ex - 66, ey + 29, 29, 2, WOOD_DARK, 6)
  for _, side in ipairs({ -1, 1 }) do -- slanted spikes that point at the Creeps
    for k = 0, 1 do
      local bx, by = ex - 70 - k * 9, ey + side * 17
      local x1, y1 = at(i, bx + 8, by + side * 7)
      local x2, y2 = at(i, bx - 4, by - side * 2)
      g:Line(x1, y1, x2, y2, 2.5, WOOD_LIGHT, 1, 6)
    end
  end
  rect(g, i, ex - 12, ey - 44, 7, 14, CHIMNEY, 5)
  rect(g, i, ex - 34, ey - 22, 34, 44, WALL, 5)
  for k = 0, 4 do -- the roof, in steps
    local left = ex - 39 + k * 4.4
    rect(g, i, left, ey - 26 - k * 4, ex + 1 - left - k * 3.6, 4, ROOF, 6)
  end
  rect(g, i, ex - 34, ey - 9, 8, 18, DOOR, 6) -- the door, facing the path
  local px, py = at(i, ex - 13, ey - 6)
  g:File("Gear", px, py, 12, GOLD, 1, 7)
end

function Board.Back(_, g)
  g:Rect(0, 0, 640, 470, BG, 1, 1)
  for i = 1, 2 do
    g:Rect(LX[i], LY, LANE_W, LANE_H, GROUND, 1, 2)
    for _, s in ipairs(PIECES) do
      local left, right = math.max(0, math.min(s.x1, s.x2) - 12), math.min(N.WIDTH, math.max(s.x1, s.x2) + 12)
      local top, bottom = math.min(s.y1, s.y2) - 12, math.max(s.y1, s.y2) + 12
      rect(g, i, left, top, right - left, bottom - top, PATH_C, 3)
    end
    -- The stone frame of the portal.
    local y = N.PATH[1][2]
    rect(g, i, 0, y - 26, 5, 52, STONE, 4)
    rect(g, i, 0, y - 29, 22, 6, STONE, 4)
    rect(g, i, 0, y + 23, 22, 6, STONE, 4)
    workshop(g, i)
  end
end

-- Every frame --------------------------------------------------------------------------

local function text(g, s, x, y, size, color, alpha, anchor) g:Text(s, x, y, size, color, alpha or 1, 27, anchor or "LEFT") end

-- Arrowheads that run along the path the way the Creeps walk, and the Flyers' line moving the same way.
-- Only while a Round is planned: in the Wave the Creeps show the way.
local function flow(g, i, now)
  for d = (now * 24) % 10, Gauntlet.FLY_LENGTH - 4, 10 do
    local x1, y1 = at(i, Gauntlet.FlyAt(d))
    local x2, y2 = at(i, Gauntlet.FlyAt(d + 4))
    g:Line(x1, y1, x2, y2, 2, BLUE, 0.4, 4)
  end
  local k = 1
  for d = 30 + (now * 26) % 34, PATH_LENGTH - 40, 34 do
    while PIECES[k].to < d do k = k + 1 end
    local x, y = at(i, Gauntlet.At(d))
    g:Arrow(x, y, 8, PIECES[k].way, CREAM, 0.45, 5)
  end
end

local function portal(g, i, now)
  local x, y = at(i, 14, N.PATH[1][2])
  g:Icon("Spell_Arcane_PortalStormWind", x, y, 30, 12, ROUND)
  local pulse = 0.5 + 0.5 * sin(now * 3)
  g:ThinRing(x, y, 15 + 2 * pulse, VIOLET, 0.5 + 0.3 * pulse, 13)
  for k = 0, 3 do
    local a, r = now * 1.7 + k * 1.57, 0.55 + 0.4 * sin(now * 2 + k)
    g:Rect(x + cos(a) * 9 * r - 1, y + sin(a) * 13 * r - 1, 2, 2, PALE, 1, 14)
  end
end

local function smoke(g, i, now)
  for k = 0, 2 do
    local ph = (now * 0.5 + k / 3) % 1
    local x, y = at(i, N.WIDTH - 8 + ph * 6, N.PATH[#N.PATH][2] - 46 - ph * 22)
    g:Disc(x, y, (3 + ph * 4) * S, SMOKE, 0.5 * (1 - ph), 12)
  end
end

-- A Lane's Spots and Towers; sel: the Spot chosen on it.
local function spots(g, i, towers, sel)
  for k = 1, #N.SPOTS do
    local x, y = Board.Spot(i, k)
    local tower = towers[k]
    if sel == k then
      local r = (tower and N.TOWERS[tower.type].range or 90) * S
      g:Disc(x, y, r, GOLD, 0.08, 2)
      g:ThinRing(x, y, r, GOLD, 0.5, 3)
    end
    if not tower then
      g:Disc(x, y, SPOT_R, EMPTY, 1, 8)
      if sel == k then g:Ring(x, y, SPOT_R, GOLD, 1, 9) else g:DashRing(x, y, SPOT_R, EDGE, 1, 9) end
    else
      g:Disc(x, y, SPOT_R, TOWER[tower.type].color, 1, 8)
      g:Icon(TOWER[tower.type].icon, x, y, 2 * SPOT_R - 4, 9, ROUND)
      g:Ring(x, y, SPOT_R, sel == k and WHITE or INK, 1, 10)
      for l = 1, tower.level do g:Rect(x - 8 + (l - 1) * 6, y + SPOT_R + 2, 4, 4, WHITE, 1, 11) end
      if tower.fresh > 0 then g:ThinRing(x, y, SPOT_R + 3, GOLD, 1, 11) end -- built or upgraded this Round
    end
  end
end

-- The Wave on Lane i as it stands: every Creep in its shape, with a health bar once it is hurt, a blue ring
-- while it is slowed and an orange dashed one while its armour is cracked; then what flashes: shots as short
-- lines, a splash as a ring, a red ring at the workshop's door for a Life lost.
local function wave(g, i, lane, fx)
  local t = lane.t
  for _, c in ipairs(lane.creeps) do
    local x, y = at(i, c.x, c.y)
    local r, color = CREEP_R[c.kind] * S, CREEP[c.kind].color
    if c.kind == "brute" then
      g:Rect(x - r - 1, y - r - 1, 2 * r + 2, 2 * r + 2, INK, 1, 17)
      g:Rect(x - r, y - r, 2 * r, 2 * r, color, 1, 18)
    elseif c.fly then
      g:Arrow(x, y, 2 * r + 5, "right", INK, 1, 19)
      g:Arrow(x, y, 2 * r + 2, "right", color, 1, 20)
    else
      g:Disc(x, y, r + 1, INK, 1, 17)
      g:Disc(x, y, r, color, 1, 18)
    end
    if t < c.slowUntil then g:ThinRing(x, y, r + 2, SLOWED, 1, 21) end
    if t < c.crackUntil then g:DashRing(x, y, r + 4, CRACKED, 1, 21) end
    if c.hp < c.max then
      local w = 16 * S
      g:Rect(x - w / 2, y - r - 5, w, 2, BLACK, 1, 22)
      g:Rect(x - w / 2, y - r - 5, w * c.hp / c.max, 2, HEALTH, 1, 23)
    end
  end
  for _, f in ipairs(fx) do
    local a = f.ttl * 8
    if a > 1 then a = 1 end
    if f.hurt then
      local x, y = at(i, N.WIDTH - 34, N.PATH[#N.PATH][2])
      g:Ring(x, y, (10 + 16 * (1 - f.ttl / f.life)) * S, f.color, f.ttl / f.life, 24)
    elseif f.r then
      local x, y = at(i, f.x, f.y)
      g:ThinRing(x, y, f.r * S, f.color, a, 24)
    else
      local x1, y1 = at(i, f.x1, f.y1)
      local x2, y2 = at(i, f.x2, f.y2)
      g:Line(x1, y1, x2, y2, 2, f.color, a, 24)
    end
  end
end

-- Over a Lane: whose it is, Lives, gold and the gold the next Round brings.
local function header(v, g, i, seat, p, round)
  local x = LX[i]
  local _, edge = v.Colors(seat)
  text(g, v.Whose(seat, "Lane"), x + 2, 10, 13, edge)
  local cost = v.play and floor(v.play.show.lanes[seat].leak) or 0 -- the Lives the Wave has cost so far
  if cost > 0 then
    text(g, "-" .. cost .. (cost == 1 and " Life" or " Lives"), x + LANE_W - 2, 10, 13, RED, 1, "RIGHT")
  else
    -- Short: beside "<Training Dummy>'s Lane" a longer line ran into the name.
    text(g, v.Whose(3 - seat, "Creeps"), x + LANE_W - 2, 10, 11, DIM, 1, "RIGHT")
  end
  g:File(HEART, x + 10, 28, 15, HEART_RED, 1, 16)
  text(g, tostring(p.lives > cost and p.lives - cost or 0), x + 21, 28, 14, cost > 0 and RED or WHITE)
  g:Icon(COIN, x + 62, 28, 14, 16, ROUND)
  text(g, tostring(p.gold), x + 73, 28, 14, GOLD)
  if not v.state.winner then
    local income = Gauntlet.Gold(p, round)
    for _, kind in ipairs(p.queue or {}) do income = income + N.CREEPS[kind].income end -- what I am about to send counts already
    text(g, "+" .. floor(income) .. " next Round", x + 125, 28, 12, DIM)
  end
end

local function box(g, c, hover)
  g:Rect(c.x, c.y, c.w, c.h, hover and HOVER or BUTTON, c.off and 0.5 or 1, 15)
end

local function leak(def) return def.leak < 1 and "1/2 each" or tostring(def.leak) end

-- The panels under the Lanes while I plan.
local function panels(v, g, p)
  local plan, round = v.plan, v.planned.round
  local mx, my
  if v.canPlan and v.canvas then mx, my = v.canvas:Mouse() end
  local sel = plan.sel
  local tower = sel and p.towers[sel]
  if not sel then
    text(g, "Build", PX + 8, PY + 11, 12, DIM)
    text(g, "Click one of the nine round Spots on", PX + 8, PY + 40, 12, DIM)
    text(g, "your Lane to build, upgrade or sell.", PX + 8, PY + 56, 12, DIM)
  elseif not tower then
    text(g, "Spot " .. sel .. ": build a Tower", PX + 8, PY + 11, 12, DIM)
  else
    local def, look = N.TOWERS[tower.type], TOWER[tower.type]
    text(g, look.name .. ", level " .. tower.level, PX + 8, PY + 11, 13, look.color)
    text(g, look.text, PX + 8, PY + 30, 11, DIM)
    text(g, string.format("Damage %.0f, %s shots a second, range %d.", def.dmg * N.UP_DMG[tower.level], tostring(def.rate), def.range),
      PX + 8, PY + 46, 11, DIM)
  end
  text(g, "Send Creeps to " .. v.Whose(3 - v.seat, "Lane"):gsub("^Your", "your"), QX + 8, PY + 11, 12, DIM)
  text(g, #plan.queue .. " of " .. Gauntlet.SendLimit(round), QX + QW - 8, PY + 11, 12, DIM, 1, "RIGHT")

  for _, c in ipairs(controls(v)) do
    local a = c.off and 0.4 or 1
    local hover = mx and not c.off and inside(c, mx, my)
    if c.what == "build" then
      local look = TOWER[c.kind]
      box(g, c, hover)
      g:Icon(look.icon, c.x + 18, c.y + 17.5, 26, 16, c.off and FADED or ROUND)
      text(g, look.name, c.x + 38, c.y + 10, 13, look.color, a)
      text(g, look.text, c.x + 38, c.y + 25, 10, DIM, a)
      text(g, tostring(c.cost), c.x + c.w - 8, c.y + 10, 13, GOLD, a, "RIGHT")
    elseif c.what == "up" then
      box(g, c, hover)
      text(g, "Upgrade to level " .. tower.level + 1, c.x + 10, c.y + 17.5, 13, CREAM, a)
      text(g, tostring(c.cost), c.x + c.w - 8, c.y + 17.5, 13, GOLD, a, "RIGHT")
    elseif c.what == "sell" then
      box(g, c, hover)
      text(g, "Sell", c.x + 10, c.y + 17.5, 13, CREAM, a)
      text(g, "+" .. c.gain, c.x + c.w - 8, c.y + 17.5, 13, GOLD, a, "RIGHT")
    elseif c.what == "send" then
      local def, look = N.CREEPS[c.kind], CREEP[c.kind]
      box(g, c, hover)
      g:Icon(look.icon, c.x + 14, c.y + 14, 20, 16, c.off and FADED or ROUND)
      text(g, look.name .. (def.count and " x" .. def.count or ""), c.x + 28, c.y + 14, 12, look.color, a)
      text(g, def.cost .. " gold", c.x + 6, c.y + 31, 11, GOLD, a)
      text(g, "+" .. tostring(def.income) .. " Income", c.x + 6, c.y + 44, 11, GREEN, a)
      -- The Lives it costs the defender are its damage, so a sword; armour is a breastplate. Each on a line
      -- of its own: "1/2 each" beside the breastplate ran into it.
      g:Icon(SWORD, c.x + 12, c.y + 58, 12, 16, c.off and FADED or ROUND)
      text(g, leak(def), c.x + 21, c.y + 58, 11, CREAM, a)
      g:Icon(PLATE, c.x + 12, c.y + 71, 12, 16, c.off and FADED or ROUND)
      text(g, tostring(def.armour), c.x + 21, c.y + 71, 11, CREAM, a)
    else -- a queued Creep
      local look = CREEP[c.kind]
      local x, y = middle(c.x, c.y, c.w, c.h)
      local r = c.w / 2
      g:Disc(x, y, r, look.color, 1, 15)
      g:Icon(look.icon, x, y, r * 1.7, 16, ROUND)
      if hover then g:Ring(x, y, r, WHITE, 1, 17) end
    end
  end
  if plan.queue[1] then
    text(g, "They walk in this order, left first. Click one to take it back.", QX + 8, PY + 146, 10, DIM)
  else
    text(g, "Nothing queued yet. Each Creep you send raises your Income for good.", QX + 8, PY + 121, 10, DIM)
  end
  local sent = v.state.p[3 - v.seat].sent
  if round > 1 then
    text(g, "Sent to you last Round:" .. (sent[1] and "" or " nothing"), QX + 8, PY + 166, 10, DIM)
    local step = #sent > 14 and floor(238 / #sent) or 17 -- a long send closer together, so that it ends in the panel
    for n, kind in ipairs(sent) do g:Icon(CREEP[kind].icon, QX + 138 + (n - 1) * step, PY + 166, 15, 16, ROUND) end
  end
end

-- Under the Lanes once both Picks are open (or when I only watch): what each side sent.
local function sentBy(v, g)
  local last = v.play and v.play.last or v.last
  if not last then
    if not v.state.winner then text(g, "Both are planning their Round.", QX + 8, PY + 11, 12, DIM) end
    return
  end
  text(g, "Round " .. last.round, PX + 8, PY + 11, 13, CREAM)
  local show = v.play and v.play.show
  if show then
    text(g, show.over and "Both Waves are over." or "Both Waves run at once.", PX + 8, PY + 30, 11, DIM)
    if not show.over then
      text(g, "Speed x" .. show.speed .. (v.practice and "" or ", as agreed"), PX + 8, PY + 52, 12, CREAM)
      if show.fast then -- the fast-forward sign: the Wave has been shown for long, the rest runs faster
        local pulse = 0.65 + 0.35 * sin(GetTime() * 8)
        g:Arrow(PX + 16, PY + 80, 16, "right", GOLD, pulse, 16)
        g:Arrow(PX + 27, PY + 80, 16, "right", GOLD, pulse, 16)
        text(g, "Fast forward x" .. N.FAST, PX + 42, PY + 80, 14, GOLD)
        text(g, "A long Wave: the rest is shown faster.", PX + 8, PY + 100, 10, DIM)
      end
    end
  end
  -- What the Round cost is said once its Waves are over, not before.
  text(g, (not show or show.over) and lost(v, last) or "Round " .. last.round .. ": the Waves are running.", QX + 8, PY + 11, 12, CREAM)
  for n, seat in ipairs({ v.seat, 3 - v.seat }) do
    -- The Creeps go on a line of their own, under the name: beside it a long name ran into them.
    local y = PY - 10 + n * 48
    local queue = last.planned[seat].queue
    text(g, v.Name(seat) .. " sent" .. (queue[1] and "" or " nothing"), QX + 8, y, 12, DIM)
    local step = #queue > 16 and floor(360 / #queue) or 22
    for k, kind in ipairs(queue) do
      g:Disc(QX + 18 + (k - 1) * step, y + 21, 10 > step / 2 and step / 2 or 10, CREEP[kind].color, 1, 15)
      g:Icon(CREEP[kind].icon, QX + 18 + (k - 1) * step, y + 21, 17 > step - 1 and step - 1 or 17, 16, ROUND)
    end
  end
end

function Board.Draw(v, g)
  local now = GetTime()
  local mine = planning(v)
  local round = v.play and v.play.last.round or v.state.round
  local moving = not v.play and not v.state.winner
  for i = 1, 2 do
    local seat = i == 1 and v.seat or 3 - v.seat
    local p = player(v, seat)
    header(v, g, i, seat, p, round)
    if moving then flow(g, i, now) end
    portal(g, i, now)
    smoke(g, i, now)
    spots(g, i, p.towers, i == 1 and mine and v.plan.sel or nil)
    if v.play then wave(g, i, v.play.show.lanes[seat], v.play.fx[seat]) end
  end
  -- The panels lie over the range of a chosen Spot near the lower edge.
  g:Rect(0, PY - 6, 640, 470 - PY + 6, BG, 1, 6)
  g:Rect(PX, PY, PW, PH, PANEL, 1, 7)
  g:Rect(QX, PY, QW, PH, PANEL, 1, 7)
  if mine then panels(v, g, player(v, v.seat)) else sentBy(v, g) end
end
