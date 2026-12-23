-- Arcade: Darkmoon Solitaire. Klondike, drawing one card, with the four Darkmoon
-- suits and one Hearthstone per game (it shuffles every face-down card and the
-- stock: a way out of a dead end). Pure.
--
-- State: { stock, waste, found[1..4], tab[1..7] (piles of { s = suit 1..4, r =
--   rank 1..13, up }, the last one on top), moves, hearth (left), seed }
-- A place is { "w" } (the waste), { "f", suit } or { "t", column }.
local _, ns = ...

local Sim = ns.Sim

local Solitaire = {}
ns.Solitaire = Solitaire

Solitaire.SUITS = { "Elements", "Warlords", "Beasts", "Portals" }
Solitaire.RANKS = { "A", "2", "3", "4", "5", "6", "7", "8", "9", "10", "J", "Q", "K" }
Solitaire.RULES = {
  "Normal Klondike rules, drawing one card at a time. Warm suits (Elements, Warlords) and cold suits (Beasts, Portals) alternate.",
  "Click a card to send it where it fits, or drag it.",
  "Hearthstone, once per game: shuffles all face-down cards and the stock.",
  "The deal of the day is the same for everyone, so you can compare moves with friends.",
}

function Solitaire.Warm(suit) return suit <= 2 end

local function shuffle(list, o)
  for i = #list, 2, -1 do
    local j = Sim.Int(o, i) + 1
    list[i], list[j] = list[j], list[i]
  end
end

-- The seed of a day ("20261223").
function Solitaire.DaySeed(day) return (tonumber(day) or 1) * 48271 % 2147483646 + 1 end

