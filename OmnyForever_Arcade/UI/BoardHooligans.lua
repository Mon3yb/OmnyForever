-- Arcade: Hogger's Hooligans on the game window (see GameWindow.lua), which it fills from the title down (LAYOUT).
-- Every kind of thing has one place and keeps it: on top both Life totals with the Round and the army limit; on the
-- left the Gangs of both armies; in the middle the 8 x 7 fields; on the right what the Hooligan pointed at can do,
-- and nothing else; below the Bench, then Gold, Reroll, the Shop and Lock in side by side. In a Battle the report
-- (who did how much, and what the Life was lost for) stands where Bench and Shop are.
-- A click on an offer buys it and puts it on a field that suits it; a drag from the Shop puts it anywhere; a drag
-- between Bench and fields moves, onto the Shop sells. A click on a Hooligan holds its text on the right, with a
-- button to sell it. A right-click on an offer (or a click on its lower edge) reserves it.
local _, ns = ...

local Hooligans, Battle = ns.Hooligans, ns.Battle
local KIND, GANG = Battle.KIND, Battle.GANG
local floor, abs = math.floor, math.abs

local Board = { TURN = "Round", LAYOUT = { h = 532, lock = { 558, 418, 82, 112 } } }
ns.Boards = ns.Boards or {}
ns.Boards.hooligans = Board

local CELL, X0, Y0 = 44, 144, 42 -- the fields: 8 x 7 of CELL px from X0, Y0
local BENCH_X, BENCH_Y = 188, 360
local SHOP_X, SHOP_Y, CARD_W, CARD_H, CARD_GAP, STRIP = 88, 418, 90, 112, 3, 18
local SHOP_W = 5 * CARD_W + 4 * CARD_GAP
local MINE_Y, THEIRS_Y = Y0 + 6, 226 -- the Gangs, in the left column
local INFO_X, INFO_W, INFO_H = 502, 138, 308 -- the text about a Hooligan
local REPORT_Y, REPORT_H = 360, 172
local WHITE, AMBER, DIM, DARK = { 1, 1, 1 }, { 1, 0.78, 0.30 }, { 0.62, 0.66, 0.72 }, { 0.07, 0.08, 0.11 }
local GOLD, HEART = { 1, 0.84, 0.25 }, { 0.92, 0.26, 0.30 }
local HELD = { 0.33, 0.25, 0.08 } -- the strip of a reserved offer
local PANEL, SLOT = { 0.12, 0.14, 0.17 }, { 0.18, 0.20, 0.25 }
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
  return x >= SHOP_X and x < SHOP_X + SHOP_W and y >= SHOP_Y and y < SHOP_Y + CARD_H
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
  local plan = v.plan -- none before the first Round
  if v.play or not v.me or not st or st.winner or not plan then return nil end
  if not plan.d or plan.of ~= st then plan.d, plan.of = Hooligans.Draft(st, v.seat), st end
  return plan.d
end

function Board.Reset() end -- a fresh v.plan is all it needs

-- The still part ------------------------------------------------------------------------------

function Board.Key(v) return (v.state.round or 0) .. (v.play and "b" or draft(v) and "p" or "w") .. v.seat end

function Board.Back(v, g)
  g:Rect(0, 38, 640, 494, { 0.10, 0.12, 0.15 }, 1, 1)
  g:Rect(226, 4, 188, 32, DARK, 1, 2)
  for bx = 0, 7 do
    for by = 0, 6 do
      local mine = (bx <= 3) == (v.seat == 1)
      local c = mine and { 0.16, 0.27, 0.20 } or { 0.27, 0.17, 0.17 }
      g:Rect(X0 + bx * CELL + 1, Y0 + by * CELL + 1, CELL - 2, CELL - 2, c, (bx + by) % 2 == 0 and 1 or 0.78, 2)
    end
  end
  g:Rect(X0 + 4 * CELL - 1, Y0, 2, 7 * CELL, AMBER, 0.35, 3)
  if not draft(v) then return end
  for slot = 1, Hooligans.BENCH do
    g:Rect(BENCH_X + (slot - 1) * CELL + 1, BENCH_Y + 1, CELL - 2, CELL - 2, SLOT, 1, 2)
  end
  g:Text("BENCH", BENCH_X - 8, BENCH_Y + CELL / 2, 10, DIM, 1, 5, "RIGHT")
  for i = 1, Hooligans.SHOP do g:Rect(cardX(i), SHOP_Y, CARD_W, CARD_H, { 0.15, 0.17, 0.21 }, 1, 2) end
