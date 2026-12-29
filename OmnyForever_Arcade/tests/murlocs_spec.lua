local H = require("harness")
local ns = H.loadAll()
local Tables, Protocol, Setup, Cards, Murlocs = ns.Tables, ns.Protocol, ns.Setup, ns.MurlocCards, ns.Murlocs

print("Crazy Murlocs")

local NAMES = { "Omny Bonk", "Bob Stone", "Marigold Quickfoot", "Un Ravell", "Thunderhoof Longstrider", "Cindy Mohawk", "Tess Crown", "Gorm Goggles", "Pip Tophat", "Syl Hood" }
local ALL = Cards.ALL

-- Through plain data, as over a reload.
local function copy(t)
  if type(t) ~= "table" then
    H.ok(type(t) == "string" or type(t) == "number" or type(t) == "boolean" or t == nil, "no plain data: " .. type(t))
    return t
  end
  H.ok(getmetatable(t) == nil, "no plain data")
  local c = {}
  for k, v in pairs(t) do c[copy(k)] = copy(v) end
  return c
end

local function newRound(n, seed, set)
  set = set or {}
  local human = {}
  for i = 1, n do human[i] = not (set.dummies and i > n - set.dummies) end
  return Cards.New({ seed = seed, human = human, size = set.size or 7, goal = set.goal or 0, stack = set.stack, jump = set.jump, draws = set.draws, swap = set.swap, last = set.last })
end

-- Everybody in the order of the numbers, as if nothing had been shuffled.
local function sit(st)
  for seat = 1, st.n do st.order[seat], st.place[seat] = seat, seat end
  return st
end

-- All cards of the deck are somewhere, each once.
local function whole(st)
  local seen, n = {}, 0
  local function count(list)
    for _, id in ipairs(list) do
      H.ok(not seen[id], "card " .. id .. " twice")
      seen[id], n = true, n + 1
    end
  end
  count(st.stock); count(st.pile)
  for _, hand in ipairs(st.hands) do count(hand) end
  H.eq(n, Cards.Deck(st.n))
end

