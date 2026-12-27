-- Arcade: Hogger's Hooligans, an autobattler for two. Each Round both spend Gold in their Shop
-- and place their Hooligans, hidden; then the two armies fight it out by themselves (Battle.lua).
-- Whoever loses a Battle loses Life. Chance is in the Shop only, and it comes from the Duel's
-- seed, so both clients can check every purchase. Pure.
--
-- State: { round, seed, last (the last Round; 0: none, the Duel goes on until somebody has no Life left), winner, armies (of the last Battle, by Seat), players[seat] = { gold, life,
--   res (Reserves left), hold (the Shop place held in Reserve, or false), shop[1..5] (kind, false
--   once bought), units = { { k (kind), s (Stars), at (field of the own half, nil: on the Bench) } } } }
--
-- A Pick is the whole buy phase as text, "<what was done>/<where everybody stands>":
--   1 .. 5   bought that Shop place        r        rerolled
--   A .. E   put the Reserve on that place, or took it off again
--   a .. m   sold the Hooligan with that number (as the list stood then)
-- and after the slash one character per Hooligan: its field (FIELD) or - for the Bench.
-- A draft is one player's Round while it is being planned: the board, the bot and CanPlay all
-- go through the same Buy, Reroll, Reserve, Sell and Place.
local _, ns = ...

local Sim, Battle = ns.Sim, ns.Battle
local floor, min, ceil = math.floor, math.min, math.ceil
local KIND = Battle.KIND

local Hooligans = { LIFE = 20, LAST_ROUND = 15, BENCH = 6, RESERVES = 3, SHOP = 5, ARMY = 7, GOLD = 5, INTEREST = 2,
  DRAW_COSTS = 2, PICK_MAX = 100, FAST = 2 }
ns.Hooligans = Hooligans

local FIELD = "abcdefghijklmnopqrstuvwxyzAB" -- the 28 fields of a half: column * 7 + row

-- How many Hooligans may stand on the board in that Round.
function Hooligans.Cap(round) return min(round + 1, Hooligans.ARMY) end

-- The Shop's chances in percent for a Hooligan of 1, 2 and 3 Gold.
function Hooligans.Odds(round)
  if round <= 2 then return { 80, 20, 0 } end
  if round <= 4 then return { 60, 30, 10 } end
  return { 40, 40, 20 }
end

-- The Gold a Round brings to somebody who kept that much.
function Hooligans.Income(gold) return Hooligans.GOLD + min(Hooligans.INTEREST, floor(gold / 5)) end

-- What a Hooligan sells for: what was paid for it.
function Hooligans.Worth(u) return KIND[u.k].cost * 3 ^ (u.s - 1) end

