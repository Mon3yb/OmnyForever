local H = require("harness")
local ns = H.loadCore()
local Sim, Games, Session, Protocol, Practice = ns.Sim, ns.Games, ns.Session, ns.Protocol, ns.Practice
local Shove, Boom, Hockey = ns.Shove, ns.Boom, ns.Hockey
local BOARD = { "shove", "boom", "hockey", "tictactoe", "hooligans" }

print("Board games")

local function plan(state, game, seat, rnd, tries)
  local bot = game.NewBot(state, seat, rnd, tries)
  while not bot:Done() do bot:Step() end
  return bot:Choice()
end

local function finite(st)
  local text = tostring(st)
  return not text:find("nan") and not text:find("inf")
end

for _, key in ipairs(BOARD) do
  local game = Games.Get(key)

  H.test(game.name .. ": whole matches end, twice the same Picks give the same states", function()
    for seed = 1, 6 do
      local rnd = H.rng(seed * 77)
      local a, b = game.StartChoice(rnd), game.StartChoice(rnd)
      H.ok(game.ValidStart(a) and game.ValidStart(b))
      local st, copy = game.Start(a, b), game.Start(a, b)
      local n = 0
      while not st.winner do
        n = n + 1
        H.ok(n < 80, "no end")
        local picks = { plan(st, game, 1, rnd, 6), plan(st, game, 2, rnd, 6) }
        for seat = 1, 2 do
          H.eq({ game.CanPlay(st, seat, picks[seat]) }, { true })
          H.ok(#Protocol.Encode("SHOW", "12345678", n, picks[seat], "12345678", "0") <= 255, "Pick too long")
        end
        local round, last = st.round, nil
        st, last = game.Resolve(st, picks)
        copy = game.Resolve(copy, picks)
        H.eq(game.Serialize(copy), game.Serialize(st))
        H.eq(st.round, round + 1)
        H.ok(finite(game.Serialize(st)), "not a number")
        H.ok(#last.frames > 0 and game.RevealTime(last) < 40, "reveal of " .. game.RevealTime(last) .. " s")
        for i = 2, #last.events do H.ok(last.events[i].s >= last.events[i - 1].s, "events in order") end
      end
    end
  end)

  H.test(game.name .. ": the Pick when the time runs out is a legal one", function()
    local st = game.Start("1", "2")
    for seat = 1, 2 do H.eq({ game.CanPlay(st, seat, game.Auto(st, seat)) }, { true }) end
    game.Resolve(st, { game.Auto(st, 1), game.Auto(st, 2) })
  end)

  H.test(game.name .. ": nonsense from the other client is refused, not an error", function()
    local st = game.Start("1", "2")
    for _, bad in ipairs({ "", "x", "/x", "1:1", "1:1,nan/", "1:1e9,0/", "ball,0,0,0", "ball,0,9999,0", "ball,9,10,10", "ball,0,150,150",
      "warp,0,10,10", "ball,0,10,10,10", "1:400,400/", "5:1,1/", "5:1,1", "1:1,1;1:2,2/", "/keg,0,0,0", "/keg,900,0", "/boots,9", "/warp,1",
      "7:1,1", "1:-400,0", "1:0x10,0" }) do
      H.eq((game.CanPlay(st, 1, bad)), false, "accepted " .. bad)
    end
  end)

  H.test(game.name .. ": two Sessions play it; the start needs no class", function()
    local clock, queue, sessions, kinds = 100, {}, {}, {}
    local rnd = H.rng(12)
    for _, me in ipairs({ "Ann", "Bob" }) do
      sessions[me] = Session.New({ me = me, random = rnd, now = function() return clock end,
        send = function(to, text) queue[#queue + 1] = { me, to, text } end,
        notify = function(kind, data) if kind == "ended" then kinds[me] = data end end })
    end
    local function flush()
      while queue[1] do
        local m = table.remove(queue, 1)
        H.ok(#m[3] <= 255)
        sessions[m[2]]:Receive(m[1], m[3])
      end
    end
    local Ann, Bob = sessions.Ann, sessions.Bob
    H.ok(Ann:Challenge("Bob", key)); flush()
    H.eq(Bob.incoming.game, key)
    Bob:AcceptChallenge(); flush()
    H.eq({ Ann.phase, Bob.phase, Bob.game, Ann.round }, { "round", "round", key, 1 })
    local dummies = { Practice.New(Ann, H.rng(4)), Practice.New(Bob, H.rng(5)) }
    for _ = 1, 40000 do
      clock = clock + 0.2
      dummies[1]:Tick(clock); dummies[2]:Tick(clock)
      Ann:Tick(); Bob:Tick(); flush()
      if Ann.phase == "over" then break end
    end
    H.eq({ Ann.phase, Bob.phase, Ann.endReason }, { "over", "over", nil })
    H.ok((Ann.result == "win") == (Bob.result == "loss"))
    H.eq(kinds.Ann.game, key)
    H.ok(Ann:Rematch()); flush()
    H.eq({ Bob.incoming.game, Bob.incoming.rematch }, { key, true })
  end)
end

H.test("the plan as it stands is picked when the time runs out", function()
  local clock, queue = 0, {}
  local a = Session.New({ me = "Ann", random = H.rng(1), now = function() return clock end, send = function(_, t) queue[#queue + 1] = t end })
  local b = Session.New({ me = "Bob", random = H.rng(2), now = function() return clock end, send = function(_, t) a:Receive("Bob", t) end })
  a:Challenge("Bob", "hockey")
  local function toBob() while queue[1] do b:Receive("Ann", table.remove(queue, 1)) end end
  toBob(); b:AcceptChallenge(); toBob()
  H.eq(a.phase, "round")
  a:SetDraft("1:50,0")
  b:Pick("-")
  clock = 45
  a:Tick(); toBob()
  H.eq({ a.phase, a.last.picks[1], a.last.auto[1], a.missed }, { "reveal", "1:50,0", false, 0 })
  clock = 1000
  a:Tick(); b:Tick()
  H.eq(a.draft, nil)
end)

H.test("a Challenge to a game this client does not know is answered with version", function()
  local out
  local a = Session.New({ me = "Ann", random = H.rng(1), now = function() return 0 end, send = function(_, t) out = t end })
  a:Receive("Bob", Protocol.Encode("CHAL", "1", "chess"))
  H.eq({ out, a.incoming }, { "2|DEC|1|version" })
  H.eq((a:Challenge("Bob", "chess")), false)
end)

H.test("Gadget Gauntlet is a game for a Duel like the others, with a bot (its own specs have the rest)", function()
  local game = Games.ForDuel("gauntlet")
  H.eq({ game.key, game.board, game.StartChoice == Sim.StartChoice, type(game.NewBot), game.BOT_KEEPS, game.THINK_MAX }, { "gauntlet", true, true, "function", true, 40 })
  local st = game.Start("1", "2")
  for seat = 1, 2 do H.eq({ game.CanPlay(st, seat, game.Auto(st, seat)) }, { true }) end
  H.eq(game.Resolve(st, { game.Auto(st, 1), game.Auto(st, 2) }).round, 2)
  for _, bad in ipairs({ "", "x", "/x", "1:1", "ball,0,0,0", "5:1,1/", "7:1,1", "1:-400,0", "-" }) do
    H.eq((game.CanPlay(st, 1, bad)), false, "accepted " .. bad)
  end
end)

-- Shove Off ---------------------------------------------------------------------------------

local function empty(st, keep) -- only the pieces in keep = { [id] = { x, y } }
  for i, p in ipairs(st.pieces) do
    p.alive = keep[i] ~= nil
    if keep[i] then p.x, p.y = keep[i][1], keep[i][2] end
  end
  return st
end
local function shove(st, a, b) return Shove.Simulate(st, { Shove.Decode(a), Shove.Decode(b) }, true) end

H.test("Shove Off: a piece slides as far as it is aimed, Rocket Boots twice as far", function()
  local st = empty(Shove.Start("1", "2"), { [1] = { -100, 0 }, [5] = { 0, 180 } })
  H.ok(math.abs(shove(st, "1:80,0/", "/").pieces[1].x + 20) < 2)
  H.ok(math.abs(shove(st, "1:80,0/boots,1", "/").pieces[1].x - 60) < 2)
end)

H.test("Shove Off: a shielded piece stays; Charge stops at its first hit", function()
  local st = empty(Shove.Start("1", "2"), { [1] = { -100, 0 }, [5] = { 0, 0 } })
  local after = shove(st, "1:150,0/", "/shield,5")
  H.eq({ after.pieces[5].x, after.pieces[5].y }, { 0, 0 })
  after = shove(st, "1:150,0/charge,1", "/")
  H.ok(after.pieces[5].x > 0 and math.abs(after.pieces[1].x + 50) < 3, "stopped at " .. after.pieces[1].x)
end)

H.test("Shove Off: pushed over the edge is out; the arena goes to the other team", function()
  local st = empty(Shove.Start("1", "2"), { [1] = { 130, 0 }, [5] = { 180, 0 } })
  local after, last = Shove.Resolve(st, { "1:60,0/", "/" })
  H.eq({ last.arenaWinner, after.wins, after.round, after.turn, after.winner }, { 1, { 1, 0 }, 2, 1, nil })
  H.eq(last.after.pieces[5].alive, false)
  st.wins = { 1, 0 }
  H.eq(Shove.Resolve(st, { "1:60,0/", "/" }).winner, 1)
end)

H.test("Shove Off: a keg goes off when touched and stays when not", function()
  local st = empty(Shove.Start("1", "2"), { [1] = { -100, 0 }, [5] = { 60, 0 } })
  H.eq(#shove(st, "/keg,0,0", "/").kegs, 1)
  local after = shove(st, "1:100,0/keg,0,0", "/")
  H.eq(#after.kegs, 0)
  H.ok(after.pieces[5].x > 70, "blown away")
end)

-- Boomtown Brawl ---------------------------------------------------------------------------

H.test("Boomtown: the island is mirrored; an explosion takes ground and health", function()
  local st = Boom.Start("5", "9")
  for i = 0, 79 do H.eq(st.h[i], st.h[159 - i]) end
  local after, last = Boom.Simulate(st, { { ammo = "ball", roll = 0, x = 0, y = -20 }, false }, true)
  H.ok(last.lastBoom ~= nil and after.guns[1].hp < 100, "it falls back on the shooter")
  H.ok(after.h[after.guns[1].col] < st.h[16])
  H.eq(after.guns[2].hp, 100)
end)

H.test("Boomtown: a cannon without ground sinks", function()
  local st = Boom.Start("5", "9")
  for i = 0, 40 do st.h[i] = 5 end
  local after = Boom.Resolve(st, { "ball,0,0,-10", "ball,0,-40,-100" })
  H.eq({ after.guns[1].hp, after.winner }, { 0, 2 })
end)

H.test("Boomtown: the aiming aid shows the real flight", function()
  local st = Boom.Start("5", "9")
  local shot = { ammo = "chicken", roll = 0, x = 60, y = -90 }
  local dots = Boom.Preview(st, 1, shot, 20)
  local _, last = Boom.Simulate(st, { shot, false }, true)
  for i = 1, 20 do H.eq({ last.frames[i][1][1], last.frames[i][1][2] }, dots[i]) end
end)

-- Tauren Air Hockey ----------------------------------------------------------------------------

H.test("Hockey: the chicken over the line is a goal, then kick-off", function()
  local st = Hockey.Start()
  st.p[1], st.c = { 540, 235 }, { 580, 235 }
  local after, last = Hockey.Resolve(st, { "1:60,0", "-" })
  H.eq({ last.goal, after.score, after.c }, { 1, { 1, 0 }, { 320, 235 } })
end)

H.test("Hockey: the chicken runs from the nearest Tauren; nobody stays in the crease", function()
  local st = Hockey.Start()
  st.p[1], st.p[2] = { 270, 235 }, { 50, 235 }
  local after = Hockey.Resolve(st, { "-", "-" })
  H.ok(after.c[1] > 325)
  H.ok(after.p[2][1] >= 40 + 80)
end)

-- Tic-Tac-Toe ----------------------------------------------------------------------------------

local TicTacToe = ns.TicTacToe
local function position(text, turn) -- "110 220 000": the fields row by row
  local st = { round = 5, first = 1, turn = turn, cells = {} }
  for d in text:gmatch("%d") do st.cells[#st.cells + 1] = tonumber(d) end
  return st
end
local function mark(st, cell)
  local picks = {}
  picks[st.turn], picks[3 - st.turn] = tostring(cell), "-"
  return TicTacToe.Resolve(st, picks)
end

H.test("Tic-Tac-Toe: chance decides who starts, both seats do", function()
  local starts = { 0, 0 }
  local rnd = H.rng(3)
  for _ = 1, 200 do
    local st = TicTacToe.Start(Sim.StartChoice(rnd), Sim.StartChoice(rnd))
    H.eq({ st.first == st.turn, TicTacToe.Mark(st, st.first) }, { true, "X" })
    starts[st.first] = starts[st.first] + 1
  end
  H.ok(starts[1] > 70 and starts[2] > 70, starts[1] .. ":" .. starts[2])
end)

H.test("Tic-Tac-Toe: only the seat to move picks, and only a free field", function()
  local st = position("100 020 000", 1)
  H.eq({ TicTacToe.CanPlay(st, 1, "1"), TicTacToe.CanPlay(st, 1, "5"), TicTacToe.CanPlay(st, 1, "2") }, { false, false, true })
  for _, bad in ipairs({ "-", "0", "10", "a" }) do H.eq((TicTacToe.CanPlay(st, 1, bad)), false) end
  H.eq({ TicTacToe.CanPlay(st, 2, "2"), TicTacToe.CanPlay(st, 2, "-") }, { false, true })
  H.eq({ TicTacToe.Idle(st, 1), TicTacToe.Idle(st, 2) }, { nil, "-" })
end)

H.test("Tic-Tac-Toe: every row, column and diagonal wins, for either seat", function()
  for _, l in ipairs({ "123", "456", "789", "147", "258", "369", "159", "357" }) do
    for seat = 1, 2 do
      local st = position("000 000 000", seat)
      st.cells[tonumber(l:sub(1, 1))], st.cells[tonumber(l:sub(2, 2))] = seat, seat
      local after, last = mark(st, l:sub(3, 3))
      H.eq({ after.winner, table.concat(last.line) }, { seat, l })
    end
  end
end)

H.test("Tic-Tac-Toe: a full board without a row is a draw, the last field can still win", function()
  H.eq(mark(position("121 122 210", 1), 9).winner, "draw")
  H.eq(mark(position("122 211 210", 1), 9).winner, 1)
  local after = mark(position("100 020 000", 1), 9)
  H.eq({ after.winner, after.turn, after.round }, { nil, 2, 6 })
end)

H.test("Tic-Tac-Toe: the bot takes a row before it stops one", function()
  local function bot(text, seat) return TicTacToe.NewBot(position(text, 1), seat, H.rng(9)):Choice() end
  H.eq({ bot("110 220 000", 1), bot("100 220 010", 1), bot("110 220 000", 2) }, { "3", "6", "-" })
end)

H.test("Tic-Tac-Toe: two Sessions take turns; the one waiting has no timer and misses nothing", function()
  local clock, queue, sessions, locked = 0, {}, {}, 0
  for i, me in ipairs({ "Ann", "Bob" }) do
    sessions[me] = Session.New({ me = me, random = H.rng(i), now = function() return clock end,
      send = function(to, t) queue[#queue + 1] = { me, to, t } end,
      notify = function(kind) if kind == "theyLocked" then locked = locked + 1 end end })
  end
  local function flush() while queue[1] do local m = table.remove(queue, 1); sessions[m[2]]:Receive(m[1], m[3]) end end
  local Ann, Bob = sessions.Ann, sessions.Bob
  Ann:Challenge("Bob", "tictactoe"); flush(); Bob:AcceptChallenge(); flush()
  local mover, waiter = Ann, Bob
  if Ann.duel.turn ~= Ann.seat then mover, waiter = Bob, Ann end
  H.eq({ mover:CanPick(), waiter:CanPick(), (waiter:Pick("1")) }, { true, false, false })
  locked = 0
  -- Both timers: the mover gets a mark placed, the waiter nothing.
  clock = 30
  waiter:Tick(); mover:Tick(); flush()
  H.eq({ mover.phase, waiter.phase, mover.missed, waiter.missed, locked }, { "reveal", "reveal", 1, 0, 1 })
  H.eq(mover.duel.cells[5], mover.seat)
  clock = 40
  Ann:Tick(); Bob:Tick(); flush()
  H.eq({ mover:CanPick(), waiter:CanPick() }, { false, true })
  -- One client is still showing the last mark when the other has gone on.
  H.ok(waiter:Pick("1")); flush()
  clock = 50
  waiter:Tick(); flush()
  H.eq({ waiter.phase, mover.phase }, { "round", "reveal" })
  mover:Tick(); flush()
  H.ok(mover:CanPick() and mover:Pick("9")); flush()
  H.eq(TicTacToe.Serialize(Ann.duel), TicTacToe.Serialize(Bob.duel))
end)

-- Registering ----------------------------------------------------------------------------------

H.test("Games.Add: a game that has everything itself is found and listed last", function()
  local own = H.loadCore()
  own.Games.Add({ key = "extra", name = "Extra", live = true })
  H.eq({ own.Games.Get("extra").name, own.Games.ORDER[#own.Games.ORDER], own.Games.ORDER[1] }, { "Extra", "extra", "shove" })
end)

-- Playback -------------------------------------------------------------------------------------

H.test("Playback: lead, frames (slow ones longer), events once each, tail", function()
  local seen = {}
  local last = { lead = 0.5, tail = 0.5, frames = { {}, { slow = true }, {} }, events = { { s = 1 }, { s = 3 }, { s = 9 } } }
  H.ok(math.abs(Sim.Duration(last) - (1 + 2 / 60 + 1 / 18)) < 1e-9)
  local p = Sim.Playback(last, function(e) seen[#seen + 1] = e.s end)
  p:Advance(0.4)
  H.eq({ p.index, p.started, #seen }, { 1, nil, 0 })
  p:Advance(0.1 + 1.5 / 60)
  H.eq({ p.index, #seen }, { 2, 1 })
  p:Advance(1)
  H.eq({ p.over, p.done, seen }, { true, true, { 1, 3, 9 } })
end)
