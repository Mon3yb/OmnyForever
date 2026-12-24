-- Arcade: Shove Off on the game window's board (see GameWindow.lua).
local _, ns = ...

local Shove, Sim = ns.Shove, ns.Sim
local floor, sqrt = math.floor, math.sqrt

local Board = {}
ns.Boards = ns.Boards or {}
ns.Boards.shove = Board

local X, Y = 320, 235 -- the arena's centre on the canvas
local FACE = { T = "INV_Misc_Head_Tauren_01", D = "INV_Misc_Head_Dwarf_01", G = "INV_Misc_Head_Gnome_01" }
local SHEEP, KEG, KODO = "Spell_Nature_Polymorph", "INV_Cask_01", "Ability_Mount_Kodo_01"
local ICON = { boots = "INV_Gizmo_RocketBoot_01", shield = "Spell_Holy_DivineIntervention", sheep = "INV_Misc_Bomb_05",
  charge = "Ability_Warrior_Charge", poly = SHEEP, keg = KEG }
local WHITE, AMBER, FIRE = { 1, 1, 1 }, { 1, 0.88, 0.54 }, { 1, 0.69, 0.29 }
local GREEN, RED = ns.GameWindow.ME, ns.GameWindow.THEM

function Board.Reset(v) v.plan = { aims = {} } end

function Board.Key(v)
  return v.state.round .. (v.play and (v.play.over and "after" or "play") or "")
end

function Board.Back(v, g)
  local st = v.state
  local over = v.play and v.play.over
  local R = over and v.last.after.R or st.R
  g:Rect(-20, -20, 680, 510, { 0.29, 0.09, 0.06 }, 1, 1)
  for k = 0, 25 do g:Disc((k * 97) % 700 - 30, (k * 61) % 470, 8 + (k * 7) % 22, { 0.48, 0.16, 0.07 }, 0.8, 2) end
  g:Disc(X, Y + 9, R, { 0.17, 0.14, 0.13 }, 1, 3)
  g:Disc(X, Y, R, { 0.50, 0.43, 0.33 }, 1, 4)
  g:ThinRing(X, Y, R, { 0.75, 0.66, 0.50 }, 1, 5)
  g:ThinRing(X, Y, R * 0.66, { 0.66, 0.58, 0.43 }, 0.7, 5)
  g:ThinRing(X, Y, R * 0.33, { 0.66, 0.58, 0.43 }, 0.7, 5)
  local nextR = Shove.NextR(st)
  if nextR < st.R and not over then g:DashRing(X, Y, nextR, { 1, 0.36, 0.24 }, 1, 7) end
  local when = Shove.KodoWhen(st)
  if when and not over then
    local lane, alpha = st.kodo, when == "now" and 0.32 or 0.13
    local yellow = { 0.94, 0.76, 0.33 }
    if lane.axis == "x" then g:Rect(0, Y + lane.at - 28, 640, 56, yellow, alpha, 6)
    else g:Rect(X + lane.at - 28, 0, 56, 470, yellow, alpha, 6) end
    for at = -280, 280, 70 do
      if lane.axis == "x" then g:Arrow(X + at, Y + lane.at, 16, lane.dir > 0 and "right" or "left", yellow, 0.8, 7)
      elseif at > -230 and at < 230 then g:Arrow(X + lane.at, Y + at, 16, lane.dir > 0 and "down" or "up", yellow, 0.8, 7) end
    end
  end
end

local function piece(v, g, x, y, p, fx, scale)
  local kind = Shove.KIND[p.kind]
  local fill, edge = v.Colors(p.team)
  local r = kind.r * (scale or 1)
  g:Piece(X + x, Y + y, r, fx == "poly" and SHEEP or FACE[p.kind], fill, edge, scale or 1)
  if fx == "shield" then g:Ring(X + x, Y + y, r + 7, AMBER, 1, 13)
  elseif fx and fx ~= "poly" then g:Icon(ICON[fx], X + x + r * 0.8, Y + y - r * 0.8, 15, 14) end
end

local function keg(g, x, y) g:Icon(KEG, X + x, Y + y, 24, 8, { round = true }) end

