-- Arcade: what can be set before a game starts: the options of every game, their choices and
-- how they travel. Whoever challenges or hosts the game night decides; the others read it before
-- they accept or the round starts, and nobody can change it once the game runs.
--
-- On the wire a game is its key, followed by the options that differ from the usual, in the
-- order below: "hockey" or "hockey;g5;t30". A client from before 0.5.0 knows the plain keys only
-- and declines any other with "version", so the usual game still works with it. House rules (option.house) travel
-- together as one number, ";x17", because a game night's message is short of room.
-- What was chosen last is kept in OmnyArcadeDB.setups[key] = { [field] = value }. Pure over that table.
local _, ns = ...

local Setup = {}
ns.Setup = Setup

local function seconds(v) return v .. " s" end
local function minutes(v) return v / 60 .. " min" end
local function onOff(v) return v == 1 and "On" or "Off" end

-- An option: key (one letter, on the wire), field (in the values), name, values (whole
-- numbers), usual, label(v, set) on its button, words(v, set) in a sentence of what is set, tip: what it means
-- (optional). set is everything that is chosen, for an option whose words depend on another (the board of Five in
-- a Row on how many win).
local function option(key, field, name, usual, values, label, words, tip)
  return { key = key, field = field, name = name, usual = usual, values = values, label = label or tostring, words = words, tip = tip }
end
local function time(usual, values)
  return option("t", "time", "Time per turn", usual, values, seconds, function(v) return v .. " s per turn" end)
end
local function draw(usual)
  return option("d", "draw", "Cards drawn at a time", usual, { 1, 3 }, nil, function(v) return "drawing " .. (v == 1 and "one card" or "three cards") end)
end
local SAFE = option("a", "safe", "Auto-play safe cards", 0, { 0, 1 }, onOff, function() return "safe cards go home by themselves" end)
-- How the cards of a Solitaire are moved. 1: a click on one does nothing; Finish and safe cards are not touched by it.
local MOVE = option("m", "move", "Moving cards", 0, { 0, 1 }, function(v) return v == 1 and "Drag only" or "Click or drag" end,
  function() return "cards moved by dragging only" end, "Drag only: a click on a card does nothing, you put each one where it goes. The stock is still clicked, and Finish still works.")
local function limit(usual, values) return option("l", "limit", "Time limit", usual, values, minutes, function(v) return minutes(v) end) end
-- The board of Five in a Row: what the choice is in columns and rows, which depends on how many win.
local function size(v, set)
  local w, h = ns.Five.Size(set and set.need or 5, v)
  return w and w .. " x " .. h or tostring(v)
end

-- A house rule: the first of its values is the usual one.
local function house(...)
  local o = option(...)
  o.house = true
  return o
end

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
  hooligans = {
    option("l", "life", "Life", 20, { 12, 20, 30 }, nil, function(v) return v .. " Life" end),
    option("r", "rounds", "Rounds at most", 15, { 10, 15, 20, 0 }, function(v) return v == 0 and "Mok'gora" or tostring(v) end,
      function(v) return v == 0 and "Mok'gora, to the last Life" or "at most " .. v .. " Rounds" end, "Mok'gora: no last Round. The Duel goes on until one of you has no Life left."),
    time(30, { 30, 45, 60 }),
  },
  tictactoe = {
    option("w", "wins", "Boards to win", 1, { 1, 2, 3 }, nil, function(v) return "first to " .. v .. " boards" end),
    time(30, { 10, 30, 60 }),
  },
  -- Neither changes a result: both Waves are the same at every speed.
  gauntlet = {
    option("w", "speed", "Wave speed", 2, { 1, 2, 4 }, function(v) return "x" .. v end, function(v) return "Waves at x" .. v .. " speed" end,
      "How fast both Waves are shown. A Wave that lasts longer than 12 s plays its rest four times as fast."),
    option("t", "time", "Time to plan", 60, { 45, 60, 90 }, seconds, function(v) return v .. " s to plan" end),
  },
  cards = {
    option("h", "health", "Health", 20, { 15, 20, 25 }, nil, function(v) return v .. " health" end),
    time(30, { 15, 30, 60 }),
  },
  -- The side games (Side.lua). Zeppelin Hunt has nothing to set; Tic-Tac-Toe's own options are a Duel's, and a
  -- side game's series has neither a clock nor a number of boards to win (UI/Side.lua sends the plain key).
  five = {
    option("n", "need", "In a row", 5, { 4, 5 }, nil, function(v) return v .. " in a row" end),
    option("b", "board", "Board", 2, { 1, 2, 3 }, size, function(v, set) return "on a board of " .. size(v, set) end),
  },
  zeppelins = {},
  -- Klondike alone; its cards drawn are the variant (Book.lua).
  klondike = {
    option("s", "solvable", "Which deals", 1, { 1, 0 }, function(v) return v == 1 and "Can be solved" or "Any" end,
      function() return "any deal, also hopeless ones" end),
    SAFE, MOVE,
  },
  spider = { MOVE },
  daily = { MOVE },
  race = { draw(1), limit(600, { 300, 600, 900 }), SAFE, MOVE },
  -- The games at a table (Tables.lua).
  murlocs = {
    option("p", "points", "Points", 0, { 0, 100, 200 }, function(v) return v == 0 and "1 hand" or v .. " pts" end, function(v) return "first to " .. v .. " points" end),
    option("h", "hand", "Starting hand", 7, { 5, 7 }, nil, function(v) return v .. " cards to start with" end),
    -- Up to 0.8 there was also 1: any draw card that fits.
    house("s", "stack", "Stack +2 and +4", 0, { 0, 2, 3 }, function(v) return ({ [0] = "Off", [2] = "Same", [3] = "Any" })[v] end,
      function(v) return v == 2 and "+2 on +2 and +4 on +4" or "+2 and +4 on each other" end,
      "Answer a draw card with another one, and the next player takes them all.\nSame: +2 on +2, +4 on +4.\nAny: also +4 on +2 and +2 on +4, whatever the colour."),
    -- Up to 0.13 there were only on and off, off the usual.
    house("j", "jump", "Jump in", 2, { 2, 1, 0 }, function(v) return v == 2 and "With 6+" or onOff(v) end,
      function(v) return v == 1 and "jump in with the same card" or "no jumping in" end,
      "Usually on with six or more players.\nHold the very same card as the one on top (colour and number or sign)? Play it at any time, also out of turn. Play goes on from you."),
    -- Up to 0.10 the field was "draw": one card, or until one fits.
    house("d", "draws", "Cards you may draw", 0, { 0, 1, 3, 9 }, function(v) return ({ "1", [3] = "Up to 3", [0] = "No limit", [9] = "Until it fits" })[v] end,
      function(v) return v == 1 and "draw one card" or v == 3 and "draw up to 3 cards" or "draw until a card fits" end,
      "In your turn, before you play or end it. Then play any card that fits, also one you had before.\nUntil it fits: only when you cannot play, and then until you can."),
    house("w", "swap", "Swap hands", 0, { 0, 1, 2 }, function(v) return ({ [0] = "Off", "On 7", "7 and 1" })[v] end,
      function(v) return v == 1 and "a 7 swaps hands" or "7 and 1 swap hands" end,
      "7: swap hands with a player of your choice.\n1: everybody passes the hand on to the next player."),
    house("e", "last", "Last card", 0, { 0, 1 }, function(v) return v == 1 and "Number" or "Any" end, function() return "last card a number" end,
      "Number: nobody can finish with Sap, Fear, a draw card or Polymorph."),
  },
  group = {
    draw(1), limit(600, { 300, 600, 900 }),
    option("c", "call", "After first finish", 60, { 0, 60, 120 }, function(v) return v == 0 and "End" or "+" .. v .. " s" end,
      function(v) return v == 0 and "over with the first solution" or v .. " s last call" end),
    SAFE, MOVE,
  },
  demon = {
    option("c", "cards", "Cards in the demon", 13, { 7, 10, 13 }, nil, function(v) return v .. " cards in the demon" end),
    draw(3), limit(360, { 240, 360, 600 }),
  },
}