end

-- Drawing --------------------------------------------------------------------------------------

local ROUND = { round = true }

local function suns(g, x, y, star, size, alpha, z)
  for i = 1, star do g:Image("Sun", x + (i - (star + 1) / 2) * size * 0.85, y, size, GOLD, alpha, z) end
end

-- A Hooligan as a round piece with a broad band in its side's colour around the face, so that it is plain
-- whose it is when the armies have mixed; the Stars are the suns alone, and the dot is its Gang.
-- z: the lowest of its five layers.
local function hooligan(v, g, x, y, kind, star, team, alpha, z, mark)
  local _, edge = v.Colors(team)
  alpha, z = alpha or 1, z or 9
  local r = 16
  g:Disc(x + 1, y + 3, r + 3, DARK, 0.4 * alpha, z)
  g:Disc(x, y, r + 3, edge, alpha, z + 1)
  g:Disc(x, y, r - 1, DARK, alpha, z + 2)
  ROUND.alpha, ROUND.tint = alpha, mark == 2 and FROG_TINT or nil
  g:Icon(mark == 2 and FROG or FACE[kind] or FACE.skeleton, x, y, 2 * r - 4, z + 3, ROUND)
  if star > 1 then suns(g, x, y - r - 1, star, 12, alpha, z + 4) end
  local gang = KIND[kind].gang
  if gang then
    g:Disc(x + r - 2, y + r - 3, 6, DARK, alpha, z + 3)
    g:Disc(x + r - 2, y + r - 3, 4, GANG_COLOR[gang], alpha, z + 4)
  end
  if mark == 1 then g:Icon(STUNNED, x + r - 2, y - r + 2, 13, z + 4) end
end

local function healthBar(g, x, y, hp, max, team, mine)
  g:Rect(x - 16, y + 17, 32, 4, DARK, 0.9, 14)
  g:Rect(x - 15, y + 18, math.max(1, floor(30 * hp / max)), 2, team == mine and GREEN or RED, 1, 15)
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

-- The Gangs of an army in the left column: how many different ones as dots, and the bonus that is on. brief: a
-- Gang without a bonus takes one line; else it says what one more would bring.
local function gangs(g, y, title, army, brief)
  g:Text(title, 0, y, 10, DIM, 1, 5, "LEFT")
  local level, count = Battle.Levels(army)
  y = y + 17
  local any
  for _, key in ipairs(Battle.GANGS) do
    if count[key] > 0 then
      any = true
      local on = level[key] > 0
      g:Text(GANG[key].name, 0, y, 12, on and GANG_COLOR[key] or DIM, 1, 5, "LEFT")
      for i = 1, 4 do g:Disc(70 + i * 9, y, 3, i <= count[key] and GANG_COLOR[key] or SLOT, 1, 5) end
      y = y + 14
      if on or not brief then
        g:Text((on and "" or "+1: ") .. GANG[key].bonus[on and level[key] or 1], 0, y, 10, on and WHITE or DIM, on and 0.9 or 1, 5, "LEFT")
        y = y + 14
      end
      y = y + (brief and 4 or 7)
    end
  end
  if not any then g:Text("none yet", 0, y, 10, DIM, 0.7, 5, "LEFT") end
end

