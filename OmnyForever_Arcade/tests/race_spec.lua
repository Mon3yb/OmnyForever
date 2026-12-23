local H = require("harness")
local ns = H.loadCore()
if not ns.Race then assert(loadfile("Core/Race.lua"))("OmnyForever_Arcade", ns) end
local Race, Session, Practice, Protocol, Solitaire, Games = ns.Race, ns.Session, ns.Practice, ns.Protocol, ns.Solitaire, ns.Games

print("Solitaire Race")

-- One deal and a way to solve it (D: draw; wf, t3f: home; t4:2t7: two cards of column 4 onto 7).
local SEED = 122480
local SOLUTION = "t2f D D D D wf t4:1t7 t4:1t1 t4:1t1 t4f wf D D D D D D D wf D D D wt4 t5:1t4 D D wt1 D D wt2 D D D "
  .. "wt4 D wt5 D D wt7 t3:1t7 D D wt1 D wt1 D wt3 D D wt6 D D wt7 D wt7 D wt5 t3:2t5 t7:6t3 t7:1t4 "
  .. "t5:5t7 t7:6t6 t7:1t3 t6:8t4 t6f t6:1t7 t6:1t1 t6f t6f t4f t3f t5:1t6 t5f t5f D D D wf t4f t3f t3f "
  .. "t3f D wt5 t7:2t5 wt7 D wt6 D wt6 wt6 wt7 wt6 t7:3t6 t7f t4f t4f t4f t1f t1f t3f t4f t4f t6f t6f t1f "
  .. "t1f t1f t3f t4f t4f t6f t6f t1f t1f t3f t3f t4f t6f t6f t6f t2f t5f t5f t5f t6f t4f t4f t2f"
ns.Deals = { Race = function() return SEED end } -- a stand-in: the shipped seeds are not this file's