function Solitaire.Deal(seed)
  local o, deck = { s = seed }, {}
  for s = 1, 4 do
    for r = 1, 13 do deck[#deck + 1] = { s = s, r = r, up = false } end
  end
  shuffle(deck, o)
  local st = { stock = deck, waste = {}, found = { {}, {}, {}, {} }, tab = {}, moves = 0, hearth = 1 }
  for c = 1, 7 do
    st.tab[c] = {}
    for i = 1, c do st.tab[c][i] = table.remove(deck) end
    st.tab[c][c].up = true
  end
  st.seed = o.s
  return st
end

function Solitaire.Pile(st, place)
  return place[1] == "w" and st.waste or place[1] == "f" and st.found[place[2]] or st.tab[place[2]]
end

-- Whether card (with n cards from it to the end of its pile) may go to place.
local function fits(st, card, n, to)
  local pile = Solitaire.Pile(st, to)
  local top = pile[#pile]
  if to[1] == "f" then return n == 1 and card.s == to[2] and card.r == #pile + 1 end
  if to[1] ~= "t" then return false end
  if not top then return card.r == 13 end
  return top.up and Solitaire.Warm(top.s) ~= Solitaire.Warm(card.s) and top.r == card.r + 1
end

-- Moves the last n cards of from to the place to. true when it was allowed.
function Solitaire.Move(st, from, n, to)
  local pile = Solitaire.Pile(st, from)
  local card = pile[#pile - n + 1]
  if n < 1 or not card or not card.up or (n > 1 and from[1] ~= "t") then return false end
  local target = Solitaire.Pile(st, to)
  if target == pile or not fits(st, card, n, to) then return false end
  local first = #pile - n + 1
  for _ = 1, n do target[#target + 1] = table.remove(pile, first) end
  if from[1] == "t" and #pile > 0 then pile[#pile].up = true end
  st.moves = st.moves + 1
  return true
end

-- Turns over the next stock card, or the waste back into the stock.
function Solitaire.Draw(st)
  if #st.stock > 0 then
    local card = table.remove(st.stock)
    card.up = true
    st.waste[#st.waste + 1] = card
  elseif #st.waste > 0 then
    while #st.waste > 0 do
      local card = table.remove(st.waste)
      card.up = false
      st.stock[#st.stock + 1] = card
    end
  else
    return false
  end
  st.moves = st.moves + 1
  return true
end

-- Sends the last n cards of from where they fit: home first, then onto a
-- column with cards, then into an empty one. true when they went somewhere.
function Solitaire.Auto(st, from, n)
  local pile = Solitaire.Pile(st, from)
  local card = pile[#pile - n + 1]
  if n < 1 or not card or not card.up then return false end
  if n == 1 and from[1] ~= "f" and Solitaire.Move(st, from, 1, { "f", card.s }) then return true end
  if card.r == 13 and from[1] == "t" and #pile == n then return false end -- a King column already
  for pass = 1, 2 do
    for c = 1, 7 do
      if (#st.tab[c] > 0) == (pass == 1) and Solitaire.Move(st, from, n, { "t", c }) then return true end
    end
  end
  return false
end

function Solitaire.Hearthstone(st)
  if st.hearth < 1 then return false end
  local spots, cards = {}, {}
  local function collect(pile)
    for i, card in ipairs(pile) do
      if not card.up then
        spots[#spots + 1] = { pile, i }
        cards[#cards + 1] = card
      end
    end
  end
  collect(st.stock)
  for c = 1, 7 do collect(st.tab[c]) end
  if #cards < 2 then return false end
  local o = { s = st.seed }
  shuffle(cards, o)
  st.seed = o.s
  for i, spot in ipairs(spots) do spot[1][spot[2]] = cards[i] end
  st.hearth, st.moves = st.hearth - 1, st.moves + 1
  return true
end

function Solitaire.Home(st) return #st.found[1] + #st.found[2] + #st.found[3] + #st.found[4] end
function Solitaire.Won(st) return Solitaire.Home(st) == 52 end

-- Whether only the walk home is left: nothing face down, no stock, no waste.
function Solitaire.Open(st)
  if #st.stock > 0 or #st.waste > 0 or Solitaire.Won(st) then return false end
  for c = 1, 7 do
    for _, card in ipairs(st.tab[c]) do
      if not card.up then return false end
    end
  end
  return true
end

-- Sends one card home, true when one fitted.
function Solitaire.StepHome(st)
  for c = 1, 7 do
    local card = st.tab[c][#st.tab[c]]
    if card and Solitaire.Move(st, { "t", c }, 1, { "f", card.s }) then return true end
  end
  return false
end

-- A game as text (for the SavedVariables and Undo): "moves;hearth;seed;" and
-- the 13 piles with "/" between them, a letter per card, "-" before one face down.
local LETTERS = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz"

local function piles(st)
  return { st.stock, st.waste, st.found[1], st.found[2], st.found[3], st.found[4],
    st.tab[1], st.tab[2], st.tab[3], st.tab[4], st.tab[5], st.tab[6], st.tab[7] }
end

function Solitaire.Save(st)
  local out = {}
  for i, pile in ipairs(piles(st)) do
    local t = {}
    for _, card in ipairs(pile) do
      local at = (card.s - 1) * 13 + card.r
      t[#t + 1] = (card.up and "" or "-") .. LETTERS:sub(at, at)
    end
    out[i] = table.concat(t)
  end
  return string.format("%d;%d;%d;", st.moves, st.hearth, st.seed) .. table.concat(out, "/")
end

-- The game in text, nil when it is not a whole one.
function Solitaire.Load(text)
  if type(text) ~= "string" then return nil end
  local moves, hearth, seed, rest = text:match("^(%d+);(%d+);(%d+);([%a%-/]*)$")
  if not moves then return nil end
  local parts = Sim.Split(rest, "/")
  if #parts ~= 13 then return nil end
  local st = { stock = {}, waste = {}, found = { {}, {}, {}, {} }, tab = { {}, {}, {}, {}, {}, {}, {} },
    moves = tonumber(moves), hearth = tonumber(hearth), seed = tonumber(seed) }
  local seen, n = {}, 0
  for i, pile in ipairs(piles(st)) do
    for down, letter in parts[i]:gmatch("(%-?)(%a)") do
      local at = LETTERS:find(letter, 1, true)
      if seen[at] then return nil end
      seen[at], n = true, n + 1
      pile[#pile + 1] = { s = math.floor((at - 1) / 13) + 1, r = (at - 1) % 13 + 1, up = down == "" }
    end
  end
  return n == 52 and st or nil
end