-- The five offers of a Shop: from the seed, the Seat, the Round and how often it was rerolled.
function Hooligans.Offers(seed, seat, round, rolls)
  local o = { s = (seed + seat * 7919 + round * 104729 + rolls * 1299709) % 2147483646 + 1 }
  for _ = 1, 3 do Sim.Next(o) end -- neighbouring seeds start alike
  local odds, out = Hooligans.Odds(round), {}
  for i = 1, Hooligans.SHOP do
    local r = Sim.Int(o, 100)
    local list = Battle.BY_COST[r < odds[1] and 1 or r < odds[1] + odds[2] and 2 or 3]
    out[i] = list[Sim.Int(o, #list) + 1]
  end
  return out
end

-- New offers for p; the one held in Reserve stays, and that uses up one of the Duel's Reserves.
local function roll(p, seed, seat, round, rolls)
  local new = Hooligans.Offers(seed, seat, round, rolls)
  local kept = p.hold and p.shop[p.hold]
  if kept then
    new[p.hold] = kept
    p.res = p.res - 1
  end
  if not kept or p.res <= 0 then p.hold = false end
  p.shop = new
end

-- set: the options chosen before the game (Setup.lua).
function Hooligans.Start(a, b, set)
  local st = { round = 1, seed = Sim.Seed(a, b), last = set and set.rounds or Hooligans.LAST_ROUND, players = {} }
  for seat = 1, 2 do
    st.players[seat] = { gold = Hooligans.GOLD, life = set and set.life or Hooligans.LIFE, res = Hooligans.RESERVES, hold = false,
      shop = Hooligans.Offers(st.seed, seat, 1, 0), units = {} }
  end
  return st
end

-- Drafts ---------------------------------------------------------------------------------

function Hooligans.Draft(st, seat)
  local p = st.players[seat]
  local d = { round = st.round, seat = seat, seed = st.seed, cap = Hooligans.Cap(st.round), rolls = 0, acts = "",
    gold = p.gold, life = p.life, res = p.res, hold = p.hold, shop = {}, units = {} }
  for i = 1, Hooligans.SHOP do d.shop[i] = p.shop[i] end
  for i, u in ipairs(p.units) do d.units[i] = { k = u.k, s = u.s, at = u.at } end
  return d
end

-- How many of the draft stand on the board and sit on the Bench.
function Hooligans.Count(d)
  local board = 0
  for _, u in ipairs(d.units) do if u.at then board = board + 1 end end
  return board, #d.units - board
end

local function unitAt(d, at)
  for i, u in ipairs(d.units) do if u.at == at then return i end end
end

-- Whether one more thing fits into the Pick.
local function room(d) return #d.acts + #d.units + 3 <= Hooligans.PICK_MAX end
local LONG = "That is all one Round can hold."

-- The third Hooligan of a kind with that many Stars makes one of all three, with a Star more; and so on up to
-- three Stars. The first of the list is the one that stays: who stands where must not decide that, because
-- another client learns the fields from the end of the Pick only, and its list has to be the same as mine.
-- It stands where one of the three stood: on field `at` when one is there, else where the first on the board
-- is, else on the Bench. Returns it, nil when there are no three.
local function merge(d, kind, star, at)
  if star >= Battle.STARS then return end
  local same, field = {}, nil
  for n, u in ipairs(d.units) do
    if u.k == kind and u.s == star then
      same[#same + 1] = n
      if u.at and (not field or u.at == at) then field = u.at end
    end
  end
  if #same < 3 then return end
  local one = d.units[same[1]]
  one.s, one.at = star + 1, field
  table.remove(d.units, same[3])
  table.remove(d.units, same[2])
  return merge(d, kind, star + 1, at) or one
end

-- Buys the offer at Shop place i; at: the field it goes to (nil: the Bench). The third copy of a Hooligan with
-- one Star merges all three into one with two (merge above). With none of them on the board it goes to `at`,
-- when there is room. true, and a text when it does not stand where it was put; or false and why not.
function Hooligans.Buy(d, i, at)
  local kind = d.shop[i]
  if not kind then return false, "Nothing there." end
  if d.gold < KIND[kind].cost then return false, "Not enough Gold." end
  if not room(d) then return false, LONG end
  local twins, field = 0, nil
  for _, u in ipairs(d.units) do
    if u.k == kind and u.s == 1 then twins, field = twins + 1, field or u.at end
  end
  local board, bench = Hooligans.Count(d)
  local new = { k = kind, s = 1, at = at }
  if twins >= 2 then
    if at and (field or unitAt(d, at) or board >= d.cap) then new.at = nil end
  elseif d.replay then -- where it went is in the Pick's second half
    if #d.units >= d.cap + Hooligans.BENCH then return false, "No room for another Hooligan." end
  elseif at then
    if unitAt(d, at) then return false, "That field is taken." end
    if board >= d.cap then return false, "Your army is full this Round." end
  elseif bench >= Hooligans.BENCH then
    return false, "The Bench is full."
  end
  d.units[#d.units + 1] = new
  local one = merge(d, kind, 1, at)
  d.gold, d.shop[i] = d.gold - KIND[kind].cost, false
  if d.hold == i then d.hold = false end
  d.acts = d.acts .. i
  if one and at and one.at ~= at then
    return true, KIND[kind].name .. ": three became one, " .. (one.at and "where one of them stood." or "on the Bench.")
  end
  return true
end

function Hooligans.Reroll(d)
  if d.gold < 1 then return false, "Not enough Gold." end
  if not room(d) then return false, LONG end
  d.gold, d.rolls = d.gold - 1, d.rolls + 1
  roll(d, d.seed, d.seat, d.round, d.rolls)
  d.acts = d.acts .. "r"
  return true
end

-- Puts the Reserve on Shop place i, or takes it off when it is there.
function Hooligans.Reserve(d, i)
  if not d.shop[i] then return false, "Nothing there." end
  if d.res <= 0 then return false, "No Reserves left in this Duel." end
  if not room(d) then return false, LONG end
  d.hold = d.hold ~= i and i
  d.acts = d.acts .. string.char(64 + i)
  return true
end

function Hooligans.Sell(d, n)
  local u = d.units[n]
  if not u then return false, "Nobody there." end
  if not room(d) then return false, LONG end
  d.gold = d.gold + Hooligans.Worth(u)
  table.remove(d.units, n)
  d.acts = d.acts .. string.char(96 + n)
  return true
end

-- Moves Hooligan n to a field (nil: the Bench). Whoever stands there swaps places with it.
function Hooligans.Place(d, n, at)
  local u = d.units[n]
  if not u then return false, "Nobody there." end
  if at == u.at then return true end
  local board, bench = Hooligans.Count(d)
  if not at then
    if bench >= Hooligans.BENCH then return false, "The Bench is full." end
  else
    local other = unitAt(d, at)
    if other then d.units[other].at = u.at
    elseif not u.at and board >= d.cap then return false, "Your army is full this Round." end
  end
  u.at = at
  return true
end

local ROWS = { 3, 2, 4, 1, 5, 0, 6 } -- the middle first
local FRONT, BACK = { 3, 2, 1, 0 }, { 1, 0, 2, 3 } -- the columns, best first: melee and who shoots

-- The first free field that suits a kind. used: field -> true.
local function spot(used, kind)
  for _, col in ipairs(KIND[kind].range > 1 and BACK or FRONT) do
    for _, row in ipairs(ROWS) do
      if not used[col * 7 + row] then return col * 7 + row end
    end
  end
end

-- Where a click puts an offer of that kind: a free field, nil (the Bench) when the army is full. Nobody else moves.
function Hooligans.Spot(d, kind)
  if Hooligans.Count(d) >= d.cap then return nil end
  local used = {}
  for _, u in ipairs(d.units) do if u.at then used[u.at] = true end end
  return spot(used, kind)
end

-- What buying one of that kind would bring: "star" (it is the third copy), "pair" (the second), "gang" (it turns
-- on a bonus of its Gang when it stands on the board) or nil.
function Hooligans.Use(d, kind)
  local same = 0
  for _, u in ipairs(d.units) do if u.k == kind and u.s == 1 then same = same + 1 end end
  if same > 0 then return same >= 2 and "star" or "pair" end
  local army = Hooligans.Army(d)
  local now = Battle.Levels(army)
  army[#army + 1] = { k = kind, s = 1 }
  local g = KIND[kind].gang
  return Battle.Levels(army)[g] > now[g] and "gang" or nil
end

function Hooligans.Encode(d)
  local out = {}
  for i, u in ipairs(d.units) do out[i] = u.at and FIELD:sub(u.at + 1, u.at + 1) or "-" end
  return d.acts .. "/" .. table.concat(out)
end

-- The draft a Pick's text leads to, or nil and why it is not a Pick seat may make now.
function Hooligans.Read(st, seat, text)
  if type(text) ~= "string" or #text > Hooligans.PICK_MAX then return nil, "malformed" end
  local acts, layout = text:match("^([1-5rA-Ea-m]*)/([%-a-zAB]*)$")
  if not acts then return nil, "malformed" end
  local d = Hooligans.Draft(st, seat)
  d.replay = true
  for i = 1, #acts do
    local c, b = acts:sub(i, i), acts:byte(i)
    local ok, why
    if c == "r" then ok, why = Hooligans.Reroll(d)
    elseif b <= 57 then ok, why = Hooligans.Buy(d, b - 48)
    elseif b <= 69 then ok, why = Hooligans.Reserve(d, b - 64)
    else ok, why = Hooligans.Sell(d, b - 96) end
    if not ok then return nil, why end
  end
  if #layout ~= #d.units then return nil, "malformed" end
  local used = {}
  for i, u in ipairs(d.units) do
    local c = layout:sub(i, i)
    u.at = c ~= "-" and FIELD:find(c, 1, true) - 1 or nil
    if u.at then
      if used[u.at] then return nil, "two on one field" end
      used[u.at] = true
    end
  end
  local board, bench = Hooligans.Count(d)
  if board > d.cap then return nil, "too many on the board" end
  if bench > Hooligans.BENCH then return nil, "too many on the Bench" end
  d.replay = nil
  return d
end

function Hooligans.CanPlay(st, seat, text)
  local d, why = Hooligans.Read(st, seat, text)
  if not d then return false, why end
  return true
end

-- No plan in time: nothing is bought and everybody stays where they stood.
function Hooligans.Auto(st, seat) return Hooligans.Encode(Hooligans.Draft(st, seat)) end

-- The army of a draft or of a player of a state: who stands on the board.
function Hooligans.Army(p)
  local army = {}
  for _, u in ipairs(p.units) do
    if u.at then army[#army + 1] = { k = u.k, s = u.s, at = u.at } end
  end
  return army
end

-- The Round ------------------------------------------------------------------------------

-- The Life a Battle costs: { seat 1, seat 2 }. The loser pays 1 and 1 more for every two bought
-- Hooligans the winner has left (rounded up); a draw costs both.
function Hooligans.Loss(winner, left)
  if winner == 0 then return { Hooligans.DRAW_COSTS, Hooligans.DRAW_COSTS } end
  local loss = { 0, 0 }
  loss[3 - winner] = 1 + ceil(left[winner] / 2)
  return loss
end

-- Both buy and place as picked, then the Battle. last: what the playback needs (frames: one per
-- 1/60 s, { t (snapshot shown), f (how far towards the next) }) and what came of it: battle
-- (Battle.Run's result), loss, after (the state that follows). A tick is shown in six frames; once
-- only two Hooligans are left, in two (FAST), so the end does not drag.
function Hooligans.Resolve(st, picks)
  local drafts = { Hooligans.Read(st, 1, picks[1]), Hooligans.Read(st, 2, picks[2]) }
  local armies = { Hooligans.Army(drafts[1]), Hooligans.Army(drafts[2]) }
  local battle = Battle.Run(armies, true)
  local loss = Hooligans.Loss(battle.winner, battle.left)

  local next = { round = st.round + 1, seed = st.seed, last = st.last, players = {}, armies = armies }
  for seat = 1, 2 do
    local d = drafts[seat]
    next.players[seat] = { gold = d.gold, life = d.life - loss[seat], res = d.res, hold = d.hold, shop = d.shop, units = d.units }
  end
  local a, b = next.players[1].life, next.players[2].life
  local last = st.last or Hooligans.LAST_ROUND
  if a <= 0 or b <= 0 or (last > 0 and st.round >= last) then
    next.winner = a == b and "draw" or a > b and 1 or 2
  else
    for seat = 1, 2 do
      local p = next.players[seat]
      p.gold = p.gold + Hooligans.Income(p.gold)
      roll(p, st.seed, seat, next.round, 0)
    end
  end

  local frames, events, first = {}, battle.events, {}
  for t = 1, #battle.snaps do
    local snap, alive = battle.snaps[t], 0
    for id = 1, #battle.units do
      if (snap[id * 4 - 1] or 0) > 0 then alive = alive + 1 end
    end
    local per = alive <= 2 and Hooligans.FAST or 6
    first[t] = #frames + 1
    for j = 0, t < #battle.snaps and per - 1 or 0 do frames[#frames + 1] = { t = t, f = j / per } end
  end
  for _, e in ipairs(events) do e.s = first[e.t + 1] end
  return next, { frames = frames, events = events, lead = 0.8, tail = 3.5, -- the tail: time to read the report
     battle = battle, loss = loss, after = next }
end

function Hooligans.Serialize(st)
  local out = { st.round, st.seed, tostring(st.winner) }
  for seat = 1, 2 do
    local p = st.players[seat]
    out[#out + 1] = string.format("%d,%d,%d,%s", p.gold, p.life, p.res, tostring(p.hold))
    local shop = {}
    for i = 1, Hooligans.SHOP do shop[i] = p.shop[i] or "-" end
    out[#out + 1] = table.concat(shop, ",")
    local units = {}
    for i, u in ipairs(p.units) do units[i] = u.k .. u.s .. (u.at and FIELD:sub(u.at + 1, u.at + 1) or "-") end
    out[#out + 1] = table.concat(units, ",")
  end
  return table.concat(out, ";")
end

-- The bot ----------------------------------------------------------------------------------

-- The best in front and in the middle, who shoots further back, the rest on the Bench.
local function line(d)
  local order = {}
  for i, u in ipairs(d.units) do order[i] = { u = u, i = i, worth = Hooligans.Worth(u) + (KIND[u.k].cost == 3 and 1 or 0) } end
  table.sort(order, function(a, b)
    if a.worth ~= b.worth then return a.worth > b.worth end
    return a.i < b.i
  end)
  local used = {}
  for n, o in ipairs(order) do
    o.u.at = nil
    if n <= d.cap then
      o.u.at = spot(used, o.u.k)
      used[o.u.at] = true
    end
  end
end

-- Rules of thumb, one purchase or reroll per step: complete a pair, fill a Gang, reroll when
-- there is Gold to spare, reserve the copy it cannot pay yet.
function Hooligans.NewBot(st, seat, random)
  local d = Hooligans.Draft(st, seat)
  local bot = { steps = 0, rerolls = 0 }
  local function wants()
    local _, bench = Hooligans.Count(d)
    local best, top
    for i = 1, Hooligans.SHOP do
      local kind = d.shop[i]
      if kind and KIND[kind].cost <= d.gold then
        local twins, has, gang = 0, false, {}
        for _, u in ipairs(d.units) do
          if u.k == kind then
            has = true
            if u.s == 1 then twins = twins + 1 end
          end
          if KIND[u.k].gang == KIND[kind].gang then gang[u.k] = true end
        end
        local mates = 0
        for _ in pairs(gang) do mates = mates + 1 end
        local full = bench >= Hooligans.BENCH or (twins == 0 and #d.units >= d.cap + 3)
        if twins >= 2 or not full then
          local score = KIND[kind].cost + twins * 4 + (has and 0 or mates * 1.5) + random()
          if not top or score > top then best, top = i, score end
        end
      end
    end
    return best
  end
  function bot.Step(self)
    if self.done then return end
    self.steps = self.steps + 1
    local i = self.steps <= 40 and wants()
    if i and Hooligans.Buy(d, i) then return end
    if not i and self.steps <= 40 and d.gold >= 7 and self.rerolls < 2 and Hooligans.Reroll(d) then
      self.rerolls = self.rerolls + 1
      return
    end
    if not d.hold then
      for n = 1, Hooligans.SHOP do
        local kind = d.shop[n]
        if kind and KIND[kind].cost > d.gold and not d.hold then
          for _, u in ipairs(d.units) do
            if u.k == kind and u.s == 1 and not d.hold then Hooligans.Reserve(d, n) end
          end
        end
      end
    end
    line(d)
    self.done = true
  end
  function bot.Done(self) return self.done or false end
  function bot.Choice() return Hooligans.Encode(d) end
  return bot
end
