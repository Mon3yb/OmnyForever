-- Arcade: Hogger's Hooligans on the game window's board (see GameWindow.lua). Top to bottom: both
-- Life totals with the army limit between them, the 8 x 7 fields with the Gangs beside them, the
-- Bench and the Shop. Drag from the Shop to buy, between Bench and fields to place, onto the Shop
-- to sell; a click on an offer buys it to the Bench, a right-click (or a click on its lower edge) reserves it.
local _, ns = ...

local Hooligans, Battle = ns.Hooligans, ns.Battle
local KIND, GANG = Battle.KIND, Battle.GANG
local floor, abs = math.floor, math.abs

local Board = { TURN = "Round" }
ns.Boards = ns.Boards or {}
ns.Boards.hooligans = Board

local CELL, X0, Y0 = 40, 160, 36 -- the fields: 8 x 7 of CELL px from X0, Y0
local BENCH_X, BENCH_Y = 200, 324
local LEFT_X, RIGHT_X = 6, 488 -- the columns beside the fields
local SHOP_X, SHOP_Y, CARD_W, CARD_H, CARD_GAP, STRIP = 82, 372, 92, 94, 4, 18
local WHITE, AMBER, DIM, DARK = { 1, 1, 1 }, { 1, 0.78, 0.30 }, { 0.62, 0.66, 0.72 }, { 0.07, 0.08, 0.11 }
local GOLD, HEART = { 1, 0.84, 0.25 }, { 0.92, 0.26, 0.30 }
local HELD = { 0.33, 0.25, 0.08 } -- the strip of a reserved offer
local GREEN, RED = ns.GameWindow.ME, ns.GameWindow.THEM
local GANG_COLOR = { A = { 0.45, 0.66, 1 }, H = { 0.95, 0.42, 0.36 }, S = { 0.62, 0.86, 0.80 }, O = { 0.93, 0.74, 0.40 } }

-- Icons of the client (Classic-era names).
local FACE = {
  footman = "INV_Misc_Head_Human_01", rifleman = "INV_Weapon_Rifle_01", uther = "Spell_Holy_HolyBolt", jaina = "Spell_Frost_IceStorm",
  grunt = "INV_Misc_Head_Orc_01", headhunter = "INV_Misc_Head_Troll_01", witchdoctor = "INV_Misc_Head_Troll_02", cairne = "INV_Misc_Head_Tauren_01",
  ghoul = "INV_Misc_Head_Undead_01", abomination = "Ability_Creature_Disease_02", necromancer = "Spell_Shadow_RaiseDead", lichking = "Spell_Frost_FrostArmor02",
  murloc = "INV_Misc_Head_Murloc_01", golem = "Trade_Engineering", hogger = "INV_Misc_Head_Gnoll_01", vancleef = "INV_Misc_Bandana_03",
  skeleton = "INV_Misc_Bone_HumanSkull_01", mini = "INV_Misc_Gear_01",
}
Board.FACE = FACE
local FROG, STUNNED, SWORD, WATCH, COIN = "Spell_Nature_Polymorph", "Ability_Rogue_KidneyShot", "INV_Sword_04", "INV_Misc_PocketWatch_01", "INV_Misc_Coin_02"
local FROG_TINT = { 0.45, 1, 0.45 }

-- Places -------------------------------------------------------------------------------------

local function fieldXY(bx, by) return X0 + bx * CELL + CELL / 2, Y0 + by * CELL + CELL / 2 end
-- The field of seat's own half (column * 7 + row) on the board, and back.
local function onBoard(seat, at)
  local cx = floor(at / 7)
  return seat == 1 and cx or 7 - cx, at % 7
end
local function fieldAt(seat, x, y)
  local bx, by = floor((x - X0) / CELL), floor((y - Y0) / CELL)
  if bx < 0 or bx > 7 or by < 0 or by > 6 then return nil end
  local cx = seat == 1 and bx or 7 - bx
  return cx <= 3 and cx * 7 + by or nil, true
end
local function benchXY(slot) return BENCH_X + (slot - 1) * CELL + CELL / 2, BENCH_Y + CELL / 2 end
local function benchAt(x, y)
  if y < BENCH_Y or y >= BENCH_Y + CELL or x < BENCH_X or x >= BENCH_X + Hooligans.BENCH * CELL then return nil end
  return floor((x - BENCH_X) / CELL) + 1
