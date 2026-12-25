-- Arcade: what can be set before a game starts: the options of every game, their choices and
-- how they travel. Whoever challenges or hosts the game night decides; the others read it before
-- they accept or the round starts, and nobody can change it once the game runs.
--
-- On the wire a game is its key, followed by the options that differ from the usual, in the
-- order below: "hockey" or "hockey;g5;t30". A client from before 0.5.0 knows the plain keys only
-- and declines any other with "version", so the usual game still works with it.
-- What was chosen last is kept in OmnyArcadeDB.setups[key] = { [field] = value }. Pure over that table.
local _, ns = ...

local Setup = {}
ns.Setup = Setup

local function seconds(v) return v .. " s" end
local function minutes(v) return v / 60 .. " min" end
local function onOff(v) return v == 1 and "On" or "Off" end

-- An option: key (one letter, on the wire), field (in the values), name, values (whole
-- numbers), usual, label(v) on its button, words(v) in a sentence of what is set.
local function option(key, field, name, usual, values, label, words)
  return { key = key, field = field, name = name, usual = usual, values = values, label = label or tostring, words = words }
end
local function time(usual, values)
  return option("t", "time", "Time per turn", usual, values, seconds, function(v) return v .. " s per turn" end)
end
local function draw(usual)
  return option("d", "draw", "Cards drawn at a time", usual, { 1, 3 }, nil, function(v) return "drawing " .. (v == 1 and "one card" or "three cards") end)
end
local SAFE = option("a", "safe", "Safe cards go home by themselves", 0, { 0, 1 }, onOff, function() return "safe cards go home by themselves" end)
local function limit(usual, values) return option("l", "limit", "Time limit", usual, values, minutes, function(v) return minutes(v) end) end

Setup.OPTIONS = {
  shove = {
    option("w", "wins", "Arenas to win", 2, { 1, 2, 3 }, nil, function(v) return v == 1 and "one arena" or "first to " .. v .. " arenas" end),
    time(60, { 30, 60, 90 }),
  },
  boom = {
    option("h", "health", "Health", 100, { 60, 100, 150 }, nil, function(v) return v .. " health" end),
    option("r", "rounds", "Turns at most", 12, { 8, 12, 20 }, nil, function(v) return "at most " .. v .. " turns" end),
    time(60, { 30, 60, 90 }),
  },
  hockey = {
    option("g", "goals", "Goals to win", 3, { 1, 3, 5 }, nil, function(v) return v == 1 and "golden goal" or "first to " .. v .. " goals" end),
    option("r", "rounds", "Turns at most", 16, { 10, 16, 24 }, nil, function(v) return "at most " .. v .. " turns" end),
    time(45, { 25, 45, 90 }),
  },
  tictactoe = {
    option("w", "wins", "Boards to win", 1, { 1, 2, 3 }, nil, function(v) return "first to " .. v .. " boards" end),
    time(30, { 10, 30, 60 }),
  },
  cards = {
    option("h", "health", "Health", 20, { 15, 20, 25 }, nil, function(v) return v .. " health" end),
    time(30, { 15, 30, 60 }),
  },
  -- A side game (Side.lua); Tic-Tac-Toe has nothing to set there.
  five = { option("d", "drop", "Board", 0, { 0, 1 }, function(v) return v == 1 and "Drop, 9 x 8" or "Place, 11 x 11" end, function() return "stones drop, 9 x 8" end) },
  -- Klondike alone; its cards drawn are the variant (Book.lua).
  klondike = {
    option("s", "solvable", "Which deals", 1, { 1, 0 }, function(v) return v == 1 and "Can be solved" or "Any" end,
      function() return "any deal, also hopeless ones" end),
    SAFE,
  },
  race = { draw(1), limit(600, { 300, 600, 900 }), SAFE },
  -- The games at a table (Tables.lua).
  murlocs = {
    option("p", "points", "Points", 0, { 0, 100, 200 }, function(v) return v == 0 and "Single round" or "First to " .. v end, function(v) return "first to " .. v .. " points" end),
    option("h", "hand", "Start hand", 7, { 5, 7 }, nil, function(v) return v .. " cards to start with" end),
    option("s", "stack", "Stack draw cards", 0, { 0, 1 }, onOff, function() return "draw cards stack" end),
  },
  group = {
    draw(1), limit(600, { 300, 600, 900 }),
    option("c", "call", "After the first solved it", 60, { 0, 60, 120 }, function(v) return v == 0 and "Over" or "+" .. v .. " s" end,
      function(v) return v == 0 and "over with the first solution" or v .. " s last call" end),
    SAFE,
  },
  demon = {
    option("c", "cards", "Cards in the demon", 13, { 7, 10, 13 }, nil, function(v) return v .. " cards in the demon" end),
    draw(3), limit(360, { 240, 360, 600 }),
  },
}

