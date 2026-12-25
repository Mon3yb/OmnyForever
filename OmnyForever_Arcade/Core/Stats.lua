-- Arcade: the Stats of finished Duels and of rounds at a table against real players (per
-- account, in OmnyArcadeDB.stats). Practice and called-off Duels are not recorded. Pure.
--   w, l, d       the totals of the games for two
--   byGame, tables   by game (for two, at a table): { w, l, d, run (wins in a row now), best (the most
--                 ever), last (when it was last played) } and what is worth knowing of it (FIELDS)
--   byClass, byOpponent   { w, l, d }; an opponent also last
--   recent        the last results, newest first. A Duel as Record gets it; a round at a table:
--                 { game, result, place, names = { { name, place, me } }, detail, time }
local _, ns = ...

local Rules, Games = ns.Rules, ns.Games

local Stats = {}
Stats.__index = Stats
ns.Stats = Stats

Stats.RECENT = 20 -- so many results are kept in Recent, and beyond them
Stats.RECENT_GAME = 10 -- so many of each game

-- What is kept of a game beside its results. A round's detail (Detail of the games) has these
-- numbers, where there is something to say. An entry:
--   key      its name in the detail and in the record
--   name     in words; head: the same for the head of a column
--   keep     "min", "max" or "sum"
--   clock    seconds, shown as a time
--   of       optional: function(result, detail), the number when the detail itself does not have it
-- They travel in this order (Others.lua): add new ones at the end only.
local TURNS = { key = "turns", name = "Fewest turns", head = "Turns", keep = "min" }
local RACE = {
  { key = "solved", name = "Deals solved", head = "Solved", keep = "sum" },
  { key = "secs", name = "Best time", head = "Time", keep = "min", clock = true },
  { key = "home", name = "Most cards home", head = "Home", keep = "max" },
}
Stats.FIELDS = {
  five = { { key = "stones", name = "Fewest stones of a win", head = "Stones", keep = "min" } }, -- on the usual board
  shove = { TURNS }, boom = { TURNS }, cards = { TURNS }, tictactoe = { TURNS },
  hockey = {
    { key = "goals", name = "Goals scored", head = "Goals", keep = "sum" },
    { key = "margin", name = "Highest win, by", head = "Won by", keep = "max" },
  },
  race = RACE, group = RACE,
  demon = {
    { key = "points", name = "Most points", head = "Points", keep = "max" },
    { key = "emptied", name = "Demons emptied", head = "Emptied", keep = "sum" },
  },
  murlocs = {
    { key = "matches", name = "Matches won", head = "Matches", keep = "sum", of = function(result, detail) -- only a match has points
      return result == "win" and detail.points and 1 or nil
    end },
    { key = "points", name = "Most points", head = "Points", keep = "max" },
    { key = "forgot", name = "Forgot Mrgl!", head = "Mrgl!", keep = "sum" },
    { key = "hit", name = "Most taken at once", head = "Taken", keep = "max" },
  },
}

local NAMES = { murlocs = "Crazy Murlocs", race = "Solitaire Race, 1v1", group = "Solitaire Race, group" }

-- A game as the scores call it.
function Stats.Name(key)
  local game = Games.Get(key) or ns.Tables and ns.Tables.GAMES[key]
  return NAMES[key] or game and game.name or key
end

local function record() return { w = 0, l = 0, d = 0 } end

-- The record of a game as it was saved, nothing in it but numbers.
local function cleaned(saved)
  if type(saved) ~= "table" then return nil end
  local r = {}
  for key, n in pairs(saved) do r[key] = tonumber(n) end
  r.w, r.l, r.d = r.w or 0, r.l or 0, r.d or 0
  return r
end

local function clean(records) for key, r in pairs(records) do records[key] = cleaned(r) end end

-- The wins in a row after one more result.
local function runOn(r, result)
  r.run = result == "win" and (r.run or 0) + 1 or 0
  r.best = math.max(r.best or 0, r.run)
end

-- The Stats kept in db (db.stats is created or repaired). time(): now, for results that come without theirs.
function Stats.Open(db, time)
  local s = type(db.stats) == "table" and db.stats or {}
  s.w, s.l, s.d = tonumber(s.w) or 0, tonumber(s.l) or 0, tonumber(s.d) or 0
  if type(s.byClass) ~= "table" then s.byClass = {} end
  if type(s.byOpponent) ~= "table" then s.byOpponent = {} end
  -- Before 0.2.0 every Duel was a Class Duel.
  if type(s.byGame) ~= "table" then s.byGame = { [Games.DEFAULT] = { w = s.w, l = s.l, d = s.d } } end
  if type(s.recent) ~= "table" then s.recent = {} end
  if type(s.tables) ~= "table" then s.tables = {} end
  clean(s.byGame)
  clean(s.tables)
  if s.v ~= 2 then -- before 0.6.0 there were no runs: as far as the last results tell
    for i = #s.recent, 1, -1 do
      local r = s.byGame[s.recent[i].game or Games.DEFAULT]
      if r then
        runOn(r, s.recent[i].result)
        r.last = s.recent[i].time
      end
    end
    s.v = 2
  end
  db.stats = s
  return setmetatable({ data = s, time = time or function() return nil end }, Stats)
end

local KEY = { win = "w", loss = "l", draw = "d" }

local function add(records, game, result, detail, time)
  local r = records[game] or record()
  records[game] = r
  r[KEY[result]] = r[KEY[result]] + 1
  runOn(r, result)
  r.last = time or r.last
  for _, f in ipairs(Stats.FIELDS[game] or {}) do
    local n
    if f.of then n = f.of(result, detail) else n = detail[f.key] end
    if type(n) == "number" then
      local old = r[f.key]
      r[f.key] = not old and n or f.keep == "sum" and old + n or f.keep == "min" and math.min(old, n) or f.keep == "max" and math.max(old, n)
    end
  end