local function drawTurn(v, g)
  local f, st = v.frame, v.state
  if not f then return end
  local over = v.play.over
  for _, k in ipairs(f.kegs) do
    if not over or k[1] * k[1] + k[2] * k[2] < v.last.after.R * v.last.after.R then keg(g, k[1], k[2]) end
  end
  for i, p in ipairs(st.pieces) do
    local at = i * 3
    if p.alive and f[at] > 0 and not (over and not v.last.after.pieces[i].alive) then
      piece(v, g, f[at - 2], f[at - 1], p, Shove.FX[f[at]])
    end
  end
  for i = #v.scratch, 1, -1 do -- the fallen shrink into the lava
    local ghost = v.scratch[i]
    ghost.scale = ghost.scale - 0.03
    if ghost.scale <= 0.05 then table.remove(v.scratch, i) else piece(v, g, ghost.x, ghost.y, ghost.p, nil, ghost.scale) end
  end
  if f.kx and v.play.started and not over then g:Icon(KODO, X + f.kx, Y + f.ky, 58, 17, { round = true, flip = f.kdir < 0 }) end
  if f.slow and not over then g:Text("will it hold?", X, 16, 14, WHITE) end
end

local function drawPlan(v, g)
  local st, plan = v.state, v.plan or { aims = {} }
  local tool = plan.tool
  for _, k in ipairs(st.kegs) do keg(g, k.x, k.y) end
  if tool and tool.kind == "keg" then
    keg(g, tool.x, tool.y)
    g:ThinRing(X + tool.x, Y + tool.y, Shove.BLAST_R, FIRE, 0.8, 8)
  end
  local side = plan.sel and Shove.TOOLS[plan.sel].side
  for i, p in ipairs(st.pieces) do
    if p.alive then
      piece(v, g, p.x, p.y, p, tool and tool.target == i and tool.kind or nil)
      if side and side ~= "spot" and (p.team == v.seat) == (side == "own") then
        g:Ring(X + p.x, Y + p.y, Shove.KIND[p.kind].r + 7, AMBER, 0.9, 13)
      end
      local a = plan.aims[i]
      local kind = tool and tool.target == i and tool.kind
      if a and kind ~= "shield" then
        local far = kind == "boots" and 2 or 1
        local x, y = X + p.x + a[1] * far, Y + p.y + a[2] * far
        g:Line(X + p.x, Y + p.y, x, y, 3, WHITE, 0.85, 14)
        g:Ring(x, y, Shove.KIND[p.kind].r + 1, WHITE, 0.9, 14)
        if kind == "sheep" then g:ThinRing(x, y, Shove.BLAST_R, FIRE, 0.8, 14) end
      end
    end
  end
end

function Board.Draw(v, g)
  if v.play then drawTurn(v, g) else drawPlan(v, g) end
end

-- The mouse ---------------------------------------------------------------------------------

-- The piece of team (nil: any) under x, y, a little generous.
local function pieceAt(st, x, y, team)
  local best, near
  for i, p in ipairs(st.pieces) do
    local d = (p.x - x) * (p.x - x) + (p.y - y) * (p.y - y)
    local r = Shove.KIND[p.kind].r + 9
    if p.alive and p.team == team and d < r * r and (not near or d < near) then best, near = i, d end
  end
  return best
end

function Board.Down(v, x, y)
  local plan, st = v.plan, v.state
  x, y = x - X, y - Y
  if plan.sel then
    local side = Shove.TOOLS[plan.sel].side
    if side == "spot" then
      x, y = floor(x + 0.5), floor(y + 0.5)
      if not Shove.Free(st, x, y) then return v.canvas:Float("NOT FREE", x + X, y + Y, RED) end
      plan.tool = { kind = plan.sel, x = x, y = y }
    else
      local target = pieceAt(st, x, y, side == "own" and v.seat or 3 - v.seat)
      if not target then return end
      plan.tool = { kind = plan.sel, target = target }
    end
    plan.sel = nil
    v.Sound("pick")
    return
  end
  plan.drag = pieceAt(st, x, y, v.seat)
end

function Board.Move(v, x, y)
  local plan = v.plan
  local p = plan.drag and v.state.pieces[plan.drag]
  if not p then return end
  local ax, ay = Sim.Cut(x - X - p.x, y - Y - p.y, Shove.KIND[p.kind].reach)
  if sqrt(ax * ax + ay * ay) < 8 then plan.aims[plan.drag] = nil else plan.aims[plan.drag] = { ax, ay } end
end

function Board.Up(v) v.plan.drag = nil end

-- Texts and tools --------------------------------------------------------------------------------