-- The right column, whatever is going on: what u can do, { k, s, hp (in a Battle: what is left) }, or how to find out.
-- high: how much of the column it may use.
local function info(g, u, high)
  g:Rect(INFO_X, Y0, INFO_W, high, PANEL, 1, 2)
  local x, y = INFO_X + 8, Y0 + 14
  if not u then
    for i, text in ipairs({ "Point at a Hooligan", "to read what it does." }) do g:Text(text, x, y + (i - 1) * 14, 11, DIM, 1, 5, "LEFT") end
    return
  end
  local k = KIND[u.k]
  g:Text(k.name, x, y, 13, AMBER, 1, 5, "LEFT")
  if u.s > 1 then
    y = y + 16
    for i = 1, u.s do g:Image("Sun", x + 6 + (i - 1) * 13, y, 14, GOLD, 1, 5) end
  end
  y = y + 16
  g:Text(k.gang and GANG[k.gang].name .. ", " .. k.cost .. " Gold" or "Raised in the Battle", x, y, 11, k.gang and GANG_COLOR[k.gang] or DIM, 1, 5, "LEFT")
  y = y + 18
  local hp, dmg = Battle.Numbers(u.k, u.s)
  g:Image("Suit_heart", x + 6, y, 12, HEART, 1, 5)
  g:Text(u.hp and u.hp .. " / " .. hp or tostring(hp), x + 16, y, 12, WHITE, 1, 5, "LEFT")
  g:Text(k.range > 1 and "ranged" or "melee", INFO_X + INFO_W - 8, y, 11, DIM, 1, 5, "RIGHT")
  y = y + 17
  g:Icon(SWORD, x + 6, y, 14, 5)
  g:Text(tostring(dmg), x + 16, y, 12, WHITE, 1, 5, "LEFT")
  g:Icon(WATCH, x + 62, y, 14, 5)
  g:Text(string.format("%.1f s", k.at / Battle.PER_SECOND), x + 73, y, 12, WHITE, 1, 5, "LEFT")
  y = y + 22
  for _, text in ipairs(wrap(k.text, 21)) do
    g:Text(text, x, y, 11, WHITE, 1, 5, "LEFT")
    y = y + 14
  end
  if not k.gang then return end
  y = y + 6
  for n = 1, 2 do
    for _, text in ipairs(wrap(n * 2 .. " " .. GANG[k.gang].name .. ": " .. GANG[k.gang].bonus[n], 23)) do
      g:Text(text, x, y, 10, GANG_COLOR[k.gang], 1, 5, "LEFT")
      y = y + 12
    end
    y = y + 2
  end
end

local function under(mx, my, x, y) return abs(mx - x) < CELL / 2 and abs(my - y) < CELL / 2 end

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

-- Life at the outer edges as the names stand: the one on the left is the player whose Seat the window shows.
local function head(v, g, text, color, round)
  local l = lives(v)
  g:Text(tostring(math.max(0, l[v.seat])), 200, 20, 20, GREEN, 1, 6, "RIGHT")
  g:Image("Suit_heart", 213, 20, 18, HEART, 1, 6)
  g:Image("Suit_heart", 427, 20, 18, HEART, 1, 6)
  g:Text(tostring(math.max(0, l[3 - v.seat])), 440, 20, 20, RED, 1, 6, "LEFT")
  g:Text(roundText(v.state, round or v.state.round), 320, 12, 10, DIM, 1, 6)
  g:Text(text, 320, 27, 13, color, 1, 6)
end

-- An army as it stood when the last Battle began; faded: the other one while I plan. Returns the one under the mouse.
local function standing(v, g, armies, seat, alpha, mx, my)
  local hover
  for _, u in ipairs(armies and armies[seat] or {}) do
    local x, y = fieldXY(onBoard(seat, u.at))
    hooligan(v, g, x, y, u.k, u.s, seat, alpha, 9)
    if under(mx, my, x, y) then hover = u end
  end
  return hover
end

local function first(name) return name:match("^%S+") or name end -- names have a surname too, and the column is narrow

local function titles(v, theirs)
  if v.me then return "YOUR GANGS", theirs end
  return first(v.names[1]):upper(), first(v.names[2]):upper()
end

