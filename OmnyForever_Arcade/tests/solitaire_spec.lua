local H = require("harness")
local ns = H.loadCore()
if not ns.Deals then assert(loadfile("Core/Deals.lua"))("OmnyForever_Arcade", ns) end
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

-- 0.4.0: three cards, safe cards, the hint -----------------------------------------------------

H.test("drawing three: the last one on top, fewer at the end, turned over in the same order", function()
  local st = S.Deal(3, 3)
  H.eq({ st.draw, S.Deal(3).draw, S.Deal(3, 2).draw }, { 3, 1, 1 })
  local third = st.stock[#st.stock - 2]
  S.Draw(st)
  H.eq({ #st.stock, #st.waste, st.waste[3] == third, st.waste[1].up, st.moves }, { 21, 3, true, true, 1 })
  table.remove(st.waste)
  for _ = 1, 7 do S.Draw(st) end
  H.eq({ #st.stock, #st.waste }, { 0, 23 })
  table.remove(st.waste)
  S.Draw(st)
  H.eq({ #st.stock, #st.waste, st.stock[1].up }, { 22, 0, false })
  for _ = 1, 8 do S.Draw(st) end
  H.eq({ #st.stock, #st.waste }, { 0, 22 }) -- seven times three and the last one
end)

H.test("a text from before 0.4.0 loads as draw 1, draw 3 is kept, Undo by Load is exact", function()
  local old = "7;1;1234567;-A-B-C-D-E-F-G-H-I-J-K-L-M-N-O-P-Q-R-S-T-U-V-W/X/////Y/-Za/-b-cd/-e-f-gh/-i-j-k-lm/-n-o-p-q-rs/-t-u-v-w-x-yz"
  local st = S.Load(old)
  H.eq({ st.draw, st.moves, st.hearth, S.Save(st) }, { 1, 7, 1, old })
  local three = S.Load(S.Save(S.Deal(3, 3)))
  H.eq({ three.draw, S.Save(three) }, { 3, S.Save(S.Deal(3, 3)) })
  H.eq({ S.Load(old .. ";1"), S.Load(old .. "3"), S.Load(old .. ";") }, {})
end)

H.test("shipped solutions win through Draw and Move, with one card and with three", function()
  local function play(st, m)
    local draws = m:match("^D(%d+)$")
    if draws then
      for _ = 1, tonumber(draws) do if not S.Draw(st) then return false end end
      return true
    end
    local kind, a, n, to = m:match("^([wtf])(%d?):?(%d*)(.+)$")
    local from = kind == "w" and { "w" } or { kind, tonumber(a) }
    if kind == "w" then to = m:sub(2) end
    local pile = S.Pile(st, from)
    return S.Move(st, from, tonumber(n) or 1, to == "f" and { "f", pile[#pile].s } or { "t", tonumber(to:sub(2)) })
  end
  for _, s in ipairs({
  { 1, 122480, 129, [[t2f D4 wf t4:1t7 t4:1t1 t4:1t1 t4f wf D7 wf D3 wt4 t5:1t4 D2 wt1 D2 wt2 D3 wt4 D1 wt5 D2 wt7 t3:1t7 D2
    wt1 D1 wt1 D1 wt3 D2 wt6 D2 wt7 D1 wt7 D1 wt5 t3:2t5 t7:6t3 t7:1t4 t5:5t7 t7:6t6 t7:1t3 t6:8t4 t6f t6:1t7
    t6:1t1 t6f t6f t4f t3f t5:1t6 t5f t5f D3 wf t4f t3f t3f t3f D1 wt5 t7:2t5 wt7 D1 wt6 D1 wt6 wt6 wt7 wt6
    t7:3t6 t7f t4f t4f t4f t1f t1f t3f t4f t4f t6f t6f t1f t1f t1f t3f t4f t4f t6f t6f t1f t1f t3f t3f t4f
    t6f t6f t6f t2f t5f t5f t5f t6f t4f t4f t2f]] },
  { 1, 125685, 132, [[D3 wf t4:1t2 t6:1t4 D3 wt2 D4 wt7 D2 wt6 D2 wt5 D1 wt7 D1 wt7 D1 wt1 t5:2t1 D2 wt7 t6:2t7 D7 wt4 D3 wt4
    t7:7t4 D1 wt1 t6:1t1 D1 wt5 wt5 D1 wt5 wt5 t3:1t5 t3f t6:1t3 t6:1t5 t6f t5f t2:3t6 t5f D6 wt5 t4:2t7 t4f
    t7:3t4 t7:1t5 t7:1t1 t7f t7f t7f t4f t5f t5f t2f t4f t4f t5f t5f wf D5 wf t4f t4f t5f D3 wf t1f t5f t3f
    wt2 t4:6t2 t4f t2f t2f t5f t2f t5:1t6 t5f t5f t1f t1f t1f t2f t3f t6f t6f wf t1f t1f t2f t2f t4f t6f t6f
    D1 wf wf t1f t2f]] },
  { 1, 126899, 133, [[D7 wf t6f t3:1t6 D5 wf D2 wt5 D4 wt6 t3:1t6 D4 wt1 D1 wt3 D4 wt4 D2 wt6 D2 wt1 D1 wt4 D3 wt3 D2 wt1 D1
    wt3 t6:5t3 t2:1t6 t2f t6:2t7 t4:3t2 t4f t4:1t2 t5:2t2 t6:1t5 t5:2t2 t5f t7f t7f t7:1t5 D1 wf t5f t4f
    t6:1t4 t3f D1 wf t3f t3f t2f t3f D1 wf D5 wf t7f t2f t7:1t2 t3f t7:1t3 t7f D4 wf t6f t7f t5f t5f wf wf
    t2f t3f D1 wf D3 wf t2f t2f t3f t3f t3f t1f t2f t2f t2f t3f t7f t1f t1f t2f t4f D2 wf wf t1f]] },
  { 3, 106457, 104, [[t5f t7f t4:1t2 t2:2t4 t7:1t3 D1 wf wf wf D4 wt1 wf wt4 t6:1t4 t6f t3:2t6 wt3 wf wf t1f t5f t5:1t1 t5:1t1
    D2 wt6 D1 wt2 wt2 D4 wt2 wt6 wf t2f t2:3t4 t3:2t2 t4:8t3 t4f t1f t1f t3f t6f t4:1t7 wt4 t7:2t4 t7:1t2
    t6:4t2 t6:1t2 D4 wf t1f t2f t6f t7:1t1 t7f t6f D4 wf D3 wf D3 wf t3f t3f t5f t2f t2f t3f t3f t3f t2f wf
    D1 wf t2f t2f t4f t7f t2f wf t3f t3f t4f t4f t1f t2f wf t3f]] },
  { 3, 89122, 104, [[t3:1t4 t3f t7f t7:1t2 D3 wf wf wf D1 wt1 D1 wt4 wt6 D5 wt1 wf t3f t6:2t3 t6:1t7 t6f t2f t2f t4f t4f
    t6:1t3 t6:1t2 t5:1t7 t4:1t5 wf D3 wf D1 wf wf D1 wf t5f t5f t5f t5f t2f D3 wf D5 wf D5 wf D1 wt3 wf t5f
    t7:3t5 t4:1t7 t4:1t5 t4f t7:2t4 D2 wf wf t6f D3 wf t2f t1f t1f t7f wf t5f D1 wf t1f t3f t5f t7f t7f t3f
    t3f t3f t4f t5f t5f t4f wf]] },
  { 3, 60492, 105, [[t3f t5f t4:1t5 t2:1t4 D4 wt3 wf wt6 D1 wt5 t6:2t5 D1 wt4 wt3 t4:3t3 t4f t7f t3f t7:1t1 t7f t7:1t1 t7f
    t7:1t6 t3:5t7 D4 wt5 wf wf D2 wf D6 wt4 D2 wt1 wt4 D1 wt4 t5:6t4 D3 wt1 t3:1t1 t6:2t3 t6f t6:1t3 wt3 wf
    t4f t4f t4f t5f t7f t7f t4f wf t1f t7f t6f wt6 t5:1t6 wf t4f t5f t1f t6f t3f t1f t6f t6f t3f D1 wt5 wf
    t7f t7f t4f t4f t7f t1f t4f t4f t4f t1f t1f t2f t3f t3f t5f wf D1 wf]] },
  { 3, 106178, 106, [[t6f t3:1t6 D7 wt1 t7:1t1 t7:1t6 t7:1t2 t2:2t7 t7:3t4 wt5 wf D4 wf t1f D4 wt5 D3 wt4 t5:3t4 wf D3 wf wt7
    wt3 t6:3t3 t6f t6f t4:8t6 t4f t6f t6:8t7 t3f wf t1f t1f t7:10t1 t4:1t7 t4f D1 wt7 t3:4t7 t3f D5 wf t1f
    t1f t1f t6f t7f t7f t1f t5f t7f t7f t1f t1f t5f t7:3t5 t7f wf wt3 t5f D1 wf wt4 t5:3t4 wf t5f t2f t4f t4f
    wt2 wf t1f t1f D1 wf t1f wf t3f wf wf t2f t4f t4f t1f]] },
  }) do
    local st = S.Deal(s[2], s[1])
    for m in s[4]:gmatch("%S+") do H.ok(play(st, m), s[2] .. ": " .. m) end
    H.eq({ S.Won(st), st.moves }, { true, s[3] }, "deal " .. s[2])
  end
end)

local function pile(s, n)
  local t = {}
  for r = 1, n do t[r] = { s = s, r = r, up = true } end
  return t
end

H.test("a card goes home by itself only when nothing could lie on it any more", function()
  local st = custom({ { { 1, 5 } }, { { 3, 2 } } }, { found = { pile(1, 4), {}, pile(3, 1), pile(4, 4) } })
  H.eq({ S.StepSafe(st), #st.found[3] }, { true, 2 }) -- a Two always
  H.eq({ S.StepSafe(st), st.moves }, { false, 1 }) -- the warm 5 may still be needed for a cold 4
  st.found[3] = pile(3, 4)
  H.eq({ S.StepSafe(st), #st.found[1], S.StepSafe(st) }, { true, 5, false })
  local waste = { { s = 1, r = 1, up = true } }
  st = custom({}, { waste = waste, draw = 3 })
  H.eq(S.StepSafe(st), false) -- would change which cards come up
  st.draw = 1
  H.eq(S.StepSafe(st), true)
end)

H.test("Down counts the face-down cards of the columns", function()
  H.eq(S.Down(S.Deal(3)), 21)
end)

H.test("the hint: turn up, home, empty a column, the waste, draw", function()
  local waste = { { s = 1, r = 8, up = true } }
  -- the 6 of column 1 turns a card up; the Ace can wait
  local st = custom({ { { 3, 9, false }, { 1, 6 } }, { { 3, 7 } }, { { 2, 1 } }, { { 4, 9 } }, { { 3, 12 } }, { { 4, 12 } }, { { 1, 2 } } },
    { waste = waste })
  H.eq(S.Hint(st), { from = { "t", 1 }, n = 1, to = { "t", 2 } })
  st.tab[1] = { { s = 1, r = 6, up = true } }
  H.eq(S.Hint(st), { from = { "t", 3 }, n = 1, to = { "f", 2 } })
  st.tab[3] = { { s = 2, r = 11, up = true } }
  st.stock = { { s = 3, r = 13, up = false } }
  H.eq(S.Hint(st), { from = { "t", 1 }, n = 1, to = { "t", 2 } }) -- the King in the stock wants a column
  st.stock = {}
  st.tab[1] = { { s = 1, r = 13, up = true } }
  for s = 2, 4 do st.tab[s == 2 and 5 or s == 3 and 6 or 7] = { { s = s, r = 13, up = true } } end
  H.eq(S.Hint(st), { from = { "w" }, n = 1, to = { "t", 4 } })
  st.waste, st.stock = { { s = 1, r = 3, up = true } }, { { s = 1, r = 8, up = false } }
  H.eq(S.Hint(st), { draw = true })
  st.stock = {}
  H.eq(S.Hint(st), nil)
end)

H.test("the hint moves a part of a column when that frees a card, and never pointlessly", function()
  local free = custom({ { { 1, 12 }, { 3, 11 }, { 1, 10 } }, { { 4, 11 } } },
    { found = { {}, {}, pile(3, 10), {} }, stock = { { s = 3, r = 12, up = false } } })
  H.eq(S.Hint(free), { from = { "t", 1 }, n = 1, to = { "t", 2 } }) -- then the Jack goes home, and the Queen of the stock
  S.Move(free, { "t", 1 }, 1, { "t", 2 })
  H.eq(S.Hint(free), { from = { "t", 1 }, n = 1, to = { "f", 3 } })
  local tab = { { { 3, 13 }, { 1, 12 }, { 3, 11 }, { 1, 10 } }, { { 4, 11 } }, { { 1, 13 } }, { { 2, 13 } }, { { 4, 13 } }, { { 3, 5 } }, { { 4, 5 } } }
  local st = custom(tab)
  H.eq(S.Hint(st), nil) -- the 10 could lie on either Jack: no use
  st = custom(tab, { stock = { { s = 3, r = 9, up = false } } })
  H.eq(S.Hint(st), { draw = true }) -- the 9 goes on the 10
  st = custom(tab, { found = { {}, {}, pile(3, 10), {} } })
  H.eq(S.Hint(st), nil) -- no home for the Jack alone: nothing follows from it
  st.stock = { { s = 2, r = 10, up = false } }
  H.eq(S.Hint(st), { draw = true })
end)

H.test("following the hints never comes back to the same position and wins many deals", function()
  local won = 0
  for i = 1, 40 do
    local st, seen = S.Deal(ns.Deals.Free(i % 2 == 0 and 3 or 1, function() return (i - 0.5) / 40 end), i % 2 == 0 and 3 or 1), {}
    while true do
      local key = S.Save(st):gsub("^%d+;", "")
      H.ok(not seen[key], "round in circles")
      seen[key] = true
      local h = S.Hint(st)
      if not h then break end
      H.eq(h.draw and S.Draw(st) or S.Move(st, h.from or { "w" }, h.n or 1, h.to or { "t", 1 }), true)
    end
    if S.Won(st) then won = won + 1 end
  end
  H.ok(won >= 12, "won " .. won .. " of 40")
end)

H.test("a save no game can look like is not loaded", function()
  local S = ns.Solitaire
  local function broken(change)
    local st = S.Deal(7)
    S.Draw(st)
    change(st)
    return S.Load(S.Save(st)) == nil
  end
  H.ok(not broken(function() end), "a real one is")
  H.ok(broken(function(st) st.tab[2][2].up = false end), "a card face down at the end of a column")
  H.ok(broken(function(st) st.tab[3][1].up = true end), "a card face down on an open one")
  H.ok(broken(function(st) st.stock[1].up = true end), "an open card in the stock")
  H.ok(broken(function(st) st.waste[1].up = false end), "a card face down in the waste")
  H.ok(broken(function(st) st.found[1][1] = table.remove(st.waste) end), "a home that does not begin with its Ace")
  H.ok(broken(function(st) st.hearth = 9 end), "nine Hearthstones")
end)