end
local function cardX(i) return SHOP_X + (i - 1) * (CARD_W + CARD_GAP) end
-- The Shop place under x, y and whether it is its lower edge (the Reserve).
local function shopAt(x, y)
  if y < SHOP_Y or y >= SHOP_Y + CARD_H then return nil end
  for i = 1, Hooligans.SHOP do
    if x >= cardX(i) and x < cardX(i) + CARD_W then return i, y >= SHOP_Y + CARD_H - STRIP end
  end
end

-- The whole Shop, with the gaps: where a Hooligan is sold. Not what lies below the board, like the Lock in button.
local function onShop(x, y)
  return x >= SHOP_X and x < cardX(Hooligans.SHOP) + CARD_W and y >= SHOP_Y and y < SHOP_Y + CARD_H
end

-- The Hooligans on the Bench, in their order: slot -> number in the draft.
local function benched(d)
  local list = {}
  for n, u in ipairs(d.units) do if not u.at then list[#list + 1] = n end end
  return list
end

-- The draft of the Round being planned; nil while a Battle is shown, for those who watch and after the end.
local function draft(v)
  local st = v.state
  if v.play or not v.me or not st or st.winner then return nil end
  local plan = v.plan
  if not plan.d or plan.of ~= st then plan.d, plan.of = Hooligans.Draft(st, v.seat), st end
  return plan.d
end

function Board.Reset(v) v.plan.note, v.plan.drag, v.plan.press = nil, nil, nil end

function Board.Key(v) return (v.state.round or 0) .. (v.play and "b" or "p") .. v.seat end

-- The still part ------------------------------------------------------------------------------

function Board.Back(v, g)
  g:Rect(0, 0, 640, 470, { 0.10, 0.12, 0.15 }, 1, 1)
  for bx = 0, 7 do
    for by = 0, 6 do
      local mine = (bx <= 3) == (v.seat == 1)
      local c = mine and { 0.16, 0.27, 0.20 } or { 0.27, 0.17, 0.17 }
      g:Rect(X0 + bx * CELL + 1, Y0 + by * CELL + 1, CELL - 2, CELL - 2, c, (bx + by) % 2 == 0 and 1 or 0.78, 2)
    end
  end
  g:Rect(X0 + 4 * CELL - 1, Y0, 2, 7 * CELL, AMBER, 0.35, 3)
  for slot = 1, Hooligans.BENCH do
    g:Rect(BENCH_X + (slot - 1) * CELL + 1, BENCH_Y + 1, CELL - 2, CELL - 2, { 0.18, 0.20, 0.25 }, 1, 2)
  end
  g:Text("BENCH", BENCH_X - 8, BENCH_Y + CELL / 2, 10, DIM, 1, 5, "RIGHT")
  g:Text("SHOP", SHOP_X - 8, SHOP_Y + 12, 10, DIM, 1, 5, "RIGHT")
  for i = 1, Hooligans.SHOP do g:Rect(cardX(i), SHOP_Y, CARD_W, CARD_H, { 0.15, 0.17, 0.21 }, 1, 2) end
end

-- Drawing --------------------------------------------------------------------------------------

local ROUND = { round = true }
-- A Hooligan as a round piece with a broad band in its side's colour around the face, so that it is plain
-- whose it is when the armies have mixed; the Stars are the suns alone. z: the lowest of its four layers.
local function hooligan(v, g, x, y, kind, star, team, alpha, z, mark)
  local _, edge = v.Colors(team)
  alpha, z = alpha or 1, z or 9
  local r = 15
  g:Disc(x + 1, y + 3, r + 3, DARK, 0.4 * alpha, z)
  g:Disc(x, y, r + 3, edge, alpha, z + 1)
  g:Disc(x, y, r - 1, DARK, alpha, z + 2)
  ROUND.alpha, ROUND.tint = alpha, mark == 2 and FROG_TINT or nil
  g:Icon(mark == 2 and FROG or FACE[kind] or FACE.skeleton, x, y, 2 * r - 4, z + 3, ROUND)
  if star == 2 then
    g:Image("Sun", x - 6, y - r - 2, 12, GOLD, alpha, z + 4)
    g:Image("Sun", x + 6, y - r - 2, 12, GOLD, alpha, z + 4)
  elseif star == 3 then
    for i = -1, 1 do g:Image("Sun", x + i * 10, y - r - (i == 0 and 4 or 1), 12, GOLD, alpha, z + 4) end
  end
  if mark == 1 then g:Icon(STUNNED, x + r - 2, y - r + 2, 13, z + 4) end
end

local function healthBar(g, x, y, hp, max, team, mine)
  g:Rect(x - 15, y + 15, 30, 4, DARK, 0.9, 14)
  g:Rect(x - 14, y + 16, math.max(1, floor(28 * hp / max)), 2, team == mine and GREEN or RED, 1, 15)
end

-- text in lines of at most width characters.
local function wrap(text, width)
  local lines, line = {}, ""
  for word in text:gmatch("%S+") do
    if line ~= "" and #line + 1 + #word > width then
      lines[#lines + 1] = line
      line = word
    else
      line = line == "" and word or line .. " " .. word
    end
  end
  if line ~= "" then lines[#lines + 1] = line end
  return lines
end
Board.Wrap = wrap

-- Health, damage and the time between attacks of a kind: a heart, a sword and a watch.
local function numbers(g, x, y, kind, star, size, z)
  local hp, dmg = Battle.Numbers(kind, star)
  g:Image("Suit_heart", x + 5, y, size, HEART, 1, z)
  g:Text(tostring(hp), x + 13, y, size, WHITE, 1, z, "LEFT")
  g:Icon(SWORD, x + 49, y, size + 2, z)
  g:Text(tostring(dmg), x + 58, y, size, WHITE, 1, z, "LEFT")
  return hp, dmg
end

-- The Gangs of an army beside the board: how many different ones, and the bonus that is on.
local function gangs(g, x, title, army)
  g:Text(title, x, 46, 10, DIM, 1, 5, "LEFT")
  local level, count = Battle.Levels(army)
  local y = 62
  for _, key in ipairs(Battle.GANGS) do
    if count[key] > 0 then
      local on = level[key] > 0
      g:Text(GANG[key].name .. "  " .. count[key] .. (count[key] >= 4 and "" or count[key] >= 2 and " / 4" or " / 2"), x, y, 11, on and GANG_COLOR[key] or DIM, 1, 5, "LEFT")
      y = y + 13
      if on then
        g:Text(GANG[key].bonus[level[key]], x + 4, y, 9, WHITE, 0.85, 5, "LEFT")
        y = y + 13
      end
    end
  end
  if y == 62 then g:Text("none yet", x, y, 10, DIM, 0.7, 5, "LEFT") end
end

-- What the mouse points at: { k, s } or nil. left: the column's left edge.
local function info(g, hover, left)
  if not hover then
    g:Text("Point at a Hooligan", left, 176, 10, DIM, 0.8, 5, "LEFT")
    g:Text("to read what it does.", left, 189, 10, DIM, 0.8, 5, "LEFT")
    return
  end
  local k = KIND[hover.k]
  g:Text(k.name .. (hover.s == 2 and "  (two Stars)" or hover.s == 3 and "  (three Stars)" or ""), left, 172, 12, AMBER, 1, 5, "LEFT")
  g:Text((k.gang and GANG[k.gang].name .. ", " .. k.cost .. " Gold, " or "Raised, ") .. (k.range > 1 and "ranged" or "melee"), left, 187, 10,
    k.gang and GANG_COLOR[k.gang] or DIM, 1, 5, "LEFT")
  numbers(g, left - 2, 205, hover.k, hover.s, 11, 5)
  g:Icon(WATCH, left + 97, 205, 13, 5)
  g:Text(string.format("%.1f s", k.at / Battle.PER_SECOND), left + 106, 205, 11, WHITE, 1, 5, "LEFT")
  local y = 224
  for _, text in ipairs(wrap(k.text, 27)) do
    g:Text(text, left, y, 10, WHITE, 0.9, 5, "LEFT")
    y = y + 12
  end
  if k.gang then
    y = y + 4
    for n = 1, 2 do
      for _, text in ipairs(wrap(n * 2 .. " " .. GANG[k.gang].name .. ": " .. GANG[k.gang].bonus[n], 27)) do
        g:Text(text, left, y, 9, DIM, 1, 5, "LEFT")
        y = y + 11
      end
    end
  end
end

local function lifeBar(v, g, lives, onBoardNow, cap)
  for seat = 1, 2 do
    local left = seat == 1
    local x = left and X0 + 12 or X0 + 8 * CELL - 12
    g:Image("Suit_heart", x, 19, 18, HEART, 1, 6)
    g:Text(tostring(math.max(0, lives[seat])), left and x + 14 or x - 14, 18, 18, seat == v.seat and GREEN or RED, 1, 6, left and "LEFT" or "RIGHT")
  end
  if cap then
    local full = onBoardNow >= cap
    g:Rect(X0 + 4 * CELL - 62, 5, 124, 26, DARK, 0.9, 5)
    g:Text("ARMY  " .. onBoardNow .. " / " .. cap, X0 + 4 * CELL, 18, 16, full and AMBER or GREEN, 1, 6)
  end
end

-- The armies as they stood when the last Battle began; faded: the other one while I plan.
local function standing(v, g, armies, seat, alpha)
  for _, u in ipairs(armies and armies[seat] or {}) do
    local bx, by = onBoard(seat, u.at)
    local x, y = fieldXY(bx, by)
    hooligan(v, g, x, y, u.k, u.s, seat, alpha, 9)
  end
end

-- "Round 3 of 15", or in a Mok'gora, which has no last Round, "Round 3, Mok'gora".
local function roundText(st, round)
  local last = st.last or Hooligans.LAST_ROUND
  if last == 0 then return "Round " .. round .. ", Mok'gora" end
  return "Round " .. math.min(round, last) .. " of " .. last
end

local function lives(v)
  local st = v.play and v.play.over and v.last.after or v.state
  return { st.players[1].life, st.players[2].life }
end

local function drawBattle(v, g)
  local b, f = v.last.battle, v.frame
  if not f then return end
  local now, nxt = b.snaps[f.t], b.snaps[f.t + 1] or b.snaps[f.t]
  local lunge = {}
  if nxt ~= now and not v.play.over then
    local h = nxt.hits
    for i = 1, #h, 5 do
      local x1, y1 = fieldXY(h[i], h[i + 1])
      local x2, y2 = fieldXY(h[i + 2], h[i + 3])
      if h[i + 4] == 1 then
        g:Disc(x1 + (x2 - x1) * f.f, y1 + (y2 - y1) * f.f, 3, AMBER, 1, 20)
      else
        local far = (f.f < 0.5 and f.f or 1 - f.f) * 14
        local dx, dy = x2 - x1, y2 - y1
        local len = math.max(abs(dx), abs(dy), 1)
        lunge[h[i] * 7 + h[i + 1]] = { dx / len * far, dy / len * far }
      end
    end
  end
  local standingNow = { 0, 0 }
  for id, u in ipairs(b.units) do
    local n = id * 4
    local hp = now[n - 1]
    if hp and hp > 0 then
      local bx, by = now[n - 3], now[n - 2]
      local x, y = fieldXY(bx + ((nxt[n - 3] or bx) - bx) * f.f, by + ((nxt[n - 2] or by) - by) * f.f)
      local l = lunge[bx * 7 + by]
      if l then x, y = x + l[1], y + l[2] end
      local mark = now[n]
      hooligan(v, g, x, y, u.kind, u.star, u.team, mark == 3 and 0.4 or 1, 9, mark)
      healthBar(g, x, y, hp, u.max, u.team, v.seat)
      if not u.raised then standingNow[u.team] = standingNow[u.team] + 1 end
    end
  end
  lifeBar(v, g, lives(v))
  g:Rect(X0 + 4 * CELL - 62, 5, 124, 26, DARK, 0.9, 5)
  g:Text(standingNow[1] .. "  :  " .. standingNow[2], X0 + 4 * CELL, 18, 16, WHITE, 1, 6)
  local armies = v.last.after.armies
  gangs(g, 6, v.seat == 1 and v.me and "YOUR GANGS" or v.names[1]:upper(), armies[1])
  gangs(g, 488, v.seat == 2 and v.me and "YOUR GANGS" or v.names[2]:upper(), armies[2])
end

local function shop(v, g, d)
  local dragging = v.plan.drag
  for i = 1, Hooligans.SHOP do
    local kind, x = d.shop[i], cardX(i)
    local held = d.hold == i
    if held then
      for _, r in ipairs({ { 0, 0, CARD_W, 2 }, { 0, CARD_H - 2, CARD_W, 2 }, { 0, 0, 2, CARD_H }, { CARD_W - 2, 0, 2, CARD_H } }) do
        g:Rect(x + r[1], SHOP_Y + r[2], r[3], r[4], AMBER, 1, 6)
      end
    end
    if kind and not (dragging and dragging.shop == i and dragging.moved) then
      local k = KIND[kind]
      hooligan(v, g, x + 24, SHOP_Y + 26, kind, 1, v.seat, 1, 9)
      g:Icon(COIN, x + CARD_W - 28, SHOP_Y + 14, 14, 9)
      g:Text(tostring(k.cost), x + CARD_W - 18, SHOP_Y + 14, 14, d.gold >= k.cost and GOLD or RED, 1, 9, "LEFT")
      g:Text(GANG[k.gang].name, x + CARD_W - 6, SHOP_Y + 32, 9, GANG_COLOR[k.gang], 1, 9, "RIGHT")
      g:Text(#k.name > 14 and k.name:gsub("^%S+ ", "") or k.name, x + CARD_W / 2, SHOP_Y + 51, 10, WHITE, 1, 9)
      numbers(g, x + 6, SHOP_Y + 65, kind, 1, 9, 9)
      -- Canvas text has a dark outline, so it is light on a dark strip: dark letters on amber were a smudge in the client.
      g:Rect(x + 2, SHOP_Y + CARD_H - STRIP, CARD_W - 4, STRIP - 2, held and HELD or { 0.24, 0.27, 0.33 }, 1, 5)
      g:Text(held and "RESERVED" or "Reserve", x + CARD_W / 2, SHOP_Y + CARD_H - STRIP / 2 - 1, held and 10 or 9, held and AMBER or (d.res > 0 and DIM or { 0.4, 0.42, 0.46 }), 1, 9)
    elseif not kind then
      g:Text("sold", x + CARD_W / 2, SHOP_Y + CARD_H / 2, 10, DIM, 0.5, 9)
    end
  end
  if dragging and dragging.unit and dragging.moved then
    g:Rect(SHOP_X, SHOP_Y, 5 * CARD_W + 4 * CARD_GAP, CARD_H, DARK, 0.88, 16)
    g:Text("DROP HERE TO SELL FOR " .. Hooligans.Worth(d.units[dragging.unit]) .. " GOLD", SHOP_X + (5 * CARD_W + 4 * CARD_GAP) / 2, SHOP_Y + CARD_H / 2, 14, GOLD, 1, 17)
  end
end

local function drawPlan(v, g)
  local st, d = v.state, draft(v)
  local mx, my = v.canvas:Mouse()
  local hover
  local other = 3 - v.seat
  if not d then -- watching, locked out or over: the armies of the last Battle
    standing(v, g, st.armies, 1, 1)
    standing(v, g, st.armies, 2, 1)
    lifeBar(v, g, lives(v))
    gangs(g, 6, v.names[1]:upper(), st.armies and st.armies[1] or {})
    gangs(g, 488, v.names[2]:upper(), st.armies and st.armies[2] or {})
    return
  end
  standing(v, g, st.armies, other, 0.4)
  local drag = v.plan.drag
  for n, u in ipairs(d.units) do
    if u.at and not (drag and drag.unit == n and drag.moved) then
      local x, y = fieldXY(onBoard(v.seat, u.at))
      hooligan(v, g, x, y, u.k, u.s, v.seat, 1, 9)
      if abs(mx - x) < CELL / 2 and abs(my - y) < CELL / 2 then hover = u end
    end
  end
  for slot, n in ipairs(benched(d)) do
    local u = d.units[n]
    if not (drag and drag.unit == n and drag.moved) then
      local x, y = benchXY(slot)
      hooligan(v, g, x, y, u.k, u.s, v.seat, 1, 9)
      if abs(mx - x) < CELL / 2 and abs(my - y) < CELL / 2 then hover = u end
    end
  end
  for _, u in ipairs(st.armies and st.armies[other] or {}) do
    local x, y = fieldXY(onBoard(other, u.at))
    if abs(mx - x) < CELL / 2 and abs(my - y) < CELL / 2 then hover = u end
  end
  local i = shopAt(mx, my)
  if i and d.shop[i] then hover = { k = d.shop[i], s = 1 } end
  shop(v, g, d)
  if drag and drag.moved then
    local u = drag.unit and d.units[drag.unit] or { k = d.shop[drag.shop], s = 1 }
    hooligan(v, g, drag.x, drag.y, u.k, u.s, v.seat, 0.9, 21)
    hover = u
  end

  local board = Hooligans.Count(d)
  lifeBar(v, g, lives(v), board, d.cap)
  local mine = Hooligans.Army(d)
  local theirs = st.armies and st.armies[other] or {}
  gangs(g, 6, v.seat == 1 and "YOUR GANGS" or "THEIR LAST ARMY", v.seat == 1 and mine or theirs)
  gangs(g, 488, v.seat == 2 and "YOUR GANGS" or "THEIR LAST ARMY", v.seat == 2 and mine or theirs)
  -- What is mine stands on my side, below my Gangs; what I point at on the other one.
  local left = v.seat == 1 and LEFT_X or RIGHT_X
  info(g, hover, v.seat == 1 and RIGHT_X or LEFT_X)
  g:Icon(COIN, left + 10, 190, 22, 5)
  g:Text(d.gold .. " Gold", left + 26, 190, 18, GOLD, 1, 5, "LEFT")
  g:Text("+" .. Hooligans.Income(d.gold) .. " next Round", left, 212, 10, DIM, 1, 5, "LEFT")
  g:Text(roundText(st, st.round), left, 228, 10, DIM, 1, 5, "LEFT")
  g:Text("Reserves left: " .. d.res, left, 250, 10, d.res > 0 and DIM or RED, 1, 5, "LEFT")
  local held = d.hold and d.shop[d.hold]
  if held then
    g:Text("A reroll uses a Reserve:", left, 264, 9, AMBER, 1, 5, "LEFT")
    g:Text(KIND[held].name .. " is kept.", left, 276, 9, AMBER, 1, 5, "LEFT")
  end
end

function Board.Draw(v, g)
  if v.play then drawBattle(v, g) else drawPlan(v, g) end
end

-- The mouse ---------------------------------------------------------------------------------

local function did(v, ok, why)
  v.plan.note = why
  if ok then v.Sound("pick") end
  return ok
end

function Board.Down(v, x, y)
  local d, plan = draft(v), v.plan
  plan.drag, plan.press = nil, nil
  if not d then return end
  local i, strip = shopAt(x, y)
  if i and d.shop[i] then
    if strip then plan.press = i else plan.drag = { shop = i, x = x, y = y, fromX = x, fromY = y } end
    return
  end
  local n
  local at = fieldAt(v.seat, x, y)
  if at then
    for k, u in ipairs(d.units) do if u.at == at then n = k end end
  else
    local slot = benchAt(x, y)
    n = slot and benched(d)[slot]
  end
  if n then plan.drag = { unit = n, x = x, y = y, fromX = x, fromY = y } end
end

function Board.Move(v, x, y)
  local drag = v.plan.drag
  if not drag then return end
  drag.x, drag.y = x, y
  if abs(x - drag.fromX) + abs(y - drag.fromY) > 6 then drag.moved = true end
end

function Board.Up(v, x, y)
  local d, plan = draft(v), v.plan
  local drag, press = plan.drag, plan.press
  plan.drag, plan.press = nil, nil
  if not d then return end
  if press then
    local i, strip = shopAt(x, y)
    if i == press and strip then did(v, Hooligans.Reserve(d, i)) end
    return
  end
  if not drag then return end
  local at, onFields = fieldAt(v.seat, x, y)
  local slot = benchAt(x, y)
  if drag.shop then
    if not drag.moved or slot then did(v, Hooligans.Buy(d, drag.shop))
    elseif at then did(v, Hooligans.Buy(d, drag.shop, at))
    elseif onFields then did(v, false, "That is not your half.") end
  elseif drag.moved then
    if at then did(v, Hooligans.Place(d, drag.unit, at))
    elseif slot then did(v, Hooligans.Place(d, drag.unit, nil))
    elseif onShop(x, y) then did(v, Hooligans.Sell(d, drag.unit))
    elseif onFields then did(v, false, "That is not your half.") end
  end
end

-- A right-click on an offer puts the Reserve on it or takes it off, as a click on its lower edge does.
function Board.Right(v, x, y)
  local d = draft(v)
  local i = d and shopAt(x, y)
  if i and d.shop[i] then did(v, Hooligans.Reserve(d, i)) end
end

-- Texts and tools --------------------------------------------------------------------------------

function Board.Tools(v)
  local d = draft(v)
  if not d then return {} end
  local held = d.hold and d.shop[d.hold]
  return { {
    text = held and "Reroll (1 Gold + 1 Reserve)" or "Reroll (1 Gold)", icon = COIN, on = held and true or false, off = d.gold < 1, width = held and 196 or 126,
    tip = held and "Your reserved " .. KIND[held].name .. " stays, and that uses up 1 of your " .. d.res .. (d.res == 1 and " Reserve." or " Reserves.")
      or "Five new offers for 1 Gold.",
    click = function()
      did(v, Hooligans.Reroll(d))
      v.Changed()
    end,
  } }
end

-- Before Lock in: room left on the board, and somebody on the Bench or Gold for an offer to fill it.
function Board.Warn(v)
  local d = draft(v)
  if not d then return nil end
  local board, bench = Hooligans.Count(d)
  if board >= d.cap then return nil end
  local buys = false
  for i = 1, Hooligans.SHOP do
    if d.shop[i] and KIND[d.shop[i]].cost <= d.gold then buys = true end
  end
  if bench == 0 and not buys then return nil end
  local lines = { "Your army has room: " .. board .. " of " .. d.cap .. " Hooligans stand on the board." }
  if bench > 0 then lines[#lines + 1] = bench .. (bench == 1 and " waits" or " wait") .. " on the Bench." end
  if buys then lines[#lines + 1] = "Your " .. d.gold .. " Gold " .. (bench > 0 and "would also buy" or "would buy") .. " an offer of the Shop." end
  return table.concat(lines, "\n")
end

function Board.Choice(v)
  local d = draft(v)
  return d and Hooligans.Encode(d) or nil
end

function Board.Hint(v)
  if v.plan.note then return v.plan.note end
  local d = draft(v)
  if d and #d.units == 0 then return "Drag a Hooligan from the Shop onto your half of the board." end
  return "Buy, place, sell: drag between the Shop, your half and the Bench. Then lock in."
end

function Board.Tip(v)
  local d = draft(v)
  if not d then return "" end
  local board, bench = Hooligans.Count(d)
  if board < d.cap and bench > 0 then return "There is room on the board: " .. board .. " of " .. d.cap .. " Hooligans stand on it." end
  if d.res == Hooligans.RESERVES and not d.hold and #d.units > 0 then -- until the first Reserve of the Duel
    return "Right-click an offer to reserve it: it stays through rerolls and into the next Round."
  end
  return "Three copies make one with two Stars, three of those one with three. Kept Gold earns 1 more for every 5, up to 2."
end

function Board.Score(v)
  local l = lives(v)
  local function text(n) return math.max(0, n) .. " Life" end
  local round = v.play and v.last.round or v.state.round
  return text(l[v.seat]), roundText(v.state, round), text(l[3 - v.seat])
end

-- What happened ------------------------------------------------------------------------------------

function Board.Event(v, e)
  local c = v.canvas
  local x, y = fieldXY(e.x, e.y)
  if e.k == "say" then
    c:Float(e.text, x, y - 14, e.team == v.seat and GREEN or RED)
    if e.shake then
      c:Shake(8)
      v.Sound("boom")
    end
  elseif e.k == "die" then
    v.Sound("bonk")
    c:Burst(x, y, 14, e.team == v.seat and GREEN or RED, 6)
  end
end

function Board.Over(v)
  local b, loss = v.last.battle, v.last.loss
  local w = b.winner
  if w == 0 then
    v.canvas:Float("DRAW", 320, 150, AMBER)
    v.Say((b.timeUp and "The time is up" or "Nobody is left standing") .. ": a draw. Both lose " .. loss[1] .. " Life.")
    return
  end
  v.canvas:Float(not v.me and v.names[w]:upper() .. " WINS" or w == v.me and "BATTLE WON" or "BATTLE LOST", 320, 150, w == v.seat and GREEN or RED)
  v.Say(v.Name(w) .. (w == v.me and " win" or " wins") .. " the Battle with " .. b.left[w] .. " still standing: "
    .. (3 - w == v.me and "you lose " or v.names[3 - w] .. " loses ") .. loss[3 - w] .. " Life.")
end
