-- Arcade: the book of Darkmoon Solitaire: the saved games, one per kind, the results, the
-- chosen variant and the options. Everything lives in OmnyArcadeDB.solitaire:
--   v = 2, variant (key), options = { faces, solvable, safe, clock },
--   saves = { [kind] = { variant, game (Solitaire.Save or Spider.Save), secs, counted, number (daily) } },
--   results = { [variant] = { played, won, bestMoves, bestTime } },
--   daily = { [number] = { moves, secs } } (the first solution of each, the 60 newest)
-- Before 0.4.0 there was one game (game, secs, counted, day) and one line of results; that game
-- becomes the Klondike save, its results those of k1. The results of the dailies stay out of the
-- variants' results. Pure over that table.
local _, ns = ...

local Solitaire, Spider = ns.Solitaire, ns.Spider

local Book = {}
ns.Book = Book

Book.VARIANTS = {
  { key = "k1", kind = "klondike", name = "Klondike, draw 1", draw = 1 },
  { key = "k3", kind = "klondike", name = "Klondike, draw 3", draw = 3 },
  { key = "s1", kind = "spider", name = "Spider, 1 suit", suits = 1 },
  { key = "s2", kind = "spider", name = "Spider, 2 suits", suits = 2 },
  { key = "s4", kind = "spider", name = "Spider, 4 suits", suits = 4 },
}
Book.KEEP = 60 -- results of the daily

local variants = {}
for _, variant in ipairs(Book.VARIANTS) do variants[variant.key] = variant end

local OPTIONS = { faces = "classic", solvable = true, safe = false, clock = true }
local FACES = { classic = true, four = true, darkmoon = true }

local function tableIn(t, key)
  if type(t[key]) ~= "table" then t[key] = {} end
  return t[key]
end

-- The data from before 0.4.0 in the new shape.
local function takeOver(d)
  local results = tableIn(d, "results")
  if d.played or d.won or d.bestMoves or d.bestTime then
    results.k1 = { played = d.played, won = d.won, bestMoves = d.bestMoves, bestTime = d.bestTime }
  end
  if Solitaire.Load(d.game) then
    tableIn(d, "saves").klondike = { variant = "k1", game = d.game, secs = tonumber(d.secs) or 0, counted = d.counted }
  end
  for _, key in ipairs({ "game", "secs", "counted", "day", "days", "played", "won", "bestMoves", "bestTime" }) do d[key] = nil end
  d.v = 2
end

local function data()
  if type(OmnyArcadeDB) ~= "table" then return { v = 2 } end -- not logged in yet
  local d = tableIn(OmnyArcadeDB, "solitaire")
  if d.v ~= 2 then takeOver(d) end
  return d
end

-- What is chosen ----------------------------------------------------------------------------

-- A variant by its key, nil for any other word.
function Book.Get(key) return variants[key] end

function Book.Variant()
  local key = data().variant
  return variants[key] and key or "k1"
end

function Book.SetVariant(key)
  if variants[key] then data().variant = key end
end

function Book.Option(key)
  local value = tableIn(data(), "options")[key]
  if key == "faces" then return FACES[value] and value or OPTIONS.faces end
  if value == nil then return OPTIONS[key] end
  return value == true
end

function Book.SetOption(key, value)
  if OPTIONS[key] == nil then return end
  tableIn(data(), "options")[key] = value
end

-- Saved games ---------------------------------------------------------------------------------

-- The rules a kind is played by.
function Book.Rules(kind) return kind == "spider" and Spider or Solitaire end

-- The save of a kind (the table itself; the window lets secs run on in it), nil when there is none.
function Book.Slot(kind)
  local slot = tableIn(data(), "saves")[kind]
  return type(slot) == "table" and slot or nil
end

-- Puts slot into the place of a kind (nil: empties it).
function Book.Put(kind, slot) tableIn(data(), "saves")[kind] = slot end

-- The board of a saved game, nil when it cannot be read or belongs to no variant.
function Book.Board(kind)
  local slot = Book.Slot(kind)
  if not slot or (kind ~= "daily" and (Book.Get(slot.variant) or {}).kind ~= kind) then return nil end
  local st = Book.Rules(kind).Load(slot.game)
  return st and not Book.Rules(kind).Won(st) and st or nil
end

-- The saved unfinished game of a kind with at least one move, as the tab shows it.
function Book.Game(kind)
  local st = Book.Board(kind)
  if not st or st.moves == 0 then return nil end
  local slot = Book.Slot(kind)
  return { variant = slot.variant or "k1", home = Book.Rules(kind).Home(st), total = kind == "spider" and 104 or 52,
    moves = st.moves, secs = tonumber(slot.secs) or 0 }
end

-- Results ---------------------------------------------------------------------------------------

function Book.Record(key)
  local r = tableIn(data(), "results")[key]
  r = type(r) == "table" and r or {}
  return { played = r.played or 0, won = r.won or 0, bestMoves = r.bestMoves, bestTime = r.bestTime }
end

-- A game of a variant has begun (its first move).
function Book.Played(key)
  local r = tableIn(tableIn(data(), "results"), key)
  r.played = (r.played or 0) + 1
end

-- One was solved. Whether it beat an older best in moves, and in time.
function Book.Solved(key, moves, secs)
  local r = tableIn(tableIn(data(), "results"), key)
  local fewer, faster = r.bestMoves and moves < r.bestMoves or false, r.bestTime and secs < r.bestTime or false
  r.won = (r.won or 0) + 1
  if fewer or not r.bestMoves then r.bestMoves = moves end
  if faster or not r.bestTime then r.bestTime = secs end
  return fewer, faster
end

function Book.Daily(number)
  local r = tableIn(data(), "daily")[number]
  return type(r) == "table" and { moves = r.moves, secs = r.secs } or nil
end

-- A daily was solved. true when it is the result: the first solution, no later one.
function Book.DailySolved(number, moves, secs)
  local daily = tableIn(data(), "daily")
  if daily[number] then return false end
  daily[number] = { moves = moves, secs = math.floor(secs) }
  local numbers = {}
  for n in pairs(daily) do numbers[#numbers + 1] = n end
  table.sort(numbers, function(a, b) return a > b end)
  for i = Book.KEEP + 1, #numbers do daily[numbers[i]] = nil end
  return true
end

-- Whether that daily is under way and not solved yet.
function Book.DailyOpen(number)
  local slot = Book.Slot("daily")
  return slot ~= nil and slot.number == number and Book.Daily(number) == nil and Book.Game("daily") ~= nil
end
