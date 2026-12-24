-- Arcade: Tauren Air Hockey on the game window's board (see GameWindow.lua).
local _, ns = ...

local Hockey, Sim = ns.Hockey, ns.Sim

local Board = {}
ns.Boards = ns.Boards or {}
ns.Boards.hockey = Board

local L, R, T, B, G1, G2 = Hockey.L, Hockey.R, Hockey.T, Hockey.B, Hockey.G1, Hockey.G2
local MIDX, MIDY = 320, 235
local TAUREN, CHICKEN = "INV_Misc_Head_Tauren_01", "Spell_Magic_PolymorphChicken"
local WOOD, ICE, MARK, INK = { 0.23, 0.16, 0.12 }, { 0.72, 0.80, 0.86 }, { 0.50, 0.62, 0.70 }, { 0.10, 0.09, 0.15 }
local WHITE, AMBER = { 1, 1, 1 }, { 1, 0.88, 0.54 }
local GREEN, RED = ns.GameWindow.ME, ns.GameWindow.THEM

function Board.Reset(v) v.plan = {} end
function Board.Key() return "rink" end

function Board.Back(v, g)
  g:Rect(L, T, R - L, B - T, ICE, 1, 1)
  g:Rect(MIDX - 1, T, 2, B - T, MARK, 1, 2)
  g:ThinRing(MIDX, MIDY, 46, MARK, 1, 2)
  for seat, x in ipairs({ L, R }) do
    local fill, edge = v.Colors(seat)
    g:Disc(x, MIDY, Hockey.CREASE, fill, 0.25, 2)
    g:ThinRing(x, MIDY, Hockey.CREASE, fill, 1, 3)
    g:Rect(seat == 1 and x - 32 or x, G1, 32, G2 - G1, fill, 1, 6) -- the goal
    g:Rect(seat == 1 and x - 34 or x + 32, G1 - 2, 2, G2 - G1 + 4, edge, 1, 7)
    g:Rect(seat == 1 and x - 34 or x, G1 - 2, 34, 2, edge, 1, 7)
    g:Rect(seat == 1 and x - 34 or x, G2, 34, 2, edge, 1, 7)
  end
  -- The wood around it, over the outer halves of the creases.
  g:Rect(-20, -20, 680, T + 20, WOOD, 1, 4)
  g:Rect(-20, B, 680, 100, WOOD, 1, 4)
  g:Rect(-20, T, L + 20, B - T, WOOD, 1, 4)
  g:Rect(R, T, 60, B - T, WOOD, 1, 4)
  local wall = { 0.42, 0.30, 0.20 }
  g:Rect(L - 6, T - 6, R - L + 12, 6, wall, 1, 5)
  g:Rect(L - 6, B, R - L + 12, 6, wall, 1, 5)
  for _, x in ipairs({ L - 6, R }) do
    g:Rect(x, T, 6, G1 - T, wall, 1, 5)
    g:Rect(x, G2, 6, B - G2, wall, 1, 5)
  end
end

function Board.Draw(v, g)
  local f, st = v.play and v.frame, v.state
  for i = 1, 6 do
    local fill, edge = v.Colors(Hockey.Seat(i))
    g:Piece(f and f[i * 2 - 1] or st.p[i][1], f and f[i * 2] or st.p[i][2], Hockey.TAUREN_R, TAUREN, fill, edge)
  end
  local cx, cy = f and f.cx or st.c[1], f and f.cy or st.c[2]
  local hop = f and f.flee and math.abs(math.sin(GetTime() * 20)) * 5 or 0
  g:Disc(cx + 1, cy + 4, 12, { 0, 0, 0 }, 0.3, 13)
  g:Icon(CHICKEN, cx, cy - hop, 25, 14, { round = true })
  g:Ring(cx, cy - hop, 13, WHITE, 1, 15)
  local plan = not v.play and v.plan
  if plan and plan.p then
    local p = st.p[plan.p]
    g:Line(p[1], p[2], p[1] + plan.x, p[2] + plan.y, 3, INK, 0.8, 16)
    g:Ring(p[1] + plan.x, p[2] + plan.y, Hockey.TAUREN_R + 1, INK, 0.8, 16)
  end
end

function Board.Down(v, x, y)
  v.plan.drag = nil
  for i = 1, 6 do
    local p = v.state.p[i]
    local reach = Hockey.TAUREN_R + 8
    if Hockey.Seat(i) == v.seat and (p[1] - x) * (p[1] - x) + (p[2] - y) * (p[2] - y) < reach * reach then v.plan.drag = i end
  end
end

function Board.Move(v, x, y)
  local plan = v.plan
  if not plan.drag then return end
  local p = v.state.p[plan.drag]
  local ax, ay = Sim.Cut(x - p[1], y - p[2], Hockey.REACH)
  if ax * ax + ay * ay > 64 then plan.p, plan.x, plan.y = plan.drag, ax, ay end
end

function Board.Up(v) v.plan.drag = nil end

function Board.Tools() return {} end
function Board.Choice(v) return v.plan.p and Hockey.Encode(v.plan) or nil end
function Board.Hint(v)
  return "Drag one of your Tauren to where it should slide. You shoot to the " .. (v.seat == 1 and "right" or "left") .. "."
end
function Board.Tip() return "Afterwards the chicken runs away from the nearest Tauren." end

function Board.Score(v)
  local score = v.state.score
  local a, b = score[1], score[2]
  local goal = v.play and v.scratch.goal
  if goal == 1 then a = a + 1 elseif goal == 2 then b = b + 1 end
  if v.seat == 2 then a, b = b, a end
  return tostring(a), "First to " .. Hockey.Need(v.state), tostring(b)
end

function Board.Event(v, e)
  local c = v.canvas
  if e.k == "wall" then v.Sound("bonk")
  elseif e.k == "bonk" then
    v.Sound(e.v > 200 and "cow" or "bonk")
    c:Shake(e.v / 50)
    c:Burst(e.x, e.y, 8, AMBER, 5)
  elseif e.k == "cluck" then
    v.Sound("chicken")
    c:Burst(e.x, e.y, math.min(16, e.v / 25), WHITE, 5)
    if e.v > 260 then c:Float("BAWK!", e.x, e.y - 18, WHITE) end
  elseif e.k == "crease" then c:Float("OUT OF THE GOAL, COW", MIDX, 90, WHITE)
  elseif e.k == "goal" then
    v.scratch.goal = e.seat
    v.Sound("goal")
    c:Shake(12)
    c:Float(e.own and "OWN GOAL" or e.walked and "IT WALKED IN" or "GOAL", MIDX, 200, e.seat == v.seat and GREEN or RED)
    v.Say(e.walked and "The chicken fled into the goal all by itself."
      or e.own and "Own goal: a point for " .. (e.seat == v.seat and "you." or v.Name(e.seat) .. ".")
      or v.Name(e.seat) .. (e.seat == v.seat and " score." or " scores."))
  end
end
