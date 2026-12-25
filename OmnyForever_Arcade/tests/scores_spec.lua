local H = require("harness")
local ns = H.loadAll()
local Stats, Others, Protocol, Lobby, Book = ns.Stats, ns.Others, ns.Protocol, ns.Lobby, ns.Book

print("Scores per game, and the scores of others")

local function duel(s, result, game, detail, time, opponent)
  return s:Record({ result = result, game = game, opponent = opponent or "Bob Stone", rounds = 5, time = time or 1, detail = detail })
end

H.test("a game keeps the wins in a row, the best run, the last time and what is worth knowing", function()
  local s = Stats.Open({})
  for i, result in ipairs({ "win", "win", "loss", "win", "draw", "win" }) do duel(s, result, "shove", { turns = result == "win" and 20 - i or nil }, i * 10) end
  local r = s:Of("shove")
  H.eq({ r.w, r.l, r.d, r.games, r.run, r.best, r.last, r.turns }, { 4, 1, 1, 6, 1, 2, 60, 14 })
  H.eq(s:Of("boom"), { w = 0, l = 0, d = 0, games = 0, run = 0, best = 0 })
end)

H.test("numbers add up as declared: the least, the most, the sum; anything else is no number", function()
  local s = Stats.Open({})
  duel(s, "win", "hockey", { goals = 3, margin = 2 })
  duel(s, "win", "hockey", { goals = 3, margin = 1 })
  duel(s, "loss", "hockey", { goals = 1, margin = "x", chickens = 7 })
  local r = s:Of("hockey")
  H.eq({ r.goals, r.margin, r.chickens }, { 7, 2, nil })
  for key, list in pairs(Stats.FIELDS) do
    local seen = { w = true, l = true, d = true, games = true, run = true, best = true, last = true }
    for _, f in ipairs(list) do
      H.ok(not seen[f.key] and f.name and f.head and (f.keep == "min" or f.keep == "max" or f.keep == "sum"), key .. "." .. f.key)
      seen[f.key] = true
    end
  end
end)

