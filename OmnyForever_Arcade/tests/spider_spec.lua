local H = require("harness")
local ns = H.loadCore()
if not ns.Spider then assert(loadfile("Core/Spider.lua"))("OmnyForever_Arcade", ns) end
local S = ns.Spider

print("Spider")

-- Every card once, with the suit and rank of its id.
local function count(st)
  local seen, n = {}, 0
  local function add(pile)
    for _, c in ipairs(pile) do
      H.ok(not seen[c.id] and c.id >= 1 and c.id <= 104, "id twice")
      H.eq(c.r, (c.id - 1) % 13 + 1)
      seen[c.id], n = true, n + 1
    end
  end
  add(st.stock)
  for c = 1, 10 do add(st.tab[c]) end
  for _, run in ipairs(st.done) do add(run) end
  return n
end

H.test("a deal: 50 in the stock, four columns of 6 and six of 5, the last card up", function()
  for _, suits in ipairs({ 1, 2, 4 }) do
    local st = S.Deal(99, suits)
    H.eq({ #st.stock, count(st), st.suits, S.Down(st), S.Home(st) }, { 50, 104, suits, 44, 0 })
    local bySuit, kinds = {}, 0
    for c = 1, 10 do
      H.eq(#st.tab[c], c <= 4 and 6 or 5)
      for i, card in ipairs(st.tab[c]) do H.eq(card.up, i == #st.tab[c]) end
    end
    for _, pile in ipairs({ st.stock, unpack(st.tab) }) do
      for _, card in ipairs(pile) do bySuit[card.s] = (bySuit[card.s] or 0) + 1 end
    end
    for _, n in pairs(bySuit) do kinds = kinds + 1; H.eq(n, 104 / suits) end
    H.eq(kinds, suits)
    H.eq(S.Save(S.Deal(99, suits)), S.Save(st))
  end
  H.ok(S.Save(S.Deal(98, 1)) ~= S.Save(S.Deal(99, 1)))
  H.eq(S.Deal(99).suits, 1)
end)

local nextId
local function card(s, r, up)
  nextId = nextId + 1
  return { id = nextId, s = s, r = r, up = up ~= false }
end
-- Columns out of { suit, rank, up }; the ids are only for looks here.
local function custom(tab, stock)
  nextId = 0
  local st = { suits = 4, stock = {}, tab = {}, done = {}, moves = 0, seed = 5 }
  for c = 1, 10 do
    st.tab[c] = {}
    for _, k in ipairs(tab[c] or { { 1, 13 } }) do table.insert(st.tab[c], card(k[1], k[2], k[3])) end
  end
  for _ = 1, stock or 0 do table.insert(st.stock, card(2, 5, false)) end
  return st
end
local function run(s, from, to)
  local t = {}
  for r = from, to, -1 do t[#t + 1] = { s, r } end
  return t
end
local function T(c) return { "t", c } end

H.test("any suit takes the next lower card, only one suit moves together, anything goes into an empty column", function()
  local st = custom({ { { 3, 2, false }, { 1, 9 }, { 2, 8 }, { 2, 7 } }, { { 4, 9 } }, { { 2, 8 } }, {} })
  H.eq({ S.Run(st, 1), S.Run(st, 4) }, { 2, 0 })
  H.eq({ S.Move(st, T(1), 3, T(4)), S.Move(st, T(1), 1, T(2)), S.Move(st, T(1), 1, T(1)), S.Move(st, T(4), 1, T(1)) }, { false, false, false, false })
  H.eq({ S.Move(st, T(1), 2, T(2)), st.moves, #st.tab[2] }, { true, 1, 3 })
  H.eq({ S.Move(st, T(2), 1, T(3)), #st.tab[2] }, { true, 2 }) -- a part of a run
  H.eq({ S.Move(st, T(1), 1, T(4)), st.tab[1][1].up }, { true, true }) -- the next one turns up
end)

H.test("a run from King to Ace leaves by itself and turns up what lies below", function()
  local long = run(3, 13, 2)
  table.insert(long, 1, { 1, 4, false })
  local st = custom({ long, { { 3, 1 } } })
  H.eq({ S.Move(st, T(2), 1, T(1)), #st.tab[1], st.tab[1][1].up, #st.tab[2] }, { true, 1, true, 0 })
  H.eq({ S.Home(st), st.done[1][1].r, st.done[1][13].r, S.Won(st), st.moves }, { 13, 13, 1, false, 1 })
  st = custom({ run(3, 13, 2), { { 2, 1 } } })
  S.Move(st, T(2), 1, T(1))
  H.eq({ S.Home(st), #st.tab[1] }, { 0, 13 }) -- not in one suit
end)

H.test("the stock deals five rows, not onto an empty column; a run finished by it leaves", function()
  local st = S.Deal(7, 4)
  for i = 1, 5 do H.eq({ S.CanRow(st), S.Row(st), #st.stock, st.moves }, { true, true, 50 - 10 * i, i }) end
  H.eq({ S.Row(st), count(st), S.Down(st) }, { false, 104, 44 })
  st = custom({ {} }, 10)
  H.eq({ S.CanRow(st), S.Row(st), #st.stock }, { true, true, 0 }) -- nine cards: they cannot be filled
  st = custom({ {}, { { 1, 5 }, { 1, 9 } } }, 10)
  H.eq({ S.CanRow(st), S.Row(st), st.moves }, { false, false, 0 })
  st = custom({ run(3, 13, 2) }, 10)
  st.stock[10] = { id = 104, s = 3, r = 1, up = false }
  H.eq({ S.Row(st), S.Home(st), #st.tab[1] }, { true, 13, 0 })
end)

H.test("Auto: the own suit first, the longest run, then another suit, then an empty column", function()
  local st = custom({ { { 4, 2 }, { 1, 6 } }, { { 2, 7 } }, { { 1, 7 } }, { { 1, 8 }, { 1, 7 } }, {} })
  H.eq({ S.Auto(st, T(1), 1), #st.tab[4] }, { true, 3 })
  H.eq({ S.Auto(st, T(1), 1), #st.tab[5] }, { false, 0 }) -- alone in its column: stays
  st = custom({ { { 4, 2 }, { 1, 6 } }, { { 2, 7 } }, {} })
  H.eq({ S.Auto(st, T(1), 1), #st.tab[2] }, { true, 2 })
  st = custom({ { { 4, 2 }, { 1, 6 } }, {} })
  H.eq({ S.Auto(st, T(1), 1), #st.tab[2], S.Auto(st, T(3), 2) }, { true, 1, false })
end)

H.test("a game reads back from its text with every id, broken text does not", function()
  local rnd = H.rng(8)
  for _, suits in ipairs({ 1, 2, 4 }) do
    local st = S.Deal(77, suits)
    for _ = 1, 400 do
      local c = math.floor(rnd() * 10) + 1
      if rnd() < 0.02 then S.Row(st) else S.Auto(st, T(c), math.max(1, S.Run(st, c))) end
      local text = S.Save(st)
      local back = S.Load(text)
      H.eq(back, st)
      H.eq(S.Save(back), text)
      st = back
    end
    H.eq({ count(st), st.suits }, { 104, suits })
    H.eq({ S.Load(S.Save(st):sub(1, -2)), S.Load((S.Save(st):gsub("^(%d+;%d+;)%d", "%13"))) }, {})
  end
  H.eq({ S.Load(nil), S.Load("x"), S.Load("1;1;1;A/B"), S.Load(ns.Solitaire.Save(ns.Solitaire.Deal(3))) }, {})
end)

H.test("the hint: finish a run, join a suit, turn a card up, the stock", function()
  local st = custom({ run(3, 13, 3), { { 1, 9, false }, { 3, 2 }, { 3, 1 } }, { { 2, 8 } }, { { 2, 7 } } }, 10)
  H.eq(S.Hint(st), { from = T(2), n = 2, to = T(1) })
  st = custom({ { { 1, 2, false }, { 1, 6 } }, { { 2, 7 } }, { { 1, 7 } } }, 10)
  H.eq(S.Hint(st), { from = T(1), n = 1, to = T(3) })
  st.tab[3] = { { id = 90, s = 1, r = 13, up = true } }
  H.eq(S.Hint(st), { from = T(1), n = 1, to = T(2) })
  st = custom({}, 10)
  H.eq(S.Hint(st), { row = true })
  st.stock = {}
  H.eq(S.Hint(st), nil)
end)

H.test("the hint fills an empty column when the stock waits for it, not without a reason", function()
  local st = custom({ {}, { { 2, 3 }, { 1, 9 } } }, 10)
  H.eq(S.Hint(st), { from = T(2), n = 1, to = T(1) })
  S.Move(st, T(2), 1, T(1))
  H.eq(S.Hint(st), { row = true })
  st = custom({ {}, { { 1, 5 } } })
  H.eq(S.Hint(st), nil)
end)

H.test("following the hints never comes back to the same position and wins with one suit", function()
  local won = 0
  for i = 1, 45 do
    local suits = i % 3 == 0 and 4 or i % 3
    local st, seen = S.Deal(i * 7919, suits), {}
    while true do
      local key = S.Save(st):gsub("^%d+;", "")
      H.ok(not seen[key], "round in circles")
      seen[key] = true
      local h = S.Hint(st)
      if not h then break end
      H.eq(h.row and S.Row(st) or not h.row and S.Move(st, h.from, h.n, h.to), true)
    end
    H.eq(count(st), 104)
    if S.Won(st) and suits == 1 then
      won = won + 1
      H.eq({ S.Home(st), S.Hint(st), S.Save(S.Load(S.Save(st))) }, { 104, nil, S.Save(st) })
    end
  end
  H.ok(won >= 8, "won " .. won .. " of 15")
end)
