-- Arcade: Spider, the second Solitaire. Two decks on ten columns, with one, two or
-- four suits. A run from King to Ace in one suit leaves by itself. Pure.
--
-- State: { suits (1, 2 or 4), stock (50 cards, dealt in rows of ten from the end),
--   tab[1..10] and done[1..] (piles of { id = 1..104, s = suit 1..4, r = rank 1..13,
--   up }, the last one on top; done: the finished runs), moves, seed }
-- The id says which of the two (four, eight) equal cards it is; it never changes.
-- A place is { "t", column }.
local _, ns = ...

local Sim = ns.Sim

local Spider = {}
ns.Spider = Spider

Spider.CARDS, Spider.ROW = 104, 10
Spider.RULES = {
  "Build columns downwards in any suit. Cards move together only as a run in one suit. Any card may go into an empty column.",
  "A run from King to Ace in one suit leaves by itself. Bring all eight home.",
  "The stock deals one card onto every column. Not while a column is empty.",
  "One suit is easy, two are hard, four are very hard. Not every deal can be won.",
}

-- One suit: Beasts (spades). Two: Elements (hearts) as well.
local USED = { [1] = { 3 }, [2] = { 3, 1 }, [4] = { 1, 2, 3, 4 } }

local function newCard(id, suits, up)
  local used = USED[suits]
  return { id = id, s = used[math.floor((id - 1) / 13) % #used + 1], r = (id - 1) % 13 + 1, up = up }
end

local function newState(suits, moves, seed)
  local st = { suits = suits, stock = {}, tab = {}, done = {}, moves = moves, seed = seed }
  for c = 1, 10 do st.tab[c] = {} end
  return st
end

-- suits: 1 (also for nil), 2 or 4.
function Spider.Deal(seed, suits)
  local st = newState(USED[suits] and suits or 1, 0, seed)
  local o, deck = { s = seed }, st.stock
  for id = 1, 104 do deck[id] = newCard(id, st.suits, false) end
  for i = 104, 2, -1 do
    local j = Sim.Int(o, i) + 1
    deck[i], deck[j] = deck[j], deck[i]
  end
  for i = 0, 53 do
    local pile = st.tab[i % 10 + 1]
    pile[#pile + 1] = table.remove(deck)
  end
  for c = 1, 10 do st.tab[c][#st.tab[c]].up = true end
  return st
end

function Spider.Pile(st, place) return st.tab[place[2]] end

-- How many cards at the end of column c move together (0: it is empty).
function Spider.Run(st, c)
  local pile = st.tab[c]
  local n = #pile > 0 and 1 or 0
  while n > 0 and n < #pile do
    local card, above = pile[#pile - n + 1], pile[#pile - n]
    if not above.up or above.s ~= card.s or above.r ~= card.r + 1 then break end
    n = n + 1
  end
  return n
end

-- After a change of column c: a finished run leaves, the new top turns up.
local function settle(st, c)
  local pile = st.tab[c]
  if #pile >= 13 and pile[#pile].r == 1 and Spider.Run(st, c) >= 13 then
    local run, first = {}, #pile - 12
    for i = 1, 13 do run[i], pile[first + i - 1] = pile[first + i - 1], nil end
    st.done[#st.done + 1] = run
  end
  if #pile > 0 then pile[#pile].up = true end
end

local function fits(card, pile) return #pile == 0 or pile[#pile].r == card.r + 1 end

-- Moves the last n cards of from to the place to. true when it was allowed.
function Spider.Move(st, from, n, to)
  local pile, target = st.tab[from[2]], st.tab[to[2]]
  if not pile or not target or pile == target or n < 1 or n > Spider.Run(st, from[2]) then return false end
  local first = #pile - n + 1
  if not fits(pile[first], target) then return false end
  for i = first, first + n - 1 do target[#target + 1], pile[i] = pile[i], nil end
  settle(st, from[2])
  settle(st, to[2])
  st.moves = st.moves + 1
  return true
end

-- Whether the stock may deal: it has cards and no column is empty (unless there are
-- fewer than ten cards on the columns, so that they cannot all be filled).
function Spider.CanRow(st)
  local empty, n = false, 0
  for c = 1, 10 do
    empty, n = empty or #st.tab[c] == 0, n + #st.tab[c]
  end
  return #st.stock > 0 and (not empty or n < 10)
end

-- Deals one card from the stock onto every column. true when it did.
function Spider.Row(st)
  if not Spider.CanRow(st) then return false end
  for c = 1, 10 do
    local card = table.remove(st.stock)
    card.up = true
    st.tab[c][#st.tab[c] + 1] = card
  end
  for c = 1, 10 do settle(st, c) end
  st.moves = st.moves + 1
  return true
end

-- Sends the last n cards of from where they fit best: onto their own suit (the longest
-- run), then onto another, then into an empty column. true when they went somewhere.
function Spider.Auto(st, from, n)
  local pile = st.tab[from[2]]
  if n < 1 or n > Spider.Run(st, from[2]) then return false end
  local card = pile[#pile - n + 1]
  local best, top
  for c = 1, 10 do
    local target = st.tab[c]
    if target ~= pile and fits(card, target) then
      local value = #target == 0 and 0 or target[#target].s ~= card.s and 1 or 1 + Spider.Run(st, c)
      if not (value == 0 and n == #pile) and (not best or value > top) then best, top = c, value end
    end
  end
  return best ~= nil and Spider.Move(st, from, n, { "t", best })
end

function Spider.Home(st) return 13 * #st.done end
function Spider.Won(st) return #st.done == 8 end

-- How many cards of the columns are still face down.
function Spider.Down(st)
  local n = 0
  for c = 1, 10 do
    for _, card in ipairs(st.tab[c]) do
      if not card.up then n = n + 1 end
    end
  end
  return n
end

-- Text -------------------------------------------------------------------------------
-- A game as text (for the SavedVariables and Undo): "moves;seed;suits;" and the piles
-- with "/" between them: the stock, the ten columns, then every finished run. A card is
-- "-" when it lies face down, "+" when its id is above 52, and a letter.
local LETTERS = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz"
local SIGN, ID = { {}, {} }, {} -- [1 up, 2 down][id] = text; the id by its text without "-"
for id = 1, 104 do
  local at = (id - 1) % 52 + 1
  local text = (id > 52 and "+" or "") .. LETTERS:sub(at, at)
  SIGN[1][id], SIGN[2][id], ID[text] = text, "-" .. text, id
end

function Spider.Save(st)
  local out, n = { st.moves, ";", st.seed, ";", st.suits, ";" }, 6
  local function add(pile)
    for i = 1, #pile do out[n + i] = SIGN[pile[i].up and 1 or 2][pile[i].id] end
    n = n + #pile
  end
  add(st.stock)
  for _, piles in ipairs({ st.tab, st.done }) do
    for _, pile in ipairs(piles) do
      n = n + 1
      out[n] = "/"
      add(pile)
    end
  end
  return table.concat(out)
end

-- The game in text, nil when it is not a whole one.
function Spider.Load(text)
  if type(text) ~= "string" then return nil end
  local moves, seed, suits, rest = text:match("^(%d+);(%d+);([124]);([%a%-%+/]*)$")
  if not moves then return nil end
  local parts = Sim.Split(rest, "/")
  if #parts < 11 or #parts > 19 then return nil end
  suits = tonumber(suits)
  local st = newState(suits, tonumber(moves), tonumber(seed))
  local seen, n = {}, 0
  for i, part in ipairs(parts) do
    local pile = i == 1 and st.stock or st.tab[i - 1]
    if not pile then
      pile = {}
      st.done[i - 11] = pile
    end
    for down, sign in part:gmatch("(%-?)(%+?%a)") do
      local id = ID[sign]
      if seen[id] then return nil end
      seen[id], n = true, n + 1
      pile[#pile + 1] = newCard(id, suits, down == "")
    end
    if i > 11 and #pile ~= 13 then return nil end
  end
  return n == 104 and #st.stock % 10 == 0 and st or nil
end

-- The hint ---------------------------------------------------------------------------
-- It looks at the face-up cards only: { col[1..10] = a letter per face-up card, down[c]
-- = cards face down below them }. Progress is a finished run, a card turned up or two
-- runs of one suit joined; whole runs only are moved for it, so nothing the hints did
-- is taken apart again and following them never goes round in circles.
local LOOK, LOOK_AHEAD = 1200, 200 -- positions looked at in one search; in one that only looks ahead

local SUIT, RANK = {}, {} -- by the byte of a letter
for at = 1, 52 do
  local b = LETTERS:byte(at)
  SUIT[b], RANK[b] = math.floor((at - 1) / 13) + 1, (at - 1) % 13 + 1
end

local function view(st)
  local v = { col = {}, down = {} }
  for c = 1, 10 do
    local t, down = {}, 0
    for _, card in ipairs(st.tab[c]) do
      if card.up then
        local at = (card.s - 1) * 13 + card.r
        t[#t + 1] = LETTERS:sub(at, at)
      else down = down + 1 end
    end
    v.col[c], v.down[c] = table.concat(t), down
  end
  return v
end

-- How many cards at the end of col are one run (their letters count down by one).
local function runOf(col)
  local n = math.min(1, #col)
  while n > 0 and n < #col do
    local b, above = col:byte(-n), col:byte(-n - 1)
    if SUIT[above] ~= SUIT[b] or RANK[above] ~= RANK[b] + 1 then break end
    n = n + 1
  end
  return n
end

-- What moving the whole run (n cards) of column c to column to is worth: 0 when it is
-- no progress, nil when it does not fit. v.full: runs that are a whole column stay.
local function worth(v, c, n, to)
  local col, target = v.col[c], v.col[to]
  local b = col:byte(-n)
  local turns = n == #col and v.down[c] > 0
  if target == "" then return turns and 10 or 0 end
  local top = target:byte(-1)
  if RANK[top] ~= RANK[b] + 1 then return nil end
  if SUIT[top] == SUIT[b] then
    if v.full and n == #col and not turns then return nil end
    return (turns and 200 or 100) + n + runOf(target)
  end
  return turns and 50 + math.min(9, v.down[c]) or 0
end

-- The best progress one move makes: from column, n, to column.
local function best(v)
  local top, from, count, to = 0, nil, nil, nil
  local runs = {}
  for c = 1, 10 do runs[c] = runOf(v.col[c]) end
  for c = 1, 10 do
    local n = runs[c]
    for t = 1, n > 0 and 10 or 0 do
      if t ~= c then
        local w = worth(v, c, n, t)
        if w and w > top then top, from, count, to = w, c, n, t end
        -- A part of a run when it finishes the other one.
        local target, low = v.col[t], RANK[v.col[c]:byte(-1)]
        if target ~= "" and low == 1 then
          local over = target:byte(-1)
          local part = RANK[over] - 1
          if SUIT[over] == SUIT[v.col[c]:byte(-1)] and part >= 1 and part <= n and part + runs[t] >= 13 and top < 1000 then
            top, from, count, to = 1000, c, part, t
          end
        end
      end
    end
  end
  return from, count, to
end

local function moved(v, c, n, to)
  local new = { col = {}, down = v.down, full = v.full }
  for i = 1, 10 do new.col[i] = v.col[i] end
  new.col[c], new.col[to] = v.col[c]:sub(1, -n - 1), v.col[to] .. v.col[c]:sub(-n)
  return new
end

-- The first move of the shortest way to progress: from column, n, to column.
local function search(v, limit)
  local queue, first, at = { v }, {}, 1
  local seen = { [table.concat(v.col, "/")] = true }
  while queue[at] and #queue < (limit or LOOK) do
    local w = queue[at]
    for c = 1, 10 do
      local n = runOf(w.col[c])
      for to = 1, n > 0 and 10 or 0 do
        if to ~= c and not (w.col[to] == "" and n == #w.col[c]) and worth(w, c, n, to) == 0 then
          local new = moved(w, c, n, to)
          local key = table.concat(new.col, "/")
          if not seen[key] then
            seen[key] = true
            local last = #queue + 1
            queue[last], first[last] = new, first[at] or { c, n, to }
            if best(new) then return unpack(first[last]) end
          end
        end
      end
    end
    at = at + 1
  end
end

-- Without progress in sight: puts a run in order, onto a card of another suit, when it
-- does not lie on its next higher card now.
local function tidy(v)
  for c = 1, 10 do
    local col = v.col[c]
    local n = runOf(col)
    if n > 0 and n < #col and RANK[col:byte(-n - 1)] ~= RANK[col:byte(-n)] + 1 then
      for to = 1, 10 do
        if to ~= c and v.col[to] ~= "" and worth(v, c, n, to) then return c, n, to end
      end
    end
  end
end

-- The run for an empty column, so that the stock may deal: one that is not in order where
-- it lies, before one that is; the highest card first.
local function filler(v)
  local from, count, to, top
  for c = 1, 10 do
    local col = v.col[c]
    if col == "" then to = to or c
    else
      local n = runOf(col)
      if n == #col then n = n - 1 end -- a run alone: all but its King, Queen, ..
      if n > 0 then
        local above, b = col:byte(-n - 1), col:byte(-n)
        local value = RANK[b] + (RANK[above] ~= RANK[b] + 1 and 40 or SUIT[above] ~= SUIT[b] and 20 or 0)
        if not top or value > top then from, count, top = c, n, value end
      end
    end
  end
  return to and from, count, to
end

-- Whether the stock is held up when all that can be joined is joined: in the end only a
-- part of a run could fill the last empty column. Then the runs stay apart until it has dealt.
local function joinsTooMuch(v)
  for _ = 1, 40 do
    local from, n, to = best(v)
    if not from then from, n, to = search(v, LOOK_AHEAD) end
    if not from then from, n, to = tidy(v) end
    if not from then
      from, n, to = filler(v)
      if not from then return false end -- every column is full
      if n < runOf(v.col[from]) then return true end
    end
    local new = moved(v, from, n, to)
    if (new.col[from] == "" and v.down[from] > 0) or runOf(new.col[to]) >= 13 then return false end
    v = new
  end
  return true
end

-- What to do next: { from, n, to }, { row = true } (deal from the stock), or nil when
-- nothing is left that helps. In this order: finish a run, join two of one suit, turn a
-- card up, a move that leads to one of these, put a run in order, the stock.
function Spider.Hint(st)
  if Spider.Won(st) then return nil end
  local v = view(st)
  v.full = #st.stock > 0 and joinsTooMuch(v)
  local from, n, to = best(v)
  if not from and not v.full then from, n, to = search(v) end
  if not from and #st.stock > 0 then
    from, n, to = tidy(v)
    if not from then
      if Spider.CanRow(st) then return { row = true } end
      from, n, to = filler(v)
    end
  end
  return from and { from = { "t", from }, n = n, to = { "t", to } } or nil
end
