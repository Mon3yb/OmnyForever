local H = require("harness")
local ns = H.loadAll()
local Side, Five, Line, Protocol = ns.Side, ns.Five, ns.Line, ns.Protocol

print("Side games (two clients, each with a real Line, over a server that loses things)")

-- Most of what is tested here is not about the board: a large one where stones stay where they are put is easier to
-- write down, a falling one stands beside it. The real board is five_spec.lua's.
Five.KINDS["five"] = { w = 11, h = 11, need = 5 }
Five.KINDS["five;d1"] = { w = 9, h = 8, need = 5, drop = true }

local ANN, BOB = "Ann Reed", "Bob Stone"
local RUNS = tonumber(os.getenv("ARCADE_RUNS")) or 6

local function deep(t)
  if type(t) ~= "table" then return t end
  local out = {}
  for k, v in pairs(t) do out[k] = deep(v) end
  return out
end

-- o: loss (a share), seed, silent (a whisper to somebody offline is not refused, just gone).
-- w.on(name, db) logs a character in, w.off(name) out; w.c[name] = { side, db, line, results, told, lock, fight }.
local function world(o)
  o = o or {}
  local w = { t = 1000, server = 1766600000, mail = {}, c = {}, dbs = {}, sent = 0, to = {}, rnd = H.rng(o.seed or 1), loss = o.loss or 0 }
  function w.on(name, db)
    db = db or w.dbs[name] or {}
    w.dbs[name] = db
    local c = { db = db, results = (w.c[name] or {}).results or {}, told = {}, name = name }
    c.line = Line.New({ now = function() return w.t end, locked = function() return c.lock == true end,
      post = function(text, _, target)
        if c.lock then return 11 end
        w.sent, w.to[target] = w.sent + 1, (w.to[target] or 0) + 1
        assert(#text <= 255, "too long: " .. #text)
        local there = w.c[target]
        if (not there or there.off) and not o.silent then return 12 end
        if w.rnd() >= w.loss then w.mail[#w.mail + 1] = { at = w.t + 0.1 + w.rnd() * 0.3, to = target, from = name, text = text } end
        return 0
      end,
      state = function(who, s) if c.side and (s == "here" or s == "maybe") then c.side:Nudge(who) end end })
    c.side = Side.New({ me = name, db = db, now = function() return w.t end, time = function() return w.server + w.t end, random = w.rnd,
      cast = function(to, key, make) c.line:Cast({ to }, key, make) end, forget = function(to, key) c.line:Forget({ to }, key) end,
      hold = function() return c.lock == true end, may = function(who) return c.may and c.may(who) end,
      notify = function(kind) c.told[#c.told + 1] = kind end, result = function(r) c.results[#c.results + 1] = r end })
    w.c[name] = c
    return c
  end
  function w.off(name) w.c[name].off = true end
  function w.run(seconds, each)
    local stop = w.t + seconds
    while w.t < stop - 1e-6 do
      w.t = w.t + 0.1
      local due, rest = {}, {}
      for _, m in ipairs(w.mail) do table.insert(m.at <= w.t and due or rest, m) end
      w.mail = rest
      table.sort(due, function(a, b) return a.at < b.at end)
      for _, m in ipairs(due) do
        local c = w.c[m.to]
        if c and not c.off and not c.deaf then
          local msg = Protocol.Decode(m.text)
          c.line:Heard(m.from)
          if msg.type == "SG" then c.side:Receive(m.from, msg.fields) end
        end
      end
      if each then each() end
      for _, c in pairs(w.c) do
        if not c.off then
          c.side:Tick()
          c.line:Tick()
        end
      end
    end
  end
  return w
end

local function game(c, n) return c.side.games[n or 1] end

-- Ann invites Bob and he accepts: his turn.
local function started(o, text)
  local w = world(o)
  local a, b = w.on(ANN), w.on(BOB)
  assert(a.side:Invite(BOB, text or "five", "MAGE"))
  w.run(1)
  if game(b) then b.side:Accept(game(b).id) end
  w.run(1)
  return w, a, b
end

-- A move that goes out at once.
local function move(c, field, n)
  local id = game(c, n).id
  assert(c.side:Click(id, field), "no move")
  assert(not game(c, n).draft, "not sent")
end

local function state(c, n)
  local g = game(c, n)
  return g and { g.phase, g.moves, g.s, g.resigned or 0 }
end
local function agree(w, why)
  H.eq(state(w.c[ANN]), state(w.c[BOB]), why)
end

-- Both play at random until each has seen so many results.
local function anywhere(w, c)
  for _, g in ipairs(c.side.games) do
    if c.side:MyMove(g) and not g.draft then
      local st, free = c.side:Board(g), {}
      for i = 1, #st.cells do if Five.Landing(st, i) == i then free[#free + 1] = i end end
      c.side:Click(g.id, free[math.floor(w.rnd() * #free) + 1])
    end
  end
end

H.test("invited, accepted, the invited one begins; each has one game of the same id", function()
  local w = world()
  local a, b = w.on(ANN), w.on(BOB)
  local g = a.side:Invite(BOB, "five", "MAGE")
  H.eq({ g.phase, a.side:State(g) }, { "i", "checking" })
  w.run(1)
  H.eq({ a.side:State(g), b.told, game(b).phase, game(b).who, b.side:Waits(game(b)), a.side:Waits(g) }, { nil, { "invited" }, "i", ANN, true, false })
  H.ok(b.side:Accept(g.id))
  w.run(1)
  H.eq({ g.phase, a.told[#a.told], b.side:MyMove(game(b)), a.side:MyMove(g) }, { "p", "answered", true, false })
  agree(w)
  H.eq(#w.mail, 0)
  local before = w.sent
  w.run(600)
  H.eq(w.sent, before, "nothing more is said while nobody moves")
end)

H.test("one click is a move, and it is sent at once", function()
  local w, a, b = started()
  local id = game(b).id
  H.ok(b.side:Click(id, 60))
  H.eq({ game(b).draft, game(b).moves }, { nil, { 60 } })
  w.run(0.6)
  H.eq({ game(a).moves, a.told[#a.told], a.side:MyMove(game(a)) }, { { 60 }, "moved", true })
  H.ok(not b.side:Click(id, 1), "not his turn")
  H.ok(not a.side:Click(id, 60), "taken")
  move(a, 59)
  w.run(1)
  H.eq(game(b).moves, { 60, 59 })
  agree(w)
end)

H.test("while messages are locked a move waits and can still go elsewhere; then it is sent", function()
  local w, a, b = started()
  b.lock = true
  H.ok(b.side:Click(game(b).id, 61))
  w.run(20)
  H.eq({ game(b).draft, #game(b).moves }, { 61, 0 })
  H.ok(b.side:Click(game(b).id, 62))
  b.lock = nil
  w.run(2)
  H.eq({ game(b).draft, game(a).moves }, { nil, { 62 } })
  agree(w)
end)

H.test("five in a row: both have the result once, Play again swaps who begins and keeps the series", function()
  local w, a, b = started()
  for i = 1, 5 do
    move(b, 11 * i + 1)
    w.run(1)
    if i < 5 then move(a, 11 * i + 5) w.run(1) end
  end
  H.eq({ a.side:Result(game(a)), b.side:Result(game(b)) }, { "loss", "win" })
  H.eq(b.results, { { game = "five", text = "five", opponent = ANN, result = "win", rounds = 9, detail = { stones = 5 }, id = b.results[1].id } })
  H.eq(b.results[1].id, a.results[1].id, "the same board on both sides")
  H.eq({ #a.results, a.results[1].result, a.results[1].detail.stones }, { 1, "loss", nil })
  H.eq({ b.side:Series(game(b)) }, { 1, 0, 0 })
  H.ok(a.side:Again(game(a).id))
  w.run(1)
  agree(w)
  H.eq({ a.side:MyMove(game(a)), { b.side:Series(game(b)) }, { a.side:Series(game(a)) }, #game(b).moves }, { true, { 1, 0, 0 }, { 0, 1, 0 }, 0 })
  move(a, 1)
  w.run(1)
  H.eq({ #game(b).moves, #a.results, #b.results }, { 1, 1, 1 })
end)

H.test("both click Play again at once", function()
  local w, a, b = started()
  move(b, 61)
  w.run(1)
  H.ok(a.side:Resign(game(a).id))
  w.run(1)
  H.ok(a.side:Again(game(a).id))
  H.ok(b.side:Again(game(b).id))
  w.run(3)
  agree(w)
  H.eq({ game(a).s, #a.results, #b.results }, { { 0, 1, 0 }, 1, 1 })
end)

H.test("Tic-Tac-Toe goes on by itself, the other one begins", function()
  local w, a, b = started(nil, "tictactoe")
  for _, x in ipairs({ { b, 1 }, { a, 4 }, { b, 2 }, { a, 5 }, { b, 3 } }) do
    move(x[1], x[2])
    w.run(0.9)
  end
  H.eq({ a.side:Result(game(a)), #game(a).moves, a.results[1].rounds, b.results[1].detail.turns }, { "loss", 5, 5, 5 })
  w.run(3.5)
  H.eq({ #game(a).moves, #game(b).moves, game(a).s, a.side:MyMove(game(a)), b.side:MyMove(game(b)) }, { 0, 0, { 0, 1, 0 }, true, false })
  agree(w)
end)

H.test("a board that ends with the second player's mark: that one begins the next, only after a confirmation", function()
  local w, a, b = started(nil, "tictactoe")
  for _, x in ipairs({ { b, 1 }, { a, 4 }, { b, 2 }, { a, 5 }, { b, 9 } }) do
    move(x[1], x[2])
    w.run(0.6)
  end
  b.off = true
  move(a, 6)
  w.run(20)
  H.eq({ #game(a).moves, #a.results, a.side:CanGoOn(game(a)) }, { 6, 0, false }, "Bob does not know the end yet")
  b.off = nil
  a.side:Nudge(BOB)
  a.line:Seen(BOB)
  w.run(5)
  agree(w)
  H.eq({ #game(a).moves, #a.results, #b.results, a.side:MyMove(game(a)) }, { 0, 1, 1, true })
end)

H.test("resigning: a loss, however the move of the other crosses it, and from both at once", function()
  local w, a, b = started()
  H.ok(not b.side:CanResign(game(b)), "nothing played yet: there is nothing to give up")
  move(b, 61)
  w.run(1)
  move(a, 62)
  w.run(1)
  move(b, 50) -- crosses
  H.ok(a.side:Resign(game(a).id))
  w.run(3)
  agree(w)
  H.eq({ #game(a).moves, a.side:Result(game(a)), b.side:Result(game(b)), #a.results, #b.results, a.results[1].gaveUp }, { 3, "loss", "win", 1, 1, true })
  b.side:Again(game(b).id)
  w.run(1)
  move(a, 1)
  w.run(1)
  a.side:Resign(game(a).id)
  b.side:Resign(game(b).id)
  w.run(8)
  agree(w)
  H.eq({ #a.results, a.results[2].result, #b.results, b.results[2].result }, { 2, "loss", 2, "win" }, "who has invited gave up")
end)

H.test("whole games with loss: the same boards on both sides, every result once", function()
  for seed = 1, RUNS do
    for _, text in ipairs({ "tictactoe", "five;d1" }) do
      local w, a, b = started({ loss = 0.2, seed = seed }, text)
      w.run(text == "tictactoe" and 600 or 1500, function()
        for _, c in ipairs({ a, b }) do
          if game(c) and c.side:Waits(game(c)) then c.side:Accept(game(c).id) end
          if w.t % 7 < 0.1 then anywhere(w, c) end
          if game(c) and text ~= "tictactoe" and c == a then c.side:Again(game(c).id) end
        end
        if w.t % 100 < 0.1 then a.side:Resync() b.side:Resync() end
      end)
      w.loss = 0
      a.side:Resync()
      b.side:Resync()
      w.run(10)
      agree(w, text .. " " .. seed)
      H.ok(#a.results > (text == "tictactoe" and 2 or 0), text .. " " .. seed .. ": " .. #a.results)
      H.eq(#a.results, #b.results, text .. " " .. seed)
      for i, r in ipairs(a.results) do
        H.eq(b.results[i].result, ({ win = "loss", loss = "win", draw = "draw" })[r.result])
        H.eq(b.results[i].rounds, r.rounds)
      end
    end
  end
end)

H.test("a message lost: said again after 5, 30 and 120 s, then only when they are heard", function()
  local w, a, b = started()
  w.run(5)
  w.loss = 1
  local before, at = w.sent, {}
  move(b, 61)
  w.run(400, function() if w.sent > before then at[#at + 1] = math.floor(w.t - 1007 + 0.5) before = w.sent end end)
  H.eq(at, { 0, 5, 35, 155 })
  H.eq(b.side:State(game(b)), "waiting")
  w.loss = 0
  a.line:Send(BOB, Protocol.Encode("PONG", "ready"))
  w.run(3)
  agree(w)
  H.eq(b.side:State(game(b)), nil)
end)

H.test("a lock in the middle: moves wait, whatever was missed is asked for afterwards", function()
  local w, a, b = started()
  a.lock, a.deaf = true, true -- a boss fight that lets nothing in either
  move(b, 61)
  w.run(300)
  H.eq(#game(a).moves, 0)
  a.lock, a.deaf = nil, nil
  a.side:Resync()
  w.run(3)
  agree(w)
  H.eq(#game(a).moves, 1)
  a.lock = true
  a.side:Click(game(a).id, 62)
  w.run(60)
  H.eq({ game(a).draft, #game(b).moves }, { 62, 1 }, "the move waits")
  a.lock = nil
  w.run(3)
  agree(w)
end)

H.test("a reload or a longer absence at every point of a game: nobody loses anything", function()
  for _, text in ipairs({ "five", "tictactoe" }) do
    for point = 1, 14 do
      for _, away in ipairs({ 0.2, 90 }) do
        local w = world({ seed = point })
        w.on(ANN)
        w.on(BOB)
        w.c[ANN].side:Invite(BOB, text)
        local step, who = 0, point % 2 == 0 and ANN or BOB
        w.run(120, function()
          if w.t % 1 < 0.1 then
            step = step + 1
            if step == point then w.off(who) w.back = w.t + away end
            for _, name in ipairs({ ANN, BOB }) do
              local c = w.c[name]
              if not c.off then
                if game(c) and c.side:Waits(game(c)) then c.side:Accept(game(c).id) end
                anywhere(w, c)
              end
            end
          end
          if w.back and w.t >= w.back then
            w.back = nil
            w.dbs[who] = deep(w.dbs[who]) -- as from the disk
            w.on(who)
          end
        end)
        w.run(200)
        local why = text .. ", point " .. point .. ", away " .. away
        agree(w, why)
        H.ok(#game(w.c[ANN]).moves + #w.c[ANN].results * 5 > (away > 60 and 0 or 5), why)
        H.eq(#w.c[ANN].results, #w.c[BOB].results, why)
      end
    end
  end
end)

H.test("a draft survives a reload and waits until the other side has said what it has", function()
  local w, a, b = started()
  b.lock = true
  b.side:Click(game(b).id, 61)
  w.off(BOB)
  a.off = true
  b = w.on(BOB, deep(b.db))
  H.eq({ game(b).draft, b.side:State(game(b)) }, { 61, "checking" })
  w.run(3)
  H.eq(b.side:State(game(b)), "checking")
  w.run(20)
  H.eq({ game(b).draft, #game(b).moves, b.side:State(game(b)) }, { 61, 0, "waiting" })
  a.off = nil
  b.line:Seen(ANN)
  w.run(3)
  H.eq(game(a).moves, { 61 })
end)

-- Plays so many moves, keeping what was saved after each.
local function history(text, n)
  local w, a, b = started(nil, text)
  local saved = { [ANN] = { [0] = deep(a.db) }, [BOB] = { [0] = deep(b.db) } }
  local field = 0
  for i = 1, n do
    local c = b.side:MyMove(game(b)) and b or a
    repeat field = field + 7 if field > 121 then field = field - 120 end until Five.Landing(c.side:Board(game(c)), field) == field
    move(c, field)
    w.run(1)
    saved[ANN][i], saved[BOB][i] = deep(a.db), deep(b.db)
  end
  return w, a, b, saved
end

H.test("a client with older saved data takes the other one's copy, whoever of them it is", function()
  for back = 0, 8 do
    for _, who in ipairs({ ANN, BOB }) do
      local w, a, b, saved = history("five", 8)
      H.eq(#game(a).moves, 8)
      w.off(who)
      local c = w.on(who, saved[who][back])
      w.run(8)
      agree(w, who .. " with " .. back)
      H.eq(#game(c).moves, 8, who .. " with " .. back)
      local restored = false
      for _, kind in ipairs(c.told) do restored = restored or kind == "restored" end
      H.eq(restored, back < 8 and not (back == 7 and who == BOB), who .. " with " .. back) -- the last move was Ann's: news for him, not a loss
    end
  end
end)

H.test("both have older data, of different age", function()
  for one = 0, 6 do for two = 0, 6 do
    local w, _, _, saved = history("five", 6)
    w.off(ANN)
    w.off(BOB)
    w.on(ANN, saved[ANN][one])
    w.on(BOB, saved[BOB][two])
    w.run(10)
    agree(w, one .. " " .. two)
    H.eq(#game(w.c[ANN]).moves, math.max(one, two), one .. " " .. two)
  end end
end)

H.test("lists that part: who did not make that move is right, and a draft goes", function()
  local w, a, b, saved = history("five", 4) -- Bob, Ann, Bob, Ann
  a.off, b.off = true, true
  local ann = saved[ANN][4]
  local gb = saved[BOB][2].side[BOB].games[1] -- Bob has lost his second move and makes another one
  gb.moves[3], gb.moves[4], gb.draft = 121, nil, 120
  a, b = w.on(ANN, ann), w.on(BOB, saved[BOB][2])
  w.run(8)
  agree(w)
  H.eq({ game(b).moves, game(b).draft, a.told[1] == "restored" }, { game(a).moves, nil, false })
  H.ok(game(b).moves[3] ~= 121)
end)

H.test("a lost board: the series of who still has it counts, the results stay as they are", function()
  local w, a, b = started(nil, "tictactoe")
  local old = deep(b.db)
  for _ = 1, 3 do
    for _, x in ipairs({ 1, 4, 2, 5, 3 }) do
      move(a.side:MyMove(game(a)) and a or b, x)
      w.run(0.6)
    end
    w.run(4)
  end
  H.eq({ game(a).s, #a.results, #b.results }, { { 1, 2, 0 }, 3, 3 })
  w.off(BOB)
  b = w.on(BOB, old)
  w.run(6)
  agree(w)
  H.eq({ game(b).s, #b.results }, { { 1, 2, 0 }, 3 }, "boards he has not seen are not counted anew")
  move(a, 1)
  w.run(1)
  H.eq(#game(b).moves, 1)
end)

H.test("saved data gone: the game is offered, not opened; Resume goes on, Drop ends it for both", function()
  for _, resume in ipairs({ true, false }) do
    local w, a, b = history("five", 5)
    w.off(BOB)
    b = w.on(BOB, {})
    w.run(2)
    H.eq(#b.side.games, 0)
    a.side:Resync()
    w.run(2)
    H.eq({ game(b).phase, b.side:Waits(game(b)), #game(b).moves, b.told[1] }, { "o", true, 5, "invited" })
    H.ok(not b.side:MyMove(game(b)))
    if resume then
      H.ok(b.side:Accept(game(b).id))
      w.run(2)
      agree(w)
      move(a, 121)
      w.run(1)
      H.eq(#game(b).moves, 6)
    else
      b.side:Close(game(b).id)
      w.run(2)
      H.eq({ #b.side.games, game(a).phase, a.told[#a.told], #a.results }, { 0, "c", "closed", 0 })
      a.side:Resync()
      w.run(5)
      H.eq(#b.side.games, 0, "a dropped game does not come back")
    end
  end
end)

H.test("a finished board that is only offered is not counted; the next one is", function()
  local w, a, b = started()
  move(b, 1)
  w.run(1)
  a.side:Resign(game(a).id)
  w.run(1)
  H.eq(#b.results, 1)
  w.off(BOB)
  b = w.on(BOB, {})
  a.side:Resync()
  w.run(2)
  b.side:Accept(game(b).id)
  w.run(2)
  agree(w)
  H.eq(#b.results, 1)
  b.side:Again(game(b).id)
  w.run(1)
  move(a, 5)
  w.run(1)
  b.side:Resign(game(b).id)
  w.run(1)
  H.eq({ #b.results, #a.results }, { 2, 2 })
end)

H.test("both invite each other at once: one game, the smaller id", function()
  for seed = 1, 8 do
    local w = world({ seed = seed })
    local a, b = w.on(ANN), w.on(BOB)
    a.side:Invite(BOB, "five")
    b.side:Invite(ANN, "five;d1")
    local small = game(a).id < game(b).id and game(a) or game(b)
    local id, text = small.id, small.game
    w.run(4)
    agree(w, seed)
    H.eq({ #a.side.games, #b.side.games, game(a).id, game(b).id, game(a).game, game(a).phase }, { 1, 1, id, id, text, "p" }, seed)
    H.ok(a.side:MyMove(game(a)) ~= b.side:MyMove(game(b)))
  end
end)

H.test("declined, withdrawn, closed: gone on both sides, also when the word is lost at first", function()
  local w = world()
  local a, b = w.on(ANN), w.on(BOB)
  local id = a.side:Invite(BOB, "five").id
  w.run(1)
  H.ok(b.side:Close(id))
  w.run(1)
  H.eq({ #b.side.games, game(a).phase, a.told[#a.told] }, { 0, "d", "refused" })
  id = a.side:Invite(BOB, "tictactoe").id
  w.run(1)
  a.side:Close(id)
  w.run(1)
  H.eq({ #b.side.games, #a.side.games }, { 0, 1 }, "withdrawn")
  w.t = w.t + 61
  w.run(1)
  H.ok(a.side:Invite(BOB, "five"), "the declined one makes room")
  w.run(1)
  b.side:Accept(game(b).id)
  w.run(1)
  b.off = true
  a.side:Close(game(a).id)
  w.run(30)
  H.eq({ #a.side.games, game(b).phase }, { 0, "p" })
  b = w.on(BOB)
  w.run(4)
  H.eq({ game(b).phase, #b.results }, { "c", 0 }, "he hears of it when he asks")
  b.off = true
  b = w.on(BOB)
  H.eq(#b.side.games, 0, "after a login it is not shown any more")
end)

H.test("a won board whose end nobody confirmed still counts when the game goes", function()
  local w, a, b = started()
  for i = 1, 4 do
    move(b, i)
    w.run(1)
    move(a, 11 * i + 1)
    w.run(1)
  end
  a.off = true
  move(b, 5)
  w.run(3)
  H.eq(#b.results, 0)
  b.side:Close(game(b).id)
  H.eq({ #b.results, b.results[1].result }, { 1, "win" })
end)

H.test("seven days without a move: gone, counted for nobody, and the other side hears it", function()
  local w, a, b = started()
  move(b, 61)
  w.run(1)
  b.off = true
  w.server = w.server + 7 * 86400
  w.run(70)
  H.eq({ #a.side.games, #a.results }, { 0, 0 })
  local db = deep(b.db)
  db.side[BOB].games[1].at = w.server + w.t - 86400 -- his clock is another one
  b = w.on(BOB, db)
  w.run(5)
  H.eq({ game(b).phase, #b.results }, { "c", 0 })
end)

H.test("strangers: no more than one invitation a minute and game, five in all; ignored ones are not answered", function()
  local w = world()
  local b = w.on(BOB)
  local function sg(from, id, phase, x, text) b.side:Receive(from, { id, text or "five", phase or "i", "0", "-", "1", x or "1.0.0.0" }) end
  for i = 1, 20 do sg("Spammer", "a" .. i) end
  H.eq(#b.side.games, 1)
  for i = 1, 20 do sg("Spam " .. string.char(64 + i), "b" .. i) end
  H.eq(#b.side.games, Side.WAITING)
  w.run(120)
  for i = 1, 200 do sg("Who " .. i, "c" .. i, "c", "-") sg("Who " .. i, "v" .. i, "i", "1.0.0.0", "chess") end
  w.run(5)
  local answered = 0
  for i = 1, 200 do answered = answered + (w.to["Who " .. i] or 0) end
  H.eq(answered, 1, "answers to strangers are few")
  for _, g in ipairs(deep(b.side.games)) do b.side:Close(g.id) end
  b.may = function() return "ignored" end
  w.run(130)
  sg("Pest", "zz")
  w.run(20)
  H.eq({ #b.side.games, w.to.Pest }, { 0, nil })
end)

H.test("a tombstone or a game answers only the one it was with", function()
  local w, a, b = started()
  local id = game(b).id
  local before = deep(state(b))
  b.side:Receive("Eve Moss", { id, "five", "c", "0", "-", "1", "-" })
  b.side:Receive("Eve Moss", { id, "five", "p", "1", Five.Pack({ 3 }), "1", "1.0.0.0" })
  H.eq({ state(b), #b.side.games }, { before, 1 })
  a.side:Close(id)
  w.run(1)
  b.side:Close(id)
  w.on("Eve Moss")
  local sent = w.sent
  b.side:Receive("Eve Moss", { id, "five", "p", "0", "-", "1", "1.0.0.0" })
  w.run(3)
  H.eq({ w.sent, #b.side.games }, { sent, 0 })
end)

H.test("malformed messages change nothing", function()
  local w, _, b = started()
  move(b, 61)
  w.run(1)
  local id, before = game(b).id, deep(state(b))
  local good = { id, "five", "p", "2", Five.Pack({ 61, 62 }), "0", "1.0.0.0" }
  local bad = {
    { 1, "" }, { 1, "a b" }, { 1, ("x"):rep(13) }, { 2, "five;d2" }, { 2, "" }, { 2, "Five" }, { 2, "five;d1" }, { 3, "x" }, { 3, "" }, { 3, "r3" }, { 3, "r" },
    { 4, "3" }, { 4, "-1" }, { 4, "" }, { 4, "02" }, { 5, "" }, { 5, "!!" }, { 5, Five.Pack({ 61, 61 }) }, { 5, Five.Pack({ 61, 122 }) }, { 6, "2" }, { 6, "" },
    { 7, "-" }, { 7, "3.0.0.0" }, { 7, "1.0.0" }, { 7, "1.99999.0.0" }, { 7, "1.-1.0.0" }, { 7, "2.0.0.0" }, { 7, "1.9999.9999.9999" },
  }
  for i, change in ipairs(bad) do
    local f = deep(good)
    f[change[1]] = change[2]
    b.side:Receive(ANN, f)
    H.eq(state(b), before, "bad " .. i)
  end
  b.side:Receive(ANN, good)
  H.eq(#game(b).moves, 2)
end)

H.test("a game this version does not know is answered with v, and v ends an invitation of mine", function()
  local w, a, b = world(), nil, nil
  a, b = w.on(ANN), w.on(BOB)
  b.side:Receive(ANN, { "abc", "chess;x1", "i", "0", "-", "1", "1.0.0.0" })
  w.run(1)
  H.eq(#b.side.games, 0)
  local g = a.side:Invite(BOB, "five")
  a.side:Receive(BOB, { g.id, "five", "v", "0", "-", "0", "-" })
  H.eq({ g.phase, g.reason }, { "d", "version" })
end)

H.test("Do not disturb declines at once and says so", function()
  local w = world()
  local a, b = w.on(ANN), w.on(BOB)
  b.may = function() return "dnd" end
  a.side:Invite(BOB, "five")
  w.run(2)
  H.eq({ #b.side.games, game(a).phase, game(a).reason, b.told }, { 0, "d", "dnd", {} })
end)

H.test("four games at once, one for each game and player", function()
  local w = world()
  local a = w.on(ANN)
  H.ok(a.side:Invite("P One", "five"))
  local _, why, there = a.side:Invite("p one", "five;d1")
  H.eq({ why, there.who }, { "exists", "P One" })
  H.ok(a.side:Invite("P One", "tictactoe"))
  H.ok(a.side:Invite("P Two", "five"))
  H.ok(a.side:Invite("P Three", "five"))
  H.eq({ a.side:Invite("P Four", "five") }, { nil, "full" })
  a.side:Receive("P Five", { "xyz", "five", "i", "0", "-", "0", "1.0.0.0" })
  H.eq({ #a.side.games, a.side:Accept("xyz") }, { 5, false, "full" })
  game(a, 1).phase = "d"
  H.ok(a.side:Accept("xyz"))
  H.eq({ a.side:Active(), #a.side.games }, { 4, 4 })
end)

H.test("saved per character: another one of the account does not play it, only sees it", function()
  local w, a = started()
  local db = a.db
  w.off(ANN)
  local twink = w.on("Cid Reed", db)
  H.eq({ #twink.side.games, twink.side:Elsewhere() }, { 0, { { owner = ANN, who = BOB, class = "MAGE", game = "five" } } })
  H.eq({ twink.side:Invite(ANN, "five") }, { nil, "self" }, "one's own character is no opponent")
  move(w.c[BOB], 61)
  w.run(5)
  H.eq({ #twink.side.games, #db.side[ANN].games[1].moves }, { 0, 0 })
  H.ok(twink.side:Invite(BOB, "five"))
  w.run(1)
  H.eq(#w.c[BOB].side.games, 2, "Bob sees two games, with two players")
  w.off("Cid Reed")
  a = w.on(ANN, db)
  w.run(5)
  H.eq({ game(a).moves, #a.side:Elsewhere() }, { { 61 }, 1 })
end)

H.test("broken saved data: what cannot be played goes, the rest stays", function()
  local w, a = started()
  local db = deep(a.db)
  local games = db.side[ANN].games
  for _, change in ipairs({ { "moves", { 5, 5 } }, { "s", { 0, 0 } }, { "game", "chess" }, { "seat", 3 }, { "phase", "z" }, { "moves", "x" } }) do
    local g = deep(games[1])
    g.id = "x" .. #games
    g[change[1]] = change[2]
    games[#games + 1] = g
  end
  games[#games + 1] = 5
  games[1].at, games[1].counted, games[1].draft = "x", nil, "y"
  games[1].at = w.server + w.t + 9e6 -- a clock that went back
  a = w.on(ANN, db)
  H.eq({ #a.side.games, game(a).draft, game(a).at <= w.server + w.t }, { 1, nil, true })
  H.eq(#w.on(ANN, { side = 7 }).side.games, 0)
  H.eq(#w.on(ANN, { side = { [ANN] = { games = "x", gone = { 3, {} } } } }).side.games, 0)
end)

H.test("no message is longer than 255 bytes: full boards of 121, the longest series and ids; whispers carry no name", function()
  local w = world()
  local a = w.on(ANN)
  local long = ("\195\132"):rep(12) .. " " .. ("\195\150"):rep(12) .. "x" -- 50 bytes
  local g = a.side:Invite(long, "five;d1")
  local moves = {}
  -- A full board of eleven by eleven without a row: two and two in turns, shifted; longer than any that is played.
  g.id, g.game = "abcdefghijkl", "five;d1"
  a.side.run[g.id] = { ask = true }
  g.phase, g.s, g.resigned = "p", { 9999, 9999, 9999 }, 2
  for i = 1, 121 do moves[i] = i end
  g.moves = moves
  local text = a.side:Text(g.id)
  H.ok(#text <= 255, #text)
  H.eq(#Protocol.Decode(text).fields, 7)
  H.ok(not text:find(long, 1, true))
  print("       the longest: " .. #text .. " bytes")
  -- The first word of every message, before anything is known.
  H.ok(#Protocol.Encode("SG", g.id, "five;d1", "d", 0, "-", 1, "instance") < 60)
end)

H.test("few messages: two for each move", function()
  local w, a, b = started()
  w.run(10)
  local before = w.sent
  for i = 1, 10 do
    move(i % 2 == 1 and b or a, i * 11)
    w.run(5)
  end
  H.ok(w.sent - before <= 20, w.sent - before)
end)

H.test("which versions have them", function()
  H.eq({ Side.HasThem("0.6.0"), Side.HasThem("0.8.0"), Side.HasThem("0.10.1"), Side.HasThem("1.0"), Side.HasThem("0"), Side.HasThem(nil) == nil },
    { false, true, true, true, false, true })
end)

-- Zeppelin Hunt ---------------------------------------------------------------------------------------------
-- The game nobody can referee: each has a map the other must not see, and each answers the other's shots.

local Z = ns.Zeppelins

-- Ann invites Bob to Zeppelin Hunt, he accepts, both lock their maps in. Then it is Bob's turn (seat 2 begins).
local function hunting(o)
  local w, a, b = started(o, "zeppelins")
  a.side:Ready(game(a).id)
  b.side:Ready(game(b).id)
  w.run(2)
  return w, a, b
end

local function fleetOf(c) return Z.Fleet(game(c).salt) end
local function parts(c)
  local out = {}
  for _, ship in ipairs(fleetOf(c)) do for _, cell in ipairs(ship) do out[#out + 1] = cell end end
  return out
end
-- Fields of neither fleet, so a shot of anybody's misses.
local function sky(w)
  local out = {}
  for i = 1, 64 do
    if not Z.PartOf(fleetOf(w.c[ANN]), i) and not Z.PartOf(fleetOf(w.c[BOB]), i) then out[#out + 1] = i end
  end
  return out
end

-- One salvo of three shots at those fields.
local function salvo(c, fields)
  for i = 1, 3 do assert(c.side:Click(game(c).id, fields[i]), "shot " .. i) end
end

H.test("Zeppelin Hunt: nobody shoots before both maps are locked in", function()
  local w, a, b = started(nil, "zeppelins")
  local g, h = game(a), game(b)
  H.eq({ g.phase, a.side:Placing(g), b.side:Placing(h) }, { "p", true, true })
  H.eq({ a.side:MyMove(g), b.side:MyMove(h) }, { false, false })
  H.ok(g.salt and h.salt and g.salt ~= h.salt, "each drew a map of its own")
  H.eq(#Z.Fleet(g.salt), 4)
  -- Shuffling draws another one, and only before it is locked in.
  local was = g.salt
  H.ok(a.side:Shuffle(g.id))
  H.ok(g.salt ~= was, "shuffled")
  H.ok(a.side:Ready(g.id))
  H.eq({ a.side:Placing(g), a.side:Shuffle(g.id), a.side:Ready(g.id) }, { false, false, false })
  w.run(2)
  H.eq({ a.side:Waits4Map(g), b.side:Waits4Map(h), b.side:MyMove(h) }, { true, false, false })
  H.eq(h.lock, Z.Lock(g.salt), "Bob has Ann's lock, not her map")
  H.ok(b.side:Ready(h.id))
  w.run(2)
  H.eq({ b.side:MyMove(h), a.side:MyMove(g), a.side:Waits4Map(g) }, { true, false, false })
  H.eq(g.lock, Z.Lock(h.salt))
end)

H.test("three shots a turn, and only the one shot at says what they hit", function()
  local w, a, b = hunting()
  local g, h = game(a), game(b)
  local hit = parts(a) -- Ann's fleet: Bob shoots at it
  salvo(b, { hit[1], hit[2], sky(w)[1] })
  H.eq({ b.side:MyMove(h), #h.moves }, { false, 3 })
  H.eq(h.told, "", "before Ann answers he knows nothing of it")
  H.eq(b.side:Board(h).hits[2], 0)
  H.ok(b.side:Board(h).unsure[2], "and he knows that he does not know")
  w.run(2)
  H.eq(h.told, "hhm", "two hits and a miss, as Ann's own map says")
  H.eq(b.side:Board(h).hits[2], 2)
  H.eq(a.side:Board(g).hits[2], 2, "Ann reads the same from her own map")
  H.eq({ a.side:MyMove(g), a.told[#a.told] }, { true, "moved" }, "a whole salvo is one move, not something restored")
  agree(w, "the one list of shots is the same on both sides")
end)

H.test("a whole hunt: the same end on both sides, in the scores once, and the maps are opened", function()
  local w, a, b = hunting()
  local g, h = game(a), game(b)
  local mine, open = parts(a), sky(w)
  local at = 0
  -- Bob begins and sinks Ann's fleet in four salvos; Ann shoots open sky.
  for round = 1, 4 do
    salvo(b, { mine[round * 3 - 2], mine[round * 3 - 1], mine[round * 3] })
    w.run(2)
    if round < 4 then
      salvo(a, { open[at + 1], open[at + 2], open[at + 3] })
      at = at + 3
      w.run(2)
    end
  end
  H.eq({ b.side:Board(h).hits[2], b.side:Board(h).lastSalvo, b.side:Result(h) }, { 12, true, nil })
  H.eq(a.side:MyMove(g), true, "Ann still has her last salvo")
  salvo(a, { open[at + 1], open[at + 2], open[at + 3] })
  w.run(3)
  H.eq({ a.side:Result(g), b.side:Result(h) }, { "loss", "win" })
  H.eq({ #a.results, #b.results }, { 1, 1 })
  H.eq({ a.results[1].result, b.results[1].result, b.results[1].game }, { "loss", "win", "zeppelins" })
  H.eq(b.results[1].detail.salvos, 4, "four salvos of three shots")
  H.eq({ g.open, h.open }, { h.salt, g.salt }, "each has the other's salt now")
  H.ok(not g.cheat and not h.cheat, "and both maps fit every answer that was given")
  H.eq({ a.side:State(g), b.side:State(h) }, { nil, nil })
end)

H.test("a client that answers one shot wrongly: called off when the map is opened, and nothing counts", function()
  local w, a, b = hunting()
  local g, h = game(a), game(b)
  local mine, open, at = parts(a), sky(w), 0
  -- Ann's client says one zeppelin went down a shot too early. The count of hits stays the same, so both
  -- still come to the same end; only the map she opens at the end does not fit what she answered.
  a.side._moves = function(self, x)
    local shots, told, rest = Side._moves(self, x):match("^([^~]*)~([^~]*)(~.*)$")
    told = Z.UnpackAnswers(told, #self:Board(x).shots[3 - x.seat])
    local head, down = rest:match("^(.*~)([^~]*)$")
    if down ~= "-" then down = #down > 2 and down:sub(3) or "-" end
    return shots .. "~" .. Z.PackAnswers((told:gsub("s", "h", 1))) .. head .. down
  end
  local ok, err = pcall(function()
    for round = 1, 4 do
      salvo(b, { mine[round * 3 - 2], mine[round * 3 - 1], mine[round * 3] })
      w.run(2)
      salvo(a, { open[at + 1], open[at + 2], open[at + 3] })
      at = at + 3
      w.run(2)
    end
    w.run(6)
  end)
  H.ok(ok, "the game ran: " .. tostring(err))
  H.eq(b.side:Find(h.id), nil, "Bob's game is gone")
  H.eq({ #b.results, b.told[#b.told] }, { 0, "cheated" })
  local tomb = b.side.gone[1]
  H.eq({ tomb.id, tomb.phase, tomb.reason }, { h.id, "c", "cheat" })
  w.run(6)
  H.eq({ a.side:Find(g.id).phase, a.side:Find(g.id).reason }, { "c", "cheat" }, "and Ann hears that it is over")
end)

H.test("a reload in the middle of a hunt keeps my own map and what I was told", function()
  local w, a, b = hunting()
  local g = game(a)
  local salt, mine = g.salt, parts(a)
  salvo(b, { mine[1], mine[2], mine[3] })
  w.run(2)
  salvo(a, { sky(w)[1], sky(w)[2], sky(w)[3] })
  w.run(2)
  local told = game(a).told
  H.eq(told, "mmm")
  a = w.on(ANN)
  w.run(3)
  local back = game(a)
  H.eq({ back.salt, back.ready, back.told, #back.moves }, { salt, true, told, 6 })
  H.eq(a.side:Board(back).hits[2], 3, "Bob's three hits on my fleet are still there")
  agree(w, "after the reload")
end)

H.test("Play again draws a new map, and nobody shoots until both have locked it in", function()
  local w, a, b = hunting()
  local g, h = game(a), game(b)
  local mine, open, at = parts(a), sky(w), 0
  for round = 1, 4 do
    salvo(b, { mine[round * 3 - 2], mine[round * 3 - 1], mine[round * 3] })
    w.run(2)
    salvo(a, { open[at + 1], open[at + 2], open[at + 3] })
    at = at + 3
    w.run(2)
  end
  H.eq({ a.side:Result(g), a.side:CanGoOn(g) }, { "loss", true })
  local was = g.salt
  H.ok(a.side:Again(g.id))
  w.run(3)
  H.eq({ #g.moves, g.ready, g.told, g.open, a.side:Placing(g) }, { 0, nil, "", nil, true })
  H.ok(g.salt ~= was, "a new map for the new board")
  H.eq({ a.side:Series(g) }, { 0, 1, 0 }, "and the series stays")
  H.eq({ b.side:Placing(game(b)), b.side:MyMove(game(b)) }, { true, false })
  a.side:Ready(g.id)
  b.side:Ready(game(b).id)
  w.run(3)
  H.eq(a.side:MyMove(g), true, "Ann begins the second board")
  agree(w, "the second board")
end)

H.test("a Zeppelin Hunt whose saved data are gone cannot be picked up again", function()
  local w, a, b = hunting()
  local h, mine = game(b), parts(a)
  salvo(b, { mine[1], mine[2], mine[3] })
  w.run(2)
  -- Ann loses everything: a map drawn afresh would answer Bob's shots differently, so there is no going on.
  a = w.on(ANN, {})
  b.side:Resync()
  w.run(10)
  H.eq(#a.side.games, 0, "Ann does not take the game up again")
  H.eq(b.side:Find(h.id).phase, "c", "and Bob's is closed")
  H.eq(#b.results, 0)
end)

-- Both hunt at random (hits are likelier than misses, else a board takes forever), lock in and go on by themselves.
local function hunts(w, c)
  local g = game(c)
  if not g then return end
  if c.side:Waits(g) then c.side:Accept(g.id) end
  c.side:Ready(g.id)
  c.side:Again(g.id)
  if not c.side:MyMove(g) or g.draft then return end
  local st, there = c.side:Board(g), parts(w.c[c.name == ANN and BOB or ANN])
  for _ = 1, 60 do
    if g.draft and #g.draft == 3 or not c.side:MyMove(g) then return end
    local field = w.rnd() < 0.6 and there[math.floor(w.rnd() * #there) + 1] or math.floor(w.rnd() * 64) + 1
    local taken = st.shot[g.seat][field]
    for _, at in ipairs(g.draft or {}) do taken = taken or at == field end
    if not taken then c.side:Click(g.id, field) end
  end
end

H.test("whole hunts over a server that loses a fifth and mixes the order: never called off, every result once", function()
  for seed = 1, RUNS * 2 do
    local w, a, b = started({ loss = 0.2, seed = seed }, "zeppelins")
    w.run(1500, function()
      if w.t % 3 < 0.1 then hunts(w, a) hunts(w, b) end
      if w.t % 100 < 0.1 then a.side:Resync() b.side:Resync() end
    end)
    w.loss = 0
    w.run(5)
    a.side:Resync()
    b.side:Resync()
    w.run(20)
    for _, c in ipairs({ a, b }) do
      for _, said in ipairs(c.told) do H.ok(said ~= "cheated" and said ~= "lost" and said ~= "closed", seed .. ": " .. said) end
    end
    agree(w, "seed " .. seed)
    H.ok(#a.results > 2, seed .. ": boards " .. #a.results)
    H.eq(#a.results, #b.results, "seed " .. seed)
    for i, r in ipairs(a.results) do H.eq(b.results[i].result, ({ win = "loss", loss = "win", draw = "draw" })[r.result], seed .. " " .. i) end
  end
end)

H.test("a late word about the board before does not touch the new map", function()
  local w, a, b = hunting()
  salvo(b, sky(w))
  w.run(2)
  H.ok(a.side:Resign(game(a).id))
  w.run(2)
  local late = Protocol.Decode(b.side:Text(game(b).id)).fields
  H.ok(a.side:Again(game(a).id))
  a.side:Receive(BOB, late)
  H.eq(game(a).lock, nil, "the lock of the board before is none of this one")
  a.side:Ready(game(a).id)
  b.side:Ready(game(b).id)
  w.run(3)
  b.side:Ready(game(b).id)
  w.run(3)
  a.side:Receive(BOB, late)
  w.run(1)
  H.eq({ #a.side.games, a.side:MyMove(game(a)) }, { 1, true })
end)

H.test("while messages are locked a salvo is full with three shots; one can still be taken back", function()
  local w, a, b = hunting()
  b.lock = true
  local at, id = sky(w), game(b).id
  salvo(b, at)
  H.ok(not b.side:Click(id, at[4]), "a fourth shot is none")
  H.eq(#game(b).draft, 3)
  H.ok(b.side:Click(id, at[1]))
  H.ok(b.side:Click(id, at[4]))
  b.lock = nil
  w.run(2)
  H.eq(game(a).moves, { at[2], at[3], at[4] })
  agree(w)
end)

H.test("my lock is known to be there before I stop saying it", function()
  local w, a, b = started(nil, "zeppelins")
  b.side:Ready(game(b).id)
  w.run(2)
  local early = Protocol.Decode(b.side:Text(game(b).id)).fields -- what Bob had before Ann was ready
  w.loss = 1
  a.side:Ready(game(a).id)
  w.run(1)
  a.side:Receive(BOB, early)
  w.loss = 0
  w.run(10)
  H.eq(b.side:MyMove(game(b)), true)
end)

H.test("a client that lost its newest saved data: the map is gone, so is the game, and nobody is called a cheat", function()
  local w, a, b = started(nil, "zeppelins")
  local old = deep(a.db)
  a.side:Shuffle(game(a).id)
  a.side:Ready(game(a).id)
  b.side:Ready(game(b).id)
  w.run(2)
  salvo(b, sky(w))
  w.run(2)
  a = w.on(ANN, old)
  w.run(20)
  H.eq({ a.told[#a.told], #a.side.games, game(b).phase, game(b).reason, #b.results }, { "lost", 0, "c", "lost", 0 })
  -- The same, and she locks another map in before she has heard of him.
  w, a, b = hunting()
  old = deep(a.db)
  old.side[ANN].games[1].ready, old.side[ANN].games[1].salt = nil, Z.Salt(H.rng(77))
  salvo(b, sky(w))
  w.run(2)
  a = w.on(ANN, old)
  a.side:Ready(game(a).id)
  w.run(20)
  for _, c in ipairs({ a, b }) do
    H.eq(#c.results, 0)
    H.ok(not game(c) or game(c).phase == "c" and game(c).reason == "lost", "over on both sides")
    for _, said in ipairs(c.told) do H.ok(said ~= "cheated", c.name .. " calls nobody a cheat") end
  end
end)

H.test("shots after the end, and answers that change, call the game off instead of breaking it", function()
  local w, a, b = hunting()
  local at, h = sky(w), game(b)
  salvo(b, at)
  w.run(2)
  local f = Protocol.Decode(a.side:Text(game(a).id)).fields
  f[5] = f[5]:gsub("^([^~]*)~[^~]*~", "%1~" .. Z.PackAnswers("hhh") .. "~")
  b.side:Receive(ANN, f)
  H.eq({ b.told[#b.told], #b.side.games }, { "cheated", 0 })
  -- Ann is hit twelve times and has had her last salvo; Bob goes on shooting.
  w, a, b = hunting({ seed = 9 })
  h = game(b)
  local moves, mine, open = {}, parts(a), sky(w)
  for i = 0, 3 do
    for k = 1, 3 do moves[i * 6 + k], moves[i * 6 + 3 + k] = mine[i * 3 + k], open[i * 3 + k] end
  end
  for k = 1, 3 do moves[24 + k] = open[12 + k] end
  local lock = Z.Lock(h.salt)
  a.side:Receive(BOB, { h.id, Side.HUNT, "p", "27", table.concat({ Z.Pack(moves), Z.PackAnswers(("m"):rep(12)), lock, "-", Z.Lock(game(a).salt):sub(1, 4), "-" }, "~"), "0", "2.0.0.0" })
  H.eq({ a.told[#a.told], #a.side.games, #a.results }, { "cheated", 0, 0 })
end)

H.test("which version a game needs", function()
  H.eq({ Side.Since("five"), Side.Since("tictactoe"), Side.Since("five;n4"), Side.Since("zeppelins") }, { "0.8.0", "0.8.0", "0.10.0", "0.11.0" })
  H.eq({ Side.HasThem("0.9.0", "five"), Side.HasThem("0.9.0", "five;n4"), Side.HasThem("0.10.0", "zeppelins"), Side.Knows("zeppelins"), Side.Knows(Side.HUNT) }, { true, false, false, false, true })
end)

H.test("the longest message of a hunt", function()
  local w, a = hunting()
  local g = game(a)
  for i = 1, 128 do g.moves[i] = math.floor((i - 1) / 6) * 3 + (i - 1) % 3 + 1 end
  g.moves[127], g.moves[128] = 64, 64
  g.s, g.resigned, g.open, a.side.run[g.id].st = { 9999, 9999, 9999 }, 2, "x", nil
  g.id = "abcdefghijkl"
  a.side.run[g.id] = { ask = true }
  a.side.Board = function() return { shots = { {}, (function() local s = {} for i = 1, 64 do s[i] = i end return s end)() } } end
  local text = a.side:Text(g.id)
  H.ok(#text <= 255, #text)
  print("       the longest hunt: " .. #text .. " bytes")
end)
