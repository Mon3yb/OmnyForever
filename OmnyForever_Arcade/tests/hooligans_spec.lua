local H = require("harness")
local ns = H.loadCore()
local Battle = ns.Battle

print("Hogger's Hooligans: the Battle")

-- An army out of { kind, Stars, column (0 back .. 3 front), row }.
local function army(list)
  local out = {}
  for i, u in ipairs(list) do out[i] = { k = u[1], s = u[2], at = u[3] * 7 + u[4] } end
  return out
end
local function fight(a, b) return Battle.Run({ army(a), army(b) }, true) end
-- Health of unit id after tick t.
local function hp(res, id, t) return res.snaps[t + 1][id * 4 - 1] end
local function said(res, text)
  for _, e in ipairs(res.events) do if e.k == "say" and e.text == text then return e end end
end
local function summary(res) return { res.winner, res.left[1], res.left[2], res.ticks } end

local function randomArmy(rnd, n)
  local list, used = {}, {}
  while #list < n do
    local at = math.floor(rnd() * 28)
    if not used[at] then
      used[at] = true
      list[#list + 1] = { k = Battle.ORDER[math.floor(rnd() * #Battle.ORDER) + 1], s = rnd() < 0.2 and 2 or 1, at = at }
    end
  end
  return list
end

H.test("every Hooligan of the Shop has a Gang, a cost and whole numbers", function()
  H.eq(#Battle.ORDER, 16)
  H.eq({ #Battle.BY_COST[1], #Battle.BY_COST[2], #Battle.BY_COST[3] }, { 7, 5, 4 })
  for _, k in ipairs(Battle.ORDER) do
    local kind = Battle.KIND[k]
    H.ok(Battle.GANG[kind.gang] and kind.cost >= 1 and kind.cost <= 3 and kind.text ~= "", k)
    for star = 1, 2 do
      local health, damage = Battle.Numbers(k, star)
      H.ok(health == math.floor(health) and damage == math.floor(damage), k)
    end
  end
  H.eq({ Battle.Numbers("footman", 2) }, { 990, 72 })
end)

H.test("the same two armies give the same Battle every time", function()
  local rnd = H.rng(5)
  for _ = 1, 20 do
    local a, b = randomArmy(rnd, 5), randomArmy(rnd, 5)
    H.eq(summary(Battle.Run({ a, b })), summary(Battle.Run({ a, b })))
    H.eq(summary(Battle.Run({ a, b }, true)), summary(Battle.Run({ a, b })))
  end
end)

H.test("mirrored armies give the mirrored Battle: the Seat does not matter", function()
  local rnd = H.rng(11)
  local decided = 0
  for i = 1, 150 do
    local a, b = randomArmy(rnd, 2 + i % 6), randomArmy(rnd, 2 + i % 6)
    local one, two = Battle.Run({ a, b }), Battle.Run({ b, a })
    H.eq({ one.winner == 0 and 0 or 3 - one.winner, one.left[2], one.left[1], one.ticks }, summary(two), "army " .. i)
    if one.winner ~= 0 then decided = decided + 1 end
  end
  H.ok(decided > 120, "only " .. decided .. " of 150 decided")
  for i = 1, 400 do -- an army against itself: nobody wins, also with VanCleef, who leaps
    local a = randomArmy(rnd, 2 + i % 6)
    if i > 20 then a[1].k = "vancleef" end
    local res = Battle.Run({ a, a })
    H.eq({ res.winner, res.left[1] }, { 0, res.left[2] })
  end
end)

H.test("a Battle ends when one side is gone, or after 30 seconds as a draw", function()
  local res = fight({ { "cairne", 2, 3, 3 } }, { { "murloc", 1, 3, 3 } })
  H.eq({ res.winner, res.left[1], res.left[2] }, { 1, 1, 0 })
  H.ok(res.ticks < Battle.TICKS)
  H.eq({ Battle.TICKS, Battle.PER_SECOND }, { 300, 10 })
  Battle.TICKS = 6
  res = fight({ { "cairne", 2, 3, 3 } }, { { "cairne", 2, 3, 3 } })
  Battle.TICKS = 300
  H.eq({ res.winner, res.ticks, res.left[1], res.left[2] }, { 0, 6, 1, 1 })
end)

H.test("all damage of a tick lands together: two alike kill each other in the same tick", function()
  local res = fight({ { "footman", 1, 3, 3 } }, { { "footman", 1, 3, 3 } })
  H.eq({ res.winner, res.left[1], res.left[2] }, { 0, 0, 0 })
  H.eq({ hp(res, 1, 1), hp(res, 2, 1) }, { 510, 510 })
end)

H.test("Hooligans walk to the nearest enemy, one field at a time", function()
  local res = fight({ { "footman", 1, 0, 0 } }, { { "footman", 1, 0, 6 } })
  local s = res.snaps
  H.eq({ s[1][1], s[1][2], s[1][5], s[1][6] }, { 0, 0, 7, 6 })
  for t = 2, #s do
    for id = 1, 2 do
      local n = id * 4
      H.ok(math.abs(s[t][n - 3] - s[t - 1][n - 3]) + math.abs(s[t][n - 2] - s[t - 1][n - 2]) <= 1, "a jump")
    end
  end
  H.ok(res.ticks > 12 and res.ticks < Battle.TICKS)
end)

H.test("who stands behind an ally walks around it: three in a line all reach the enemy", function()
  -- Three Footmen behind each other in one row, a Cairne with three Stars right in front of the first.
  local res = fight({ { "footman", 1, 3, 3 }, { "footman", 1, 2, 3 }, { "footman", 1, 1, 3 } }, { { "cairne", 3, 3, 3 } })
  local s = res.snaps
  local function near(t, id) return math.max(math.abs(s[t][id * 4 - 3] - s[t][13]), math.abs(s[t][id * 4 - 2] - s[t][14])) <= 1 end
  H.eq({ s[1][1], s[1][5], s[1][9], s[1][13], near(1, 1), near(1, 2), near(1, 3) }, { 3, 2, 1, 4, true, false, false })
  local reached = {}
  for t = 2, #s do
    for id = 2, 3 do
      if not reached[id] and near(t, id) then reached[id] = { t = t, front = s[t][3] > 0, row = s[t][id * 4 - 2] } end
    end
  end
  H.ok(reached[2] and reached[2].front and reached[2].t <= 8, "the second reaches the enemy while the first still lives")
  H.ok(reached[3] and reached[3].front and reached[3].t <= 20, "and so does the third, the longer way round")
  H.ok(reached[2].row ~= 3 and reached[3].row ~= 3, "both have left the row")
  -- The mirrored line goes the mirrored way.
  local back = fight({ { "cairne", 3, 3, 3 } }, { { "footman", 1, 3, 3 }, { "footman", 1, 2, 3 }, { "footman", 1, 1, 3 } })
  H.eq({ back.ticks, back.winner }, { res.ticks, res.winner == 0 and 0 or 3 - res.winner })
  -- Shut in in a corner there is no way in that tick: it stays, and goes once the others have made room.
  res = fight({ { "footman", 1, 0, 0 }, { "footman", 1, 1, 0 }, { "footman", 1, 0, 1 } }, { { "cairne", 3, 3, 0 } })
  H.eq({ res.snaps[2][1], res.snaps[2][2] }, { 0, 0 })
  H.ok(res.snaps[8][1] + res.snaps[8][2] > 0, "it follows")
end)

H.test("Footman shrugs off ranged hits; Rifleman shoots from far away", function()
  local res = fight({ { "rifleman", 1, 0, 3 } }, { { "footman", 1, 3, 3 }, { "grunt", 1, 3, 0 } })
  H.eq(hp(res, 2, 1), 550 - 42) -- 4 fields away, in the first tick: 70% of 60
  res = fight({ { "rifleman", 1, 0, 3 } }, { { "grunt", 1, 3, 3 } })
  H.eq(hp(res, 2, 1), 600 - 60)
  res = fight({ { "headhunter", 1, 0, 3 } }, { { "grunt", 1, 3, 3 } })
  H.eq(hp(res, 2, 1), 600) -- three fields are not enough
end)

H.test("Uther heals the ally with the least health", function()
  local res = fight({ { "uther", 1, 3, 3 }, { "footman", 1, 3, 5 } }, { { "grunt", 1, 3, 5 }, { "grunt", 1, 3, 6 }, { "murloc", 1, 3, 3 } })
  local e = said(res, "HOLY LIGHT")
  H.ok(e, "no Holy Light")
  H.eq({ e.x, e.y }, { 3, 5 }) -- on the Footman, who takes two Grunts
  H.eq(hp(res, 2, e.t) > hp(res, 2, e.t - 1), true)
end)

H.test("Jaina's blizzard hurts and slows everyone around her target", function()
  local res = fight({ { "jaina", 1, 0, 3 }, { "footman", 2, 3, 3 } }, { { "abomination", 2, 3, 3 }, { "abomination", 2, 3, 4 }, { "rifleman", 1, 0, 0 } })
  local e = said(res, "BLIZZARD")
  H.ok(e, "no blizzard")
  local s = res.snaps[e.t + 1]
  H.eq({ s[3 * 4], s[4 * 4], s[5 * 4] }, { 4, 4, 0 }) -- the two together are slowed, the one far off is not
  H.ok(hp(res, 4, e.t) <= hp(res, 4, e.t - 1) - 110)
end)

H.test("Grunt hits harder the less health he has", function()
  local res = fight({ { "grunt", 1, 3, 3 } }, { { "abomination", 2, 3, 3 } })
  local first = 1710 - hp(res, 2, 1)
  local last = hp(res, 2, res.ticks - 12) - hp(res, 2, res.ticks)
  H.eq(first, 45)
  H.ok(last > first, "last hit " .. last)
end)

H.test("Headhunter's spear goes through to the one behind", function()
  local res = fight({ { "headhunter", 1, 1, 3 } }, { { "footman", 1, 3, 3 }, { "grunt", 1, 2, 3 } })
  H.eq({ hp(res, 2, 1), hp(res, 3, 1) }, { 550 - 38, 600 - 27 })
end)

H.test("the spear flies on to the next enemy in the row, however far, and to nobody in another row", function()
  local res = fight({ { "headhunter", 1, 1, 3 } }, { { "footman", 1, 3, 3 }, { "grunt", 1, 0, 3 }, { "murloc", 1, 2, 2 } })
  H.eq({ hp(res, 2, 1), hp(res, 3, 1), hp(res, 4, 1) }, { 550 - 38, 600 - 27, hp(res, 4, 0) })
  -- Only the first one behind is hit.
  res = fight({ { "headhunter", 1, 1, 3 } }, { { "footman", 1, 3, 3 }, { "grunt", 1, 1, 3 }, { "ghoul", 1, 0, 3 } })
  H.eq({ hp(res, 3, 1), hp(res, 4, 1) }, { 600 - 27, hp(res, 4, 0) })
end)

H.test("Witch Doctor turns the strongest enemy into a frog: it does nothing for a moment", function()
  local res = fight({ { "witchdoctor", 1, 1, 3 }, { "abomination", 2, 3, 3 } }, { { "cairne", 1, 3, 3 }, { "murloc", 1, 3, 2 } })
  local e = said(res, "RIBBIT")
  H.ok(e, "no hex")
  H.eq(res.snaps[e.t + 1][3 * 4], 2) -- Cairne, not the Murloc
end)

H.test("Cairne's stomp stuns everyone next to him", function()
  local res = fight({ { "cairne", 1, 3, 3 } }, { { "footman", 1, 3, 3 }, { "footman", 1, 3, 4 }, { "rifleman", 1, 0, 3 } })
  local e = said(res, "WAR STOMP")
  H.ok(e, "no stomp")
  local s = res.snaps[e.t + 1]
  H.eq({ s[2 * 4], s[3 * 4], s[4 * 4] }, { 1, 1, 0 })
end)

H.test("Ghoul heals when someone next to it dies", function()
  local res = fight({ { "ghoul", 1, 3, 3 }, { "murloc", 1, 3, 4 } }, { { "cairne", 1, 3, 4 } })
  local died
  for _, e in ipairs(res.events) do if e.k == "die" and e.team == 1 and not died then died = e end end
  H.eq({ died.x, died.y }, { 3, 4 })
  H.ok(hp(res, 1, died.t) > hp(res, 1, died.t - 1) - 70 + 79, "no healing")
end)

H.test("Abomination hurts everyone next to it all the time", function()
  local res = fight({ { "abomination", 1, 3, 3 } }, { { "footman", 1, 3, 3 }, { "footman", 1, 3, 2 } })
  -- Its attack goes to the nearest one; the other is hurt all the same.
  H.eq({ hp(res, 2, 10) < 550, hp(res, 3, 9), hp(res, 3, 10) }, { true, 550, 538 })
end)

H.test("Necromancer raises a skeleton where the first ally falls, once", function()
  local res = fight({ { "necromancer", 1, 0, 3 }, { "murloc", 1, 3, 3 }, { "murloc", 1, 3, 5 } }, { { "cairne", 1, 3, 3 }, { "cairne", 1, 3, 5 } })
  local n = 0
  for _, u in ipairs(res.units) do if u.kind == "skeleton" then n = n + 1; H.eq({ u.team, u.raised }, { 1, true }) end end
  H.eq(n, 1)
  H.ok(said(res, "SKELETON"))
end)

H.test("whoever the Lich King kills rises as a Ghoul on his side; raised ones do not count as standing", function()
  local res = fight({ { "lichking", 2, 0, 3 }, { "abomination", 2, 3, 3 } }, { { "murloc", 1, 3, 3 }, { "murloc", 1, 3, 4 } })
  local ghouls = 0
  for _, u in ipairs(res.units) do if u.kind == "ghoul" then ghouls = ghouls + 1; H.eq({ u.team, u.raised }, { 1, true }) end end
  H.ok(ghouls >= 1, "nobody rose")
  H.eq({ res.winner, res.left[1], res.left[2] }, { 1, 2, 0 })
end)

H.test("Murloc is quick; Hogger attacks twice as fast below half health", function()
  local res = fight({ { "murloc", 1, 3, 3 } }, { { "abomination", 2, 3, 3 } })
  H.eq({ hp(res, 2, 1), hp(res, 2, 6), hp(res, 2, 7) }, { 1710 - 30, 1710 - 30, 1710 - 60 })
  res = fight({ { "hogger", 1, 3, 3 } }, { { "abomination", 2, 3, 3 } })
  local hits, half = {}, nil
  for t = 1, res.ticks do
    if hp(res, 2, t) < hp(res, 2, t - 1) then hits[#hits + 1] = t end
    if not half and hp(res, 1, t) * 2 < 800 then half = t end
  end
  H.eq(hits[2] - hits[1], 10)
  H.ok(half and hits[#hits] - hits[#hits - 1] == 5, "not wild")
end)

H.test("Harvest Golem falls apart into a small golem, once", function()
  local res = fight({ { "golem", 1, 3, 3 } }, { { "cairne", 1, 3, 3 } })
  local minis = 0
  for _, u in ipairs(res.units) do if u.kind == "mini" then minis = minis + 1 end end
  H.eq({ minis, res.winner, res.left[1] }, { 1, 2, 0 })
  H.ok(said(res, "FALLS APART"))
end)

H.test("VanCleef leaps at the farthest enemy, cannot be attacked at first and strikes twice as hard", function()
  local res = fight({ { "vancleef", 1, 0, 3 } }, { { "footman", 1, 3, 3 }, { "rifleman", 1, 0, 3 } })
  local s = res.snaps[1]
  H.eq({ s[1], s[2], s[4] }, { 7, 4, 3 }) -- beside the Rifleman at the back (behind him is the edge), hidden
  H.eq(hp(res, 3, 1), 350 - 144) -- twice 80, less the 10% of two Alliance
  H.ok(said(res, "AMBUSH"))
  H.eq({ hp(res, 1, 19), res.snaps[20][4], res.snaps[21][4] == 3 }, { 560, 3, false }) -- two seconds
end)

H.test("a Gang of two and of four different Hooligans gets its bonus", function()
  local lv, n = Battle.Levels(army({ { "footman", 1, 0, 0 }, { "footman", 1, 0, 1 }, { "uther", 1, 0, 2 }, { "grunt", 1, 0, 3 } }))
  H.eq({ lv.A, lv.H, lv.S, lv.O, n.A }, { 1, 0, 0, 0, 2 })
  lv = Battle.Levels(army({ { "footman", 1, 0, 0 }, { "rifleman", 1, 0, 1 }, { "uther", 1, 0, 2 }, { "jaina", 2, 0, 3 } }))
  H.eq(lv.A, 2)
  -- Alliance takes less, Horde hits harder.
  local res = fight({ { "grunt", 1, 3, 3 } }, { { "footman", 1, 3, 3 }, { "rifleman", 1, 0, 0 } })
  H.eq(hp(res, 2, 1), 550 - 40)
  res = fight({ { "grunt", 1, 3, 3 }, { "headhunter", 1, 0, 0 } }, { { "abomination", 1, 3, 3 } })
  H.eq(hp(res, 3, 1), 950 - 49)
  -- Outlaws attack faster, Scourge heals on a kill.
  res = fight({ { "golem", 1, 3, 3 }, { "hogger", 1, 0, 0 } }, { { "abomination", 2, 3, 3 } })
  H.eq({ hp(res, 3, 1), hp(res, 3, 9), hp(res, 3, 10) }, { 1710 - 40, 1710 - 40, 1710 - 80 })
  res = fight({ { "abomination", 1, 3, 3 }, { "necromancer", 1, 0, 0 } }, { { "murloc", 1, 3, 3 } })
  local died
  for _, e in ipairs(res.events) do if e.k == "die" then died = e end end
  H.ok(hp(res, 1, died.t) > hp(res, 1, died.t - 1), "no healing on the kill")
end)

H.test("the recording has every tick, the units and what happened in order", function()
  local res = fight({ { "necromancer", 1, 0, 3 }, { "golem", 1, 3, 3 } }, { { "lichking", 1, 0, 3 }, { "grunt", 1, 3, 3 } })
  H.eq(#res.snaps, res.ticks + 1)
  H.ok(#res.units >= 5)
  for i = 2, #res.events do H.ok(res.events[i].t >= res.events[i - 1].t) end
  H.eq(Battle.Run({ army({ { "golem", 1, 3, 3 } }), army({ { "grunt", 1, 3, 3 } }) }).snaps, nil)
end)

H.test("nobody lands on a field another VanCleef has just left", function()
  local own = { { "footman", 1, 0, 0 }, { "vancleef", 1, 0, 1 } }
  local s = fight(own, own).snaps[1]
  H.eq({ s[5], s[6], s[13], s[14] }, { 7 - s[13], s[14], 7 - s[5], s[6] })
end)

H.test("a draw says whether the time ran out or nobody is left", function()
  H.eq(fight({ { "footman", 1, 3, 3 } }, { { "footman", 1, 3, 3 } }).timeUp, false)
  local ticks = Battle.TICKS
  Battle.TICKS = 20
  local res = fight({ { "footman", 1, 3, 3 } }, { { "footman", 1, 3, 3 } })
  Battle.TICKS = ticks
  H.eq({ res.winner, res.timeUp }, { 0, true })
end)

print("Hogger's Hooligans: the Round, the Shop and the Pick")

local Hooligans, Games = ns.Hooligans, ns.Games
local game = Games.Get("hooligans")

-- A fresh Duel with seat 1's Gold, Shop and Hooligans ({ kind, Stars, field or nil }) set.
local function duel(gold, shop, units, round)
  local st = Hooligans.Start("1", "2")
  local p = st.players[1]
  st.round = round or 1
  p.gold = gold or p.gold
  if shop then p.shop = shop end
  for i, u in ipairs(units or {}) do p.units[i] = { k = u[1], s = u[2], at = u[3] } end
  return st
end
local FIVE = { "footman", "footman", "grunt", "cairne", "ghoul" }

H.test("a Duel starts in Round 1 with 5 Gold, 20 Life, 3 Reserves and a Shop of five", function()
  local st = Hooligans.Start("123", "456")
  H.eq({ st.round, st.winner }, { 1 })
  for seat = 1, 2 do
    local p = st.players[seat]
    H.eq({ p.gold, p.life, p.res, p.hold, #p.shop, #p.units }, { 5, 20, 3, false, 5, 0 })
    for i = 1, 5 do H.ok(Battle.KIND[p.shop[i]].cost >= 1) end
  end
  H.eq(Games.Get("hooligans;l12").Start("1", "2").players[2].life, 12)
  H.eq({ game.PICK_TIME, Games.Get("hooligans;t60").PICK_TIME, game.board, #game.RULES }, { 30, 60, true, 5 })
end)

H.test("Gold: 5 a Round and 1 more for every 5 kept, at most 2", function()
  H.eq({ Hooligans.Income(0), Hooligans.Income(4), Hooligans.Income(5), Hooligans.Income(9), Hooligans.Income(10), Hooligans.Income(40) },
    { 5, 5, 6, 6, 7, 7 })
  local st = duel(7)
  local after = Hooligans.Resolve(st, { "/", "/" })
  H.eq({ after.players[1].gold, after.players[2].gold, after.round }, { 13, 11, 2 }) -- 7 kept earn 1, 5 kept earn 1
end)

H.test("the Shop's offers come from the seed, the Seat, the Round and the rerolls", function()
  H.eq(Hooligans.Offers(77, 1, 3, 2), Hooligans.Offers(77, 1, 3, 2))
  local differ = 0
  for _, other in ipairs({ { 78, 1, 3, 2 }, { 77, 2, 3, 2 }, { 77, 1, 4, 2 }, { 77, 1, 3, 3 } }) do
    if H.show(Hooligans.Offers(other[1], other[2], other[3], other[4])) ~= H.show(Hooligans.Offers(77, 1, 3, 2)) then differ = differ + 1 end
  end
  H.eq(differ, 4)
  local st = Hooligans.Start("5", "6")
  H.eq(st.players[2].shop, Hooligans.Offers(st.seed, 2, 1, 0))
end)

H.test("the Shop's chances go by the Round: nothing for 3 Gold at first, more of it later", function()
  local function share(round)
    local n = { 0, 0, 0 }
    for seed = 1, 400 do
      for _, k in ipairs(Hooligans.Offers(seed * 31, 1 + seed % 2, round, seed % 3)) do n[Battle.KIND[k].cost] = n[Battle.KIND[k].cost] + 1 end
    end
    return n
  end
  local early, mid, late = share(1), share(3), share(6)
  H.eq(early[3], 0)
  H.ok(early[1] > 1500 and early[1] < 1700 and early[2] > 300, H.show(early))
  H.ok(mid[1] > 1080 and mid[1] < 1320 and mid[3] > 120 and mid[3] < 280, H.show(mid))
  H.ok(late[1] > 680 and late[1] < 920 and late[2] > 680 and late[3] > 300 and late[3] < 500, H.show(late))
  H.eq({ Hooligans.Odds(2), Hooligans.Odds(4), Hooligans.Odds(5) }, { { 80, 20, 0 }, { 60, 30, 10 }, { 40, 40, 20 } })
end)

H.test("buying takes the Gold and the offer and puts the Hooligan on the Bench or a field", function()
  local d = Hooligans.Draft(duel(5, FIVE), 1)
  H.eq({ Hooligans.Buy(d, 1) }, { true })
  H.eq({ d.gold, d.shop[1], #d.units, d.units[1].k, d.units[1].s, d.units[1].at }, { 4, false, 1, "footman", 1 })
  H.eq({ Hooligans.Buy(d, 1) }, { false, "Nothing there." })
  H.eq({ Hooligans.Buy(d, 3, 24) }, { true })
  H.eq({ d.units[2].k, d.units[2].at, d.gold }, { "grunt", 24, 3 })
  H.eq({ Hooligans.Buy(d, 5, 24) }, { false, "That field is taken." })
  H.eq({ Hooligans.Buy(d, 4) }, { true })
  H.eq({ Hooligans.Buy(d, 5) }, { false, "Not enough Gold." })
  H.eq(Hooligans.Encode(d), "134/-y-")
end)

H.test("a reroll costs 1 Gold and brings five new offers", function()
  local st = duel(2, FIVE)
  local d = Hooligans.Draft(st, 1)
  H.eq({ Hooligans.Reroll(d) }, { true })
  H.eq({ d.gold, d.shop }, { 1, Hooligans.Offers(st.seed, 1, 1, 1) })
  Hooligans.Reroll(d)
  H.eq({ d.gold, d.shop }, { 0, Hooligans.Offers(st.seed, 1, 1, 2) })
  H.eq({ Hooligans.Reroll(d) }, { false, "Not enough Gold." })
end)

H.test("selling gives back what was paid: three times the cost for two Stars", function()
  local d = Hooligans.Draft(duel(0, FIVE, { { "cairne", 2, 3 }, { "murloc", 1 }, { "uther", 1, 4 } }), 1)
  H.eq({ Hooligans.Sell(d, 1) }, { true })
  H.eq({ d.gold, #d.units, d.units[1].k }, { 9, 2, "murloc" })
  Hooligans.Sell(d, 2)
  H.eq({ d.gold, Hooligans.Encode(d) }, { 11, "ab/-" })
  H.eq({ Hooligans.Sell(d, 2) }, { false, "Nobody there." })
end)

H.test("the third copy merges all three into one with two Stars; the one on the board stays", function()
  local d = Hooligans.Draft(duel(5, FIVE, { { "footman", 1 }, { "grunt", 1, 5 }, { "footman", 1, 9 } }), 1)
  H.eq({ Hooligans.Buy(d, 1) }, { true })
  H.eq({ #d.units, d.units[2].k, d.units[1].k, d.units[1].s, d.units[1].at }, { 2, "grunt", "footman", 2, 9 })
  Hooligans.Buy(d, 2) -- a copy beside the one with two Stars stays a plain Footman
  H.eq({ #d.units, d.units[3].s, d.gold }, { 3, 1, 3 })
  -- A full Bench and a full board still take the copy that merges.
  local full = { { "footman", 1 }, { "footman", 1 } }
  for i = 3, 8 do full[i] = { "ghoul", 1, i >= 7 and i or nil } end
  d = Hooligans.Draft(duel(5, FIVE, full), 1)
  H.eq({ Hooligans.Buy(d, 3) }, { false, "The Bench is full." })
  H.eq({ Hooligans.Buy(d, 1) }, { true })
end)

H.test("three with two Stars become one with three, and that is the most", function()
  -- Two Footmen with two Stars and two plain ones: the copy bought makes the third with two, and all three merge.
  local d = Hooligans.Draft(duel(5, FIVE, { { "footman", 2 }, { "footman", 1 }, { "grunt", 1, 5 }, { "footman", 2, 9 }, { "footman", 1 } }), 1)
  H.eq({ Hooligans.Buy(d, 1) }, { true })
  H.eq({ #d.units, d.units[2].k, d.units[1].k, d.units[1].s, d.units[1].at, d.gold }, { 2, "grunt", "footman", 3, 9, 4 })
  H.eq({ Hooligans.Worth(d.units[1]), Battle.Numbers("footman", 3) }, { 9, 1760, 128 })
  -- The Pick leads another client to the same draft, and the one with three Stars fights.
  local st = duel(5, FIVE, { { "footman", 2 }, { "footman", 1 }, { "grunt", 1, 5 }, { "footman", 2, 9 }, { "footman", 1 } })
  local again = Hooligans.Read(st, 1, Hooligans.Encode(d))
  H.eq({ #again.units, again.units[1].s, again.units[1].at }, { 2, 3, 9 })
  local after = Hooligans.Resolve(st, { Hooligans.Encode(d), "/" })
  H.eq({ after.armies[1][1].s, after.players[1].units[1].s }, { 3, 3 })
  -- None on the board: the first of the list stays. Sold, it gives back all nine copies.
  d = Hooligans.Draft(duel(5, FIVE, { { "footman", 2 }, { "footman", 2 }, { "footman", 1 }, { "footman", 1 } }), 1)
  Hooligans.Buy(d, 2)
  H.eq({ #d.units, d.units[1].s, d.units[1].at }, { 1, 3 })
  -- There is no fourth Star: more copies start anew beside it, and may get to three Stars themselves.
  d = Hooligans.Draft(duel(9, { "footman", "footman", "footman", "footman", "footman" }, { { "footman", 3, 9 }, { "footman", 2 }, { "footman", 2 } }), 1)
  for i = 1, 3 do Hooligans.Buy(d, i) end
  H.eq({ #d.units, d.units[1].s, d.units[1].at, d.units[2].s, d.units[2].at }, { 2, 3, 9, 3 })
  Hooligans.Sell(d, 1)
  H.eq(d.gold, 6 + 9)
end)

H.test("the merged one stands where the copy was dropped: on a twin, else with the twin on the board, else on the free field", function()
  local function drop(units, at, gold)
    local d = Hooligans.Draft(duel(gold or 5, FIVE, units, 1), 1)
    local ok, note = Hooligans.Buy(d, 1, at)
    return { ok, d.units[1].s, d.units[1].at, note ~= nil }
  end
  H.eq(drop({ { "footman", 1, 5 }, { "footman", 1, 9 } }, 9), { true, 2, 9, false })
  H.eq(drop({ { "footman", 1, 5 }, { "footman", 1, 9 } }, 20), { true, 2, 5, true })
  H.eq(drop({ { "footman", 1 }, { "footman", 1 } }, 20), { true, 2, 20, false })
  local d = Hooligans.Draft(duel(5, FIVE, { { "footman", 1 }, { "footman", 1 }, { "grunt", 1, 20 } }), 1)
  H.eq({ Hooligans.Buy(d, 1, 20) }, { true, "Footman: three became one, on the Bench." }) -- taken
  H.eq({ d.units[1].s, d.units[1].at == nil, d.units[2].at }, { 2, true, 20 })
  d = Hooligans.Draft(duel(5, FIVE, { { "footman", 1 }, { "footman", 1 }, { "grunt", 1, 20 }, { "ghoul", 1, 21 } }), 1)
  Hooligans.Buy(d, 1, 3) -- the army is full
  H.eq(d.units[1].at, nil)
end)

H.test("whatever is bought, placed, reserved, rerolled and sold in whatever order: the Pick leads to the very same draft", function()
  local rnd = H.rng(3)
  local function int(n) return math.floor(rnd() * n) end
  local function field() return rnd() < 0.7 and int(28) or nil end
  local function text(d)
    local out = { d.gold, d.res, tostring(d.hold) }
    for _, u in ipairs(d.units) do out[#out + 1] = u.k .. u.s .. "@" .. tostring(u.at) end
    return table.concat(out, " ")
  end
  local merged = 0
  for g = 1, 60 do
    local st = Hooligans.Start(tostring(g * 7919), tostring(g * 31))
    while not st.winner do
      local picks = {}
      for seat = 1, 2 do
        local d = Hooligans.Draft(st, seat)
        for _ = 1, 16 do
          local what = int(12)
          if what < 6 then Hooligans.Buy(d, int(5) + 1, field())
          elseif what == 6 then Hooligans.Reroll(d)
          elseif what == 7 then Hooligans.Reserve(d, int(5) + 1)
          elseif what == 8 and rnd() < 0.4 then Hooligans.Sell(d, int(#d.units) + 1)
          elseif what > 8 then Hooligans.Place(d, int(#d.units) + 1, field()) end
        end
        picks[seat] = Hooligans.Encode(d)
        local read, why = Hooligans.Read(st, seat, picks[seat])
        H.ok(read, picks[seat] .. ": " .. tostring(why))
        H.eq(text(read), text(d), picks[seat])
        for _, u in ipairs(d.units) do if u.s > 1 then merged = merged + 1 end end
      end
      st = Hooligans.Resolve(st, picks)
    end
  end
  H.ok(merged > 200, "only " .. merged .. " with more than one Star")
end)

H.test("the army grows by one a Round up to seven; the Bench holds six", function()
  local caps = {}
  for round = 1, 8 do caps[round] = Hooligans.Cap(round) end
  H.eq(caps, { 2, 3, 4, 5, 6, 7, 7, 7 })
  local d = Hooligans.Draft(duel(5, FIVE, { { "ghoul", 1, 0 }, { "grunt", 1, 1 }, { "murloc", 1 } }), 1)
  H.eq({ Hooligans.Place(d, 3, 2) }, { false, "Your army is full this Round." })
  H.eq({ Hooligans.Place(d, 3, 1) }, { true }) -- onto a taken field: the two swap
  H.eq({ d.units[3].at, d.units[2].at }, { 1 })
  H.eq({ Hooligans.Place(d, 1, 20) }, { true })
  H.eq({ Hooligans.Place(d, 1) }, { true })
  H.eq({ Hooligans.Count(d) }, { 1, 2 })
  H.eq({ Hooligans.Buy(d, 3, 6) }, { true })
  H.eq({ Hooligans.Buy(d, 5, 7) }, { false, "Your army is full this Round." })
end)

H.test("the Reserve keeps an offer through a reroll and into the next Round, three times a Duel", function()
  local st = duel(9, FIVE)
  local d = Hooligans.Draft(st, 1)
  Hooligans.Reserve(d, 4)
  Hooligans.Reserve(d, 4)
  H.eq({ d.hold, d.res }, { false, 3 }) -- on and off again costs nothing
  Hooligans.Reserve(d, 2)
  Hooligans.Reserve(d, 4)
  H.eq(d.hold, 4)
  Hooligans.Reroll(d)
  H.eq({ d.shop[4], d.hold, d.res }, { "cairne", 4, 2 })
  Hooligans.Reroll(d)
  H.eq({ d.shop[4], d.hold, d.res, Hooligans.Encode(d) }, { "cairne", 4, 1, "DDBDrr/" })
  local after = Hooligans.Resolve(st, { Hooligans.Encode(d), "/" })
  local p = after.players[1]
  H.eq({ p.shop[4], p.hold, p.res }, { "cairne", false, 0 }) -- kept once more, and that was the last one
  d = Hooligans.Draft(after, 1)
  H.eq({ Hooligans.Reserve(d, 4) }, { false, "No Reserves left in this Duel." })
  Hooligans.Reroll(d)
  H.eq(d.shop, Hooligans.Offers(st.seed, 1, 2, 1))
  -- Buying the reserved offer ends the Reserve without using one up.
  d = Hooligans.Draft(duel(9, FIVE), 1)
  Hooligans.Reserve(d, 1)
  Hooligans.Buy(d, 1)
  H.eq({ d.hold, d.res }, { false, 3 })
end)

H.test("a Pick's text leads to the same draft again", function()
  local st = duel(12, FIVE, { { "uther", 1, 27 }, { "ghoul", 1 } })
  local d = Hooligans.Draft(st, 1)
  Hooligans.Buy(d, 1, 3); Hooligans.Reserve(d, 4); Hooligans.Reroll(d); Hooligans.Sell(d, 2); Hooligans.Place(d, 1)
  local text = Hooligans.Encode(d)
  H.eq(text, "1Drb/-d")
  local back = Hooligans.Read(st, 1, text)
  H.eq({ Hooligans.Encode(back), back.gold, back.res, back.hold, back.shop }, { text, d.gold, d.res, d.hold, d.shop })
  H.eq({ game.CanPlay(st, 1, text) }, { true })
  H.eq({ game.CanPlay(st, 2, "/") }, { true })
end)

H.test("a Pick that breaks a rule is refused, with the reason", function()
  local st = duel(3, FIVE, { { "uther", 1, 27 }, { "ghoul", 1 }, { "murloc", 1 } })
  for bad, why in pairs({
    ["14/-----"] = "Not enough Gold.", ["11/-----"] = "Nothing there.", ["rrrr/---"] = "Not enough Gold.", ["d/---"] = "Nobody there.",
    ["/--"] = "malformed", ["/----"] = "malformed", ["/aa-"] = "two on one field", ["/abc"] = "too many on the board",
    ["/a,b"] = "malformed", ["x/---"] = "malformed", ["1/a--"] = "malformed", ["/---/"] = "malformed", ["F/---"] = "malformed",
    ["6/----"] = "malformed", ["/a-C"] = "malformed",
  }) do
    H.eq({ game.CanPlay(st, 1, bad) }, { false, why }, bad)
  end
  H.eq({ game.CanPlay(st, 1, 5) }, { false, "malformed" })
  st = duel(0, FIVE, { { "ghoul", 1 }, { "ghoul", 1 }, { "ghoul", 1 }, { "ghoul", 1 }, { "ghoul", 1 }, { "ghoul", 1 }, { "ghoul", 1 }, { "ghoul", 1 } })
  H.eq({ game.CanPlay(st, 1, "/--------") }, { false, "too many on the Bench" })
  H.eq({ game.CanPlay(st, 1, "/ab------") }, { true })
end)

H.test("a Pick never gets longer than 100 characters: the draft refuses what would not fit", function()
  local st = duel(500, FIVE, { { "ghoul", 1, 0 }, { "grunt", 1, 1 } })
  local d = Hooligans.Draft(st, 1)
  local n = 0
  while Hooligans.Reroll(d) do n = n + 1 end
  H.eq({ Hooligans.Reroll(d) }, { false, "That is all one Round can hold." })
  H.ok(n > 80 and #Hooligans.Encode(d) <= Hooligans.PICK_MAX, n .. " rerolls")
  H.eq({ Hooligans.Buy(d, 1) }, { false, "That is all one Round can hold." })
  H.eq({ game.CanPlay(st, 1, Hooligans.Encode(d)) }, { true })
  H.eq({ game.CanPlay(st, 1, ("r"):rep(99) .. "/ab") }, { false, "malformed" })
  H.eq(Hooligans.PICK_MAX, 100)
end)

H.test("no Pick in time: nothing is bought and the army stays as it stood", function()
  H.eq(game.Auto(Hooligans.Start("1", "2"), 1), "/")
  local st = duel(9, FIVE, { { "uther", 1, 27 }, { "ghoul", 1 }, { "murloc", 1, 0 } })
  H.eq(game.Auto(st, 1), "/B-a")
  local after = Hooligans.Resolve(st, { game.Auto(st, 1), game.Auto(st, 2) })
  H.eq({ #after.players[1].units, after.players[1].units[1].at, after.players[1].gold }, { 3, 27, 9 + 6 })
end)

H.test("a lost Battle costs 1 Life and 1 more for every two enemies standing; a draw costs both 2", function()
  H.eq({ Hooligans.Loss(1, { 1, 0 }), Hooligans.Loss(1, { 2, 0 }), Hooligans.Loss(2, { 0, 3 }), Hooligans.Loss(2, { 0, 7 }), Hooligans.Loss(0, { 0, 0 }) },
    { { 0, 2 }, { 0, 2 }, { 3, 0 }, { 5, 0 }, { 2, 2 } })
  local st = duel(5, FIVE, { { "cairne", 2, 24 }, { "uther", 1, 25 }, { "jaina", 1, 3 } }, 2)
  st.players[2].units = { { k = "murloc", s = 1, at = 24 } }
  local after, last = Hooligans.Resolve(st, { "/yzd", "/y" })
  H.eq({ last.battle.winner, last.battle.left[1], last.loss, after.players[1].life, after.players[2].life }, { 1, 3, { 0, 3 }, 20, 17 })
  H.eq({ #after.armies[1], after.armies[2][1].k, last.after == after, after.winner }, { 3, "murloc", true })
  after = Hooligans.Resolve(st, { "/---", "/-" }) -- nobody on the board: a draw
  H.eq({ after.players[1].life, after.players[2].life }, { 18, 18 })
end)

H.test("the Duel ends at no Life, or after Round 15: more Life wins, equal is a draw", function()
  local st = duel(5, FIVE, { { "cairne", 2, 24 } })
  st.players[2].life = 2
  local after = Hooligans.Resolve(st, { "/y", "/" })
  H.eq({ after.winner, after.players[2].life, after.round }, { 1, 0, 2 })
  st.players[1].life, st.players[2].life = 1, 2
  after = Hooligans.Resolve(st, { "/-", "/" }) -- both fall in the same Battle
  H.eq({ after.winner, after.players[1].life, after.players[2].life }, { 2, -1, 0 })
  st.players[1].life = 2
  H.eq(Hooligans.Resolve(st, { "/-", "/" }).winner, "draw")
  st.players[1].life, st.players[2].life, st.round = 9, 9, 15
  H.eq(Hooligans.Resolve(st, { "/y", "/" }).winner, 1)
  H.eq(Hooligans.Resolve(st, { "/-", "/" }).winner, "draw")
  st.round = 14
  H.eq(Hooligans.Resolve(st, { "/-", "/" }).winner, nil)
  H.eq({ game.Concede(st, 1).winner, game.Detail({ round = 9, winner = 2 }, 2, { usual = true }).turns }, { 2, 8 })
end)

H.test("the last Round is an option; a Mok'gora has none and still ends", function()
  H.eq({ game.Start("1", "2").last, Games.Get("hooligans;r10").Start("1", "2").last, Games.Get("hooligans;r0").Start("1", "2").last }, { 15, 10, 0 })
  H.eq(ns.Setup.Words("hooligans;l12;r0;t45"), "12 Life, Mok'gora, to the last Life, 45 s per turn")
  H.eq(ns.Setup.Read("hooligans;r12"), nil)
  H.ok(game.RULES[4]:find("After 15 Rounds more Life wins.", 1, true) and Games.Get("hooligans;r20").RULES[4]:find("After 20 Rounds", 1, true)
    and Games.Get("hooligans;r0").RULES[4]:find("Mok'gora: there is no last Round.", 1, true))
  local st = Games.Get("hooligans;r10").Start("1", "2")
  st.round = 10
  local after = Hooligans.Resolve(st, { "/", "/" })
  H.eq({ after.winner, after.last }, { "draw", 10 })
  -- Without a last Round every Battle still costs somebody Life, also one nobody fights: it ends.
  st = Games.Get("hooligans;r0").Start("1", "2")
  for _ = 1, 9 do st = Hooligans.Resolve(st, { "/", "/" }) end
  H.eq({ st.round, st.winner, st.last, st.players[1].life }, { 10, nil, 0, 2 })
  H.eq(Hooligans.Resolve(st, { "/", "/" }).winner, "draw")
  -- Bots in a Mok'gora with 30 Life: over well before anybody could run out of patience, and never a draw by the Round.
  local rnd, most = H.rng(3), 0
  for g = 1, 30 do
    st = Games.Get("hooligans;l30;r0").Start(tostring(g * 13), tostring(g + 4))
    while not st.winner and st.round < 80 do
      local picks = {}
      for seat = 1, 2 do
        local bot = Hooligans.NewBot(st, seat, rnd)
        while not bot:Done() do bot:Step() end
        picks[seat] = bot:Choice()
      end
      st = Hooligans.Resolve(st, picks)
    end
    H.ok(st.winner ~= nil and (st.players[1].life <= 0 or st.players[2].life <= 0), "a Mok'gora ends with somebody at no Life")
    most = math.max(most, st.round - 1)
  end
  print("       Mok'gora with 30 Life: " .. most .. " Rounds at the most")
end)

H.test("the state's text for the checksum changes with everything that matters", function()
  local st = duel(5, FIVE, { { "cairne", 2, 24 } })
  local seen = { [Hooligans.Serialize(st)] = true }
  local function differs(change)
    local other = duel(5, FIVE, { { "cairne", 2, 24 } })
    change(other)
    local text = Hooligans.Serialize(other)
    H.ok(not seen[text], text)
    seen[text] = true
  end
  differs(function(o) o.round = 2 end)
  differs(function(o) o.players[1].gold = 6 end)
  differs(function(o) o.players[2].life = 19 end)
  differs(function(o) o.players[1].res = 2 end)
  differs(function(o) o.players[1].hold = 3 end)
  differs(function(o) o.players[1].shop[2] = false end)
  differs(function(o) o.players[1].units[1].s = 1 end)
  differs(function(o) o.players[1].units[1].at = nil end)
  differs(function(o) o.winner = "draw" end)
end)

H.test("the playback of a Round: six frames a tick, events at their frame, Life lost and what follows", function()
  local st = duel(5, FIVE, { { "golem", 1, 24 }, { "footman", 1, 25 } })
  st.players[2].units = { { k = "grunt", s = 1, at = 24 }, { k = "grunt", s = 1, at = 25 } }
  local after, last = Hooligans.Resolve(st, { "/yz", "/yz" })
  -- Up to the first death four stand: six frames a tick.
  local die
  for _, e in ipairs(last.events) do if e.k == "die" and not die then die = e end end
  H.eq({ last.frames[1].t, last.frames[1].f, last.frames[7].t, last.frames[#last.frames].t }, { 1, 0, 2, last.battle.ticks + 1 })
  H.ok(die and die.t > 2 and die.s == die.t * 6 + 1 and last.frames[die.s].t == die.t + 1 and last.frames[die.s].f == 0)
  H.eq(last.after, after)
end)

H.test("with only two Hooligans left the playback runs three times as fast; the Battle is the same", function()
  local st = duel(5, FIVE, { { "golem", 1, 24 } })
  st.players[2].units = { { k = "grunt", s = 1, at = 24 } }
  local after, last = Hooligans.Resolve(st, { "/y", "/y" })
  local b = last.battle
  H.eq(#last.frames, b.ticks * 2 + 1) -- one against one from the start
  H.eq({ last.frames[1].f, last.frames[2].f, last.frames[3].t, last.frames[#last.frames].t }, { 0, 0.5, 2, b.ticks + 1 })
  H.ok(math.abs(game.RevealTime(last) - (b.ticks / 30 + 0.8 + 3.5)) < 0.05)
  for _, e in ipairs(last.events) do H.ok(last.frames[e.s].t == e.t + 1 and last.frames[e.s].f == 0, "an event stands at its tick's first frame") end
  H.eq(summary(b), summary(Battle.Run({ Hooligans.Army(st.players[1]), Hooligans.Army(st.players[2]) })))
  -- Three against one: slow until two are gone.
  st = duel(5, FIVE, { { "cairne", 2, 24 }, { "footman", 1, 23 }, { "footman", 1, 25 } }, 5)
  st.players[2].units = { { k = "murloc", s = 1, at = 24 } }
  after, last = Hooligans.Resolve(st, { "/yxz", "/y" })
  H.eq(#last.frames, last.battle.ticks * 6 + 1)
end)

H.test("the bot buys, places within its army size and never leaves the 100 characters", function()
  local rnd = H.rng(3)
  for seed = 1, 12 do
    local st, n = Hooligans.Start(tostring(seed), "9"), 0
    while not st.winner do
      local picks = {}
      for seat = 1, 2 do
        local bot = game.NewBot(st, seat, rnd)
        local steps = 0
        while not bot:Done() do bot:Step(); steps = steps + 1 end
        picks[seat] = bot:Choice()
        H.ok(steps <= 45 and #picks[seat] <= 100, "steps " .. steps)
        H.eq({ game.CanPlay(st, seat, picks[seat]) }, { true })
      end
      st = Hooligans.Resolve(st, picks)
      n = n + 1
    end
    H.ok(n >= 3 and n <= 15, n .. " Rounds")
    H.ok(#st.players[1].units >= 4, "an army of " .. #st.players[1].units)
  end
end)

print("Hogger's Hooligans: the balance (Bot against Bot)")

H.test("a click puts an offer on a field that suits it: melee in front, who shoots further back, the Bench when the army is full", function()
  local d = Hooligans.Draft(duel(5, FIVE), 1)
  H.eq({ Hooligans.Spot(d, "footman"), Hooligans.Spot(d, "rifleman") }, { 24, 10 })
  d.units = { { k = "grunt", s = 1, at = 24 }, { k = "grunt", s = 1, at = 10 }, { k = "ghoul", s = 1 } }
  d.cap = 3
  H.eq({ Hooligans.Spot(d, "footman"), Hooligans.Spot(d, "rifleman") }, { 23, 9 })
  d.cap = 2
  H.eq(Hooligans.Spot(d, "footman"), nil)
end)

H.test("what an offer would bring: the third copy, the second, or a bonus of its Gang on the board", function()
  local d = Hooligans.Draft(duel(5, FIVE), 1)
  d.units = { { k = "grunt", s = 1, at = 24 }, { k = "ghoul", s = 1 }, { k = "murloc", s = 1 }, { k = "murloc", s = 1, at = 3 }, { k = "uther", s = 2, at = 4 } }
  H.eq({ Hooligans.Use(d, "murloc"), Hooligans.Use(d, "grunt"), Hooligans.Use(d, "cairne") }, { "star", "pair", "gang" })
  H.eq(Hooligans.Use(d, "abomination"), nil, "the Ghoul on the Bench does not count for the Gang")
  H.eq(Hooligans.Use(d, "uther"), nil, "one with two Stars is no copy")
end)

H.test("the recording says who dealt how much damage, and where VanCleef leapt from", function()
  local b = Battle.Run({ { { k = "vancleef", s = 1, at = 3 }, { k = "abomination", s = 1, at = 24 } }, { { k = "grunt", s = 1, at = 24 }, { k = "rifleman", s = 2, at = 3 } } }, true)
  H.eq({ b.units[1].sx, b.units[1].sy, b.units[2].sx, b.units[2].sy, b.units[3].sx }, { 0, 3, 3, 3, 4 })
  H.ok(b.snaps[1][1] ~= 0, "he stands somewhere else when the Battle begins")
  H.eq(b.snaps[1].done, { 0, 0, 0, 0 })
  -- Nobody heals here: what a side has dealt is what the other one has lost.
  local last, lost, dealt = b.snaps[#b.snaps], { 0, 0 }, { 0, 0 }
  for id, u in ipairs(b.units) do
    lost[u.team] = lost[u.team] + u.max - math.max(0, last[id * 4 - 1])
    dealt[u.team] = dealt[u.team] + last.done[id]
  end
  H.eq(dealt, { lost[2], lost[1] })
end)

H.test("400 Duels: every Gang wins 40 to 60 %, no Hooligan stands out, 7 to 11 Rounds, few draws, no Seat ahead", function()
  local rnd, seeds = H.rng(7), H.rng(7001) -- the Duels' seeds by chance: a row of them in even steps gives Shops that repeat
  local N = 400
  local rounds, draws, seats = 0, 0, { 0, 0 }
  local played, won, gangPlayed, gangWon = {}, {}, {}, {}
  for g = 1, N do
    local st = Hooligans.Start(tostring(math.floor(seeds() * 2e9)), tostring(math.floor(seeds() * 2e9)))
    while not st.winner do
      local picks = {}
      for seat = 1, 2 do
        local bot = Hooligans.NewBot(st, seat, rnd)
        while not bot:Done() do bot:Step() end
        picks[seat] = bot:Choice()
      end
      st = Hooligans.Resolve(st, picks)
    end
    rounds = rounds + st.round - 1
    if st.winner == "draw" then draws = draws + 1 else seats[st.winner] = seats[st.winner] + 1 end
    local gang = {}
    for seat = 1, 2 do
      local _, count = Battle.Levels(st.armies[seat])
      local top = 0
      for _, k in ipairs(Battle.GANGS) do
        if count[k] > top then gang[seat], top = k, count[k] end
      end
      local seen = {}
      for _, u in ipairs(st.armies[seat]) do
        if not seen[u.k] then
          seen[u.k] = true
          played[u.k] = (played[u.k] or 0) + 1
          if st.winner == seat then won[u.k] = (won[u.k] or 0) + 1 end
        end
      end
    end
    -- A Duel counts for a Gang when the two armies are led by different ones.
    if gang[1] and gang[2] and gang[1] ~= gang[2] and st.winner ~= "draw" then
      for seat = 1, 2 do
        gangPlayed[gang[seat]] = (gangPlayed[gang[seat]] or 0) + 1
        if st.winner == seat then gangWon[gang[seat]] = (gangWon[gang[seat]] or 0) + 1 end
      end
    end
  end
  local line = {}
  for _, k in ipairs(Battle.GANGS) do
    local share = 100 * (gangWon[k] or 0) / gangPlayed[k]
    line[#line + 1] = string.format("%s %.0f%%", Battle.GANG[k].name, share)
    H.ok(gangPlayed[k] >= 80 and share >= 40 and share <= 60, Battle.GANG[k].name .. " wins " .. share .. " % of " .. gangPlayed[k])
  end
  for _, k in ipairs(Battle.ORDER) do
    local share = 100 * (won[k] or 0) / played[k]
    H.ok(played[k] >= 100 and share >= 37 and share <= 63, k .. " is in winning armies " .. share .. " % of " .. played[k])
  end
  print(string.format("       %.1f Rounds, %d draws, Seats %d : %d, %s", rounds / N, draws, seats[1], seats[2], table.concat(line, ", ")))
  H.ok(rounds / N >= 7 and rounds / N <= 11, rounds / N .. " Rounds")
  H.ok(draws <= N / 20, draws .. " draws")
  H.ok(math.abs(seats[1] - seats[2]) <= N / 8, seats[1] .. " : " .. seats[2])
end)
