local H = require("harness")
local ns = H.loadCore()
for _, f in ipairs({ "Deals", "Race" }) do
  if not ns[f] then assert(loadfile("Core/" .. f .. ".lua"))("OmnyForever_Arcade", ns) end
end
local Setup, Games, Protocol = ns.Setup, ns.Games, ns.Protocol

print("Setup (options before a game)")

H.test("the usual game travels as its plain key, so older clients still take it", function()
  for _, key in ipairs(Games.ORDER) do
    H.eq(Setup.Text(key, Setup.Usual(key)), key)
    H.eq({ Setup.Read(key) }, { key, Setup.Usual(key) })
    H.eq(Setup.Words(key), nil)
  end
end)

H.test("other options are read back as they were set", function()
  H.eq(Setup.Text("hockey", { goals = 5, time = 25, rounds = 16 }), "hockey;g5;t25")
  H.eq({ Setup.Read("hockey;g5;t25") }, { "hockey", { goals = 5, time = 25, rounds = 16 } })
  H.eq(Setup.Words("hockey;g5;t25"), "first to 5 goals, 25 s per turn")
  H.eq({ Setup.Text("gauntlet", Setup.Usual("gauntlet")), Setup.Read("gauntlet") }, { "gauntlet", "gauntlet", { speed = 2, time = 60 } })
  H.eq({ Setup.Read("gauntlet;w4;t90") }, { "gauntlet", { speed = 4, time = 90 } })
  for key, options in pairs(Setup.OPTIONS) do
    local letters, set = {}, {}
    for _, o in ipairs(options) do
      H.ok(not letters[o.key], key .. " uses a letter twice")
      letters[o.key] = true
      for _, v in ipairs(o.values) do H.ok(#o.label(v) > 0 and #o.words(v) > 0) end
      set[o.field] = o.values[1] ~= o.usual and o.values[1] or o.values[#o.values]
    end
    H.eq({ Setup.Read(Setup.Text(key, set)) }, { key, set })
    H.ok(#Protocol.Encode("CHAL", "12345678", Setup.Text(key, set)) < 60)
  end
end)

H.test("what nobody can have chosen is no game", function()
  for _, bad in ipairs({ "hockey;g4", "hockey;x3", "hockey;t25;g5", "hockey;g3", "hockey;", "hockey;g5;g5", "hockey;;g5", "chess", "", "Hockey", "hockey;g05", "hockey g5" }) do
    H.eq(Setup.Read(bad), nil)
    H.eq(Games.Get(bad), nil)
  end
  H.eq(Games.Get(nil), nil)
end)

H.test("the last choice is kept per game; broken data falls back to the usual", function()
  OmnyArcadeDB = { setups = { shove = { wins = 9, time = "x" }, boom = 3 } }
  H.eq(Setup.Next("shove"), "shove")
  H.eq(Setup.Next("boom"), "boom")
  Setup.Choose("shove", "wins", 3)
  Setup.Choose("shove", "wins", 7)
  Setup.Choose("shove", "nothing", 1)
  H.eq(Setup.Next("shove"), "shove;w3")
  H.eq(Setup.Next("hockey"), "hockey")
  OmnyArcadeDB = nil
  H.eq(Setup.Next("shove"), "shove")
end)

H.test("Crazy Murlocs: draw cards that stacked before 0.9 still do", function()
  OmnyArcadeDB = { setups = { murlocs = { stack = 1, hand = 5 } } }
  H.eq(Setup.Next("murlocs"), "murlocs;h5;x2")
  Setup.Choose("murlocs", "last", 1)
  H.eq({ Setup.Read(Setup.Next("murlocs")) }, { "murlocs", { points = 0, hand = 5, stack = 3, jump = 2, draws = 0, swap = 0, last = 1 } })
  -- Every mixture of house rules is one number, and no other number is any.
  for n = 1, 215 do
    local key, set = Setup.Read("murlocs;x" .. n)
    H.eq(Setup.Text(key, set), "murlocs;x" .. n)
  end
  H.eq({ Setup.Read("murlocs;x0"), Setup.Read("murlocs;x216"), Setup.Read("murlocs;x999"), Setup.Read("murlocs;s1"), Setup.Read("murlocs;x3;h5"), Setup.Read("shove;x1") }, {})
  OmnyArcadeDB = nil
end)

H.test("a game with options is the same game with other numbers", function()
  local plain, quick = Games.Get("hockey"), Games.Get("hockey;g1;r10;t25")
  H.eq({ quick.key, quick.name, quick.PICK_TIME, plain.PICK_TIME }, { "hockey", plain.name, 25, 45 })
  H.ok(quick == Games.Get("hockey;g1;r10;t25") and quick.board and quick.NewBot == plain.NewBot)
  H.eq(plain.RULES[5], "Three goals win. After 16 turns the lead wins; if it is a tie, the next goal decides.")
  H.eq(quick.RULES[5], "One goal wins. After 10 turns the lead wins; if it is a tie, the next goal decides.")
  H.eq(Games.Get("shove").RULES[2], "Off the edge is out. The last team standing wins the arena; two arenas win the match.")
  H.eq(Games.Get("race").RULES[3], "After 10 minutes more cards home win, then fewer cards face down.")
  local st = quick.Start("1", "2")
  st.c, st.p[1] = { 560, 235 }, { 500, 235 }
  st.p[4], st.p[5], st.p[6] = { 450, 100 }, { 350, 100 }, { 350, 380 }
  st = quick.Resolve(st, { "1:300,0", "-" })
  H.eq({ st.score, st.winner }, { { 1, 0 }, 1 })
end)

H.test("Shove Off, Boomtown Brawl and Class Duel start and end by their options", function()
  local shove = Games.Get("shove;w1")
  local st = shove.Start("1", "2")
  for i = 4, 6 do st.pieces[i].alive = st.pieces[i].team == 1 end
  for _, p in ipairs(st.pieces) do p.alive = p.team == 1 end
  H.eq(shove.Resolve(st, { shove.Auto(st, 1), shove.Auto(st, 2) }).winner, 1)
  H.eq(Games.Get("shove").Resolve(st, { shove.Auto(st, 1), shove.Auto(st, 2) }).winner, 1) -- the options are the state's
  local boom = Games.Get("boom;h150;r8")
  st = boom.Start("1", "2")
  H.eq({ st.guns[1].hp, st.guns[2].hp, st.rounds }, { 150, 150, 8 })
  st.round, st.guns[2].hp = 8, 140
  st = boom.Resolve(st, { "-", "-" })
  H.eq(st.winner, 1)
  local cards = Games.Get("cards;h25")
  st = cards.Start("PALADIN", "MAGE")
  H.eq({ st.players[1].hp, ns.Rules.MaxHp(st), ns.Rules.MaxHp(Games.Get("cards").Start("PALADIN", "MAGE")) }, { 25, 25, 20 })
  st = cards.Resolve(st, { "wisdom", "evocation" })
  H.eq(st.players[1].hp, 25)
end)

H.test("Tic-Tac-Toe over several boards: the other one begins, drawn boards count for nobody", function()
  local game = Games.Get("tictactoe;w2")
  local st, boards = game.Start("1", "2"), 0
  local function play(cells) -- the fields in order, by whoever's turn it is
    for _, c in ipairs(cells) do
      local picks = {}
      picks[st.turn], picks[3 - st.turn] = tostring(c), "-"
      H.eq({ game.CanPlay(st, 1, picks[1]), game.CanPlay(st, 2, picks[2]) }, { true, true })
      local round, last = st.round, nil
      st, last = game.Resolve(st, picks)
      H.eq(st.round, round + 1)
      if last.line then boards = boards + 1 end
    end
  end
  local first = st.first
  play({ 1, 4, 2, 5, 3 })
  H.eq({ st.winner == nil, st.wins[first], st.first, st.turn, st.board, table.concat(st.cells) }, { true, 1, 3 - first, 3 - first, 2, "000000000" })
  play({ 1, 2, 3, 5, 4, 6, 8, 7, 9 }) -- full
  H.eq({ st.winner == nil, st.wins[first], st.first, st.board }, { true, 1, first, 3 })
  play({ 1, 4, 2, 5, 3 })
  H.eq({ st.winner, st.wins[first], boards }, { first, 2, 2 })
  H.eq(#game.Serialize(st) > 0, true)
end)

H.test("only drawn boards: it ends all the same", function()
  local game = Games.Get("tictactoe;w3")
  local st = game.Start("1", "2")
  local n = 0
  while not st.winner do
    for _, c in ipairs({ 1, 2, 3, 5, 4, 6, 8, 7, 9 }) do
      local picks = {}
      picks[st.turn], picks[3 - st.turn] = tostring(c), "-"
      st = game.Resolve(st, picks)
    end
    n = n + 1
    H.ok(n <= 7)
  end
  H.eq({ st.winner, n }, { "draw", 7 })
end)

H.test("Moving cards: every Solitaire for itself, never Racing Demon or Crazy Murlocs", function()
  OmnyArcadeDB = {}
  Setup.Choose("spider", "move", 1)
  for _, key in ipairs({ "klondike", "spider", "daily", "race", "group" }) do H.eq(Setup.Chosen(key).move, key == "spider" and 1 or 0) end
  for key in pairs(Setup.OPTIONS) do
    if not ({ klondike = 1, spider = 1, daily = 1, race = 1, group = 1 })[key] then H.eq(Setup.Usual(key).move, nil) end
  end
  H.eq({ Setup.Text("race", { move = 1 }), Setup.Words("group;m1") }, { "race;m1", "cards moved by dragging only" })
  OmnyArcadeDB = nil
end)

H.test("a race drawing three cards can be replayed", function()
  local Race, Solitaire = ns.Race, ns.Solitaire
  local clock = 0
  local game, sent = Games.Get("race;d3;l300;a1"), {}
  local state = game.Start("12", "34")
  local run = game.NewRun({ seed = state.seed, seat = 1, now = function() return clock end, send = function(...) sent[#sent + 1] = { ... } end,
    changed = function() end, theyEnded = function() end, finish = function() end, callOff = function(why) error(why) end })
  H.eq({ run.draw, run.limit, run.safe }, { 3, 300, true })
  clock = 5
  local st = Solitaire.Deal(state.seed, 3)
  for i = 1, 120 do
    local h = Solitaire.Hint(st)
    if not h then break end
    if h.from then H.ok(Solitaire.Move(st, h.from, h.n, h.to)) else H.ok(Solitaire.Draw(st)) end
    H.eq({ run:Board(st) }, { true })
  end
  local again = Race.Replay(state.seed, Race.Pack(run:_steps()), 3)
  again.moves, again.hearth = st.moves, st.hearth
  H.eq(Solitaire.Save(again), Solitaire.Save(st))
end)