-- What is set for the Training Dummy before a Practice (UI/Solo.lua): never on the wire and no part of a game's
-- text, so against a player there is nothing of it. Kept with the other choices; Setup.Dummy has the values.
Setup.DUMMY = {
  gauntlet = {
    option("d", "difficulty", "Difficulty", 2, { 1, 2, 3 }, function(v) return ({ "Easy", "Normal", "Hard" })[v] end,
      function(v) return "the Training Dummy on " .. ({ "Easy", "Normal", "Hard" })[v] end,
      "How well the Training Dummy plans. It draws its Tactic by itself, a new one for every match."),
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
  local out, rules, base = { key }, 0, 1
  for _, o in ipairs(Setup.OPTIONS[key] or {}) do
    local value = set and set[o.field]
    if o.house then
      for at, v in ipairs(o.values) do if v == value then rules = rules + (at - 1) * base end end
      base = base * #o.values
    elseif value ~= nil and value ~= o.usual then out[#out + 1] = o.key .. value end
  end
  if rules > 0 then out[#out + 1] = "x" .. rules end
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
    local rest = letter == "x" and value or 0
    for _, o in ipairs(Setup.OPTIONS[key]) do
      if o.house then
        if rest > 0 then set[o.field] = o.values[rest % #o.values + 1] end
        rest = math.floor(rest / #o.values)
      elseif o.key == letter and allowed(o, value) then set[o.field] = value end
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
    if set[o.field] ~= o.usual then out[#out + 1] = o.words(set[o.field], set) end
  end
  return out[1] and table.concat(out, ", ") or nil
end

-- What was chosen last ------------------------------------------------------------------------

local function kept(key)
  if type(OmnyArcadeDB) ~= "table" then return {} end
  if type(OmnyArcadeDB.setups) ~= "table" then OmnyArcadeDB.setups = {} end
  local all = OmnyArcadeDB.setups
  if type(all[key]) ~= "table" then all[key] = {} end
  if key == "murlocs" and all[key].stack == 1 then all[key].stack = 3 end -- up to 0.8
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

-- What is set for the Training Dummy of key: { [field] = value }, the usual for what is broken; nil: nothing can be.
function Setup.Dummy(key)
  if not Setup.DUMMY[key] then return nil end
  local set, saved = {}, kept(key)
  for _, o in ipairs(Setup.DUMMY[key]) do set[o.field] = allowed(o, saved[o.field]) and saved[o.field] or o.usual end
  return set
end

function Setup.Choose(key, field, value)
  for _, options in ipairs({ Setup.OPTIONS[key] or {}, Setup.DUMMY[key] or {} }) do
    for _, o in ipairs(options) do
      if o.field == field and allowed(o, value) then kept(key)[field] = value end
    end
  end
end

-- The next game of key as it is sent.
function Setup.Next(key) return Setup.Text(key, Setup.Chosen(key)) end
