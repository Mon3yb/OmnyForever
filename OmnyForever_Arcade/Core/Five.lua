-- Arcade: Five in a Row, and every other game of "so many in a row" on a board the two fill in turns
-- (Tic-Tac-Toe among the side games). Pure rules; who plays whom, and how it travels, is Core/Side.lua's.
--
-- A kind (Five.Kind, by the game's text of Setup.lua): w, h, need (so many or more in a row win), drop (a stone
--   falls to the lowest free field of its column). Five in a Row is set up before the game (Setup.lua): four or
--   five in a row, on a small, a usual or a large board; what that is Five.BOARDS says.
-- A board: kind, first (the seat that begins), turn (the seat to move, nil once it is over), moves = { field, ... },
--   by[n] (the seat whose move that was), cells[1 .. w * h] = 0, 1 or 2 (the seat), row by row from the top,
--   last (the last field), winner (1, 2 or "draw"), line (the fields of the winning row, all of it when it is longer)
-- Board 1 of a series is begun by the invited one (seat 2), then the two alternate (Five.First).
local _, ns = ...

local floor = math.floor

local Five = {}
ns.Five = Five

Five.KINDS = {
  ["five"] = { w = 9, h = 8, need = 5, drop = true },
  ["tictactoe"] = { w = 3, h = 3, need = 3 },
}

-- How wide and high a small, a usual and a large board is, for four and for five in a row. Four in a row on
-- the usual board is the Connect Four everybody knows; five in a row on it is what the game did before 0.10.0.
-- No board has more than 127 fields: a move must stay one byte in Five.Pack.
Five.BOARDS = {
  [4] = { { 6, 5 }, { 7, 6 }, { 9, 8 } },
  [5] = { { 8, 7 }, { 9, 8 }, { 11, 10 } },
}

-- Columns and rows of the board, nil when need or board is none of the choices.
function Five.Size(need, board)
  local sizes = Five.BOARDS[need]
  local size = sizes and sizes[board]
  return size and size[1], size and size[2]
end

local made = {} -- kinds of a game text with options, by that text

-- The kind of a game's text ("five", "five;n4;b3", "tictactoe"), nil when this version has no such game.
function Five.Kind(text)
  if type(text) ~= "string" then return nil end
  if Five.KINDS[text] then return Five.KINDS[text] end
  if made[text] then return made[text] end
  local key, set = ns.Setup.Read(text)
  if key ~= "five" then return nil end
  local w, h = Five.Size(set.need, set.board)
  if not w then return nil end
  made[text] = { w = w, h = h, need = set.need, drop = true }
  return made[text]
end

-- The most fields a board of this version can have (the window builds that many).
function Five.MostFields()
  local most = 0
  for _, sizes in pairs(Five.BOARDS) do
    for _, size in ipairs(sizes) do most = math.max(most, size[1] * size[2]) end
  end
  for _, kind in pairs(Five.KINDS) do most = math.max(most, kind.w * kind.h) end
  return most
end

-- Who begins the board of that number.
function Five.First(board) return board % 2 == 1 and 2 or 1 end

-- Who makes the move of that number on a board first has begun.
function Five.Mover(first, n) return n % 2 == 1 and first or 3 - first end

function Five.New(text, first)
  local kind = Five.Kind(text)
  local st = { kind = kind, first = first, turn = first, moves = {}, by = {}, cells = {} }
  for i = 1, kind.w * kind.h do st.cells[i] = 0 end
  return st
end

-- Where a stone put on field comes to lie, nil when it cannot.
function Five.Landing(st, field)
  local k = st.kind
  if type(field) ~= "number" or field % 1 ~= 0 or field < 1 or field > k.w * k.h then return nil end
  if not k.drop then return st.cells[field] == 0 and field or nil end
  for i = (k.h - 1) * k.w + (field - 1) % k.w + 1, 1, -k.w do if st.cells[i] == 0 then return i end end
end

local WAYS = { { 1, 0 }, { 0, 1 }, { 1, 1 }, { 1, -1 } }

-- The row through field that is long enough, nil when there is none.
local function row(st, field)
  local k, seat = st.kind, st.cells[field]
  local x, y = (field - 1) % k.w, floor((field - 1) / k.w)
  for _, way in ipairs(WAYS) do
    local line = { field }
    for _, dir in ipairs({ 1, -1 }) do
      local a, b = x + way[1] * dir, y + way[2] * dir
      while a >= 0 and b >= 0 and a < k.w and b < k.h and st.cells[b * k.w + a + 1] == seat do
        line[#line + 1] = b * k.w + a + 1
        a, b = a + way[1] * dir, b + way[2] * dir
      end
    end
    if #line >= k.need then
      table.sort(line)
      return line
    end
  end
end

-- Puts the stone of the seat to move on field (where it comes to lie). false when that is no move.
function Five.Play(st, field)
  if not st.turn or Five.Landing(st, field) ~= field then return false end
  local seat = st.turn
  st.cells[field], st.last = seat, field
  st.moves[#st.moves + 1] = field
  st.by[#st.moves] = seat
  st.line = row(st, field)
  st.winner = st.line and seat or #st.moves == #st.cells and "draw" or nil
  st.turn = not st.winner and 3 - seat or nil
  return true
end

-- The board after moves, nil when they are not all moves.
function Five.Replay(text, first, moves)
  local st = Five.New(text, first)
  for _, field in ipairs(moves) do if not Five.Play(st, field) then return nil end end
  return st
end

-- Moves as text ------------------------------------------------------------------------------------------
-- Three moves are four characters, so the 110 of the largest board are 147 and stay below the 255 bytes of a
-- message; only plain letters, digits, "_" and "." are used. No move at all: "-".

local ABC = "0123456789ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz_."
local VALUE = {}
for i = 1, 64 do VALUE[ABC:sub(i, i)] = i - 1 end
local BASE = 128 -- more fields than any board has; three of them are less than 64 ^ 4

function Five.Pack(moves)
  if not moves[1] then return "-" end
  local out = {}
  for i = 1, #moves, 3 do
    local n, chars = 0, 1
    for j = i, math.min(i + 2, #moves) do n, chars = n * BASE + moves[j], chars + 1 end
    local part = ""
    for _ = 1, chars do part, n = ABC:sub(n % 64 + 1, n % 64 + 1) .. part, floor(n / 64) end
    out[#out + 1] = part
  end
  return table.concat(out)
end

-- The moves of such a text, nil when it is none.
function Five.Unpack(text)
  if text == "-" then return {} end
  local moves = {}
  for i = 1, #text, 4 do
    local part = text:sub(i, i + 3)
    local n, count = 0, #part - 1
    if count < 1 then return nil end
    for j = 1, #part do
      local v = VALUE[part:sub(j, j)]
      if not v then return nil end
      n = n * 64 + v
    end
    local three, at = {}, #moves
    for j = count, 1, -1 do three[j], n = n % BASE, floor(n / BASE) end
    if n > 0 then return nil end
    for j = 1, count do moves[at + j] = three[j] end
  end
  return Five.Pack(moves) == text and moves or nil
end