-- The report: the damage of every Hooligan as a bar, what raised ones did together, and at the end what the lost
-- Life is made of. snap: how far the Battle is; over: it is decided, and the best stand first.
local function report(v, g, snap, over)
  local b, loss = v.last.battle, v.last.loss
  g:Rect(0, REPORT_Y, 640, REPORT_H, PANEL, 1, 16)
  g:Rect(0, REPORT_Y, 640, 2, SLOT, 1, 17)
  local text, color = "Damage done", DIM
  local w = b.winner
  if over and w == 0 then
    text, color = (b.timeUp and "The time is up" or "Nobody is left standing") .. ": a draw. Both lose " .. loss[1] .. " Life.", AMBER
  elseif over then
    text = (w == v.me and "Battle won. " or v.me and "Battle lost. " or first(v.names[w]) .. " wins. ") .. (3 - w == v.me and "You lose " or first(v.names[3 - w]) .. " loses ")
      .. loss[3 - w] .. " Life: 1, and " .. loss[3 - w] - 1 .. " for " .. b.left[w] .. " still standing."
    color = w == v.seat and GREEN or RED
  end
  g:Text(text, 10, REPORT_Y + 14, 12, color, 1, 18, "LEFT")
  local rows, top = { {}, {} }, 1
  local raised = { 0, 0 }
  for id, u in ipairs(b.units) do
    local done = snap.done[id] or 0
    if u.raised then raised[u.team] = raised[u.team] + done
    else
      table.insert(rows[u.team], { name = KIND[u.kind].name, star = u.star, done = done, id = id, out = (snap[id * 4 - 1] or 0) <= 0 })
      top = math.max(top, done)
    end
  end
  for team, list in ipairs(rows) do
    if over then
      table.sort(list, function(a, c)
        if a.done ~= c.done then return a.done > c.done end
        return a.id < c.id
      end)
    end
    if raised[team] > 0 then
      list[#list + 1] = { name = "Raised helpers", star = 1, done = raised[team] }
      top = math.max(top, raised[team])
    end
  end
  for team, list in ipairs(rows) do
    local x = team == v.seat and 10 or 330
    for i, row in ipairs(list) do
      local y, wide = REPORT_Y + 16 + i * 17, math.max(1, floor(130 * row.done / top))
      local shade = row.out and 0.45 or 1
      g:Text(row.name, x, y, 11, WHITE, shade, 18, "LEFT")
      if row.star > 1 then suns(g, x + 110, y, row.star, 11, shade, 18) end
      g:Rect(x + 130, y - 5, wide, 10, team == v.seat and GREEN or RED, 0.85 * shade, 18)
      g:Text(tostring(row.done), x + 135 + wide, y, 11, WHITE, shade, 18, "LEFT")
    end
  end
end

local function drawBattle(v, g)
  local b, f = v.last.battle, v.frame
  if not f then return end
  local mx, my = v.canvas:Mouse()
  local now, nxt = b.snaps[f.t], b.snaps[f.t + 1] or b.snaps[f.t]
  local lunge = {}
  if nxt ~= now and v.play.started and not v.play.over then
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
  -- VanCleef's leap comes before the first tick: it is shown while the Battle is about to begin.
  local leap = v.play.started and 1 or math.max(0, math.min(1, 1.4 * (1 - v.play.wait / v.last.lead) - 0.2))
  local pin, hover, chosen = v.scratch.pin, nil, nil
  local count = { 0, 0 }
  for id, u in ipairs(b.units) do
    local n = id * 4
    local hp = now[n - 1]
    if hp and hp > 0 then
      local bx, by = now[n - 3], now[n - 2]
      local x, y = fieldXY(bx + ((nxt[n - 3] or bx) - bx) * f.f, by + ((nxt[n - 2] or by) - by) * f.f)
      local l = lunge[bx * 7 + by]
      if l then x, y = x + l[1], y + l[2] end
      if leap < 1 and (u.sx ~= bx or u.sy ~= by) then
        local sx, sy = fieldXY(u.sx, u.sy)
        x, y = sx + (x - sx) * leap, sy + (y - sy) * leap - 40 * math.sin(math.pi * leap)
      end
      local mark = now[n]
      hooligan(v, g, x, y, u.kind, u.star, u.team, mark == 3 and leap >= 1 and 0.4 or 1, 9, mark)
      healthBar(g, x, y, hp, u.max, u.team, v.seat)
      if not u.raised then count[u.team] = count[u.team] + 1 end
      if under(mx, my, x, y) then hover = id end
      if pin == id then g:Ring(x, y, 21, WHITE, 1, 14) end
    end
  end
  v.scratch.hover = hover
  local id = hover or pin
  if id then chosen = { k = b.units[id].kind, s = b.units[id].star, hp = math.max(0, now[id * 4 - 1] or 0) } end
  head(v, g, count[v.seat] .. " : " .. count[3 - v.seat] .. " standing", WHITE, v.last.round)
  local armies = v.last.after.armies
  local mine, theirs = titles(v, "THEIR GANGS")
  gangs(g, MINE_Y, mine, armies[v.seat])
  gangs(g, THEIRS_Y, theirs, armies[3 - v.seat], true)
  info(g, chosen, INFO_H - 28)
  report(v, g, now, v.play.over)
end

local USE = { star = { "makes", 62 }, pair = { "2 of 3", 40 }, gang = { "+ Gang", 42 } }

local function shop(v, g, d)
  local drag = v.plan.drag
  local selling = drag and drag.unit and drag.moved
  for i = 1, Hooligans.SHOP do
    local kind, x = d.shop[i], cardX(i)
    local held = d.hold == i
    if held then
      for _, r in ipairs({ { 0, 0, CARD_W, 2 }, { 0, CARD_H - 2, CARD_W, 2 }, { 0, 0, 2, CARD_H }, { CARD_W - 2, 0, 2, CARD_H } }) do
        g:Rect(x + r[1], SHOP_Y + r[2], r[3], r[4], AMBER, 1, 6)
      end
    end
    if kind and not (drag and drag.shop == i and drag.moved) then
      local k, use = KIND[kind], USE[Hooligans.Use(d, kind)]
      local rich = d.gold >= k.cost
      hooligan(v, g, x + 24, SHOP_Y + 25, kind, 1, v.seat, 1, 9)
      g:Icon(COIN, x + CARD_W - 26, SHOP_Y + 13, 14, 15)
      g:Text(tostring(k.cost), x + CARD_W - 16, SHOP_Y + 13, 14, rich and GOLD or RED, 1, 15, "LEFT")
      if use and not selling then -- its text would show through what is laid over the Shop then
        g:Rect(x + CARD_W - use[2] - 3, SHOP_Y + 25, use[2], 14, HELD, 1, 15)
        g:Text(use[1], x + CARD_W - use[2], SHOP_Y + 32, 10, use == USE.gang and GANG_COLOR[k.gang] or GOLD, 1, 16, "LEFT")
        if use == USE.star then suns(g, x + CARD_W - 16, SHOP_Y + 32, 2, 12, 1, 16) end
      end
      g:Text(#k.name > 13 and k.name:gsub("^%S+ ", "") or k.name, x + CARD_W / 2, SHOP_Y + 54, 11, WHITE, 1, 9)
      g:Text(GANG[k.gang].name .. ", " .. (k.range > 1 and "ranged" or "melee"), x + CARD_W / 2, SHOP_Y + 68, 9, GANG_COLOR[k.gang], 1, 9)
      local hp, dmg = Battle.Numbers(kind, 1)
      g:Image("Suit_heart", x + 16, SHOP_Y + 83, 10, HEART, 1, 9)
      g:Text(tostring(hp), x + 23, SHOP_Y + 83, 10, WHITE, 1, 9, "LEFT")
      g:Icon(SWORD, x + 54, SHOP_Y + 83, 12, 9)
      g:Text(tostring(dmg), x + 62, SHOP_Y + 83, 10, WHITE, 1, 9, "LEFT")
      if not rich then g:Rect(x, SHOP_Y, CARD_W, CARD_H - STRIP, DARK, 0.45, 14) end
      -- Canvas text has a dark outline, so it is light on a dark strip: dark letters on amber were a smudge in the client.
      g:Rect(x + 2, SHOP_Y + CARD_H - STRIP, CARD_W - 4, STRIP - 2, held and HELD or { 0.24, 0.27, 0.33 }, 1, 5)
      g:Text(held and "RESERVED" or "Reserve", x + CARD_W / 2, SHOP_Y + CARD_H - STRIP / 2 - 1, held and 10 or 9, held and AMBER or (d.res > 0 and DIM or { 0.4, 0.42, 0.46 }), 1, 9)
    elseif not kind then
      g:Text("sold", x + CARD_W / 2, SHOP_Y + CARD_H / 2, 10, DIM, 0.5, 9)
    end
  end
  if selling then
    g:Rect(SHOP_X, SHOP_Y, SHOP_W, CARD_H, DARK, 0.88, 16)
    g:Text("DROP HERE TO SELL FOR " .. Hooligans.Worth(d.units[drag.unit]) .. " GOLD", SHOP_X + SHOP_W / 2, SHOP_Y + CARD_H / 2, 14, GOLD, 1, 17)
  end
end

-- While something is dragged: the fields it may go to, and those where it would change places with somebody.
local function targets(v, g, d, drag)
  local u, kind = d.units[drag.unit], d.shop[drag.shop]
  local taken = {}
  for n, other in ipairs(d.units) do if other.at and n ~= drag.unit then taken[other.at] = true end end
  local room = Hooligans.Count(d) < d.cap or u and u.at or kind and Hooligans.Use(d, kind) == "star"
  local at = fieldAt(v.seat, drag.x, drag.y)
  for f = 0, 27 do
    local color = taken[f] and u and AMBER or not taken[f] and room and GREEN
    if color then
      local x, y = fieldXY(onBoard(v.seat, f))
      g:Rect(x - CELL / 2 + 1, y - CELL / 2 + 1, CELL - 2, CELL - 2, color, f == at and 0.5 or 0.16, 7)
    end
  end
end

local function timer(v, g)
  if not v.left then return end
  g:Rect(SHOP_X, 408, SHOP_W, 5, DARK, 1, 5)
  g:Rect(SHOP_X, 408, math.max(1, SHOP_W * math.min(1, v.left / v.time)), 5, v.left < 10 and RED or ns.Style.COLOR.accent, 1, 6)
end

-- The Hooligan of the draft that a click holds on the right; it is gone when it was sold or merged into another.
local function pinned(v, d)
  local pin = v.plan.pin
  for n, u in ipairs(d.units) do if u == pin then return n, u end end
end

local function drawPlan(v, g)
  local st, d = v.state, draft(v)
  local mx, my = v.canvas:Mouse()
  local other = 3 - v.seat
  local armies = st.armies or { {}, {} }
  if not d then -- watching, or it is over: the armies of the last Battle and its report
    local hover = standing(v, g, armies, 1, 1, mx, my)
    hover = standing(v, g, armies, 2, 1, mx, my) or hover
    head(v, g, "", WHITE)
    local mine, theirs = titles(v, "THEIR LAST ARMY")
    gangs(g, MINE_Y, mine, armies[v.seat])
    gangs(g, THEIRS_Y, theirs, armies[other], true)
    info(g, hover, INFO_H)
    if v.last then report(v, g, v.last.battle.snaps[#v.last.battle.snaps], true) end
    return
  end
  local hover = standing(v, g, armies, other, 0.42, mx, my)
  local drag = v.plan.drag
  local moving = drag and drag.moved and drag
  local _, pin = pinned(v, d)
  local slots = {}
  for slot, n in ipairs(benched(d)) do slots[n] = slot end
  for n, u in ipairs(d.units) do
    if not (moving and moving.unit == n) then
      local x, y
      if u.at then x, y = fieldXY(onBoard(v.seat, u.at)) else x, y = benchXY(slots[n]) end
      hooligan(v, g, x, y, u.k, u.s, v.seat, 1, 9)
      if under(mx, my, x, y) then hover = u end
      if u == pin then g:Ring(x, y, 21, WHITE, 1, 14) end
    end
  end
  local i = shopAt(mx, my)
  if i and d.shop[i] then hover = { k = d.shop[i], s = 1 } end
  if v.plan.report then hover = nil end
  if not v.plan.report then shop(v, g, d) end
  if moving then
    targets(v, g, d, moving)
    hover = d.units[moving.unit] or { k = d.shop[moving.shop], s = 1 }
    hooligan(v, g, moving.x, moving.y, hover.k, hover.s, v.seat, 0.9, 21)
  end

  local board = Hooligans.Count(d)
  head(v, g, "Army " .. board .. " of " .. d.cap, board < d.cap and AMBER or GREEN)
  gangs(g, MINE_Y, "YOUR GANGS", Hooligans.Army(d))
  gangs(g, THEIRS_Y, st.armies and "THEIR LAST ARMY" or "THEIR ARMY", armies[other], true)
  info(g, hover or pin, INFO_H)
  if hover and hover ~= pin and not moving and (hover.at or not d.shop[i]) and v.canPlan and pinned({ plan = { pin = hover } }, d) then
    g:Text("Click it to keep this", INFO_X + 8, Y0 + INFO_H - 24, 10, DIM, 1, 5, "LEFT")
    g:Text("open, or to sell it.", INFO_X + 8, Y0 + INFO_H - 12, 10, DIM, 1, 5, "LEFT")
  end
  g:Icon(COIN, 10, 420, 20, 5)
  g:Text(tostring(d.gold), 25, 420, 20, GOLD, 1, 5, "LEFT")
  g:Text("+" .. Hooligans.Income(d.gold) .. " next Round", 0, 440, 10, DIM, 1, 5, "LEFT")
  timer(v, g)
  if v.plan.report and v.last then report(v, g, v.last.battle.snaps[#v.last.battle.snaps], true) end
end

function Board.Draw(v, g)
  if v.play then drawBattle(v, g) else drawPlan(v, g) end
end

-- The mouse ---------------------------------------------------------------------------------

-- ok, why: what the draft answered. A refusal, and what came out differently than asked, also stands at the mouse.
local function did(v, ok, why, x, y)
  v.plan.note = why
  if ok then v.Sound("pick") end
  if why and x then v.canvas:Float(why, x, y - 14, ok and AMBER or RED, 13) end
  return ok
end

function Board.Down(v, x, y)
  local d, plan = draft(v), v.plan
  plan.drag, plan.press = nil, nil
  if not d then return end
  if plan.report then plan.report = nil return end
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
  if n then plan.drag = { unit = n, x = x, y = y, fromX = x, fromY = y } else plan.pin = nil end
end

-- In a Battle a click holds a Hooligan's text on the right.
function Board.Look(v)
  if v.play then v.scratch.pin = v.scratch.hover elseif v.plan then v.plan.report = nil end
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
  local function done(ok, why) return did(v, ok, why, x, y) end
  if press then
    local i, strip = shopAt(x, y)
    if i == press and strip then done(Hooligans.Reserve(d, i)) end
    return
  end
  if not drag then return end
  local at, onFields = fieldAt(v.seat, x, y)
  local slot = benchAt(x, y)
  if drag.shop and not drag.moved then
    local kind = d.shop[drag.shop]
    done(Hooligans.Buy(d, drag.shop, Hooligans.Spot(d, kind)))
  elseif drag.shop then
    if slot then done(Hooligans.Buy(d, drag.shop))
    elseif at then done(Hooligans.Buy(d, drag.shop, at))
    elseif onFields then done(false, "That is not your half.") end
  elseif not drag.moved then
    local u = d.units[drag.unit]
    plan.pin = plan.pin ~= u and u or nil
  else
    if at then done(Hooligans.Place(d, drag.unit, at))
    elseif slot then done(Hooligans.Place(d, drag.unit, nil))
    elseif onShop(x, y) then done(Hooligans.Sell(d, drag.unit))
    elseif onFields then done(false, "That is not your half.") end
  end
end

-- A right-click on an offer puts the Reserve on it or takes it off, as a click on its lower edge does.
function Board.Right(v, x, y)
  local d = draft(v)
  local i = d and shopAt(x, y)
  if i and d.shop[i] and not v.plan.report then
    local ok, why = Hooligans.Reserve(d, i)
    did(v, ok, why, x, y)
  end
end

-- Texts and tools --------------------------------------------------------------------------------

-- Beside the Bench; without one (I look on, or it is over) in the corner of the report.
function Board.ReplayAt(v) return draft(v) and { 464, 371, 86, 22 } or { 554, REPORT_Y + 4, 80, 20 } end

function Board.Covers(v) return not v.play and v.plan and v.plan.report and v.last ~= nil or false end

function Board.Tools(v)
  if v.play then
    local text, go = v.Skip()
    return text and { { text = text, at = { INFO_X, Y0 + INFO_H - 22, INFO_W, 22 }, click = go } } or {}
  end
  local d = draft(v)
  if not d then return {} end
  local plan, list = v.plan, {}
  local function show(on)
    return function()
      plan.report = on
      v.Changed()
    end
  end
  if plan.report then return { { text = "Close", at = { 554, REPORT_Y + 4, 80, 20 }, click = show(nil) } } end
  if v.last then list[1] = { text = "Last Battle", at = { 554, 371, 86, 22 }, click = show(true), tip = "Who did how much damage, and what the Life was lost for." } end
  if not v.canPlan then return list end
  local kept = d.hold and d.shop[d.hold]
  list[#list + 1] = {
    text = "Reroll", at = { 0, 458, 82, 72 }, on = kept and true or false, off = d.gold < 1,
    sub = kept and "1 Gold and\n1 Reserve" or "1 Gold\nReserves: " .. d.res,
    tip = kept and "Your reserved " .. KIND[kept].name .. " stays, and that uses up 1 of your " .. d.res .. (d.res == 1 and " Reserve." or " Reserves.")
      or "Five new offers for 1 Gold.",
    click = function()
      did(v, Hooligans.Reroll(d))
      v.Changed()
    end,
  }
  local n, u = pinned(v, d)
  if n then
    list[#list + 1] = { text = "Sell for " .. Hooligans.Worth(u) .. " Gold", at = { INFO_X + 8, Y0 + INFO_H - 34, INFO_W - 16, 26 }, click = function()
      did(v, Hooligans.Sell(d, (pinned(v, d))))
      v.Changed()
    end }
  end
  return list
end

function Board.LockNote(v)
  local d = draft(v)
  local free = d and d.cap - Hooligans.Count(d) or 0
  return free > 0 and free .. (free == 1 and " place free" or " places free") or ""
end

function Board.Choice(v)
  local d = draft(v)
  return d and Hooligans.Encode(d) or nil
end

function Board.Hint(v)
  if v.plan.note then return v.plan.note end
  local d = draft(v)
  if d and #d.units == 0 then return "Click an offer: it takes a good place on your half. Or drag it where you want it." end
  return "Click an offer to buy it. Drag to move. Click a Hooligan to read about it or to sell it."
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

function Board.Score() return "", "", "" end -- drawn on the board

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
    v.canvas:Float("DRAW", 320, 170, AMBER)
    v.Say((b.timeUp and "The time is up" or "Nobody is left standing") .. ": a draw. Both lose " .. loss[1] .. " Life.")
    return
  end
  v.canvas:Float(not v.me and v.names[w]:upper() .. " WINS" or w == v.me and "BATTLE WON" or "BATTLE LOST", 320, 170, w == v.seat and GREEN or RED)
  v.Say(v.Name(w) .. (w == v.me and " win" or " wins") .. " the Battle with " .. b.left[w] .. " still standing: "
    .. (3 - w == v.me and "you lose " or v.names[3 - w] .. " loses ") .. loss[3 - w] .. " Life.")
end
