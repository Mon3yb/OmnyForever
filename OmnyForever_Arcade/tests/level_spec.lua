local H = require("harness")
local ns = H.loadAll()
local Level, Stats, Others, Book = ns.Level, ns.Stats, ns.Others, ns.Book

print("XP, levels and feats")

local function duel(s, result, game, more)
  local d = { result = result, game = game, opponent = "Bob Stone", rounds = 5, time = 1 }
  for k, v in pairs(more or {}) do d[k] = v end
  return select(2, s:Record(d))
end
local function total(s) return Level.Total(Others.Mine(s, "MAGE")) end

H.test("what a game is worth: every game of the Stats has a value, a win a fifth more, Tic-Tac-Toe 2", function()
  H.eq({ Level.Worth("tictactoe", "win"), Level.Worth("tictactoe", "draw"), Level.Worth("five", "win"), Level.Worth("five", "loss"), Level.Worth("murlocs", "loss"),
    Level.Worth("hockey", "win"), Level.Worth("race", "win"), Level.Worth("chess", "win") }, { 2, 2, 18, 15, 20, 30, 36, 0 })
  for game in pairs(Stats.FIELDS) do H.ok(Level.WORTH[game], game) end
  for game in pairs(Level.WORTH) do H.ok(Stats.FIELDS[game], game .. " has no line in FIELDS: its XP would not travel") end
end)

H.test("the curve: 50 + 30 a level, from 20 on 620; Of undoes To", function()
  H.eq({ Level.To(1), Level.To(2), Level.To(5), Level.To(10), Level.To(15), Level.To(20), Level.To(21) }, { 0, 50, 380, 1530, 3430, 6080, 6700 })
  local sum = 0
  for level = 1, 60 do
    H.eq({ sum, { Level.Of(sum) } }, { Level.To(level), { level, 0, Level.Step(level) } })
    sum = sum + Level.Step(level)
    H.eq({ Level.Of(sum - 1) }, { level, Level.Step(level) - 1, Level.Step(level) })
  end
  H.eq({ Level.Of(1e13) }, { 999, 620, 620 }) -- no loop over what somebody claims
end)

H.test("frames at 5, 10, 15 and 20", function()
  local out = {}
  for i, level in ipairs({ 1, 4, 5, 9, 10, 15, 19, 20, 80 }) do out[i] = (Level.Frame(level)) end
  H.eq(out, { 0, 0, 1, 1, 2, 3, 3, 4, 4 })
  H.eq({ select(2, Level.Frame(12)).name, (select(2, Level.Frame(20))) }, { "Gold" })
end)

H.test("too early: somebody gave up before turn 3, or within the first minute of a game without turns", function()
  H.eq({ Level.Early({ rounds = 1 }), Level.Early({ gaveUp = true, rounds = 0 }), Level.Early({ gaveUp = true, rounds = 1 }), Level.Early({ gaveUp = true, rounds = 2 }),
    Level.Early({ gaveUp = true, secs = 59 }), Level.Early({ gaveUp = true, secs = 60 }), Level.Early({ secs = 3 }) }, { false, true, true, false, true, false, false })
end)

H.test("a result is worth its XP once; too early nothing, but it stands in the scores", function()
  local s = Stats.Open({})
  H.eq({ duel(s, "win", "shove"), duel(s, "loss", "shove"), duel(s, "loss", "shove", { early = true }), duel(s, "calledoff", "shove") }, { 30, 25, 0 })
  H.eq({ s:Of("shove").xp, s:Of("shove").games }, { 55, 3 })
  H.eq({ s:RecordTable("murlocs", "win", { turns = 30 }), s:RecordTable("murlocs", "loss", nil, { early = true }), s:RecordTable("chess", "win") }, { 24, 0, 0 })
  H.eq({ s:Of("murlocs").xp, s:Of("chess").xp, total(s) }, { 24, nil, 79 })
end)

