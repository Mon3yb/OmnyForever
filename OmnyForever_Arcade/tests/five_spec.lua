local H = require("harness")
local ns = H.loadAll()
local Five = ns.Five
-- The rules know boards where stones stay where they are put, too (Tic-Tac-Toe); a large one to test rows on.
Five.KINDS["free"] = { w = 11, h = 11, need = 5 }

print("Five in a Row")

-- A field by column and row, from the top left.
local function at(st, x, y) return (y - 1) * st.kind.w + x end
-- Puts the fields { x, y } of one seat, the other one's somewhere they do no harm.
local function play(text, first, mine, theirs)
  local st = Five.New(text, first)
  for i = 1, #mine do
    H.ok(Five.Play(st, at(st, mine[i][1], mine[i][2])), "mine " .. i)
    if theirs[i] and not st.winner then H.ok(Five.Play(st, at(st, theirs[i][1], theirs[i][2])), "theirs " .. i) end
  end
  return st
end
local AWAY = { { 1, 11 }, { 3, 11 }, { 5, 11 }, { 7, 11 }, { 9, 11 }, { 11, 11 }, { 1, 9 }, { 3, 9 } }

H.test("five in a row win, across, down and both diagonals", function()
  for _, way in ipairs({ { 1, 0 }, { 0, 1 }, { 1, 1 }, { 1, -1 } }) do
    local mine = {}
    for i = 0, 4 do mine[i + 1] = { 3 + i * way[1], 6 + i * way[2] - (way[2] == 1 and 4 or 0) } end
    local st = play("free", 2, mine, AWAY)
    H.eq({ st.winner, #st.line, st.turn, #st.moves }, { 2, 5, nil, 9 })
    H.ok(not Five.Play(st, 121), "nobody moves on a won board")
  end
end)

H.test("four do not win, six do, and the row knows all of its stones", function()
  local st = play("free", 1, { { 1, 1 }, { 2, 1 }, { 3, 1 }, { 5, 1 }, { 6, 1 } }, AWAY)
  H.eq(st.winner, nil)
  H.ok(Five.Play(st, at(st, 4, 1)))
  H.eq({ st.winner, st.line }, { 1, { 1, 2, 3, 4, 5, 6 } })
end)

H.test("a row does not go around the edge", function()
  local st = play("free", 1, { { 9, 1 }, { 10, 1 }, { 11, 1 }, { 1, 2 }, { 2, 2 } }, AWAY)
  H.eq(st.winner, nil)
end)

H.test("no move: a taken field, beside the board, nothing", function()
  local st = Five.New("free", 2)
  H.ok(Five.Play(st, 61))
  for _, field in ipairs({ 61, 0, 122, 1.5, -1, "5" }) do H.ok(not Five.Play(st, field), tostring(field)) end
  H.eq({ st.turn, #st.moves, st.last }, { 1, 1, 61 })
end)

H.test("Five in a Row: a stone falls, a full column takes none, five win there too", function()
  local st = Five.New("five", 1)
  H.eq({ #st.cells, Five.Landing(st, 3) }, { 72, 66 })
  H.ok(not Five.Play(st, 3), "only the field where it comes to lie is a move")
  for i = 1, 8 do H.ok(Five.Play(st, Five.Landing(st, 3)), i) end
  H.eq({ Five.Landing(st, 3), Five.Landing(st, 66), st.winner }, { nil, nil, nil })
  st = Five.New("five", 1)
  for i = 1, 5 do
    Five.Play(st, Five.Landing(st, 2 + i))
    if i < 5 then Five.Play(st, Five.Landing(st, 2 + i)) end
  end
  H.eq({ st.winner, #st.line }, { 1, 5 })
end)

-- Fills a board so that nobody has a row: two and two in turns, shifted from row to row.
local function drawn(text)
  local k = Five.KINDS[text]
  local want, seats = {}, { {}, {} }
  for y = 0, k.h - 1 do for x = 0, k.w - 1 do
    local seat = (math.floor(x / 2) + y) % 2 + 1
    want[y * k.w + x + 1] = seat
    table.insert(seats[seat], y * k.w + x + 1)
  end end
  return seats
end

H.test("a full board without a row is a draw", function()
  local seats = drawn("free")
  -- The two get 60 and 61 fields: whoever begins has one more.
  local first = #seats[1] > #seats[2] and 1 or 2
  while math.abs(#seats[1] - #seats[2]) > 1 do -- as evenly as turns are
    local from = #seats[1] > #seats[2] and 1 or 2
    table.insert(seats[3 - from], table.remove(seats[from], 1))
    first = #seats[1] > #seats[2] and 1 or 2
  end
  local st = Five.New("free", first)
  for i = 1, 121 do
    if st.winner then break end
    Five.Play(st, table.remove(seats[Five.Mover(first, i)], 1))
  end
  H.eq({ st.winner, #st.moves, st.turn }, { "draw", 121, nil })
end)

H.test("Tic-Tac-Toe is the same with three", function()
  H.eq(Five.Replay("tictactoe", 1, { 1, 4, 2, 5, 3 }).winner, 1)
  H.eq(Five.Replay("tictactoe", 2, { 1, 2, 3, 5, 4, 6, 8, 7, 9 }).winner, "draw")
  H.eq(Five.Replay("tictactoe", 2, { 1, 2, 3, 5, 4, 6, 8, 7 }).turn, 2)
end)

H.test("who begins a board, and who makes which move", function()
  H.eq({ Five.First(1), Five.First(2), Five.First(3) }, { 2, 1, 2 })
  H.eq({ Five.Mover(2, 1), Five.Mover(2, 2), Five.Mover(1, 3) }, { 2, 1, 1 })
end)

H.test("moves as text and back, for every length; a full board has 162 characters", function()
  local rnd = H.rng(4)
  local fields = {}
  for i = 1, 121 do fields[i] = i end
  for i = 121, 2, -1 do local j = math.floor(rnd() * i) + 1 fields[i], fields[j] = fields[j], fields[i] end
  local moves = {}
  H.eq({ Five.Pack({}), Five.Unpack("-") }, { "-", {} })
  for i = 1, 121 do
    moves[i] = fields[i]
    H.eq(Five.Unpack(Five.Pack(moves)), moves)
  end
  H.eq(#Five.Pack(moves), 162)
  H.ok(not Five.Pack(moves):find("[^%w_%.]"))
end)

H.test("what is no such text is refused, and moves that are none are too", function()
  for _, text in ipairs({ "", "a", "--", "abc|", "zzzz", "0", "00 0", "\255\255", "01-", ("0"):rep(5) }) do
    local moves = Five.Unpack(text)
    H.ok(moves == nil or Five.Replay("free", 2, moves) == nil, text)
  end
  H.eq(Five.Replay("free", 2, { 5, 5 }), nil)
  H.eq(Five.Replay("tictactoe", 2, { 10 }), nil)
  H.eq(Five.Replay("five", 2, { 1 }), nil)
end)

-- Options before the game (Setup.lua): how many win, and how large the board is.

H.test("the usual options are what the game did before: nine by eight, five in a row", function()
  H.eq(ns.Setup.Next("five"), "five")
  local kind = Five.Kind("five")
  H.eq({ kind.w, kind.h, kind.need, kind.drop }, { 9, 8, 5, true })
  H.eq(kind, Five.KINDS.five)
end)

H.test("four in a row has its own boards, the usual one the Connect Four everybody knows", function()
  for _, case in ipairs({ { "five;n4;b1", 6, 5, 4 }, { "five;n4", 7, 6, 4 }, { "five;n4;b3", 9, 8, 4 },
    { "five;b1", 8, 7, 5 }, { "five;b3", 11, 10, 5 } }) do
    local kind = Five.Kind(case[1])
    H.eq({ case[1], kind.w, kind.h, kind.need, kind.drop }, { case[1], case[2], case[3], case[4], true })
  end
end)

H.test("the kind of a game text this version cannot have is nil", function()
  for _, text in ipairs({ "five;n6", "five;b4", "five;n4;b4", "fives", "", "five;n4;b2", 7, nil }) do
    H.eq(Five.Kind(text), nil, tostring(text))
  end
end)

H.test("no board of any choice has more fields than a move may be (Five.Pack: below 128)", function()
  H.ok(Five.MostFields() <= 127, "most fields " .. Five.MostFields())
  for need, sizes in pairs(Five.BOARDS) do
    for board = 1, #sizes do
      local w, h = Five.Size(need, board)
      H.ok(w * h <= 127 and w >= need and h >= need, need .. " in a row on " .. w .. " x " .. h)
    end
  end
end)

H.test("four in a row wins with four, and five in a row does not win with four", function()
  local st = Five.New("five;n4", 1)
  for i = 1, 4 do
    H.ok(Five.Play(st, Five.Landing(st, i)))
    if i < 4 then H.ok(Five.Play(st, Five.Landing(st, i))) end
  end
  H.eq({ st.winner, #st.line }, { 1, 4 })
  st = Five.New("five", 1)
  for i = 1, 4 do
    H.ok(Five.Play(st, Five.Landing(st, i)))
    if i < 4 then H.ok(Five.Play(st, Five.Landing(st, i))) end
  end
  H.eq(st.winner, nil)
end)

H.test("a smaller board is really smaller: the column beside the last one takes nothing", function()
  local st = Five.New("five;n4;b1", 2)
  H.eq(#st.cells, 30)
  H.eq(Five.Landing(st, 6), 30)
  H.eq(Five.Landing(st, 31), nil)
end)

H.test("what the options are called, and what they say", function()
  H.eq(ns.Setup.Words("five"), nil)
  H.eq(ns.Setup.Words("five;n4"), "4 in a row")
  H.eq(ns.Setup.Words("five;n4;b3"), "4 in a row, on a board of 9 x 8")
  H.eq(ns.Setup.Words("five;b1"), "on a board of 8 x 7")
  H.eq(ns.Games.Get("five").name, "Five in a Row")
  H.eq(ns.Games.Get("five;n4;b1").name, "Four in a Row")
  H.eq(ns.Games.Get("five;n4;b1").RULES[1], "6 columns, 5 high. Click a column: your stone falls to the lowest free place.")
end)