function Board.Tools(v)
  local list, seen, plan = {}, {}, v.plan
  for _, kind in ipairs(v.state.tools[v.seat]) do
    local tool = Shove.TOOLS[kind]
    local mine = not seen[kind] and (plan.sel == kind or (plan.tool and plan.tool.kind == kind))
    seen[kind] = true
    list[#list + 1] = { text = tool.name, icon = ICON[kind], tip = tool.tip, on = mine, width = 116, click = function()
      if mine then plan.sel, plan.tool = nil, nil else plan.sel, plan.tool = kind, nil end
      v.Changed()
    end }
  end
  return list
end

function Board.Choice(v) return Shove.Encode(v.plan) end

function Board.Hint(v)
  local side = v.plan.sel and Shove.TOOLS[v.plan.sel].side
  if side == "own" then return "Click one of your pieces." end
  if side == "enemy" then return "Click an enemy piece." end
  if side == "spot" then return "Click a free spot on the arena." end
  return "Drag each of your pieces to where it should slide."
end

function Board.Tip(v)
  if v.plan.sel then return Shove.TOOLS[v.plan.sel].tip end
  local names = {}
  for i, kind in ipairs(v.state.tools[3 - v.seat]) do names[i] = Shove.TOOLS[kind].name end
  local when = Shove.KodoWhen(v.state)
  return (#names > 0 and v.Name(3 - v.seat) .. " could use: " .. table.concat(names, ", ") .. ".  " or "")
    .. (when == "now" and "The kodo runs THIS turn." or when == "next" and "The kodo runs next turn." or "")
end

function Board.Score(v)
  local wins = v.state.wins
  if v.play and v.play.over and v.last.after.winner then wins = v.last.after.wins end
  local function text(n) return n .. (n == 1 and " arena" or " arenas") end
  return text(wins[v.seat]), "First to " .. Shove.Need(v.state), text(wins[3 - v.seat])
end

-- What happened ------------------------------------------------------------------------------------

function Board.Event(v, e)
  local c, pieces = v.canvas, v.state.pieces
  local x, y = X + (e.x or 0), Y + (e.y or 0)
  local function name(i) return v.Whose(pieces[i].team, Shove.KIND[pieces[i].kind].name:lower()) end
  if e.k == "bonk" then
    v.Sound("bonk")
    c:Shake(e.v / 60)
    c:Burst(x, y, e.v / 30, AMBER, 5)
  elseif e.k == "boom" then
    v.Sound("boom")
    c:Shake(12)
    c:Float("BOOM", x, y, FIRE)
    c:Burst(x, y, 36, FIRE, 14)
  elseif e.k == "immune" then c:Float("IMMUNE", x, y - 20, AMBER)
  elseif e.k == "charge" then
    v.Sound("clang")
    c:Shake(8)
    c:Float("CHARGE", x, y, AMBER)
  elseif e.k == "kodoback" then
    v.Sound("clang")
    c:Shake(12)
    c:Float("NOPE", x, y - 20, AMBER)
    v.Say("The kodo ran into a Divine Shield and turned around.")
  elseif e.k == "fall" then
    v.Sound("fall")
    table.insert(v.scratch, { x = e.x, y = e.y, p = pieces[e.p], scale = 1 })
    local label, text
    local by = type(e.by) == "number" and pieces[e.by]
    if e.crumble then label, text = "CRUMBLED", "stood on the part that broke off."
    elseif e.by == "kodo" then label, text = "TRAMPLED", "was run over by the kodo."
    elseif e.by == "keg" then label, text = "KABOOM", "was blown off by a keg."
    elseif not by then label, text = "BYE", "slid off without any help."
    elseif by.team == pieces[e.p].team then label, text = "OWN GOAL", "was shoved off by a friend."
    else label, text = "SHOVED", "was shoved off by " .. name(e.by):gsub("^Your", "your") .. "." end
    c:Float(label, x, y, pieces[e.p].team == v.seat and RED or GREEN)
    v.Say(name(e.p) .. " " .. text)
  end
end

function Board.Over(v)
  local w = v.last.arenaWinner
  if w then
    v.canvas:Float(w == 0 and "NOBODY LEFT" or not v.me and v.names[w]:upper() .. " WINS IT" or w == v.me and "ARENA WON" or "ARENA LOST", X, 150, w == v.seat and GREEN or RED)
    v.Say(w == 0 and "Nobody is left: this arena does not count." or v.Name(w) .. (w == v.me and " win" or " wins") .. " this arena"
      .. (v.last.photo and " by a hair: the last one to fall." or "."))
  end
end