-- The usual values of a game: { [field] = value }; nil for a game without options.
function Setup.Usual(key)
  local set = {}
  for _, o in ipairs(Setup.OPTIONS[key] or {}) do set[o.field] = o.usual end
  return Setup.OPTIONS[key] and set or nil
end

local function allowed(o, value)
  for _, v in ipairs(o.values) do if v == value then return true end end
  return false
end

-- The game as it is sent: key and what differs from the usual.
function Setup.Text(key, set)
  local out = { key }
  for _, o in ipairs(Setup.OPTIONS[key] or {}) do
    local value = set and set[o.field]
    if value ~= nil and value ~= o.usual then out[#out + 1] = o.key .. value end
  end
  return table.concat(out, ";")
end

-- Reads such a text: the key and all its values. nil when it is none this version could have
-- written: an unknown game or option, a value nobody can choose, another order.
function Setup.Read(text)
  if type(text) ~= "string" then return nil end
  local key = text:match("^(%l+)")
  local set = key and Setup.Usual(key)
  if not set then return nil end
  for part in text:sub(#key + 1):gmatch("[^;]+") do
    local letter, digits = part:match("^(%l)(%d%d?%d?%d?)$")
    local value = tonumber(digits)
    for _, o in ipairs(Setup.OPTIONS[key]) do
      if o.key == letter and allowed(o, value) then set[o.field] = value end
    end
  end
  if Setup.Text(key, set) ~= text then return nil end
  return key, set
end

-- What differs from the usual, in words ("first to 5 goals, 25 s per turn"); nil when nothing does.
function Setup.Words(text)
  local key, set = Setup.Read(text)
  local out = {}
  for _, o in ipairs(key and Setup.OPTIONS[key] or {}) do
    if set[o.field] ~= o.usual then out[#out + 1] = o.words(set[o.field]) end
  end
  return out[1] and table.concat(out, ", ") or nil
end

-- What was chosen last ------------------------------------------------------------------------

local function kept(key)
  if type(OmnyArcadeDB) ~= "table" then return {} end
  if type(OmnyArcadeDB.setups) ~= "table" then OmnyArcadeDB.setups = {} end
  local all = OmnyArcadeDB.setups
  if type(all[key]) ~= "table" then all[key] = {} end
  return all[key]
end

-- The values for the next game of key, what is broken or no longer offered as usual.
function Setup.Chosen(key)
  local set, saved = Setup.Usual(key), kept(key)
  for _, o in ipairs(Setup.OPTIONS[key] or {}) do
    if allowed(o, saved[o.field]) then set[o.field] = saved[o.field] end
  end
  return set
end

function Setup.Choose(key, field, value)
  for _, o in ipairs(Setup.OPTIONS[key] or {}) do
    if o.field == field and allowed(o, value) then kept(key)[field] = value end
  end
end

-- The next game of key as it is sent.
function Setup.Next(key) return Setup.Text(key, Setup.Chosen(key)) end