H.test("a round at a table: its numbers, and a line in Recent with names and places", function()
  local s = Stats.Open({}, function() return 77 end)
  local round = { place = 2, names = { { name = "Bob Stone", place = 1 }, { name = "Omny Bonk", place = 2, me = true } } }
  s:RecordTable("demon", "loss", { points = 21, emptied = 0 }, round)
  s:RecordTable("demon", "win", { points = 34, emptied = 1 })
  s:RecordTable("demon", "win")
  local r = s:Of("demon")
  H.eq({ r.w, r.l, r.points, r.emptied, r.last, r.run }, { 2, 1, 34, 1, 77, 2 })
  H.eq(s:Totals().games, 0) -- not in the totals of the games for two
  H.eq(s:TableTotals(), { w = 2, l = 1, d = 0, games = 3 })
  local recent = s:Recent()
  H.eq({ #recent, recent[3].game, recent[3].place, recent[3].names[1], recent[3].time, recent[3].detail.points }, { 3, "demon", 2, { name = "Bob Stone", place = 1 }, 77, 21 })
  H.eq(s:Streak(), nil) -- the streak is that of the games for two
  duel(s, "win", "boom")
  s:RecordTable("demon", "loss")
  duel(s, "win", "boom")
  H.eq({ s:Streak(), #s:Recent("boom"), #s:Recent("demon") }, { "W2", 2, 4 })
end)

H.test("Crazy Murlocs: rounds and matches; a game nobody knows yet does no harm", function()
  local s = Stats.Open({})
  s:RecordTable("murlocs", "win", { left = 0, forgot = 1, hit = 4, turns = 30 })
  s:RecordTable("murlocs", "loss", { left = 31, forgot = 2, hit = 6, turns = 30 })
  s:RecordTable("murlocs", "win", { points = 104, forgot = 0, hit = 2, turns = 130 })
  local r = s:Of("murlocs")
  H.eq({ r.w, r.l, r.matches, r.points, r.forgot, r.hit }, { 2, 1, 1, 104, 3, 6 })
  s:RecordTable("newgame", "win", { stars = 3 })
  H.eq(s:Of("newgame").w, 1)
  local has = {}
  for _, key in ipairs(s:Keys()) do H.ok(not has[key], key .. " twice"); has[key] = true end
  H.ok(has.murlocs and has.demon and has.group and has.race and has.shove and has.newgame)
  H.eq(Stats.Name("murlocs"), "Crazy Murlocs")
  H.ok(Stats.Name("race") ~= Stats.Name("group"))
  H.eq(Stats.Name("newgame"), "newgame")
end)

H.test("each game keeps its last ten results, whatever is played a lot", function()
  local s = Stats.Open({})
  for i = 1, 12 do duel(s, "win", "cards", nil, i) end
  for i = 1, 40 do duel(s, "loss", "boom", nil, 100 + i) end
  H.eq({ #s:Recent("cards"), #s:Recent("boom"), s:Recent("cards")[1].time, #s:Recent() }, { 10, 20, 12, 30 })
  H.eq(s:Streak(), "L20")
end)

H.test("an old database: nothing gets lost, the runs come from the last results", function()
  local db = { stats = { w = 3, l = 1, d = 0, byClass = { MAGE = { w = 1, l = 0, d = 0 } }, byOpponent = { Bob = { w = 3, l = 1, d = 0, last = 9 } },
    byGame = { shove = { w = 3, l = 1, d = 0 }, junk = 4 }, tables = { group = { w = 2, l = 5, d = 1 }, demon = 3 },
    recent = { { result = "win", game = "shove", rounds = 1, time = 40 }, { result = "win", game = "shove", rounds = 9, time = 30 },
      { result = "loss", game = "shove", rounds = 9, time = 20 }, { result = "win", game = "shove", rounds = 9, time = 10 } } } }
  local s = Stats.Open(db)
  local r = s:Of("shove")
  H.eq({ r.w, r.l, r.run, r.best, r.last, r.turns }, { 3, 1, 2, 2, 40, nil }) -- how a win came about was not kept: no fewest turns
  H.eq({ s:Of("group").w, s:Of("group").l, s:Of("group").d, #s:Recent(), s:Totals().w, s:Opponents()[1].games }, { 2, 5, 1, 4, 3, 4 })
  duel(s, "win", "shove", { turns = 8 }, 50)
  r = Stats.Open(db):Of("shove") -- a second time nothing is taken over again
  H.eq({ r.w, r.run, r.best, r.turns, r.last }, { 4, 3, 3, 8, 50 })
end)

-- What the games say of a round --------------------------------------------------------------------

H.test("the games for two: turns of a real win only, goals always", function()
  local shove, hockey, race = ns.Games.Get("shove"), ns.Games.Get("hockey"), ns.Games.Get("race")
  local state = { round = 13, winner = 2 }
  H.eq({ shove.Detail(state, 2, { usual = true }).turns, shove.Detail(state, 1, { usual = true }).turns, shove.Detail(state, 2, { usual = true, gaveUp = true }).turns,
    shove.Detail(state, 2, {}).turns }, { 12 })
  H.eq(hockey.Detail({ round = 9, score = { 1, 3 }, winner = 2 }, 2, {}), { goals = 3, margin = 2 })
  H.eq(hockey.Detail({ round = 9, score = { 1, 3 }, winner = 2 }, 1, {}), { goals = 1 })
  H.eq(race.Detail({}, 1, { run = { mine = { home = 52, ended = "solved", time = 312.5 } } }), { home = 52, solved = 1, secs = 312.5 })
  H.eq(race.Detail({}, 1, { run = { mine = { home = 17, ended = "beaten", time = 300 } } }), { home = 17, solved = 0 })
end)

H.test("the games at a table", function()
  local m = { me = 2, known = { { home = 52, how = "s", time = 200 }, { home = 52, how = "s", time = 240.25 } } }
  H.eq(ns.GroupRace.Detail(nil, m), { home = 52, solved = 1, secs = 240.25 })
  m.me, m.known[1].how = 1, "g"
  H.eq(ns.GroupRace.Detail(nil, m), { home = 52, solved = 0 })
  local mid = { cnt = { 12, 9 }, dem = { 0, 4 } }
  H.eq(ns.Middle.Detail(nil, { me = 1, mid = mid, set = { cards = 13 } }), { points = 38, emptied = 1 })
  H.eq(ns.Middle.Detail(nil, { me = 2, mid = mid, set = { cards = 13 } }), { points = 27, emptied = 0 })
end)

-- The scores as they travel ------------------------------------------------------------------------------

local function full()
  local g = { w = 123, l = 45, d = 6, games = 174, run = 7, best = 22, last = 1798000000 }
  local scores = { class = "PALADIN", games = {}, solo = {}, daily = { solved = 60, moves = 9000, par = 8400, best = -12, secs = 185 }, dailies = {} }
  for key, list in pairs(Stats.FIELDS) do
    local r = {}
    for k, v in pairs(g) do r[k] = v end
    for i, f in ipairs(list) do r[f.key] = 100 * i end
    scores.games[key] = r
  end
  for _, v in ipairs(Book.VARIANTS) do scores.solo[v.key] = { played = 200, won = 100, bestMoves = 98, bestTime = 252 } end
  for n = 1, 60 do scores.dailies[n] = { moves = 100 + n, secs = 300 + n } end
  return scores
end

H.test("packed and read again they are the same; every message fits", function()
  local scores = full()
  local parts, dailies = Others.Pack(scores, 1798000000), Others.PackDailies(scores.dailies)
  H.ok(#parts <= 5, #parts .. " parts")
  for i, part in ipairs(parts) do H.ok(#Protocol.Encode("STA", 1798000000, i, #parts, part) <= 255) end
  for _, list in ipairs(dailies) do H.ok(#Protocol.Encode("DYS", list) <= 255) end
  local back = Others.Unpack(parts, 1798000000)
  back.dailies = {}
  for _, list in ipairs(dailies) do for n, r in pairs(Others.UnpackDailies(list, 60)) do back.dailies[n] = r end end
  H.eq(back, scores)
  H.eq(Others.PackDailies(scores.dailies)[1]:match("^%d+"), "60") -- the newest first
end)

H.test("what a later version adds is skipped, what is nonsense too", function()
  local s = Others.Unpack({ "shove:3.2.0.1.2.1.9.77.88,chess:1.2.3,k9:1.1,ship.x:4", "boom:1.!.0,hockey:-4.1,cards:zzzzzzzzz,demon,:,me:mage,k1:5.4" }, 100)
  H.eq(s.games, { shove = { w = 3, l = 2, d = 0, games = 5, run = 1, best = 2, last = 1, turns = 9, xp = 140 } }) -- capped: no more than these results can bring
  H.eq({ s.class, s.solo.k1 }, { nil, { played = 5, won = 4 } })
  H.eq(Others.Unpack({ "shove:1.0.0.0.0.zzzzz" }, 100).games.shove.last, 100) -- nobody played in the future
  H.eq(Others.Unpack({ "shove:0.0.0" }, 100).games, {})
  H.eq(Others.Unpack({ "k1:4.9" }, 100).solo, {}) -- more solved than played
  H.eq(Others.UnpackDailies("3~120~400,99~1~1,0~1~1,4~0~5,5~x~1,6~100,7~130~60~9", 10), { [3] = { moves = 120, secs = 400 }, [7] = { moves = 130, secs = 60 } })
end)

H.test("mine: the games, Solitaire and the dailies in one", function()
  OmnyArcadeDB = {}
  local s = Stats.Open({})
  duel(s, "win", "shove", { turns = 9 })
  Book.Played("k1"); Book.Solved("k1", 120, 300.5)
  local _, par1 = ns.Deals.Daily(1)
  local _, par3 = ns.Deals.Daily(3)
  Book.DailySolved(1, par1 + 10, 300); Book.DailySolved(3, par3 - 4, 200)
  local mine = Others.Mine(s, "MAGE")
  H.eq({ mine.class, mine.games.shove.turns, mine.games.boom, mine.solo.k1.won, mine.solo.s1 }, { "MAGE", 9, nil, 1, nil })
  H.eq(mine.daily, { solved = 2, moves = par1 + par3 + 6, par = par1 + par3, best = -4, secs = 200 })
  H.eq(mine.dailies[3], { moves = par3 - 4, secs = 200 })
  H.eq(Others.Mine(Stats.Open({}), "MAGE").daily, mine.daily)
  OmnyArcadeDB = nil
end)

-- Asking and answering -------------------------------------------------------------------------------------

-- Clients whose whispers take 0.2 s; w.lose(from, to, type) true: that one gets lost.
local function world()
  local w = { t = 5000, clients = {}, wire = {}, log = {} }
  function w.add(name, share)
    local c = { name = name, db = {}, scores = { class = "MAGE", games = {}, solo = {}, dailies = {} }, share = share ~= false }
    function c.open()
      c.o = Others.New({ db = c.db, now = function() return w.t end, time = function() return 1798000000 + w.t end, today = function() return 60 end,
        mine = function() return c.scores end, share = function() return c.share end,
        send = function(target, key, text)
          H.ok(#text <= 255 and key)
          w.log[#w.log + 1] = { at = w.t, from = name, to = target, type = Protocol.Decode(text).type, text = text }
          w.wire[#w.wire + 1] = { at = w.t + 0.2, from = name, to = target, text = text }
        end })
    end
    c.open()
    w.clients[name] = c
    return c
  end
  function w.step()
    w.t = w.t + 0.1
    local rest = {}
    for _, m in ipairs(w.wire) do
      local to = w.clients[m.to]
      if m.at > w.t then rest[#rest + 1] = m
      elseif to and not (w.lose and w.lose(m.from, m.to, Protocol.Decode(m.text).type)) then
        local msg = Protocol.Decode(m.text)
        if msg.type == "VER" then to.o:HeardVersion(m.from, msg.fields[2]) else to.o:Receive(m.from, msg.type, msg.fields) end
      end
    end
    w.wire = rest
  end
  function w.run(seconds, looking)
    for _ = 1, seconds * 10 do
      if looking then looking.o:Ask() end
      w.step()
    end
  end
  function w.count(kind, from)
    local n = 0
    for _, m in ipairs(w.log) do if m.type == kind and (not from or m.from == from) then n = n + 1 end end
    return n
  end
  -- What follows a PONG.
  function w.version(from, to) from.o:SendVersion(to.name, "0.6.0") end
  return w
end

local function some(n) return { class = "MAGE", games = { shove = { w = n, l = 1, d = 0, games = n + 1, run = 0, best = 1, last = 5 } }, solo = {}, dailies = { [4] = { moves = 120, secs = 300 } } } end

H.test("a player with news is asked, and not again until there are more", function()
  local w = world()
  local a, b = w.add("Ann Lee"), w.add("Bob Stone")
  b.scores = some(3)
  w.version(b, a); w.run(1)
  H.eq(w.count("ASK"), 0) -- nobody looks at scores
  w.run(3, a)
  H.eq({ w.count("ASK"), a.o:Get("bob stone").games.shove.w, a.o:Get("Bob Stone").dailies[4], a.o:Get("Bob Stone").name, a.o:Get("Bob Stone").class },
    { 1, 3, { moves = 120, secs = 300 }, "Bob Stone", "MAGE" })
  w.run(120, a)
  w.version(b, a)
  w.run(5, a)
  H.eq(w.count("ASK"), 1)
  b.scores = some(4)
  w.version(b, a); w.run(3, a)
  H.eq({ w.count("ASK"), a.o:Get("Bob Stone").games.shove.w }, { 2, 4 })
  a.open() -- a reload: they are still there
  H.eq(a.o:Get("Bob Stone").games.shove.w, 4)
end)

H.test("the number of a change grows, also when the saved data were lost", function()
  local w = world()
  local b = w.add("Bob Stone")
  local first = b.o:Rev()
  H.eq(b.o:Rev(), first)
  b.scores = some(1)
  local second = b.o:Rev()
  H.ok(second > first)
  w.t, b.db, b.scores = w.t + 50, {}, some(2)
  b.open()
  H.ok(b.o:Rev() > second)
end)

H.test("one after the other, never two in two seconds; who does not answer only once a minute", function()
  local w = world()
  local a = w.add("Ann Lee")
  local names = { "Bob Stone", "Cid Moss", "Dee Fox", "Eve Hart" }
  for i, name in ipairs(names) do
    local c = w.add(name)
    c.scores = some(i)
  end
  w.lose = function(_, to, kind) return kind == "ASK" and to == "Cid Moss" end
  for _ = 1, 9 do -- they go on answering PINGs
    for _, name in ipairs(names) do w.version(w.clients[name], a) end
    w.run(20, a)
  end
  local last, cid = -100, 0
  for _, m in ipairs(w.log) do
    if m.type == "ASK" then
      H.ok(m.at - last >= 2 - 1e-6, "two asks in " .. m.at - last .. " s")
      last = m.at
      if m.to == "Cid Moss" then cid = cid + 1 end
    end
  end
  H.ok(cid >= 2 and cid <= 3, cid .. " times")
  H.eq({ w.count("ASK") - cid, a.o:Get("Eve Hart").games.shove.w, a.o:Get("Cid Moss") }, { 3, 4, nil })
end)

H.test("a part got lost: nothing half, and asked again later", function()
  local w = world()
  local a, b = w.add("Ann Lee"), w.add("Bob Stone")
  b.scores = full()
  local lost = false
  w.lose = function(_, _, kind)
    if kind == "STA" and not lost then lost = true return true end
  end
  w.version(b, a); w.run(20, a)
  local got = a.o:Get("Bob Stone")
  H.ok(not got or next(got.games) == nil)
  for _ = 1, 3 do w.version(b, a); w.run(20, a) end
  H.eq(a.o:Get("Bob Stone").games, full().games)
  H.eq(a.o:Get("Bob Stone").dailies, full().dailies)
end)

H.test("sharing off: no answer, no number, and what others kept goes", function()
  local w = world()
  local a, b = w.add("Ann Lee"), w.add("Bob Stone")
  b.scores = some(3)
  w.version(b, a); w.run(3, a)
  H.ok(a.o:Get("Bob Stone"))
  b.share = false
  w.version(b, a); w.run(3, a)
  H.eq({ w.log[#w.log].text, a.o:Get("Bob Stone"), a.o:State("Bob Stone") }, { "2|VER|0.6.0|-", nil, "hidden" })
  b.o:Receive("Ann Lee", "ASK", { "0" })
  w.run(1)
  H.eq(w.count("STA"), 1)
end)

H.test("nobody can push scores, and strange words change nothing", function()
  local w = world()
  local a = w.add("Ann Lee")
  a.o:Receive("Zed", "STA", { "5", "1", "1", "shove:3.2" })
  a.o:Receive("Zed", "DYS", { "3~120~400" })
  H.eq(a.o:Get("Zed"), nil)
  a.o:HeardVersion("Zed", "7")
  a.o:Ask()
  for _, f in ipairs({ { "x", "1", "1", "shove:3.2" }, { "7", "0", "1", "shove:3.2" }, { "7", "2", "1", "shove:3.2" }, { "7", "1", "99", "shove:3.2" }, { "7", "1", "1.5", "shove:3" } }) do
    a.o:Receive("Zed", "STA", f)
  end
  H.eq(a.o:Get("Zed"), nil)
  a.o:Receive("Zed", "STA", { "7", "1", "1", "shove:3.2" })
  H.eq(a.o:Get("Zed").games.shove.w, 3)
  a.o:Receive("Zed", "ASK", { "x" })
  H.eq(w.count("STA"), 0)
  a.o:HeardVersion("Zed", "99999999999999")
  a.o:HeardVersion("Zed", "")
  H.eq(a.o:Get("Zed").games.shove.w, 3)
end)

H.test("60 players are kept, the oldest go; a broken database is mended", function()
  local w = world()
  local a = w.add("Ann Lee")
  for i = 1, 70 do
    w.t = w.t + 1
    a.o:HeardDaily("Player " .. i, 60, 100 + i, 200)
  end
  H.eq({ #a.o:List(), a.o:Get("Player 10"), a.o:Get("Player 11").dailies[60].moves }, { 60, nil, 111 })
  a.o:HeardDaily("Player 11", 61, 0, 200)
  a.o:HeardDaily("Player 11", 99, 100, 200)
  H.eq(a.o:Get("Player 11").dailies, { [60] = { moves = 111, secs = 200 } })
  a.db.others = { x = 5, bob = { name = "Bob" }, cid = { name = "Cid", at = 5, rev = 1, games = { shove = 3 }, solo = {}, dailies = {} } }
  a.open()
  H.eq({ #a.o:List(), next(a.o:Get("Cid").games) }, { 1, nil })
end)

H.test("looking somebody up: a PING; no answer, an old version, or the scores", function()
  local w = world()
  local a, b = w.add("Ann Lee"), w.add("Bob Stone")
  b.scores = some(2)
  H.eq(a.o:State("Bob Stone"), "none")
  a.o:LookUp("Bob Stone")
  H.eq({ w.log[1].text, a.o:State("bob stone") }, { "2|PING", "asking" })
  a.o:HeardPong("Bob Stone"); w.version(b, a); w.run(3, a)
  H.eq({ a.o:State("Bob Stone"), a.o:Get("Bob Stone").games.shove.w }, { "known", 2 })
  a.o:LookUp("Cid Moss")
  a.o:HeardPong("Cid Moss")
  H.eq(a.o:State("Cid Moss"), "asking")
  a.o:LookUp("Dee Fox")
  w.run(11, a)
  H.eq({ a.o:State("Cid Moss"), a.o:State("Dee Fox") }, { "old", "silent" })
end)

-- What the tab shows ------------------------------------------------------------------------------------------

H.test("everybody to compare with: me, the group with Omny Arcade, everybody heard before", function()
  local w = world()
  local a, b = w.add("Ann Lee"), w.add("Bob Stone")
  a.scores, b.scores = some(2), some(9)
  w.version(b, a); w.run(3, a)
  local list = a.o:Everybody({ { name = "Cid Moss", class = "ROGUE" }, { name = "Bob Stone", class = "PALADIN" } })
  H.eq({ #list, list[1].me, list[1].scores.games.shove.w }, { 3, true, 2 })
  local by = {}
  for _, p in ipairs(list) do by[p.name or "me"] = p end
  H.eq({ by["Bob Stone"].class, by["Bob Stone"].group, by["Bob Stone"].scores.games.shove.w, by["Cid Moss"].scores, by["Cid Moss"].state }, { "PALADIN", true, 9, nil, "none" })
end)

H.test("a table sorts by any column, what is not there last, both ways", function()
  local rows = { { n = "Cid", v = 3 }, { n = "ann", v = nil }, { n = "Bob", v = 7 }, { n = "Eve", v = 3 }, { n = "Dan" } }
  local function names(down)
    Others.Sort(rows, function(r) return r.v end, down, function(r) return r.n end)
    local out = {}
    for i, r in ipairs(rows) do out[i] = r.n end
    return table.concat(out, " ")
  end
  H.eq({ names(true), names(false) }, { "Bob Cid Eve ann Dan", "Cid Eve Bob ann Dan" })
end)

H.test("the results of a daily, best first, only once I have solved it", function()
  local me = { me = true, scores = { dailies = { [4] = { moves = 130, secs = 100 } } } }
  local list = { me, { name = "Bob", scores = { dailies = { [4] = { moves = 120, secs = 300 }, [5] = { moves = 1, secs = 1 } } } },
    { name = "Cid", scores = { dailies = { [4] = { moves = 130, secs = 90 } } } }, { name = "Dee" } }
  local rows, waiting = Others.DailyRows(list, 4)
  H.eq({ #rows, rows[1].player.name, rows[1].place, rows[2].player.name, rows[3].player.me, rows[3].place, waiting }, { 3, "Bob", 1, "Cid", true, 3, 2 })
  rows, waiting = Others.DailyRows(list, 5)
  H.eq({ #rows, waiting }, { 0, 1 })
end)

H.test("two players side by side: what either has played, the better one of a line marked", function()
  local function game(w, l, more)
    local r = { w = w, l = l, d = 0, games = w + l, run = 0, best = w }
    for k, v in pairs(more or {}) do r[k] = v end
    return r
  end
  local mine = { games = { shove = game(3, 1, { turns = 9 }), hockey = game(1, 0, { goals = 3 }) }, solo = {}, daily = { solved = 2, moves = 250, par = 240, best = -1, secs = 90 } }
  local theirs = { games = { shove = game(2, 2, { turns = 7 }) }, solo = { k1 = { played = 4, won = 1, bestMoves = 130 } } }
  local by, heads = {}, {}
  for _, row in ipairs(Others.Versus(mine, theirs, { "shove", "boom", "hockey" })) do
    if row.head then heads[#heads + 1] = row.key end
    by[row.key .. "." .. row.name] = row
  end
  H.eq(heads, { "shove", "hockey", "k1", "daily" })
  H.eq({ by["shove.Won"].mine, by["shove.Won"].theirs, by["shove.Won"].better }, { { part = 3, whole = 4 }, { part = 2, whole = 4 }, "mine" })
  H.eq({ by["shove.Fewest turns"].mine, by["shove.Fewest turns"].theirs, by["shove.Fewest turns"].better }, { 9, 7, "theirs" })
  H.eq({ by["hockey.Won"].theirs, by["hockey.Won"].better, by["hockey.Goals scored"].better }, {})
  H.eq({ by["daily.Average to par"].mine, by["daily.Average to par"].kind, by["k1.Solved"].theirs }, { 5, "average", { part = 1, whole = 4 } })
end)

H.test("how long ago, in words", function()
  local out = {}
  for i, secs in ipairs({ -5, 30, 60, 3599, 7300, 86400 * 3 + 5, 86400 * 40 }) do out[i] = Others.Ago(secs) end
  H.eq(out, { "now", "now", "1 m ago", "59 m ago", "2 h ago", "3 d ago", "40 d ago" })
end)

H.test("Lobby: the version a player has", function()
  local l = Lobby.New()
  l:HeardVersion("Bob Stone", "0.6.0-beta1")
  l:HeardVersion("Cid", "<b>|")
  l:HeardVersion("Dee", string.rep("1", 40))
  H.eq({ l:Version("bob stone"), l:Version("Cid"), l:Version("Dee") }, { "0.6.0-beta1" })
end)
