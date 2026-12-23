-- Arcade: Tic-Tac-Toe. The two take turns: the seat whose turn it is picks a
-- field, the other one's Pick is an empty one its client locks by itself
-- (Idle), so the Session plays it like any other game. Pure.
--
-- State: { round, first (the seat that started: X), turn (the seat to move),
--   cells[1..9] = 0 (free), 1 or 2 (the seat), row by row; winner }
-- A Pick: "1" .. "9" (the field), "-" from the seat that waits.
local _, ns = ...

local Sim = ns.Sim
local floor = math.floor

local TicTacToe = {}
ns.TicTacToe = TicTacToe

local LINES = { { 1, 2, 3 }, { 4, 5, 6 }, { 7, 8, 9 }, { 1, 4, 7 }, { 2, 5, 8 }, { 3, 6, 9 }, { 1, 5, 9 }, { 3, 5, 7 } }
local BEST_FIRST = { 5, 1, 3, 7, 9, 2, 4, 6, 8 } -- the timer's choice: centre, corners, edges
local WAIT = "-"

-- Neither player knows who starts before both random numbers are shown.
function TicTacToe.Start(a, b)
  local first = Sim.Seed(a, b) % 2 + 1
  return { round = 1, first = first, turn = first, cells = { 0, 0, 0, 0, 0, 0, 0, 0, 0 } }
end

function TicTacToe.Mark(st, seat) return seat == st.first and "X" or "O" end

function TicTacToe.Idle(st, seat) return seat ~= st.turn and WAIT or nil end

function TicTacToe.CanPlay(st, seat, choice)
  if seat ~= st.turn then
    if choice == WAIT then return true end
    return false, "not your turn"
  end
  if type(choice) ~= "string" or not choice:match("^[1-9]$") then return false, "malformed" end
  if st.cells[tonumber(choice)] ~= 0 then return false, "taken" end
  return true
end

-- The three fields of a full row, nil when there is none.
function TicTacToe.Line(cells)
  for _, l in ipairs(LINES) do
    local seat = cells[l[1]]
    if seat ~= 0 and seat == cells[l[2]] and seat == cells[l[3]] then return l end
  end
end

local function free(cells)
  local list = {}
  for i = 1, 9 do if cells[i] == 0 then list[#list + 1] = i end end
  return list
end

local GROW, DRAW_LINE = 10, 24 -- frames a mark, then the line through a row, takes to appear

-- Returns the next state and what the UI shows: { frames ({ grow, line }: how
-- much of the mark and of the line is there), events, cell, seat, line }.
function TicTacToe.Resolve(st, picks)
  local seat, cell = st.turn, tonumber(picks[st.turn])
  local next = { round = st.round + 1, first = st.first, turn = 3 - seat, cells = {} }
  for i = 1, 9 do next.cells[i] = i == cell and seat or st.cells[i] end
  local last = { lead = 0, tail = 0.15, frames = {}, events = { { k = "mark", s = 1, seat = seat, cell = cell } },
    cell = cell, seat = seat, line = TicTacToe.Line(next.cells), after = next }
  for i = 1, GROW do last.frames[i] = { grow = i / GROW, line = 0 } end
  if last.line then
    next.winner = seat
    for i = 1, DRAW_LINE do last.frames[GROW + i] = { grow = 1, line = i / DRAW_LINE } end
    last.events[2] = { k = "row", s = GROW + 1, seat = seat }
    last.tail = 1.6
  elseif #free(next.cells) == 0 then
    next.winner = "draw"
    last.events[2] = { k = "full", s = GROW }
    last.tail = 1.6
  end
  return next, last
end

function TicTacToe.Serialize(st) return st.round .. ";" .. st.first .. ";" .. st.turn .. ";" .. table.concat(st.cells) end

function TicTacToe.Auto(st, seat)
  if seat ~= st.turn then return WAIT end
  for _, i in ipairs(BEST_FIRST) do if st.cells[i] == 0 then return tostring(i) end end
end

-- The field that completes a row for seat, nil when there is none.
local function completes(cells, seat)
  for _, l in ipairs(LINES) do
    local mine, gap = 0, nil
    for _, i in ipairs(l) do
      if cells[i] == seat then mine = mine + 1 elseif cells[i] == 0 then gap = i end
    end
    if mine == 2 and gap then return gap end
  end
end

-- The bot takes a row, stops one, likes the centre and else picks at random.
-- It does not see a fork coming: a perfect one would only ever draw.
function TicTacToe.NewBot(st, seat, random)
  local choice = WAIT
  if seat == st.turn then
    local cell = completes(st.cells, seat) or completes(st.cells, 3 - seat)
    if not cell and st.cells[5] == 0 and random() < 0.5 then cell = 5 end
    if not cell then
      local list = free(st.cells)
      cell = list[floor(random() * #list) + 1]
    end
    choice = tostring(cell)
  end
  return { Step = function() end, Done = function() return true end, Choice = function() return choice end }
end