-- A card of this kind, taken out of wherever it is and put into a hand (in its place goes one from there).
local function give(st, seat, test)
  for _, id in ipairs(st.hands[seat]) do if test(ALL[id]) then return id end end
  local lists = { st.stock }
  for other = 1, st.n do if other ~= seat then lists[#lists + 1] = st.hands[other] end end
  for _, list in ipairs(lists) do
    for i, id in ipairs(list) do
      if test(ALL[id]) then
        list[i] = table.remove(st.hands[seat], 1)
        table.insert(st.hands[seat], id)
        return id
      end
    end
  end
end
local function keepOnly(st, seat, ids)
  local want = {}
  for _, id in ipairs(ids) do want[id] = true end
  local hand = {}
  for _, id in ipairs(st.hands[seat]) do if want[id] then hand[#hand + 1] = id else table.insert(st.stock, 1, id) end end
  st.hands[seat] = hand
end

local function botMove(st, random)
  if st.owes > 0 then return random() < 0.15 and Cards.Forgot(st) or Cards.Call(st) end
  local what, id, color = Cards.Think(st, random)
  if what == "play" then return Cards.Play(st, id, color, false) end
  return what == "draw" and Cards.Draw(st) or Cards.Pass(st)
end

H.test("the deck: 104 cards, 156 from six players on, what they are worth and what they are called", function()
  H.eq({ Cards.Deck(2), Cards.Deck(5), Cards.Deck(6), Cards.Deck(10), #ALL }, { 104, 104, 156, 156, 156 })
  local kinds, sum = {}, 0
  for id = 1, 104 do kinds[ALL[id].k], sum = (kinds[ALL[id].k] or 0) + 1, sum + Cards.Worth(id) end
  H.eq(kinds, { n = 72, skip = 8, back = 8, two = 8, wild = 4, four = 4 })
  H.eq(sum, 8 * 45 + 24 * 20 + 8 * 40)
  H.eq({ Cards.Name(1), Cards.Name(10), Cards.Name(104) }, { "Fire 1", "Fire Sap", "Murloc Swarm" })
  local copies = {}
  for id = 1, #ALL do copies[Cards.Name(id)] = (copies[Cards.Name(id)] or 0) + 1 end
  for name, n in pairs(copies) do H.eq(n, (name == "Polymorph" or name == "Murloc Swarm") and 6 or 3, name) end
end)

H.test("everybody sits somewhere else in every hand; the points stay with the players", function()
  local seen, kinds = {}, 0
  for seed = 1, 30 do
    local st = newRound(6, seed, { goal = 200 })
    for _ = 1, 3 do
      for at, seat in ipairs(st.order) do H.eq(st.place[seat], at) end
      local at, been = 1, {}
      for _ = 1, 6 do at = Cards.Next(st, at) been[at] = true end
      H.eq({ at, #been }, { 1, 6 }) -- once round, past everybody
      for other = 2, 6 do H.eq(Cards.Other(st, 1, Cards.Between(st, 1, other)), other) end
      local text = table.concat(st.order, " ")
      if not seen[text] then seen[text], kinds = true, kinds + 1 end
      st.winner, st.points[2] = 4, st.points[2] + 10
      local points = copy(st.points)
      Cards.Deal(st)
      H.eq({ st.turn, st.points }, { 4, points })
    end
  end
  H.ok(kinds > 70, kinds)
end)

H.test("the same seed gives the same deal, another one another; a number begins", function()
  H.eq(newRound(4, 77), newRound(4, 77))
  H.ok(H.show(newRound(4, 77)) ~= H.show(newRound(4, 78)))
  local first = {}
  for seed = 1, 60 do
    local st = newRound(3, seed, { size = 5 })
    whole(st)
    H.eq({ #st.hands[1], #st.hands[3], #st.pile, ALL[st.pile[1]].k }, { 5, 5, 1, "n" })
    first[st.turn] = true
  end
  H.eq(first, { true, true, true })
end)

H.test("colour, number, sign and wild ones; nothing else", function()
  local st = newRound(2, 5)
  st.turn, st.pile[1], st.color = 1, 5, 1 -- Fire 5
  local function can(id) st.hands[1] = { id, 1 } local ok = false for _, x in ipairs(Cards.Playable(st)) do ok = ok or x == id end return ok end
  local function one(s, k, r) for id, card in ipairs(ALL) do if card.s == s and card.k == k and card.r == r then return id end end end
  H.eq({ can(one(1, "n", 9)), can(one(2, "n", 5)), can(one(2, "n", 6)), can(one(1, "skip")), can(one(2, "skip")), can(one(0, "wild")), can(one(0, "four")) },
    { true, true, false, true, false, true, true })
  st.pile[1] = one(1, "two")
  H.eq({ can(one(3, "two")), can(one(3, "skip")) }, { true, false })
  st.pile[1], st.color = one(0, "four"), 3 -- a wild one on top: its colour counts, another wild one fits anyway
  H.eq({ can(one(3, "n", 1)), can(one(1, "n", 1)), can(one(0, "wild")) }, { true, false, true })
  local before = H.show(st)
  H.eq({ Cards.Play(st, one(2, "n", 6), nil), Cards.Play(st, 999, nil), Cards.Play(st, one(0, "wild"), nil), Cards.Pass(st), Cards.Call(st), Cards.Forgot(st) },
    { false, false, false, false, false, false })
  H.eq(H.show(st), before)
end)

H.test("Sap, Fear, Murloc Pair and Swarm", function()
  local function start(n, set)
    local st = sit(newRound(n, 9, set))
    local fire = give(st, 1, function(c) return c.s == 1 and c.r == 5 end)
    for i, id in ipairs(st.hands[1]) do if id == fire then st.hands[1][i], st.pile[1] = st.pile[1], id end end
    st.turn, st.color = 1, 1
    return st
  end
  local st = start(4)
  H.ok(Cards.Play(st, give(st, 1, function(c) return c.s == 1 and c.k == "skip" end)))
  H.eq(st.turn, 3)
  st = start(4)
  H.ok(Cards.Play(st, give(st, 1, function(c) return c.s == 1 and c.k == "back" end)))
  H.eq({ st.turn, st.dir }, { 4, -1 })
  st = start(2)
  H.ok(Cards.Play(st, give(st, 1, function(c) return c.s == 1 and c.k == "back" end)))
  H.eq(st.turn, 1)
  st = start(4)
  give(st, 2, function(c) return c.k == "two" end)
  local n = #st.hands[2]
  H.ok(Cards.Play(st, give(st, 1, function(c) return c.s == 1 and c.k == "two" end)))
  -- Nothing by itself: seat 2 takes the cards, and may do nothing else.
  H.eq({ st.turn, st.pending, st.from, #st.hands[2], Cards.Playable(st), Cards.CanDraw(st), Cards.CanEnd(st), Cards.Pass(st) }, { 2, 2, 1, n, {}, true, false, false })
  H.ok(Cards.Draw(st))
  H.eq({ st.turn, #st.hands[2], st.hit[2], st.pending }, { 3, n + 2, 2, 0 })
  -- Stacking: the next one may answer, the one after takes it all.
  st = start(4, { stack = 3 })
  local two = give(st, 1, function(c) return c.s == 1 and c.k == "two" end)
  local four = give(st, 2, function(c) return c.k == "four" end)
  keepOnly(st, 3, { give(st, 3, function(c) return c.k == "n" end), give(st, 3, function(c) return c.k == "skip" end) })
  H.ok(Cards.Play(st, two))
  H.eq({ st.turn, st.pending }, { 2, 2 })
  for _, id in ipairs(Cards.Playable(st)) do H.ok(ALL[id].k == "two" or ALL[id].k == "four") end
  n = #st.hands[3]
  H.ok(Cards.Play(st, four, 4))
  H.eq({ st.turn, st.pending, st.events[#st.events].n }, { 3, 6, 6 })
  H.ok(Cards.Draw(st))
  H.eq({ st.turn, #st.hands[3], st.hit[3], st.color }, { 4, n + 6, 6, 4 })
  -- Or takes what is pending instead.
  st = start(3, { stack = 3 })
  give(st, 2, function(c) return c.k == "two" end)
  H.ok(Cards.Play(st, give(st, 1, function(c) return c.s == 1 and c.k == "two" end)))
  H.ok(Cards.Draw(st))
  H.eq({ st.turn, st.hit[2] }, { 3, 2 })
  whole(st)
end)

-- The first card of this colour, kind and number.
local function one(s, k, r) for id, card in ipairs(ALL) do if card.s == s and card.k == k and card.r == r then return id end end end
-- A round with just these hands; top lies on the pile, seat 1 is due. What is left over is the stock.
local function deal(set, top, hands)
  local st = sit(newRound(#hands, 9, set))
  local used = { [top] = true }
  st.stock, st.pile, st.hands = {}, { top }, hands
  for _, hand in ipairs(hands) do for _, id in ipairs(hand) do used[id] = true end end
  for id = 1, Cards.Deck(#hands) do if not used[id] then st.stock[#st.stock + 1] = id end end
  st.turn, st.color = 1, ALL[top].s
  whole(st)
  return st
end

H.test("answering draw cards: its like, or any draw card whatever its colour", function()
  local two, four = one(1, "two"), one(0, "four")
  local function answers(stack, top, color)
    local st = deal({ stack = stack }, top, { { one(2, "two"), four == top and four + 2 or four, one(1, "skip"), 1 }, { 2, 3 } })
    st.pending, st.color = 2, color
    local out = {}
    for _, id in ipairs(Cards.Playable(st)) do out[#out + 1] = ALL[id].k end
    return table.concat(out, " ")
  end
  H.eq({ answers(2, two, 1), answers(3, two, 1) }, { "two", "two four" })
  H.eq({ answers(2, four, 1), answers(2, four, 2), answers(3, four, 1) }, { "four", "four", "two four" })
end)

H.test("jump in: the twin of the top card, out of turn; play goes on from there", function()
  H.eq(Cards.Jumper(deal({}, 5, { { 1, 2 }, { 3, 4 }, { 17, 6 } })), nil) -- without the rule
  local st = deal({ jump = 1 }, 5, { { 1, 2 }, { 3, 4 }, { 17, 6, 7 } }) -- 5 and 17: Fire 5
  H.eq({ Cards.Jumper(st) }, { 3, 17 })
  H.eq({ Cards.Jump(st, 6), Cards.Jump(st, 17, 2) }, { false, false })
  st.drew = { 2 }
  H.ok(Cards.Jump(st, 17))
  H.eq({ st.turn, st.drew, #st.hands[3], st.pile[2], st.events[#st.events].what }, { 1, {}, 2, 17, "jump" })
  H.eq({ Cards.Jumper(st) }, {})
  -- Not one's own turn, not a wild one, not while a call is due.
  H.eq(Cards.Jumper(deal({ jump = 1 }, 5, { { 17, 2 }, { 3, 4 } })), nil)
  H.eq(Cards.Jumper(deal({ jump = 1 }, one(0, "wild"), { { 1, 2 }, { one(0, "wild") + 2, 4 } })), nil)
  -- The last but one: the call is due; the last one wins.
  st = deal({ jump = 1 }, 5, { { 1, 2 }, { 17, 4 } })
  H.ok(Cards.Jump(st, 17))
  H.eq({ st.owes, st.turn }, { 2, 1 })
  st = deal({ jump = 1 }, 5, { { 1, 2 }, { 17 } })
  H.ok(Cards.Jump(st, 17))
  H.eq({ st.done, st.winner }, { true, 2 })
  -- A Pair on a Pair adds up when it may, and somebody else has to take it.
  local pair = one(1, "two")
  st = deal({ jump = 1, stack = 2 }, pair, { { one(2, "two"), 2 }, { 3, 4 }, { pair + 12, 6, 7 } })
  st.pending = 2
  H.ok(Cards.Jump(st, pair + 12))
  H.eq({ st.turn, st.pending }, { 1, 4 })
  st = deal({ jump = 1 }, pair, { { 1, 2 }, { 3, 4 }, { pair + 12, 6, 7 } }) -- nobody may answer: nobody may add to it either
  st.pending = 2
  H.eq(Cards.Jumper(st), nil)
  -- Sap: the one after the jumper misses the turn.
  local sap = one(1, "skip")
  st = deal({ jump = 1 }, sap, { { 1, 2 }, { sap + 12, 3, 4 }, { 6, 7 } })
  H.ok(Cards.Jump(st, sap + 12))
  H.eq(st.turn, 1)
  -- Three of each with many: two may be able to, and each only with a card of its own.
  local third
  for id = 105, 156 do if Cards.Name(id) == Cards.Name(5) then third = id end end
  st = deal({ jump = 1 }, 5, { { 1, 2 }, { 3, 4 }, { third, 6 }, { 9, 10 }, { 17, 7, 8 }, { 25, 26 } })
  H.eq({ Cards.Jumper(st) }, { 3, third })
  H.eq({ Cards.Twin(st, 1), Cards.Twin(st, 2), Cards.Twin(st, 5) }, { nil, nil, 17 })
  H.ok(Cards.Jump(st, 17))
  H.eq({ st.turn, Cards.Jumper(st) }, { 6, 3, third }) -- and the other one right after
end)

H.test("drawing: one card at a time, as many as the rule allows, then any card that fits", function()
  -- Frost 9 and Nature 9 in the hand; the next cards of the stock: Nature 1, Nature 2, Fire 1.
  local function start(draws)
    local st = deal({ draws = draws }, 5, { { 33, 57 }, { 3, 4 } })
    local top = { 1, 50, 49 }
    for _, id in ipairs(top) do for i, x in ipairs(st.stock) do if x == id then table.remove(st.stock, i) break end end end
    for _, id in ipairs(top) do st.stock[#st.stock + 1] = id end
    return st
  end
  H.eq({ ALL[33].s, ALL[49].s, ALL[49].r, ALL[1].s }, { 2, 3, 1, 1 })
  local st = start(1)
  H.eq({ Cards.CanEnd(st), Cards.Pass(st), Cards.Draw(st), Cards.CanDraw(st), Cards.CanEnd(st), Cards.Draw(st) }, { false, false, true, false, true, false })
  H.eq({ st.turn, st.drew, #st.hands[1] }, { 1, { 49 }, 3 })
  H.ok(Cards.Pass(st))
  H.eq({ st.turn, st.drew, st.events[#st.events].what }, { 2, {}, "pass" })
  st = start(3)
  H.ok(Cards.Draw(st) and Cards.CanEnd(st) and Cards.Draw(st) and Cards.Draw(st))
  H.eq({ Cards.CanDraw(st), st.drew, Cards.Playable(st), st.events[#st.events].n, #st.events }, { false, { 49, 50, 1 }, { 1 }, 3, 1 })
  st = start(0)
  for _ = 1, 20 do H.ok(Cards.Draw(st)) end
  H.eq({ #st.hands[1], st.turn, Cards.CanDraw(st), Cards.CanEnd(st) }, { 22, 1, true, true })
  -- A card held before may be played after drawing too.
  st = deal({}, 5, { { 9, 57, 58 }, { 3, 4 } })
  H.ok(Cards.Draw(st) and Cards.Play(st, 9))
  -- Until one fits: not while one can play, and not any further.
  st = start(9)
  H.ok(Cards.Draw(st))
  H.eq({ Cards.CanEnd(st), Cards.Draw(st), Cards.CanEnd(st), Cards.Draw(st) }, { false, true, false, true })
  H.eq({ Cards.CanDraw(st), Cards.CanEnd(st), Cards.Playable(st) }, { false, true, { 1 } })
  st = deal({ draws = 9 }, 5, { { 9, 33 }, { 3, 4 } })
  H.eq({ Cards.CanDraw(st), Cards.CanEnd(st) }, { false, false })
  whole(st)
end)

H.test("the stock is filled the moment it is empty; with nothing left at all the turn can end", function()
  local st = deal({}, 5, { { 33, 57 }, { 3, 4 } })
  st.pile = {}
  while #st.stock > 1 do st.pile[#st.pile + 1] = table.remove(st.stock, 1) end
  st.pile[#st.pile + 1] = 5
  H.ok(Cards.Draw(st))
  H.eq({ #st.stock, st.pile, st.events[#st.events - 1].what }, { 98, { 5 }, "shuffle" })
  whole(st)
  while Cards.Draw(st) do end
  H.eq({ #st.stock, #st.hands[1], Cards.CanEnd(st) }, { 0, 101, true })
  H.ok(Cards.Pass(st))
  H.eq({ Cards.CanDraw(st), Cards.CanEnd(st) }, { false, true })
  st.turn = 1 -- a card put down frees the one below
  H.ok(Cards.Play(st, 1))
  H.eq({ #st.stock, st.pile }, { 1, { 1 } })
end)

H.test("a 7 swaps two hands, a 1 passes all of them on", function()
  local st = deal({ swap = 1 }, 5, { { 7, 1, 2 }, { 3, 4, 6 }, { 8 } })
  H.eq({ Cards.Choice(st, 1, 7), Cards.Choice(st, 1, 1), Cards.Play(st, 7), Cards.Play(st, 7, 3), Cards.Play(st, 1, 1) }, { "player", nil, false, false, false })
  H.ok(Cards.Play(st, 7, 2))
  H.eq({ st.hands, st.owes, st.called, st.turn }, { { { 8 }, { 3, 4, 6 }, { 1, 2 } }, 0, { true, false, false }, 2 })
  whole(st)
  st = deal({ swap = 1 }, 5, { { 7, 1 }, { 3, 4, 6 } }) -- the last but one: the other one has it now, and nobody has to call
  H.ok(Cards.Play(st, 7, 1))
  H.eq({ st.hands, st.owes, Cards.Due(st) }, { { { 3, 4, 6 }, { 1 } }, 0, 2 })
  st = deal({ swap = 1 }, 5, { { 7 }, { 3, 4, 6 } }) -- the last one wins and swaps nothing
  H.ok(Cards.Play(st, 7))
  H.eq({ st.done, st.winner }, { true, 1 })
  st = deal({ swap = 2 }, 5, { { 1, 2, 3 }, { 4, 6 }, { 7 }, { 8, 9 } })
  st.dir = -1
  H.ok(Cards.Play(st, 1))
  H.eq({ st.hands, st.turn }, { { { 4, 6 }, { 7 }, { 8, 9 }, { 2, 3 } }, 4 })
  whole(st)
end)

H.test("the last card has to be a number", function()
  local st = deal({ last = 1 }, 5, { { one(1, "skip") }, { 3, 4 } })
  H.eq({ Cards.Playable(st), Cards.Play(st, one(1, "skip")) }, { {}, false })
  H.ok(Cards.Draw(st))
  st = deal({ last = 1, jump = 1 }, one(1, "skip"), { { 1, 2 }, { one(1, "skip") + 12 } })
  H.eq(Cards.Jumper(st), nil)
end)

H.test("Mrgl: with the last but one, right after it, or forgotten", function()
  local function two()
    local st = sit(newRound(3, 5))
    st.turn, st.pile[1], st.color = 1, 5, 1
    local a, b = give(st, 1, function(c) return c.s == 1 and c.r == 9 end), nil
    b = give(st, 1, function(c) return c.s == 1 and c.r == 8 end)
    H.eq(Cards.Play(st, a, nil, true), false) -- too early
    keepOnly(st, 1, { a, b })
    return st, a
  end
  local st, a = two()
  H.ok(Cards.Play(st, a, nil, true))
  H.eq({ st.owes, st.called[1], Cards.Due(st), Cards.Forgot(st) }, { 0, true, 2, false })
  st, a = two()
  H.ok(Cards.Play(st, a))
  H.eq({ st.owes, st.turn, Cards.Due(st), Cards.Draw(st) }, { 1, 2, 1, false }) -- the next player waits
  H.ok(Cards.Call(st))
  H.eq({ Cards.Due(st), st.called[1] }, { 2, true })
  st, a = two()
  Cards.Play(st, a)
  H.ok(Cards.Forgot(st))
  H.eq({ Cards.Due(st), #st.hands[1], st.forgot[1], st.called[1] }, { 2, 3, 1, false })
end)

H.test("whoever quits: a dummy plays on with the cards; with only dummies left it is over", function()
  local st = newRound(4, 5, { dummies = 1 })
  st.turn = 2
  H.ok(Cards.Quit(st, 2))
  H.eq({ st.turn, #st.hands[2], st.quit[2], st.human[2], Cards.Quit(st, 2), Cards.Quit(st, 4), st.done }, { 2, 7, true, false, false, false, false })
  whole(st)
  H.ok(Cards.Quit(st, 1))
  H.eq(st.done, false)
  H.ok(Cards.Quit(st, 3))
  H.eq({ st.done, st.winner }, { true, 0 })
end)

H.test("hundreds of whole rounds between dummies: every card stays, somebody wins", function()
  local random, turns, jumps = H.rng(3), 0, 0
  for seed = 1, 240 do
    local n, goal = seed % 9 + 2, seed % 5 == 0 and 100 or 0
    local st = newRound(n, seed * 991, { stack = ({ 0, 2, 3 })[seed % 3 + 1], draws = ({ [0] = 0, 1, 3, 9 })[seed % 11 % 4], swap = seed % 13 % 3, last = seed % 17 % 2, jump = seed % 2, size = seed % 3 == 0 and 5 or 7, goal = goal })
    local moves = 0
    while not st.done do
      if st.over then
        local winner, sum = st.winner, 0
        for seat = 1, n do sum = sum + Cards.Left(st, seat) end
        H.eq(st.won, sum)
        Cards.Deal(st)
        H.eq(st.turn, winner)
      end
      if n > 2 and seed % 7 == 0 and moves == 20 then H.ok(Cards.Quit(st, 1)) end
      local seat, twin = Cards.Jumper(st)
      if seat and random() < 0.5 then
        jumps = jumps + 1
        H.ok(Cards.Jump(st, twin, Cards.Pick(st, seat, twin, 1)))
      else H.ok(botMove(st, random)) end
      moves = moves + 1
      if moves % 10 == 0 or st.over then whole(st) end
      H.ok(moves < 5000)
    end
    local hand, all = Cards.Played(st)
    H.ok(hand > 0 and all >= hand and (st.no > 1) == (all > hand))
    if goal > 0 then H.ok(st.points[st.winner] >= goal) else H.eq(#st.hands[st.winner], 0) end
    turns = turns + st.turns
  end
  H.ok(jumps > 100, jumps)
  print(string.format("       %.0f turns a round", turns / 240))
end)

-- Several clients on a channel that loses messages ---------------------------------------------------

-- Each client talks to its game only; what Tables.lua would do is this table's part. A client is a player,
-- or watches (seat nil). opts { n, dummies, loss, lat, seed, set, watchers }.
local function table_(opts)
  local w = { t = 100, wire = {}, sent = 0, longest = 0, rnd = H.rng(opts.seed or 5), clients = {} }
  local lat, loss = opts.lat or 0.15, opts.loss or 0
  local names = {}
  for i = 1, opts.n do names[i] = NAMES[i] end
  for i = 1, opts.dummies or 0 do names[#names + 1] = "<Dummy " .. i .. ">" end
  local set = Setup.Usual("murlocs")
  for k, v in pairs(opts.set or {}) do set[k] = v end
  for i = 1, opts.n + (opts.watchers or 0) do
    local me = i <= opts.n and i or nil
    local T = { name = me and NAMES[i] or "Watcher " .. i, online = true, out = {}, tokens = opts.whisper and 20 or 10, finished = 0, notes = {}, last = {}, count = 0 }
    T.c = Tables.New({ me = T.name, now = function() return w.t end, random = w.rnd, room = function(names) return opts.whisper and (T.tokens - 2) / #names or T.tokens end,
      say = function(key, text, names)
        T.each = opts.whisper and #names or nil -- a whisper to each, out of a bucket of their own (Line.lua)
        for _, out in ipairs(T.out) do if out.key == key then out.text = text return end end
        T.out[#T.out + 1] = { key = key, text = text }
      end,
      notify = function(kind, data) if kind == "over" then T.finished = T.finished + 1 elseif kind == "note" then T.notes[#T.notes + 1] = data.text end end })
    local m = { id = "1.1", table = "1", game = "murlocs", key = "murlocs", set = set, names = names, me = me, host0 = 1, seed = (opts.seed or 5) * 7919,
      startAt = w.t + 3, heard = {}, met = {}, hands = {}, over = false }
    for seat in ipairs(names) do m.heard[seat] = w.t end
    if me then m.hands[me] = Murlocs.Hand(m, me) end
    T.c.s.match = m
    Murlocs.Begin(T.c, m)
    w.clients[i] = T
  end
  local function own(T) -- the player's own moves
    local m = T.c:Match()
    local st = m.st
    if not m.me or T.idle or m.over or m.quit or m.away or w.t < m.startAt then return end
    local twin = Murlocs.CanJump(T.c, m)
    if twin and w.t >= (T.nextAt or 0) - 1 and w.rnd() < 0.1 then
      w.jumps = (w.jumps or 0) + 1
      H.ok(T.c:Act("jump", twin, Cards.Pick(st, m.me, twin, 1)), "my own jump")
      return
    end
    if Cards.Due(st) ~= m.me or w.t < (T.nextAt or 0) then return end
    T.nextAt = w.t + 0.4 + w.rnd() * 2
    if st.owes > 0 then
      if w.rnd() < 0.8 then T.c:Act("call") end
      return
    end
    if #st.hands[m.me] == 2 and w.rnd() < 0.5 then T.c:Act("call") end
    local what, id, color = Cards.Think(st, w.rnd)
    H.ok(T.c:Act(what, id, color), "my own move")
    if what == "draw" and st.turn == m.me then T.nextAt = w.t + 0.3 end
  end
  local function listen(T)
    local rest = {}
    for _, m in ipairs(T.inbox or {}) do
      if m.at > w.t then rest[#rest + 1] = m
      elseif T.online then
        local msg = Protocol.Decode(m.text)
        T.c:Receive(m.from, msg.type, msg.fields)
      end
    end
    T.inbox = rest
  end
  function w.step()
    w.t = w.t + 0.1
    for _, T in ipairs(w.clients) do listen(T) end
    for _, T in ipairs(w.clients) do
      T.tokens = opts.whisper and math.min(20, T.tokens + 0.3) or math.min(10, T.tokens + 0.1)
      if T.back and w.t >= T.back then
        T.back, T.online = nil, true
        if T.saved then H.ok(T.c:Restore(T.saved, w.t)) end
      end
      if T.online or T.deaf then
        Murlocs.Tick(T.c, T.c:Match())
        own(T)
        while T.out[1] and T.tokens >= (T.each or 1) do
          local out = table.remove(T.out, 1)
          T.tokens, w.sent, T.count, w.longest = T.tokens - (T.each or 1), w.sent + 1, T.count + 1, math.max(w.longest, #out.text)
          H.ok(Protocol.Decode(out.text), out.text)
          for _, other in ipairs(w.clients) do
            if other ~= T and T.online and other.online and w.rnd() >= loss then
              other.inbox[#other.inbox + 1] = { at = w.t + lat * (0.5 + w.rnd() * 1.5), from = T.name, text = out.text } -- in any order
              if opts.twice and w.rnd() < 0.2 then other.inbox[#other.inbox + 1] = { at = w.t + 1 + w.rnd() * 9, from = T.name, text = out.text } end
            end
          end
        end
      end
    end
  end
  function w.run(seconds) local stop = w.t + seconds while w.t < stop do w.step() end end
  function w.live() local list = {} for _, T in ipairs(w.clients) do if T.online then list[#list + 1] = T end end return list end
  -- Until all who are there are through, and a little longer.
  function w.finish(atMost)
    local stop = w.t + (atMost or 3000)
    local all
    repeat
      w.step()
      all = true
      for _, T in ipairs(w.clients) do if (T.online or T.back) and not T.c:Match().over then all = false end end
    until all or w.t > stop
    w.secs = w.t - 103
    if not all then
      local lines = {}
      for i, T in ipairs(w.clients) do lines[i] = T.name .. (T.online and " " or " (off) ") .. #T.c:Match().log .. " moves, done " .. tostring(T.c:Match().st.done) end
      error("never over: " .. table.concat(lines, "; "))
    end
    w.rate, w.busiest = w.sent / opts.n / (w.t - 100), 0
    for _, T in ipairs(w.clients) do w.busiest = math.max(w.busiest, T.count / (w.t - 100)) end
    w.run(30)
  end
  -- All who are there have the same log, and with it the same round and places; every card is somewhere.
  function w.agree()
    local first
    for _, T in ipairs(w.live()) do
      local m = T.c:Match()
      first = first or m
      H.eq(table.concat(m.log, " "), table.concat(first.log, " "), T.name .. " has another log than " .. NAMES[first.me or 1])
      H.eq(m.st, first.st)
      H.eq(T.c:Standings(), Murlocs.Standings(nil, first))
      whole(m.st)
    end
    return first
  end
  for _, T in ipairs(w.clients) do T.inbox = {} end
  return w
end

H.test("alone with dummies: a whole match, and nobody to talk to", function()
  local w = table_({ n = 1, dummies = 3, seed = 4, set = { stack = 3, points = 100 } })
  w.finish()
  local m = w.agree()
  H.eq({ w.sent, m.st.no > 1, m.st.points[m.st.winner] >= 100 }, { 0, true, true })
end)

H.test("a round of two, move by move over the wire", function()
  local w = table_({ n = 2 })
  w.finish()
  local m = w.agree()
  H.ok(m.st.done and #m.st.hands[m.st.winner] == 0)
  H.eq({ w.clients[1].finished, w.clients[2].finished }, { 1, 1 })
  local list = Murlocs.Standings(nil, m)
  H.eq({ list[1].seat, list[1].place, list[1].left, list[2].place, list[1].gone }, { m.st.winner, 1, 0, 2, false })
  H.ok(w.longest <= 255)
  local d = Murlocs.Detail(nil, m)
  H.ok(d.left and not d.points and d.turns == m.st.turns and d.hit and d.forgot)
end)

H.test("strange messages change nothing", function()
  local w = table_({ n = 3 })
  w.run(12)
  local T = w.clients[1]
  local m = T.c:Match()
  local before = H.show({ m.log, m.st })
  local good = Protocol.Decode("2|CRZ|1.1|0.!!!|1.!!!|").fields
  for _, f in ipairs({ { "1.1", "", "", "" }, { "1.1", "x.abc", "1.abc", "" }, { "1.1", "5.abc", "0.abc", "!!" }, { "1.1", "5.abc", "1.abc", "!" },
    { "1.1", "99999.abcq9", "1.abc", "" }, { "1.1", "9.abc", "99999.abc", "!!!!" }, { "9.9", "9.abc", "1.abc", "!!" }, good }) do T.c:Receive("Bob Stone", "CRZ", f) end
  -- Right checksum, moves nobody can make.
  local sent
  T.c.send = function(_, text) sent = Protocol.Decode(text).fields end
  m.dirty = true
  Murlocs.Tick(T.c, m)
  before = H.show({ m.log, m.st })
  T.c:Receive("Bob Stone", "CRZ", { "1.1", sent[2], sent[3], sent[4] .. "zzyyxx" })
  T.c:Receive("Zed Nobody", "CRZ", { "1.1", sent[2], sent[3], sent[4] })
  H.eq(H.show({ m.log, m.st }), before)
end)

H.test("not my turn, not my card, nothing left to call: refused", function()
  local w = table_({ n = 2, seed = 8 })
  for _, T in ipairs(w.clients) do T.idle = true end
  w.run(4)
  local turn = w.clients[1].c:Match().st.turn
  local on, off = w.clients[turn], w.clients[3 - turn]
  local hand = on.c:Match().st.hands[turn]
  H.eq({ off.c:Act("draw"), off.c:Act("play", hand[1]), off.c:Act("call"), on.c:Act("call"), on.c:Act("pass"), on.c:Act("back"), on.c:Act("play", 999) },
    { false, false, false, false, false, false, false })
  H.ok(on.c:Act("draw"))
end)

H.test("25 seconds for a turn, away after two of them, and back", function()
  local w = table_({ n = 2, seed = 8 })
  local T = w.clients[1]
  T.idle = true
  local m = T.c:Match()
  local seen
  while not m.away and w.t < 400 do w.step() seen = math.max(seen or 0, m.st.turn == 1 and Murlocs.TURN - Murlocs.Left(T.c, m) or 0) end
  H.ok(m.away and seen > 24 and seen < 25.3, seen)
  H.eq({ m.missed, T.c:Act("draw") }, { 2, false })
  local n = #m.log
  w.run(20)
  H.ok(#m.log > n + 4, "plays on by itself")
  H.eq(m.st.kept, { false, false }) -- it is still my own client
  H.ok(T.c:Act("back"))
  H.eq({ m.away, m.missed }, { nil, 0 })
  T.idle = nil
  w.finish()
  w.agree()
end)

H.test("from six players on: 15 seconds for a turn, away after the first one missed, jumping in without being asked for", function()
  local w = table_({ n = 6, seed = 8 })
  local T = w.clients[1]
  T.idle = true
  local m, seen = T.c:Match(), 0
  H.eq({ m.st.jump, table_({ n = 5 }).clients[1].c:Match().st.jump, table_({ n = 7, set = { jump = 0 } }).clients[1].c:Match().st.jump }, { 1, 0, 0 })
  while not m.away and w.t < 400 do w.step() if Cards.Due(m.st) == 1 and m.st.pending == 0 and m.st.owes == 0 then seen = math.max(seen, 15 - Murlocs.Left(T.c, m)) end end
  H.ok(m.away and m.missed == 1)
  H.ok(T.c:Act("back"))
  T.idle = nil
  w.finish()
  w.agree()
  H.eq({ Murlocs.Pace(5, "TURN"), Murlocs.Pace(6, "TURN"), Murlocs.Pace(10, "LONG"), Tables.RoomFor("murlocs"), Tables.RoomFor("demon") }, { 25, 15, 25, 10, 5 })
end)

H.test("a forgotten call costs two cards after three seconds, and the next player waits for it", function()
  local w, T, owed
  for seed = 8, 60 do -- until one in which seat 1 has to call
    w = owed and w or table_({ n = 2, seed = seed })
    T = w.clients[1]
    while w.t < 900 do
      w.step()
      local m = T.c:Match()
      if m.st.owes == 1 then
        T.idle, owed = true, owed or w.t
        H.eq(w.clients[2].c:Act("draw"), false)
      elseif owed then break end
      if m.over then break end
    end
    if owed then break end
  end
  local m = T.c:Match()
  H.ok(owed and w.t - owed >= 3 and w.t - owed < 3.5, "waited " .. tostring(owed and w.t - owed))
  H.eq({ m.st.forgot[1], #m.st.hands[1] }, { 1, 3 })
  T.idle = nil
  w.finish()
  w.agree()
end)

H.test("nothing by itself: 15 s to take cards, a card drawn leaves at least 9 s, dummies do not think", function()
  local w = table_({ n = 1, dummies = 2, seed = 5, set = { points = 200 } })
  local T, moved, pay, wait = w.clients[1], w.t, false, 0
  local m = T.c:Match()
  T.idle = true
  w.run(3.5)
  moved = w.t
  for _ = 1, 4000 do
    local n, st = #m.log, m.st
    if m.over then break end
    if Cards.Due(st) == 1 then
      if st.owes == 1 then T.c:Act("call")
      elseif st.pending > 0 then
        local due = st.pending
        H.eq({ select(2, Murlocs.Clock(T.c, m)), Murlocs.Threat(m), select(2, Murlocs.Threat(m)) }, { 15, "take", due })
        local held = #st.hands[1]
        w.run(14)
        H.eq({ #m.log, #st.hands[1] }, { n, held })
        w.run(2)
        H.ok(st.hit[1] >= due)
        pay, m.missed, m.away = true, 0, nil
        moved = w.t
      else
        T.c:Act("draw")
        if not pay then
          w.run(20)
          T.c:Act("draw")
          w.step()
          H.ok(math.abs(Murlocs.Left(T.c, m) - Murlocs.DREW) < 0.2)
        end
        T.c:Act("pass")
      end
      moved = w.t
    end
    w.step()
    if #m.log > n or m.st.over then moved = w.t end
    wait = math.max(wait, w.t - moved)
  end
  H.ok(pay and wait <= 0.5, "a dummy took " .. wait)
end)

H.test("a match to 100: hand after hand by itself, ranked by points", function()
  local w = table_({ n = 3, set = { points = 100 }, seed = 21 })
  w.finish()
  local m = w.agree()
  local list = Murlocs.Standings(nil, m)
  H.ok(m.st.no > 1 and list[1].points >= 100 and list[1].points > list[2].points and list[2].points >= list[3].points)
  H.eq(Murlocs.Detail(nil, m).points, m.st.points[1])
  H.eq(Murlocs.Detail(nil, m).left, nil)
end)

H.test("two logs that part: the marked move goes on, whoever hears whom first", function()
  local w = table_({ n = 4, seed = 5 })
  local lost = w.clients[2]
  w.run(15)
  lost.online, lost.deaf = false, true -- hears nobody, nobody hears it, and it plays on
  w.run(45)
  local m1, m2 = w.clients[1].c:Match(), lost.c:Match()
  H.ok(m1.log[#m1.log] ~= m2.log[#m1.log] or #m1.log ~= #m2.log)
  H.ok(m1.st.kept[2] and not m1.st.done, "somebody plays for the lost one")
  lost.online, lost.deaf = true, nil
  w.finish()
  w.agree()
end)

H.test("somebody jumps in while the next one plays: the jump counts, the other move is taken back", function()
  local w = table_({ n = 3, seed = 8, lat = 0.3, set = { jump = 1 } })
  for _, T in ipairs(w.clients) do T.idle = true end
  w.run(4)
  local turn = w.clients[1].c:Match().st.turn
  local jumper = turn % 3 + 1
  local twin
  for _, T in ipairs(w.clients) do -- the same everywhere: the jumper holds the twin of the top card
    local st = T.c:Match().st
    local top = st.pile[1]
    twin = top + ((top - 1) % 24 < 12 and 12 or -12)
    for _, list in ipairs({ st.stock, st.hands[1], st.hands[2], st.hands[3] }) do
      for i, id in ipairs(list) do if id == twin then list[i], st.hands[jumper][1] = st.hands[jumper][1], twin end end
    end
  end
  local on, off = w.clients[turn], w.clients[jumper]
  H.eq({ Murlocs.CanJump(on.c, on.c:Match()), Murlocs.CanJump(off.c, off.c:Match()) }, { nil, twin })
  H.eq({ on.c:Act("jump", twin), off.c:Act("jump", 104), off.c:Act("jump") }, { false, false, false })
  -- Nobody heard for a while: the others may be further on.
  local m = off.c:Match()
  local heard = m.heard
  m.heard = { w.t - 20, w.t - 20, w.t - 20 }
  H.eq(off.c:Act("jump", twin), false)
  m.heard = heard
  H.ok(off.c:Act("jump", twin))
  H.eq({ #m.log, m.st.pile[2], #m.st.hands[jumper] }, { 1, twin, 6 })
end)

H.test("two jump in with the same card at once: one goes on, the other one hears why the card is back", function()
  local seen = 0
  for seed = 1, 400 do
    local w = table_({ n = 6, seed = seed, lat = 0.3, set = { jump = 1 } })
    local st, two = w.clients[1].c:Match().st, {}
    for seat = 1, 6 do if Cards.Twin(st, seat) and Cards.Due(st) ~= seat then two[#two + 1] = seat end end
    if two[2] then
      seen = seen + 1
      for _, T in ipairs(w.clients) do T.idle = true end
      w.run(4)
      for _, seat in ipairs(two) do
        local T = w.clients[seat]
        H.ok(T.c:Act("jump", Cards.Twin(T.c:Match().st, seat), 1), "jump of " .. seat)
      end
      w.run(4)
      local told = 0
      for _, T in ipairs(w.clients) do
        H.eq(T.c:Match().log[1], w.clients[1].c:Match().log[1])
        for _, note in ipairs(T.notes) do if note:find("jumped in first") then told = told + 1 end end
      end
      H.eq(told, 1)
      if seen == 5 then return end
    end
  end
  H.ok(false, "only " .. seen)
end)

H.test("two moves for one place: whoever hears whom first, all come to the jump", function()
  local parted, back = 0, 0
  for seed = 1, 40 do
    local w = table_({ n = 4, seed = seed, lat = 0.8, loss = 0.1, set = { jump = 1, hand = 7, stack = 3, swap = 2, draws = 9 } })
    w.finish()
    local m = w.agree()
    parted = parted + (w.jumps or 0)
    for _, T in ipairs(w.clients) do for _, note in ipairs(T.notes) do if note:find("jumped in") then back = back + 1 end end end
    H.ok(m.st.done)
  end
  H.ok(parted > 20 and back > 3, parted .. " jumps, taken back " .. back)
  print("       " .. parted .. " jumps, " .. back .. " times a move was taken back")
end)

H.test("quit: a dummy plays on, it comes last, the others go on", function()
  local w = table_({ n = 3, seed = 31, loss = 0.2 })
  w.run(12)
  local T = w.clients[2]
  T.c:Quit()
  H.eq({ T.c:Playing(), T.c:Act("draw") }, { false, false })
  w.run(20)
  H.eq({ w.clients[1].c:Match().st.quit[2], w.clients[3].c:Match().st.quit[2] }, { true, true })
  w.finish()
  local m = w.agree()
  local list = Murlocs.Standings(nil, m)
  H.eq({ list[3].seat, list[3].gone, list[1].gone }, { 2, true, false })
  -- Of two: the other one plays on against the dummy.
  w = table_({ n = 2, seed = 31 })
  w.run(12)
  w.clients[1].c:Quit()
  w.finish()
  H.eq(Murlocs.Standings(nil, w.agree())[1].seat, 2)
end)

H.test("everybody quits while a dummy is due: it is over", function()
  for seed = 1, 6 do
    for _, n in ipairs({ 1, 2 }) do
      local w = table_({ n = n, dummies = 2, seed = seed })
      w.run(5)
      for _ = 1, 600 do
        if not w.clients[1].c:Match().st.human[ns.MurlocCards.Due(w.clients[1].c:Match().st) or 1] then break end
        w.run(0.2)
      end
      for _, T in ipairs(w.clients) do T.c:Quit() end
      w.run(10)
      H.ok(w.agree().over)
    end
  end
end)

H.test("somebody only watches, also from the middle of a long match on: never a word, the same end", function()
  local w = table_({ n = 3, dummies = 1, watchers = 2, loss = 0.1, seed = 4, set = { points = 200 } })
  local late, watcher = w.clients[5], w.clients[4]
  late.online = false
  while #w.clients[1].c:Match().log < 125 and w.t < 3000 do w.step() end
  late.online = true
  H.eq({ watcher.c:Act("draw"), late.c:Act("back") }, { false, false })
  w.finish()
  local m = w.agree()
  H.eq({ watcher.finished, late.finished, watcher.count, late.count, Murlocs.Detail(watcher.c, watcher.c:Match()) }, { 1, 1, 0, 0, nil })
  H.ok(#m.log > 130)
  -- And when everybody is gone, it is over for whoever watches.
  w = table_({ n = 2, watchers = 1, seed = 12 })
  w.run(10)
  w.clients[1].online, w.clients[2].online = false, false
  w.run(45)
  H.eq(w.clients[3].finished, 1)
  Murlocs.Standings(w.clients[3].c, w.clients[3].c:Match())
end)

local RUNS = tonumber(os.getenv("ARCADE_RUNS")) or 3
local TROUBLE, many, max = {}, 0, math.max -- many: so many rounds of six and more so far
function TROUBLE.gone(w) w.clients[2].online = false end
function TROUBLE.hostgone(w) w.clients[1].online = false end
local function reload(T, w, away)
  T.saved = copy(T.c:Export(w.t))
  T.online, T.back, T.out, T.inbox = false, w.t + away, {}, {}
end
function TROUBLE.reload(w) reload(w.clients[2], w, 7) end
function TROUBLE.hostreload(w) reload(w.clients[1], w, 7) end
function TROUBLE.longreload(w) reload(w.clients[2], w, 45) end
function TROUBLE.hostlongreload(w) reload(w.clients[1], w, 45) end
function TROUBLE.parted(w)
  local T = w.clients[1]
  T.online, T.deaf, T.back = false, true, w.t + 40
end
function TROUBLE.quit(w) w.clients[2].c:Quit() end
function TROUBLE.hostquit(w) w.clients[1].c:Quit() end

for _, t in ipairs({ { 0, 0.15 }, { 0.1, 0.3 }, { 0.3, 0.7 }, { 0.1, 0.3, "gone" }, { 0.1, 0.3, "hostgone" }, { 0.1, 0.3, "reload" }, { 0.1, 0.3, "hostreload" },
  { 0.2, 0.4, "longreload" }, { 0.2, 0.4, "hostlongreload" }, { 0.1, 0.3, "parted" }, { 0.1, 0.3, "quit" }, { 0.1, 0.3, "hostquit" } }) do
  H.test(string.format("whole rounds and matches, %d %% lost, %.2f s%s: all have the same log", t[1] * 100, t[2], t[3] and ", " .. t[3] or ""), function()
    local secs, rate, busiest, longest, moves, rounds = 0, 0, 0, 0, 0, 0
    for i = 1, RUNS do
      for _, n in ipairs(i == 1 and { 2, 3, 4, 5, 6 + (many + 1) % 5 } or { 2, 3, 4, 5 }) do
        if n > 5 then many = many + 1 end
        local w = table_({ n = n, whisper = n > 5 and many % 2 == 0 or nil, dummies = i % 2 == 0 and max(0, 5 - n) or 0, loss = t[1], lat = t[2], twice = true, seed = i * 77 + n,
          set = { points = i % 3 == 0 and 100 or 0, stack = ({ 0, 2, 3 })[i % 3 + 1], jump = (i + n) % 2, swap = (i + n) % 3, draws = ({ 0, 1, 3, 9 })[(i + n) % 4 + 1], last = n % 2, hand = i % 3 == 1 and 5 or 7 } })
        if t[3] then
          w.run(14)
          TROUBLE[t[3]](w)
        end
        w.finish()
        local ok, why = pcall(function()
          local m = w.agree()
          H.ok(m.st.done)
          for _, T in ipairs(w.live()) do H.eq(T.finished, 1) end
          H.ok(w.longest <= 255, w.longest)
          H.ok(w.rate < 1, "messages: " .. w.rate)
          moves = moves + #m.log
        end)
        if not ok then error(string.format("%d players, run %d: %s", n, i, why)) end
        secs, rate, busiest, longest, rounds = secs + w.secs, math.max(rate, w.rate), math.max(busiest, w.busiest), math.max(longest, w.longest), rounds + 1
      end
    end
    print(string.format("       %.0f s, %.0f moves, at most %.2f messages a second each (one client %.2f), the longest %d", secs / rounds, moves / rounds, rate, busiest, longest))
  end)
end