H.test("somebody can listen: the game, its XP and the id it was recorded with", function()
  local s, heard = Stats.Open({}), {}
  s.onResult = function(...) heard[#heard + 1] = { ... } end
  duel(s, "win", "cards", { id = "77" })
  duel(s, "calledoff", "cards", { id = "78" })
  s:RecordTable("group", "loss", nil, { id = "9.1" })
  H.eq(heard, { { "cards", 24, "77" }, { "group", 30, "9.1" } })
end)

-- Results from before there was XP ---------------------------------------------------------------------------

local function old() -- as 0.6.0 leaves it
  return { stats = { v = 2, w = 12, l = 5, d = 0, byClass = {}, byOpponent = {}, recent = {}, byGame = { shove = { w = 12, l = 5, d = 0, run = 1, best = 5, turns = 6 } },
    tables = { murlocs = { w = 9, l = 14, d = 0, run = 0, best = 3, forgot = 7 } } } }
end

H.test("old results are credited in full, once, and new ones added to them", function()
  local db = old()
  local s = Stats.Open(db)
  H.eq({ s:Of("shove").xp, s:Of("murlocs").xp, s.credited, db.stats.v }, { 12 * 30 + 5 * 25, 9 * 24 + 14 * 20, true, 2 })
  duel(s, "win", "shove")
  duel(s, "loss", "shove", { early = true })
  s = Stats.Open(db)
  H.eq({ s:Of("shove").xp, s:Of("murlocs").xp, s.credited }, { 12 * 30 + 5 * 25 + 30, 9 * 24 + 14 * 20, false })
  H.eq(Stats.Open({}).credited, false) -- nothing to credit
end)

-- The real Stats of 0.6.0 (origin/dev when this was written), so that a test does not only believe what it says about itself.
local function former(file)
  local pipe = io.popen("git show 949794f:OmnyForever_Arcade/Core/" .. file)
  local text = pipe and pipe:read("*a")
  if pipe then pipe:close() end
  return text and #text > 1000 and assert(loadstring(text, file .. " of 0.6.0")) or nil
end

H.test("back to 0.6.0 and forth again: nothing is counted twice, nothing is lost", function()
  local chunk = former("Stats.lua")
  if not chunk then return print("       (skipped: no git history here)") end
  local olden = setmetatable({}, { __index = ns })
  chunk("OmnyForever_Arcade", olden)
  H.ok(olden.Stats ~= Stats and not olden.Stats.Shown)
  local db = old()
  local s = Stats.Open(db)
  duel(s, "win", "shove")
  duel(s, "loss", "shove", { early = true })
  local before = s:Of("shove")
  for round = 1, 3 do
    local o = olden.Stats.Open(db) -- 0.6.0 again: two wins, a loss, a game never played before
    duel(o, "win", "shove"); duel(o, "win", "shove"); duel(o, "loss", "shove"); duel(o, "win", "boom")
    o:RecordTable("demon", "loss", { points = 3, emptied = 1 })
    olden.Stats.Open(db)
    s = Stats.Open(db)
    local r = s:Of("shove")
    H.eq({ r.w, r.l, r.xp - before.xp, r.run, r.best }, { before.w + 2 * round, before.l + round, 85 * round, 0, 5 })
    H.eq({ s:Of("boom").xp, s:Of("demon").xp, s:Of("demon").emptied, s:Of("murlocs").xp }, { 30 * round, 20 * round, round, 496 })
    Stats.Open(db)
    H.eq(Stats.Open(db):Of("shove").xp, r.xp)
  end
  H.eq(db.stats.v, 2)
end)

H.test("broken marks: the XP is reckoned anew, never doubled", function()
  local db = old()
  Stats.Open(db)
  local whole = db.stats.byGame.shove.xp
  db.stats.xpAt.shove = "x"
  H.eq(Stats.Open(db):Of("shove").xp, whole)
  db.stats.xpAt = 4
  H.eq(Stats.Open(db):Of("shove").xp, whole)
  db.stats.byGame.shove.xp = nil
  H.eq(Stats.Open(db):Of("shove").xp, whole)
end)

-- Solitaire ------------------------------------------------------------------------------------------------

H.test("solved deals count by their number; the dailies by one that only grows", function()
  OmnyArcadeDB = {}
  Book.Played("k1"); Book.Solved("k1", 120, 300); Book.Played("s1")
  for n = 1, 70 do Book.DailySolved(n, 400, 300) end
  local s = Stats.Open({})
  local mine = Others.Mine(s, "MAGE")
  H.eq({ mine.daily.solved, mine.daily.all, Level.Total(mine) }, { 60, 70, 71 * 5 })
  Book.DailySolved(70, 300, 200) -- once more is practice
  H.eq(Book.DailiesSolved(), 70)
  OmnyArcadeDB.solitaire.daily[71] = { moves = 1, secs = 1 } -- solved with 0.6.0, which knows no such number
  H.eq({ Book.DailiesSolved(), Book.DailiesSolved() }, { 71, 71 })
  OmnyArcadeDB.solitaire.dailies = "x"
  H.eq(Book.DailiesSolved(), 61)
  OmnyArcadeDB = nil
end)

-- Feats ---------------------------------------------------------------------------------------------------------

local function scores() return { games = {}, solo = {} } end
local function list(s)
  local out = {}
  for key in pairs(Level.Feats(s)) do out[#out + 1] = key end
  table.sort(out)
  return out
end

H.test("no feat for nothing; each at its number, none just below", function()
  H.eq(list(scores()), {})
  local function game(more) local r = { w = 0, l = 0, d = 0 } for k, v in pairs(more) do r[k] = v end return r end
  local cases = {
    lava = { function(s, n) s.games.shove = game({ turns = n }) end, 6, 7 }, fuse = { function(s, n) s.games.boom = game({ turns = n }) end, 3, 4 },
    farmer = { function(s, n) s.games.hockey = game({ goals = n }) end, 50, 49 }, five = { function(s, n) s.games.five = game({ stones = n }) end, 12, 13 },
    cat = { function(s, n) s.games.tictactoe = game({ d = n }) end, 25, 24 }, king = { function(s, n) s.games.murlocs = game({ w = n }) end, 10, 9 },
    sheep = { function(s, n) s.games.murlocs = game({ forgot = n }) end, 10, 9 }, tamer = { function(s, n) s.games.demon = game({ emptied = n }) end, 10, 9 },
    hands = { function(s, n) s.games.group = game({ secs = n }) end, 239, 240 }, legs = { function(s, n) s.solo.s4 = { played = 5, won = n } end, 1, 0 },
    par = { function(s, n) s.daily = { solved = 1, best = n } end, 0, 1 }, sport = { function(s, n) s.games.boom, s.games.demon = game({ l = 30 }), game({ l = n - 30 }) end, 50, 49 },
    allround = { function(s, n) for i, key in ipairs({ "shove", "boom", "hockey", "tictactoe", "cards", "race", "five" }) do s.games[key] = game({ w = i <= n and 1 or 0 }) end end, 7, 6 },
  }
  for _, feat in ipairs(Level.FEATS) do
    local case = assert(cases[feat.key], feat.key)
    local s = scores()
    case[1](s, case[2])
    H.eq(list(s), { feat.key })
    s = scores()
    case[1](s, case[3])
    H.eq(list(s), {}, feat.key .. " too early")
  end
end)

H.test("two players who only play each other can earn them all from the Stats' own numbers", function()
  local s = Stats.Open({})
  duel(s, "win", "five", { detail = { stones = 14 } }); duel(s, "win", "five", { detail = { stones = 11 } }); duel(s, "loss", "five", { detail = {} })
  for _ = 1, 25 do duel(s, "draw", "tictactoe", { detail = {} }) end
  H.eq({ s:Of("five").stones, list(Others.Mine(s, "MAGE")) }, { 11, { "cat", "five" } })
end)