local STEPS = {}
for word in SOLUTION:gmatch("%S+") do STEPS[#STEPS + 1] = word end

local function step(st, word)
  if word == "D" then return Solitaire.Draw(st) end
  local a, n, b = word:match("^(%a%d?):?(%d*)([tf]%d?)$")
  if a:sub(1, 1) == "w" then n = 1 end
  local from = a == "w" and { "w" } or { a:sub(1, 1), tonumber(a:sub(2)) }
  local pile = Solitaire.Pile(st, from)
  local to = b == "f" and { "f", pile[#pile].s } or { "t", tonumber(b:sub(2)) }
  return Solitaire.Move(st, from, tonumber(n) or 1, to)
end

-- Ann and Bob, each with an own clock, joined by whispers that take opts.delay seconds (or
-- opts.delay(message)); opts.lose(message) drops one, opts.double delivers each twice.
-- A message: { from, to, text, type, n (counting up) }.
local function line(opts)
  opts = opts or {}
  local t = { clock = 1000, mail = {}, sent = {}, events = { Ann = {}, Bob = {} }, played = { Ann = 0, Bob = 0 }, board = {} }
  local rnd = H.rng(opts.seed or 3)
  local function post(m, delay)
    m = setmetatable({ at = t.clock + delay }, { __index = m })
    t.mail[#t.mail + 1] = m
  end
  local function make(name, offset)
    return Session.New({
      me = name, random = rnd, now = function() return t.clock + offset end,
      send = function(to, text)
        H.ok(#text <= 255, "too long: " .. #text)
        local m = { from = name, to = to, text = text, type = Protocol.Decode(text).type, n = #t.sent + 1, sentAt = t.clock }
        t.sent[#t.sent + 1] = m
        if opts.lose and opts.lose(m, t) then return end
        local delay = type(opts.delay) == "function" and opts.delay(m) or opts.delay or 0.1
        post(m, delay)
        if opts.double then post(m, delay + 0.7) end
      end,
      notify = function(kind, data) if kind ~= "changed" then table.insert(t.events[name], { kind = kind, data = data }) end end,
    })
  end
  t.Ann, t.Bob = make("Ann", 0), make("Bob", 5000)
  function t.run(seconds)
    local stop = t.clock + seconds
    while t.clock < stop - 1e-6 do
      t.clock = t.clock + 0.1
      local due, rest = {}, {}
      for _, m in ipairs(t.mail) do table.insert(m.at <= t.clock + 1e-6 and due or rest, m) end
      t.mail = rest
      for _, m in ipairs(due) do if t[m.to] then t[m.to]:Receive(m.from, m.text) end end
      if t.Ann then t.Ann:Tick() end
      if t.Bob then t.Bob:Tick() end
      if t.each then t.each() end
    end
  end
  function t.start()
    assert(t.Ann:Challenge("Bob", "race"))
    t.run(1.5)
    assert(t.Bob:AcceptChallenge())
    t.run(opts.settle or 3)
    H.eq({ t.Ann.phase, t.Bob.phase }, { "race", "race" })
    t.run(math.max(t.Ann.race:Countdown(), t.Bob.race:Countdown()) + 0.1)
    t.board.Ann, t.board.Bob = Solitaire.Deal(t.Ann.race.seed, 1), Solitaire.Deal(t.Bob.race.seed, 1)
  end
  -- name plays the solution up to step n (all of it by default); the answer of the last RaceBoard.
  function t.play(name, n)
    local ok, why
    for i = t.played[name] + 1, n or #STEPS do
      assert(step(t.board[name], STEPS[i]), "step " .. i)
      ok, why = t[name]:RaceBoard(t.board[name])
    end
    t.played[name] = n or #STEPS
    return ok, why
  end
  function t.count(msgType, from)
    local n = 0
    for _, m in ipairs(t.sent) do if m.type == msgType and (not from or m.from == from) then n = n + 1 end end
    return n
  end
  function t.kinds(name)
    local n = {}
    for _, e in ipairs(t.events[name]) do n[e.kind] = (n[e.kind] or 0) + 1 end
    return n
  end
  -- Both are over, with this result for Ann and the matching one for Bob, told once each.
  function t.agree(result, reason)
    local other = ({ win = "loss", loss = "win", draw = "draw", calledoff = "calledoff" })[result]
    H.eq({ t.Ann.phase, t.Bob.phase, t.Ann.result, t.Bob.result }, { "over", "over", result, other }, "results")
    H.eq({ t.Ann.endReason, t.Bob.endReason }, { reason, reason }, "reasons")
    H.eq({ t.kinds("Ann").ended, t.kinds("Bob").ended }, { 1, 1 }, "ended is told once")
  end
  return t
end

-- How many steps bring n cards home.
local function stepsFor(n)
  local st = Solitaire.Deal(SEED, 1)
  for i, word in ipairs(STEPS) do
    step(st, word)
    if Solitaire.Home(st) >= n then return i end
  end
end

-- The rules ----------------------------------------------------------------------------------

H.test("race is a Game: in real time, listed, its deal from both random numbers", function()
  H.eq({ Games.Get("race").live, Games.Get("race").name, Games.ORDER[#Games.ORDER] }, { true, "Solitaire Race", "race" })
  local asked
  local deals = ns.Deals
  ns.Deals = { Race = function(n) asked = n return 77 end }
  local st = Race.Start("5", "9")
  ns.Deals = deals
  H.eq({ st.seed, asked }, { 77, ns.Sim.Seed("5", "9") })
end)

H.test("Judge: solved first, then the time; else more home, fewer down; giving up loses; alike is a draw", function()
  local function f(ended, home, down, time) return { ended = ended, home = home, down = down, time = time } end
  local function judge(a, b)
    local w, why = Race.Judge(a, b)
    local w2 = Race.Judge(b, a)
    H.eq(w2, w == "draw" and "draw" or 3 - w) -- the seats do not matter
    return { w, why }
  end
  H.eq(judge(f("solved", 52, 0, 300), f("beaten", 51, 0, 299)), { 1, "solved" })
  H.eq(judge(f("solved", 52, 0, 300), f("solved", 52, 0, 299.99)), { 2, "solved" })
  H.eq(judge(f("solved", 52, 0, 300), f("solved", 52, 0, 300)), { "draw", "solved" })
  H.eq(judge(f("time", 20, 9, 600), f("time", 21, 15, 600)), { 2, "time" })
  H.eq(judge(f("time", 20, 9, 600), f("done", 20, 8, 100)), { 2, "done" })
  H.eq(judge(f("time", 20, 9, 600), f("time", 20, 9, 600)), { "draw", "time" })
  H.eq(judge(f("gaveup", 40, 0, 100), f("beaten", 0, 21, 100)), { 2, "surrender" })
  H.eq(judge(f("gaveup", 40, 0, 100), f("gaveup", 0, 21, 100)), { "draw", "surrender" })
end)

H.test("a whole solution as text is short and replays to the win; a changed one does not", function()
  local steps = {}
  for i, word in ipairs(STEPS) do steps[i] = word == "D" and "draw" or word:gsub(":%d+", "") end
  local text = Race.Pack(steps)
  H.ok(#text < Race.PART, #STEPS .. " moves in " .. #text .. " characters")
  H.ok(not text:find("|", 1, true) and not text:find("[^\33-\122]"))
  H.ok(Solitaire.Won(Race.Replay(SEED, text)))
  H.ok(not Solitaire.Won(Race.Replay(SEED, text:sub(1, -2))))
  H.eq(Race.Replay(SEED + 1, text), nil)
  H.eq(Race.Replay(SEED, "\127"), nil)
end)

-- Whole races ----------------------------------------------------------------------------------

H.test("the start: the same deal, 3 s after both numbers, nothing counts before", function()
  local t = line({ delay = 0.5 })
  t.Ann:Challenge("Bob", "race"); t.run(1); t.Bob:AcceptChallenge(); t.run(2)
  H.eq({ t.Ann.phase, t.Bob.phase, t.Ann.race.seed, t.Bob.race.seed }, { "race", "race", SEED, SEED })
  local apart = math.abs((t.Ann.race.startAt) - (t.Bob.race.startAt - 5000))
  H.ok(apart <= 1, "starts " .. apart .. " s apart")
  H.ok(t.Ann.race:Countdown() > 0 and not t.Ann.race:Playing())
  local st = Solitaire.Deal(SEED, 1)
  step(st, STEPS[1])
  H.eq({ t.Ann:RaceBoard(st) }, { false, "not now" })
  t.run(3)
  H.eq({ t.Ann.race:Countdown(), t.Ann:RaceBoard(st) }, { 0, true })
  H.eq({ t.kinds("Ann").racing, t.Ann:InDuel(), t.Ann:IsFree() }, { 1, true, false })
end)

H.test("progress: what the other sees, at most one message a second, a sign of life every 10 s", function()
  local t = line()
  t.start()
  t.run(12)
  local quiet = t.count("RUN", "Ann")
  t.run(30)
  H.eq(t.count("RUN", "Ann") - quiet, 3)
  local before = t.count("RUN", "Ann")
  for i = 1, stepsFor(20) do t.play("Ann", i); if i % 3 == 0 then t.run(0.1) end end
  local last
  for _, m in ipairs(t.sent) do
    if m.type == "RUN" and m.from == "Ann" then
      H.ok(not last or m.sentAt - last > 0.95, "too often")
      last = m.sentAt
    end
  end
  t.run(1.5)
  H.ok(t.count("RUN", "Ann") > before)
  H.eq({ t.Bob.race.theirs.home, t.Bob.race.theirs.down }, { t.Ann.race.mine.home, t.Ann.race.mine.down })
  H.eq(t.Bob.race.theirs.home, 20)
end)

H.test("Undo and Start over never lower the count, and the moves sent are the net ones", function()
  local t = line()
  t.start()
  local n = stepsFor(10)
  t.play("Ann", n)
  local best = t.Ann.race.mine.home
  -- Undo ten steps one by one, then Start over, then Undo that too, then Start over for good.
  local function at(i) local st = Solitaire.Deal(SEED, 1); for k = 1, i do step(st, STEPS[k]) end return st end
  for i = n - 1, n - 10, -1 do H.eq((t.Ann:RaceBoard(at(i))), true) end
  H.eq((t.Ann:RaceBoard(at(0))), true)
  H.eq((t.Ann:RaceBoard(at(n - 10))), true)
  H.eq((t.Ann:RaceBoard(at(0))), true)
  H.eq(t.Ann.race.mine.home, best)
  -- A detour: the whole stock once round is no way.
  local st = at(0)
  for _ = 1, #st.stock + 1 do step(st, "D"); H.eq((t.Ann:RaceBoard(st)), true) end
  t.board.Ann, t.played.Ann = st, 0
  t.play("Ann")
  local straight = {}
  for i, word in ipairs(STEPS) do straight[i] = word == "D" and "draw" or word:gsub(":%d+", "") end
  H.eq(t.Ann.race.moves, Race.Pack(straight))
  t.run(2)
  t.agree("win", "solved")
end)

H.test("two moves at once, or the Hearthstone, are not taken", function()
  local t = line()
  t.start()
  local st = Solitaire.Deal(SEED, 1)
  Solitaire.Hearthstone(st)
  H.eq({ t.Ann:RaceBoard(st) }, { false, "not one move" })
  t.play("Ann", 1)
  local before = Solitaire.Save(t.board.Ann)
  for _, jump in ipairs({ { 2, 3 }, { 2, 6 }, { 5, 7 } }) do -- two draws; draws and a card home; a draw and a move
    local ahead = Solitaire.Load(before)
    for i = 2, jump[1] - 1 do step(ahead, STEPS[i]); H.eq((t.Ann:RaceBoard(ahead)), true) end
    for i = jump[1], jump[2] do step(ahead, STEPS[i]) end
    H.eq({ t.Ann:RaceBoard(ahead) }, { false, "not one move" })
    H.eq((t.Ann:RaceBoard(Solitaire.Load(before))), true)
  end
  H.eq({ t.Ann:RaceBoard(Solitaire.Load(before)) }, { true })
end)

H.test("solving it wins on both sides; the end is confirmed and then silent", function()
  for _, delay in ipairs({ 0.1, 1 }) do
    local t = line({ delay = delay, settle = 6 })
    t.start()
    t.run(100)
    t.play("Bob", stepsFor(30))
    t.run(100)
    t.play("Ann")
    H.eq({ t.Ann.phase, t.Ann.race.mine.ended }, { "race", "solved" })
    t.run(4 * delay)
    t.agree("win", "solved")
    H.eq({ t.Bob.race.mine.ended, t.Bob.race.mine.home, t.Bob.race.theirs.home }, { "beaten", t.Bob.race.mine.home, 52 })
    H.eq(t.Bob.race.theirs.time, t.Ann.race.mine.time)
    local data = t.events.Ann[#t.events.Ann].data
    H.eq({ data.game, data.home, data.theirHome, data.secs }, { "race", 52, t.Bob.race.mine.home, t.Ann.race.mine.time })
    local n = #t.sent
    t.run(100)
    H.eq(#t.sent, n)
  end
end)

H.test("near-simultaneous finishes, either one first: the smaller own time wins on both sides", function()
  for _, gap in ipairs({ 0.2, 0.5, 0.9 }) do
    for _, first in ipairs({ "Ann", "Bob" }) do
      local second = first == "Ann" and "Bob" or "Ann"
      local t = line({ delay = 1, settle = 6 })
      t.start()
      t.play("Ann", #STEPS - 1); t.play("Bob", #STEPS - 1)
      t.run(200)
      t.play(first)
      t.run(gap) -- the other's Finish is still on its way
      H.eq(t[second].race.theirs.ended, nil)
      t.play(second)
      H.eq(t[second].race.mine.ended, "solved")
      t.run(5)
      local a, b = t.Ann.race.mine.time, t.Bob.race.mine.time
      t.agree(a < b and "win" or a > b and "loss" or "draw", "solved")
    end
  end
end)

H.test("their finish reaches me before my own clock is there: I may still be first", function()
  -- Bob's race starts late (his first messages were slow), so his clock is behind.
  local t = line({ delay = function(m) return m.from == "Ann" and m.type == "SHOW" and 2.5 or 0.1 end, settle = 6 })
  t.start()
  t.play("Ann", #STEPS - 1); t.play("Bob", #STEPS - 1)
  t.run(100)
  t.play("Ann")
  t.run(1)
  H.eq({ t.Bob.race.theirs.ended, t.Bob.race.mine.ended }, { "solved", nil })
  H.ok(t.Bob.race:Playing())
  t.play("Bob")
  t.run(2)
  t.agree("loss", "solved")
  -- And when he does not: beaten as soon as his clock has passed her time.
  local u = line({ delay = function(m) return m.from == "Ann" and m.type == "SHOW" and 2.5 or 0.1 end, settle = 6 })
  u.start()
  u.run(100)
  u.play("Ann")
  u.run(1)
  H.eq(u.Ann.phase, "race")
  u.run(2.5)
  u.agree("win", "solved")
end)

H.test("time up: each on the own clock, more cards home, then fewer down, else a draw", function()
  for _, case in ipairs({ { 12, 9, "win" }, { 9, 12, "loss" }, { 9, 9, "draw" } }) do
    local t = line({ delay = function(m) return m.from == "Ann" and m.type == "SHOW" and 1.5 or 0.3 end, settle = 6 })
    t.start()
    t.play("Ann", stepsFor(case[1])); t.play("Bob", stepsFor(case[2]))
    t.run(Race.LIMIT - 10)
    H.eq({ t.Ann.phase, t.Bob.phase }, { "race", "race" })
    t.run(12)
    t.agree(case[3], "time")
  end
end)

H.test("solved in the last second, the message comes after the other's time is up", function()
  local t = line({ delay = 1, settle = 6 })
  t.start()
  t.play("Bob", stepsFor(40)); t.play("Ann", #STEPS - 1)
  while t.Ann.race:Left() > 0.35 do t.run(0.1) end
  t.play("Ann")
  H.eq(t.Ann.race.mine.ended, "solved")
  t.run(6)
  H.eq(t.Bob.race.mine.ended, "time")
  t.agree("win", "solved")
end)

H.test("I'm done: the other wins by passing it, not by reaching it", function()
  local t = line()
  t.start()
  t.play("Ann", stepsFor(20)); H.eq(t.Ann:RaceDone(), true)
  t.run(1)
  H.eq({ t.Bob.race.theirs.ended, t.Bob.race.theirs.home, t.kinds("Bob").theyEnded }, { "done", 20, 1 })
  H.eq({ t.Ann:RaceDone(), (t.Ann:RaceBoard(t.board.Ann)) }, { false, false })
  t.play("Bob", stepsFor(20)); t.run(120)
  H.eq({ t.Ann.phase, t.Bob.phase }, { "race", "race" })
  local st, i = Solitaire.Deal(SEED, 1), 0
  repeat i = i + 1; step(st, STEPS[i]) until Race.Better({ home = Solitaire.Home(st), down = Solitaire.Down(st) }, t.Ann.race.mine)
  t.play("Bob", i); t.run(1)
  t.agree("loss", "done")
end)

H.test("both done ends it at once, also when they say it at the same moment", function()
  for _, wait in ipairs({ 0, 5 }) do
    local t = line({ delay = 0.5 })
    t.start()
    t.play("Ann", stepsFor(20)); t.play("Bob", stepsFor(15))
    t.Ann:RaceDone(); t.run(wait); t.Bob:RaceDone()
    t.run(2)
    t.agree("win", "done")
  end
end)

H.test("one is done and the time runs out for the other", function()
  local t = line()
  t.start()
  t.play("Ann", stepsFor(20)); t.play("Bob", stepsFor(15)); t.Ann:RaceDone()
  t.run(Race.LIMIT + 3)
  t.agree("win", "done")
end)

H.test("Surrender and closing lose, also after I'm done; both at once is a draw", function()
  local t = line()
  t.start(); t.play("Ann", stepsFor(20))
  H.eq(t.Ann:Surrender(), true)
  H.eq(t.Ann:Surrender(), false)
  t.run(1); t.agree("loss", "surrender")
  t = line(); t.start(); t.play("Ann", stepsFor(20)); t.Ann:RaceDone(); t.run(1)
  t.Ann:Close(); t.run(1); t.agree("loss", "surrender")
  t = line({ delay = 0.5 }); t.start(); t.Ann:Surrender(); t.Bob:Surrender(); t.run(3)
  t.agree("draw", "surrender")
  t = line({ delay = 0.5 }); t.start(); t.play("Bob", stepsFor(15)); t.play("Ann", stepsFor(20)); t.run(1)
  t.Ann:RaceDone(); t.Bob:RaceDone(); t.Ann:Surrender(); t.run(5) -- her "done" would have won
  t.agree("loss", "surrender")
end)

H.test("a solved race cannot be given up any more", function()
  local t = line({ delay = 1, settle = 6 })
  t.start(); t.play("Ann")
  H.eq({ t.Ann:Surrender(), t.Ann:Close() }, { false, false })
  t.run(5); t.agree("win", "solved")
end)

-- A bad line ----------------------------------------------------------------------------------------

H.test("every message doubled: the same race", function()
  local t = line({ double = true })
  t.start(); t.play("Ann", stepsFor(5)); t.run(5); t.play("Bob"); t.run(5)
  t.agree("loss", "solved")
  t.run(20)
  local n = #t.sent
  t.run(60)
  H.eq(#t.sent, n) -- nobody answers for ever
end)

H.test("any single message lost after the Challenge: the race is played and both agree", function()
  local whole = line()
  local function play(t)
    t.start(); t.play("Ann", stepsFor(9)); t.run(12); t.play("Bob"); t.run(60)
  end
  play(whole)
  local tried = 0
  for n = 3, #whole.sent do -- 1 and 2 are CHAL and ACC
    if whole.sent[n].type ~= "RUN" then
      local t = line({ settle = 9, lose = function(m) return m.n == n end })
      play(t)
      t.agree("loss", "solved")
      tried = tried + 1
    end
  end
  H.ok(tried >= 8, tried .. " messages")
end)

H.test("a fifth of all messages lost, any delay, out of order: both agree, whoever wins", function()
  local results = {}
  for seed = 1, 60 do
    local rnd = H.rng(seed)
    local t = line({ seed = seed, settle = 45, double = seed % 3 == 0, delay = function() return 0.1 + rnd() end,
      lose = function(m) return m.type ~= "CHAL" and m.type ~= "ACC" and rnd() < 0.2 end })
    t.start()
    local a, b = stepsFor(10 + math.floor(rnd() * 20)), stepsFor(10 + math.floor(rnd() * 20))
    t.play("Ann", a); t.play("Bob", b)
    t.run(20)
    local how = seed % 5
    if how == 0 then t.play("Ann"); t.run(rnd()); t.play("Bob")
    elseif how == 1 then t.Ann:RaceDone(); t.run(rnd() * 5); t.Bob:RaceDone()
    elseif how == 2 then t.Bob:RaceDone(); t.run(1); t.Bob:Surrender()
    elseif how == 3 then t.play("Bob")
    else t.run(Race.LIMIT) end
    t.run(100)
    t.agree(t.Ann.result, t.Ann.endReason)
    H.ok(t.Ann.result ~= "calledoff", "called off: " .. tostring(t.Ann.endReason))
    results[t.Ann.result] = (results[t.Ann.result] or 0) + 1
  end
  H.ok(results.win and results.loss)
end)

H.test("a throttled line: the result arrives late and is the same", function()
  local t = line({ delay = function(m) return m.type == "MOV" and 5 or 0.2 end })
  t.start(); t.play("Bob"); t.run(3)
  H.eq({ t.Ann.race.theirs.ended, t.Ann.race.mine.ended }, { "solved", nil }) -- not believed before the moves are here
  t.run(10); t.agree("loss", "solved")
end)

H.test("silence: called off after a minute, the other one too once he is back", function()
  local dead = false
  local t = line({ lose = function() return dead end })
  t.start(); t.run(20); dead = true
  t.run(Race.SILENCE - 15)
  H.eq(t.Ann.phase, "race")
  t.run(20)
  t.agree("calledoff", "noresponse")
end)

H.test("a one-way line for 40 s: nobody guesses, both have the result once it is back", function()
  -- Bob solves; whatever Ann says from then on gets lost for 40 s, Bob's words arrive.
  local from
  local t = line({ lose = function(m, all) return from and m.from == "Ann" and all.clock < from + 40 end })
  t.start(); t.run(5); from = t.clock
  t.play("Bob"); t.run(30)
  H.eq({ t.Ann.phase, t.Ann.race.mine.ended, t.Bob.phase }, { "race", "beaten", "race" })
  t.run(20)
  t.agree("loss", "solved")
end)

H.test("both give up while it takes 11 s to say so, on one way or on both: a draw for both", function()
  for _, from in ipairs({ "Ann", "Bob", "" }) do
    local t = line({ delay = function(m) return m.type == "FIN" and (from == "" or m.from == from) and 11 or 0.1 end })
    t.start(); t.Ann:Surrender(); t.Bob:Surrender(); t.run(40)
    t.agree("draw", "surrender")
  end
end)

H.test("an old Final that comes after the end changes nothing", function()
  -- Bob stops and gives up at once; his "stopped" arrives last.
  local t = line({ delay = function(m) return m.text:find("|FIN|%d+|d|") and 3 or m.type == "FIN" and m.from == "Ann" and 0.5 or 0.1 end })
  t.start(); t.play("Bob", stepsFor(9)); t.Bob:RaceDone(); t.Bob:Surrender()
  t.run(0.5) -- Ann has hers and his confirmation, he waits
  H.eq(t.Ann.race.theirs.ended, "gaveup")
  t.run(5)
  t.agree("win", "surrender")
  local n = #t.sent
  t.Ann:Receive("Bob", Protocol.Encode("FIN", t.Ann.id, "d", 9, 9, 100, 0))
  H.eq(#t.sent, n)
end)

H.test("no answer to giving up: called off for both, not a guess", function()
  local dead = false
  local t = line({ lose = function(m) return dead and m.from == "Bob" end })
  t.start(); dead = true
  t.Ann:Surrender(); t.run(Race.GIVE_UP_WAIT - 1)
  H.eq(t.Ann.phase, "race")
  t.run(3)
  t.agree("calledoff", "unconfirmed")
end)

H.test("both give up and one reloads at once: called off for both", function()
  local t = line()
  t.start(); t.Ann:Surrender(); t.Bob:Surrender(); t.Ann:CallOff("left"); t.run(3)
  t.agree("calledoff", "left")
end)

H.test("a solver's moves lost: said again until they are there; never there: called off, no endless race", function()
  local lost = 0
  local t = line({ lose = function(m) if m.type == "MOV" and lost < 5 then lost = lost + 1 return true end end })
  t.start(); t.play("Ann"); t.run(25)
  t.agree("win", "solved")
  t = line({ lose = function(m) return m.type == "MOV" end })
  t.start(); t.run(5); t.play("Ann"); t.run(Race.CONFIRM_WAIT + 2)
  t.agree("calledoff", "unconfirmed")
end)

H.test("a lost acceptance is said again with the start: the race begins", function()
  local lost
  local t = line({ lose = function(m) if m.type == "ACC" and not lost then lost = true return true end end })
  t.Ann:Challenge("Bob", "race"); t.run(1); t.Bob:AcceptChallenge(); t.run(Session.START_REPEAT + 1)
  H.eq({ t.Ann.phase, t.Bob.phase, t.count("ACC") }, { "race", "race", 2 })
end)

H.test("an acceptance that never arrives, or too late: the challenged player is free soon", function()
  local t = line({ lose = function(m) return m.type == "ACC" end })
  t.Ann:Challenge("Bob", "race"); t.run(1); t.Bob:AcceptChallenge(); t.run(Session.START_WAIT + 2)
  H.eq({ t.Ann.phase, t.Bob.result }, { "idle", "calledoff" })
  H.ok(t.count("LOCK", "Bob") <= 12, t.count("LOCK", "Bob") .. " LOCKs")
  -- Withdrawn, and the word of it lost.
  t = line({ lose = function(m) return m.type == "CAN" end })
  t.Ann:Challenge("Bob", "race"); t.run(1); t.Ann:CancelChallenge(); t.Bob:AcceptChallenge(); t.run(1)
  H.eq({ t.Ann.phase, t.Bob.result, t.Bob.endReason }, { "idle", "calledoff", "late" })
end)

H.test("a reload: called off on both sides, even when the word of it gets lost", function()
  local t = line()
  t.start(); t.Bob:CallOff("left"); t.run(1)
  t.agree("calledoff", "left")
  t = line({ lose = function(m) return m.type == "BYE" and m.n < 30 and m.text:find("|gone") end })
  t.start()
  t.Bob = Session.New({ me = "Bob", now = function() return t.clock end, random = H.rng(8),
    send = function(to, text) t[to]:Receive("Bob", text) end })
  t.run(12)
  H.eq({ t.Ann.result, t.Ann.endReason, t.Bob.phase }, { "calledoff", "left", "idle" })
end)

H.test("a reload once the race is decided keeps the result", function()
  local t = line({ delay = 0.5 })
  t.start(); t.play("Ann"); t.run(0.6)
  H.eq({ t.Bob.phase, t.Bob.race.settled ~= nil }, { "race", true })
  H.eq(t.Bob:CallOff("left"), true)
  t.run(3)
  t.agree("win", "solved")
end)

-- Cheating -------------------------------------------------------------------------------------------

H.test("a forged finish: called off on both sides, nobody stops playing for it", function()
  local function final(t, moves, home)
    local id = t.Bob.id
    local parts = #moves > 0 and 1 or 0
    t.Bob:Receive("Ann", Protocol.Encode("FIN", id, "s", home or 52, 0, 100, parts))
    if parts == 1 then t.Bob:Receive("Ann", Protocol.Encode("MOV", id, 1, 1, moves)) end
    t.run(1)
  end
  local good = line(); good.start(); good.play("Ann"); local moves = good.Ann.race.moves
  for _, case in ipairs({ { moves:sub(1, -2) }, { "" }, { "~~~" }, { moves, 51 }, { moves:sub(2) } }) do
    local t = line(); t.start(); t.run(20)
    final(t, case[1], case[2])
    t.agree("calledoff", "cheat")
  end
  local t = line(); t.start(); t.run(20)
  t.Bob:Receive("Ann", Protocol.Encode("FIN", t.Bob.id, "s", 52, 0, 100, 1))
  H.ok(t.Bob.race:Playing()) -- the moves are missing: he plays on
end)

H.test("another deal on the other side (another version of the list): called off as desync at the start", function()
  local t = line()
  t.Ann:Challenge("Bob", "race"); t.run(1); t.Bob:AcceptChallenge()
  local n, deals = 0, ns.Deals
  ns.Deals = { Race = function() n = n + 1 return SEED + n end }
  t.run(2)
  ns.Deals = deals
  t.agree("calledoff", "desync")
end)

H.test("messages of another race or player change nothing", function()
  local t = line()
  t.start()
  t.Ann:Receive("Cid", Protocol.Encode("FIN", t.Ann.id, "g", 0, 21, 100, 0))
  t.Ann:Receive("Bob", Protocol.Encode("FIN", "00000000", "g", 0, 21, 100, 0))
  H.eq({ t.Ann.phase, t.Ann.race.theirs.ended }, { "race", nil })
end)

-- Around it ---------------------------------------------------------------------------------------------

H.test("a rematch deals anew; the last race stays to look at until then", function()
  local t = line()
  t.start(); t.play("Ann"); t.run(2)
  local old = t.Ann.race
  t.Ann:Rematch(); t.run(1)
  H.eq({ t.Bob.incoming.rematch, t.Ann.race == old }, { true, true })
  t.Bob:Rematch(); t.run(2)
  H.eq({ t.Ann.phase, t.Bob.phase, t.Ann.race ~= old, t.Ann.race.mine.home }, { "race", "race", true, 0 })
  t.run(4); t.board.Bob, t.played.Bob = Solitaire.Deal(SEED, 1), 0
  t.play("Bob"); t.run(2)
  H.eq({ t.Ann.result, t.Bob.result }, { "loss", "win" })
end)

H.test("an older client declines the race with version", function()
  local old = H.loadCore()
  local answer
  local bob = old.Session.New({ me = "Bob", now = function() return 1 end, send = function(_, text) answer = text end })
  local get = old.Games.Get
  old.Games.Get = function(key) return key ~= "race" and get(key) or nil end
  bob:Receive("Ann", Protocol.Encode("CHAL", "12345678", "race"))
  H.eq({ answer, bob.phase }, { "2|DEC|12345678|version", "idle" })
end)

H.test("the Stats count it as game race, with the cards home", function()
  local s = ns.Stats.Open({})
  s:Record({ result = "win", game = "race", opponent = "Bob", rounds = 0, time = 5, home = 52, theirHome = 17, secs = 312.5 })
  local games = s:Games()
  H.eq(games[#games], { game = "race", w = 1, l = 0, d = 0, games = 1 })
  local r = s:Recent()[1]
  H.eq({ r.game, r.home, r.theirHome, r.secs }, { "race", 52, 17, 312.5 })
end)

H.test("Practice: the Training Dummy really plays the deal, at a person's speed, to an end", function()
  local ended = {}
  for i, seed in ipairs({ SEED, 114339, 777, 4242 }) do
    local deals = ns.Deals
    ns.Deals = { Race = function() return seed end }
    local t = line({ seed = i })
    local dummy = Practice.New(t.Bob, H.rng(i))
    t.each = function()
      while dummy:Think() do end -- every frame in the client
      dummy:Tick(t.clock + 5000)
    end
    t.Ann:Challenge("Bob", "race"); t.run(5)
    H.eq(t.Ann.phase, "race")
    t.run(60)
    H.ok(t.Bob.race.mine.home > 0 or t.Bob.race.mine.down < 21)
    H.ok(dummy.board.moves >= 20 and dummy.board.moves <= 40, "moves in a minute: " .. dummy.board.moves)
    t.run(Race.LIMIT)
    ns.Deals = deals
    ended[t.Bob.race.mine.ended] = true
    t.agree("loss", t.Ann.endReason)
    H.eq(t.Ann.race.theirs.home, t.Bob.race.mine.home)
    print(string.format("       seed %d: %s, %d home, %d moves, %d s", seed, t.Bob.race.mine.ended, t.Bob.race.mine.home,
      dummy.board.moves, t.Bob.race.mine.time))
  end
end)

-- The deal that needs the longest search: 105962 after 95 moves by the hints.
local function hardBoard()
  local st = Solitaire.Deal(105962, 1)
  for _ = 1, 95 do
    local h = Solitaire.Hint(st)
    if h.draw then Solitaire.Draw(st) else Solitaire.Move(st, h.from, h.n, h.to) end
  end
  return st
end

-- What fn() costs in the interpreter, in 1000 instructions (the client has no compiler).
local function cost(fn)
  if jit then jit.off(); jit.flush() end
  local n = 0
  debug.sethook(function() n = n + 1 end, "", 1000)
  local ok, err = pcall(fn)
  debug.sethook()
  if jit then jit.on() end
  assert(ok, err)
  return n
end

H.test("Practice: no single tick or step of the Dummy is a long one", function()
  local deals, now = ns.Deals, 300
  ns.Deals = { Race = function() return 105962 end }
  local s = Session.New({ me = "Dummy", now = function() return now end, send = function() end })
  s.game, s.phase, s.seat, s.id, s.opponent, s.duel = "race", "class", 1, "12345678", "Ann", Race.Start("1", "2")
  s:_startRace()
  ns.Deals = deals
  local dummy = Practice.New(s, function() return 0.9 end)
  dummy:Tick(now)
  now = now + 100
  dummy.board = hardBoard()
  if Solitaire.HintSteps then dummy.hint = Solitaire.HintSteps(dummy.board) end
  local whole, most, steps = cost(function() Solitaire.Hint(hardBoard()) end), 0, 0
  local moves = dummy.board.moves
  repeat
    most = math.max(most, cost(function() dummy:Tick(now) end))
    steps = steps + 1
  until dummy.board.moves > moves or s.race.mine.ended or steps > 20000
  H.ok(most < 40, "one tick: " .. most .. "k instructions, the whole hint " .. whole .. "k")
  H.ok(steps > 100, steps .. " steps")
end)

H.test("the hint in steps is the hint", function()
  for _, seed in ipairs({ SEED, 4242, 105962 }) do
    local st = Solitaire.Deal(seed, 1)
    for _ = 1, 110 do
      local h, steps = Solitaire.Hint(st), Solitaire.HintSteps(st)
      while steps:Step() do end
      H.eq({ steps.done, steps.hint }, { true, h })
      if not h then break end
      if h.draw then Solitaire.Draw(st) else Solitaire.Move(st, h.from, h.n, h.to) end
    end
  end
end)

-- The result in words (UI/SolitaireRail.lua) --------------------------------------------------------------

H.test("the reason always fits how both ended and the counts shown", function()
  local ui = setmetatable({ Style = { COLOR = {}, Short = function(name) return name end },
    Duel = { RESULT = { win = { "VICTORY" }, loss = { "DEFEAT" }, draw = { "DRAW" }, calledoff = { "CALLED OFF" } } },
    SolitaireWindow = { Clock = function(secs) return math.floor(secs) .. "s" end } }, { __index = ns })
  assert(loadfile("UI/SolitaireRail.lua"))("OmnyForever_Arcade", ui)
  local function said(session)
    local _, _, text = ui.SolitaireRail.Result(session)
    return text:match("^[^\n]*")
  end
  local function final(ended, home, down, time) return { ended = ended, home = home, down = down, time = time or 100 } end
  local cases = {
    { final("gaveup", 16, 3), final("gaveup", 5, 9), "You both gave up.", "You both gave up." },
    { final("gaveup", 16, 3), final("beaten", 5, 9), "You gave up.", "Ann gave up." },
    { final("done", 5, 9), final("time", 5, 9), "You stopped, and Bob ran out of time. The same count for both.",
      "Ann stopped, and you ran out of time. The same count for both." },
    { final("done", 6, 9), final("time", 5, 9), "You stopped, and Bob ran out of time.", "Ann stopped, and you ran out of time." },
    { final("done", 6, 9), final("done", 5, 9), "You both stopped.", "You both stopped." },
    { final("time", 6, 9), final("time", 6, 9), "Time is up. The same count for both.", "Time is up. The same count for both." },
    { final("done", 6, 9), final("beaten", 7, 9), "Bob passed your count.", "You passed the count of Ann." },
    { final("solved", 52, 0, 90), final("beaten", 7, 9), "You solved it in 90s.", "Ann solved it in 90s." },
    { final("solved", 52, 0, 90), final("solved", 52, 0, 95), "You solved it in 90s, Bob in 95s.", "You solved it in 95s, Ann in 90s." },
    { final("solved", 52, 0, 90), final("solved", 52, 0, 90), "Both solved it in 90s.", "Both solved it in 90s." },
  }
  for _, c in ipairs(cases) do
    local winner, why = Race.Judge(c[1], c[2])
    local function session(seat)
      return { result = winner == "draw" and "draw" or winner == seat and "win" or "loss", endReason = why,
        opponent = seat == 1 and "Bob" or "Ann", race = { mine = c[seat], theirs = c[3 - seat] } }
    end
    H.eq({ said(session(1)), said(session(2)) }, { c[3], c[4] })
  end
  H.eq(said({ result = "calledoff", endReason = "unconfirmed", opponent = "Bob" }), "Called off: the result could not be confirmed.")
end)