end

-- Puts a result into Recent. One is dropped when it is neither among the last of all nor of its game.
local function remember(s, entry)
  table.insert(s.recent, 1, entry)
  local seen = {}
  for i, r in ipairs(s.recent) do
    local game = r.game or Games.DEFAULT
    seen[game] = (seen[game] or 0) + 1
    if i > Stats.RECENT and seen[game] > Stats.RECENT_GAME then
      table.remove(s.recent, i) -- one came, so one at most goes
      return
    end
  end
end

-- Adds a round at a table (Tables.lua): "win", "loss" or "draw". It counts for its game alone, not in
-- the totals of the games for two. detail: the game's numbers (optional); round: { place (mine),
-- names = { { name, place, me } }, time } (optional).
function Stats:RecordTable(game, result, detail, round)
  local s = self.data
  detail, round = detail or {}, round or {}
  local time = round.time or self.time()
  add(Games.Get(game) and s.byGame or s.tables, game, result, detail, time)
  remember(s, { game = game, result = result, place = round.place, names = round.names or {}, detail = detail, time = time })
end

-- Adds a finished Duel: { result = "win"/"loss"/"draw", game, opponent, myClass, theirClass, rounds, time,
-- detail (the game's numbers); a Solitaire Race: home, theirHome (cards), secs }. Any other result is ignored.
function Stats:Record(duel)
  local key = KEY[duel.result]
  if not key then return false end
  local s = self.data
  local game, time = duel.game or Games.DEFAULT, duel.time or self.time()
  s[key] = s[key] + 1
  add(s.byGame, game, duel.result, duel.detail or {}, time)
  if duel.myClass then
    s.byClass[duel.myClass] = s.byClass[duel.myClass] or record()
    s.byClass[duel.myClass][key] = s.byClass[duel.myClass][key] + 1
  end
  if duel.opponent then
    local o = s.byOpponent[duel.opponent] or record()
    o[key], o.last = o[key] + 1, time
    s.byOpponent[duel.opponent] = o
  end
  remember(s, { result = duel.result, game = game, opponent = duel.opponent, myClass = duel.myClass,
    theirClass = duel.theirClass, rounds = duel.rounds, time = time, detail = duel.detail,
    home = duel.home, theirHome = duel.theirHome, secs = duel.secs })
  return true
end

function Stats:Totals()
  local s = self.data
  return { w = s.w, l = s.l, d = s.d, games = s.w + s.l + s.d }
end

-- The same for the rounds at a table.
function Stats:TableTotals()
  local t = record()
  for _, r in pairs(self.data.tables) do t.w, t.l, t.d = t.w + r.w, t.l + r.l, t.d + r.d end
  t.games = t.w + t.l + t.d
  return t
end

-- The winning streak ("W3") or losing streak ("L2") of the most recent
-- Duels, nil when there are none (a draw ends a streak: "D1").
function Stats:Streak()
  local first, n = nil, 0
  for i = 1, math.min(Stats.RECENT, #self.data.recent) do
    local r = self.data.recent[i]
    if not r.names then
      first = first or r.result
      if r.result ~= first then break end
      n = n + 1
    end
  end
  return first and (KEY[first] or "?"):upper() .. n or nil
end

-- Every game there are scores of: those for two, those at a table, and any other one that has results.
function Stats:Keys()
  local keys, has = {}, {}
  local function take(key)
    if not has[key] then keys[#keys + 1], has[key] = key, true end
  end
  for _, key in ipairs(Games.ORDER) do take(key) end
  for _, key in ipairs(Games.SIDE) do take(key) end
  for _, key in ipairs(ns.Tables.ORDER) do take(key) end
  local others = {}
  for key in pairs(self.data.tables) do others[#others + 1] = key end
  table.sort(others)
  for _, key in ipairs(others) do take(key) end
  return keys
end

-- The record of a game: { w, l, d, games, run, best, last } and its FIELDS.
function Stats:Of(game)
  local r = {}
  for key, n in pairs(self.data.byGame[game] or self.data.tables[game] or record()) do r[key] = n end
  r.games, r.run, r.best = r.w + r.l + r.d, r.run or 0, r.best or 0
  return r
end

-- Every game in the order of the tab: { game, w, l, d, games }.
function Stats:Games()
  local list = {}
  for _, game in ipairs(Games.ORDER) do
    local r = self.data.byGame[game] or record()
    list[#list + 1] = { game = game, w = r.w, l = r.l, d = r.d, games = r.w + r.l + r.d }
  end
  return list
end

-- Every class of the rules in their order: { class, w, l, d, games }.
function Stats:Classes()
  local list = {}
  for _, class in ipairs(Rules.CLASS_ORDER) do
    local r = self.data.byClass[class] or record()
    list[#list + 1] = { class = class, w = r.w, l = r.l, d = r.d, games = r.w + r.l + r.d }
  end
  return list
end

-- The opponents, most Duels first (then by name): { name, w, l, d, games, last }.
function Stats:Opponents()
  local list = {}
  for name, r in pairs(self.data.byOpponent) do
    list[#list + 1] = { name = name, w = r.w, l = r.l, d = r.d, games = r.w + r.l + r.d, last = r.last }
  end
  table.sort(list, function(a, b)
    if a.games ~= b.games then return a.games > b.games end
    return a.name < b.name
  end)
  return list
end

-- The last results, newest first; those of one game when it is named.
function Stats:Recent(game)
  if not game then return self.data.recent end
  local list = {}
  for _, r in ipairs(self.data.recent) do
    if (r.game or Games.DEFAULT) == game then list[#list + 1] = r end
  end
  return list
end
