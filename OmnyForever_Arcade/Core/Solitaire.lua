-- Arcade: Darkmoon Solitaire. Klondike, drawing one card or three, with the four
-- Darkmoon suits and one Hearthstone per game (it shuffles every face-down card
-- and the stock: a way out of a dead end). Pure.
--
-- State: { stock, waste, found[1..4], tab[1..7] (piles of { s = suit 1..4, r =
--   rank 1..13, up }, the last one on top), moves, hearth (left), seed, draw (1 or 3) }
-- A place is { "w" } (the waste), { "f", suit } or { "t", column }.
local _, ns = ...

local Sim = ns.Sim

local Solitaire = {}
ns.Solitaire = Solitaire

Solitaire.SUITS = { "Elements", "Warlords", "Beasts", "Portals" }
Solitaire.RANKS = { "A", "2", "3", "4", "5", "6", "7", "8", "9", "10", "J", "Q", "K" }
Solitaire.RULES = {
  "Build columns downwards, red on black and black on red (Darkmoon cards: warm on cold). Only a King goes into an empty column.",
  "Bring every suit home from Ace to King. Draw one card at a time, or three: then only the last one can be played.",
  "Click a card to send it where it fits, or drag it. With \"Drag only\", set before the game, a click does nothing.",
  "Hearthstone, once per game: shuffles all face-down cards and the stock.",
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

-- draw: how many cards the stock turns over at a time, 1 (also for nil) or 3.
function Solitaire.Deal(seed, draw)
  local o, deck = { s = seed }, {}
  for s = 1, 4 do
    for r = 1, 13 do deck[#deck + 1] = { s = s, r = r, up = false } end
  end
  shuffle(deck, o)
  local st = { stock = deck, waste = {}, found = { {}, {}, {}, {} }, tab = {}, moves = 0, hearth = 1, draw = draw == 3 and 3 or 1 }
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

-- Turns over the next card of the stock (with st.draw = 3 up to three, one after
-- another), or the waste back into the stock, in the same order.
function Solitaire.Draw(st)
  if #st.stock > 0 then
    for _ = 1, math.min(st.draw or 1, #st.stock) do
      local card = table.remove(st.stock)
      card.up = true
      st.waste[#st.waste + 1] = card
    end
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

-- How many cards of the columns are still face down.
function Solitaire.Down(st)
  local n = 0
  for c = 1, 7 do
    for _, card in ipairs(st.tab[c]) do
      if not card.up then n = n + 1 end
    end
  end
  return n
end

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

-- Whether a card is of no more use on the columns: an Ace or a Two, or both cards
-- that could lie on it are home.
local function safe(st, card)
  if card.r <= 2 then return true end
  local other = Solitaire.Warm(card.s) and 3 or 1
  return #st.found[other] >= card.r - 1 and #st.found[other + 1] >= card.r - 1
end

-- Sends one safe card home, true when one went. With three cards drawn the waste
-- is left alone: taking a card changes which others can be reached.
function Solitaire.StepSafe(st)
  for c = 1, 7 do
    local card = st.tab[c][#st.tab[c]]
    if card and safe(st, card) and Solitaire.Move(st, { "t", c }, 1, { "f", card.s }) then return true end
  end
  local card = st.waste[#st.waste]
  return st.draw ~= 3 and card ~= nil and safe(st, card) and Solitaire.Move(st, { "w" }, 1, { "f", card.s })
end

-- Text -------------------------------------------------------------------------------
-- A game as text (for the SavedVariables and Undo): "moves;hearth;seed;" and
-- the 13 piles with "/" between them, a letter per card, "-" before one face down;
-- then ";3" when three cards are drawn (so the texts from before 0.4.0 are draw 1).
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
    .. (st.draw == 3 and ";3" or "")
end

-- Whether the cards lie as they can in a game: the homes in order, the stock face down, the
-- waste face up, and in a column nothing face down on an open card or at the end.
local function possible(st)
  for _, card in ipairs(st.stock) do if card.up then return false end end
  for _, card in ipairs(st.waste) do if not card.up then return false end end
  for s = 1, 4 do
    for i, card in ipairs(st.found[s]) do
      if card.s ~= s or card.r ~= i or not card.up then return false end
    end
  end
  for c = 1, 7 do
    local pile = st.tab[c]
    for i, card in ipairs(pile) do
      if not card.up and (i == #pile or pile[i - 1] and pile[i - 1].up) then return false end
    end
  end
  return st.hearth <= 1
end

-- The game in text, nil when it is not a whole one or no game can look like that.
function Solitaire.Load(text)
  if type(text) ~= "string" then return nil end
  local moves, hearth, seed, rest, draw = text:match("^(%d+);(%d+);(%d+);([%a%-/]*)(;?3?)$")
  if not moves or (draw ~= "" and draw ~= ";3") then return nil end
  local parts = Sim.Split(rest, "/")
  if #parts ~= 13 then return nil end
  local st = { stock = {}, waste = {}, found = { {}, {}, {}, {} }, tab = { {}, {}, {}, {}, {}, {}, {} },
    moves = tonumber(moves), hearth = tonumber(hearth), seed = tonumber(seed), draw = draw == ";3" and 3 or 1 }
  local seen, n = {}, 0
  for i, pile in ipairs(piles(st)) do
    for down, letter in parts[i]:gmatch("(%-?)(%a)") do
      local at = LETTERS:find(letter, 1, true)
      if seen[at] then return nil end
      seen[at], n = true, n + 1
      pile[#pile + 1] = { s = math.floor((at - 1) / 13) + 1, r = (at - 1) % 13 + 1, up = down == "" }
    end
  end
  return n == 52 and possible(st) and st or nil
end

-- The hint ---------------------------------------------------------------------------
-- It looks at the face-up cards only, as { col[1..7] = a letter per face-up card, down[c]
-- = cards face down below them, found[1..4] = cards home }. Progress is a card turned up
-- or one taken from the waste: neither ever comes back. The rest (part of a column moved
-- over, a card sent home or taken back) is only worth a hint when progress follows, so
-- following the hints never goes round in circles.
local SUIT, RANK, WARM = {}, {}, {} -- by the byte of a letter
for at = 1, 52 do
  local b = LETTERS:byte(at)
  SUIT[b], RANK[b] = math.floor((at - 1) / 13) + 1, (at - 1) % 13 + 1
  WARM[b] = Solitaire.Warm(SUIT[b])
end
local LOOK, LOOK_LAST = 200, 3000 -- positions looked at in one search; in the last one, before giving up

local function byteOf(suit, rank) return LETTERS:byte((suit - 1) * 13 + rank) end

local function view(st)
  local v = { col = {}, down = {}, found = {} }
  for c = 1, 7 do
    local t, down = {}, 0
    for _, card in ipairs(st.tab[c]) do
      if card.up then t[#t + 1] = string.char(byteOf(card.s, card.r)) else down = down + 1 end
    end
    v.col[c], v.down[c] = table.concat(t), down
  end
  for s = 1, 4 do v.found[s] = #st.found[s] end
  return v
end

-- The cards that drawing alone brings to the top of the waste, the present one first.
local function reach(st)
  local all, out, seen = {}, {}, {}
  for _, card in ipairs(st.waste) do all[#all + 1] = card end
  for i = #st.stock, 1, -1 do all[#all + 1] = st.stock[i] end
  local function take(i)
    if i > 0 and not seen[i] then
      seen[i] = true
      out[#out + 1] = byteOf(all[i].s, all[i].r)
    end
  end
  local at, draw = #st.waste, st.draw or 1
  take(at)
  while at < #all do at = math.min(#all, at + draw); take(at) end
  at = 0
  while at < #all do at = math.min(#all, at + draw); take(at) end
  return out
end

local function goesHome(v, b) return v.found[SUIT[b]] == RANK[b] - 1 end
local function goesOn(v, b, c)
  local col = v.col[c]
  if col == "" then return RANK[b] == 13 end
  local top = col:byte(-1)
  return RANK[top] == RANK[b] + 1 and WARM[top] ~= WARM[b]
end

-- Whether one of these cards of the waste can be played somewhere.
local function playable(v, talon)
  for _, b in ipairs(talon) do
    if goesHome(v, b) then return true end
    for c = 1, 7 do if goesOn(v, b, c) then return true end end
  end
  return false
end

-- The moves that turn a card up: visit(c, n, place).
local function turns(v, visit)
  for c = 1, 7 do
    local col = v.col[c]
    if v.down[c] > 0 then
      if #col == 1 and goesHome(v, col:byte()) then visit(c, 1, { "f", SUIT[col:byte()] }) end
      for to = 1, 7 do
        if to ~= c and goesOn(v, col:byte(), to) then visit(c, #col, { "t", to }) end
      end
    end
  end
end

local function progress(v, talon)
  local any = false
  turns(v, function() any = true end)
  return any or playable(v, talon)
end

local function changed(v, c, col, c2, col2, suit, found)
  local new = { col = {}, down = v.down, found = {} }
  for i = 1, 7 do new.col[i] = v.col[i] end
  for s = 1, 4 do new.found[s] = v.found[s] end
  if c then new.col[c] = col end
  if c2 then new.col[c2] = col2 end
  if suit then new.found[suit] = found end
  return new
end

-- The moves that turn nothing up: visit(the view after it, from, n, to). back: also
-- those that take a card back from home.
local function others(v, back, visit)
  for c = 1, 7 do
    local col = v.col[c]
    for i = v.down[c] > 0 and 2 or 1, #col do
      local b, n = col:byte(i), #col - i + 1
      for to = 1, 7 do
        if to ~= c and v.col[to] ~= "" and goesOn(v, b, to) then
          visit(changed(v, c, col:sub(1, i - 1), to, v.col[to] .. col:sub(i)), { "t", c }, n, { "t", to })
        end
      end
      if n == 1 and goesHome(v, b) then
        visit(changed(v, c, col:sub(1, -2), nil, nil, SUIT[b], RANK[b]), { "t", c }, 1, { "f", SUIT[b] })
      end
    end
  end
  for s = 1, back and 4 or 0 do
    local rank = v.found[s]
    if rank > 2 then
      local b = byteOf(s, rank)
      for to = 1, 7 do
        if goesOn(v, b, to) then
          visit(changed(v, to, v.col[to] .. string.char(b), nil, nil, s, rank - 1), { "f", s }, 1, { "t", to })
        end
      end
    end
  end
end

-- Set while a hint is worked out in steps (HintSteps): called before every position a search looks at.
local pause

-- The first move of the shortest way to progress ({} when it is there already), nil
-- when there is none.
local function search(v, talon, back, limit)
  if progress(v, talon) then return {} end
  local function key(w) return table.concat(w.col, "/") .. table.concat(w.found, ",") end
  local queue, first, seen, at = { v }, { false }, { [key(v)] = true }, 1
  local answer
  while queue[at] and not answer and #queue < (limit or LOOK) do
    if pause then pause() end
    local start = first[at]
    others(queue[at], back, function(new, from, n, to)
      local k = key(new)
      if answer or seen[k] then return end
      seen[k] = true
      local last = #queue + 1
      queue[last], first[last] = new, start or { from = from, n = n, to = to }
      if progress(new, talon) then answer = first[last] end
    end)
    at = at + 1
  end
  return answer
end

-- Whether a King still waits for an empty column, and there is none.
local function wantsColumn(v)
  local settled = 0
  for c = 1, 7 do
    if v.col[c] == "" then return false end
    if v.down[c] == 0 and RANK[v.col[c]:byte()] == 13 then settled = settled + 1 end
  end
  for s = 1, 4 do if v.found[s] == 13 then settled = settled + 1 end end
  return settled < 4
end

-- What to do next: { from, n, to }, { draw = true }, or nil when nothing is left that
-- helps. In this order: turn a card up, send one home, empty a column for a King, play
-- the card of the waste, draw, and last a move that only helps by what follows it.
function Solitaire.Hint(st)
  if Solitaire.Won(st) then return nil end
  local v, talon = view(st), reach(st)
  local best, most
  turns(v, function(c, n, to)
    if not best or v.down[c] > most then best, most = { from = { "t", c }, n = n, to = to }, v.down[c] end
  end)
  if best then return best end

  local top = st.waste[#st.waste]
  local topByte = top and byteOf(top.s, top.r)
  if top and goesHome(v, topByte) then return { from = { "w" }, n = 1, to = { "f", top.s } } end
  local alive -- whether there is any way to progress now
  others(v, false, function(new, from, n, to)
    if best or to[1] ~= "f" then return end
    local rank = st.tab[from[2]][#st.tab[from[2]]].r
    if alive == nil then alive = search(v, talon, true) ~= nil end
    if rank <= 2 or not alive or search(new, talon) then best = { from = from, n = n, to = to } end
  end)
  if best then return best end

  if wantsColumn(v) then
    others(v, false, function(new, from, n, to)
      if not best and new.col[from[2]] == "" and search(new, talon) then best = { from = from, n = n, to = to } end
    end)
    if best then return best end
  end

  if top then
    for c = 1, 7 do
      if goesOn(v, topByte, c) then return { from = { "w" }, n = 1, to = { "t", c } } end
    end
  end
  if playable(v, talon) then return { draw = true } end
  return search(v, talon, false, LOOK_LAST) or search(v, talon, true, LOOK_LAST)
end

-- The same hint in small steps, for the Training Dummy: the last searches look at thousands of
-- positions, too many for one frame. :Step() looks at one more, true while there is more to
-- do; then .done is true and .hint is what Solitaire.Hint(st) gives. st must not change meanwhile.
function Solitaire.HintSteps(st)
  local run, steps = coroutine.create(Solitaire.Hint), { done = false }
  function steps.Step(self)
    if self.done then return false end
    pause = coroutine.yield
    local ok, hint = coroutine.resume(run, st)
    pause = nil
    if not ok then error(hint, 0) end
    if coroutine.status(run) == "dead" then self.done, self.hint = true, hint end
    return not self.done
  end
  return steps
end
