local H = require("harness")
local ns = H.loadCore()
local S = ns.Solitaire

print("Solitaire")

local function count(st)
  local seen, n = {}, 0
  local function add(pile)
    for _, c in ipairs(pile) do
      local k = c.s * 100 + c.r
      H.ok(not seen[k], "card twice")
      seen[k], n = true, n + 1
    end
  end
  add(st.stock); add(st.waste)
  for i = 1, 4 do add(st.found[i]) end
  for i = 1, 7 do add(st.tab[i]) end
  return n
end

H.test("a deal: 24 in the stock, columns of 1 to 7 with the last card up; the same seed, the same deal", function()
  local st = S.Deal(S.DaySeed("20261223"))
  H.eq({ #st.stock, count(st) }, { 24, 52 })
  for c = 1, 7 do
    H.eq(#st.tab[c], c)
    for i, card in ipairs(st.tab[c]) do H.eq(card.up, i == c) end
  end
  H.eq(S.Save(S.Deal(S.DaySeed("20261223"))), S.Save(st))
  H.ok(S.Save(S.Deal(S.DaySeed("20261224"))) ~= S.Save(st))
end)

local function custom(tab, extra)
  local st = { stock = {}, waste = {}, found = { {}, {}, {}, {} }, tab = { {}, {}, {}, {}, {}, {}, {} }, moves = 0, hearth = 1, seed = 5 }
  for c, pile in pairs(tab) do
    for _, k in ipairs(pile) do table.insert(st.tab[c], { s = k[1], r = k[2], up = k[3] ~= false }) end
  end
  for k, v in pairs(extra or {}) do st[k] = v end
  return st
end

H.test("columns alternate warm and cold, downwards; Kings go into empty ones; aces go home", function()
  local st = custom({ { { 3, 9, false }, { 1, 8 } }, { { 2, 9 } }, { { 4, 9 } }, { { 1, 13 } }, { { 1, 1 } } })
  H.eq(S.Move(st, { "t", 1 }, 1, { "t", 2 }), false) -- warm on warm
  H.eq(S.Move(st, { "t", 1 }, 1, { "t", 6 }), false) -- only a King into an empty column
  H.eq(S.Move(st, { "t", 1 }, 1, { "t", 3 }), true)
  H.eq({ st.tab[1][1].up, st.moves }, { true, 1 }) -- the next one turns over
  H.eq(S.Move(st, { "t", 3 }, 2, { "t", 6 }), false)
  H.eq(S.Move(st, { "t", 4 }, 1, { "t", 6 }), true)
  H.eq(S.Auto(st, { "t", 6 }, 1), false) -- a King column stays
  H.eq(S.Auto(st, { "t", 5 }, 1), true)
  H.eq(#st.found[1], 1)
  H.eq(S.Move(st, { "w" }, 1, { "t", 1 }), false) -- nothing there
end)

H.test("the stock turns over once empty, in the same order", function()
  local st = S.Deal(3)
  local first = st.stock[#st.stock]
  for _ = 1, 24 do H.eq(S.Draw(st), true) end
  H.eq({ #st.stock, #st.waste }, { 0, 24 })
  S.Draw(st)
  H.eq({ #st.stock, #st.waste, st.stock[24] == first, first.up }, { 24, 0, true, false })
end)

H.test("the Hearthstone works once and only moves face-down cards", function()
  local st = S.Deal(3)
  local tops = {}
  for c = 1, 7 do tops[c] = st.tab[c][c] end
  local before = S.Save(st)
  H.eq(S.Hearthstone(st), true)
  H.ok(S.Save(st) ~= before)
  for c = 1, 7 do H.ok(st.tab[c][c] == tops[c]) end
  H.eq({ count(st), S.Hearthstone(st) }, { 52, false })
end)

H.test("a game reads back from its text, broken text does not", function()
  local rnd = H.rng(8)
  local st = S.Deal(77)
  for _ = 1, 400 do
    local c = math.floor(rnd() * 7) + 1
    if rnd() < 0.4 then S.Draw(st)
    elseif rnd() < 0.5 then S.Auto(st, { "w" }, 1)
    else S.Auto(st, { "t", c }, math.floor(rnd() * math.max(1, #st.tab[c])) + 1) end
    H.eq(count(st), 52)
  end
  H.eq(S.Save(S.Load(S.Save(st))), S.Save(st))
  H.eq(S.Load(S.Save(st):sub(1, -2)), nil)
  H.eq({ S.Load(nil), S.Load("x"), S.Load("1;1;1;A/B") }, {})
end)

H.test("with everything face up the rest walks home by itself", function()
  local tab = { {}, {}, {}, {} }
  for r = 13, 1, -1 do for s = 1, 4 do table.insert(tab[s], { s, r }) end end
  local st = custom(tab)
  H.eq(S.Open(st), true)
  while S.StepHome(st) do end
  H.eq({ S.Won(st), S.Open(st), S.Home(st) }, { true, false, 52 })
end)
