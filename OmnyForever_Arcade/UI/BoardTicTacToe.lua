-- Arcade: Tic-Tac-Toe on the game window's board (see GameWindow.lua).
local _, ns = ...

local TicTacToe = ns.TicTacToe

local Board = { DIRECT = true }
ns.Boards = ns.Boards or {}
ns.Boards.tictactoe = Board

local CELL, BAR = 134, 6
local LEFT, TOP = 320 - 1.5 * CELL, 235 - 1.5 * CELL -- the grid in the middle of the 640x470 canvas
local ARM, STROKE = 38, 7 -- half the size of a mark, its thickness (as the Ring of an O)
local SLATE, CHALK, WHITE = { 0.10, 0.12, 0.13 }, { 0.62, 0.66, 0.68 }, { 1, 1, 1 }
local GREEN, RED = ns.GameWindow.ME, ns.GameWindow.THEM
local FIELDS = { "the top left corner", "the top edge", "the top right corner", "the left edge", "the centre", "the right edge",
  "the bottom left corner", "the bottom edge", "the bottom right corner" }

local function centre(cell)
  return LEFT + ((cell - 1) % 3 + 0.5) * CELL, TOP + (math.floor((cell - 1) / 3) + 0.5) * CELL
end

-- The free field at x, y, nil when there is none.
local function freeAt(v, x, y)
  local col, row = math.floor((x - LEFT) / CELL), math.floor((y - TOP) / CELL)
  if col < 0 or col > 2 or row < 0 or row > 2 then return nil end
  local cell = row * 3 + col + 1
  return v.state.cells[cell] == 0 and cell or nil
end

function Board.Reset(v) v.plan = {} end
function Board.Key() return "grid" end

function Board.Back(_, g)
  g:Rect(LEFT - 20, TOP - 20, 3 * CELL + 40, 3 * CELL + 40, SLATE, 1, 1)
  for i = 1, 2 do
    g:Rect(LEFT + i * CELL - BAR / 2, TOP, BAR, 3 * CELL, CHALK, 0.7, 2)
    g:Rect(LEFT, TOP + i * CELL - BAR / 2, 3 * CELL, BAR, CHALK, 0.7, 2)
  end
end

-- seat's mark in cell; grow (0 .. 1): how much of it is there yet.
local function mark(v, g, seat, cell, alpha, grow)
  local x, y = centre(cell)
  local color = seat == v.seat and GREEN or RED
  if TicTacToe.Mark(v.state, seat) == "O" then
    g:Ring(x, y, (ARM + 4) * grow, color, alpha, 10)
    return
  end
  -- An X is two strokes, one after the other.
  local one, two = math.min(1, grow * 2), math.max(0, grow * 2 - 1)
  g:Line(x - ARM, y - ARM, x - ARM + 2 * ARM * one, y - ARM + 2 * ARM * one, STROKE, color, alpha, 10)
  if two > 0 then g:Line(x + ARM, y - ARM, x + ARM - 2 * ARM * two, y - ARM + 2 * ARM * two, STROKE, color, alpha, 10) end
end

function Board.Draw(v, g)
  local f, last, cells = v.play and v.frame, v.last, v.state.cells
  for i = 1, 9 do
    if cells[i] ~= 0 then mark(v, g, cells[i], i, 1, 1) end
  end
  if f then mark(v, g, last.seat, last.cell, 1, f.grow) end
  -- The line through the row: while it is drawn, and under the result.
  local line, share = last and last.line, f and f.line or 1
  if line and share > 0 and (f or v.state.winner == last.seat) then
    local x1, y1 = centre(line[1])
    local x2, y2 = centre(line[3])
    x1, y1, x2, y2 = x1 + (x1 - x2) * 0.2, y1 + (y1 - y2) * 0.2, x2 + (x2 - x1) * 0.2, y2 + (y2 - y1) * 0.2
    g:Line(x1, y1, x1 + (x2 - x1) * share, y1 + (y2 - y1) * share, 6, WHITE, 0.9, 14)
  end
  if v.canPlan then
    local over = freeAt(v, v.canvas:Mouse())
    if over and (not v.plan.down or v.plan.down == over) then mark(v, g, v.seat, over, v.plan.down and 0.6 or 0.25, 1) end
  elseif not v.play and not v.state.winner and v.plan.cell and cells[v.plan.cell] == 0 then
    mark(v, g, v.seat, v.plan.cell, 0.6, 1) -- on its way to the other client
  end
end

-- Pressed and let go on the same free field: that is the Pick.
function Board.Down(v, x, y) v.plan.down, v.plan.cell = freeAt(v, x, y), nil end
function Board.Move() end
function Board.Up(v, x, y)
  local cell = freeAt(v, x, y)
  v.plan.cell = cell == v.plan.down and cell or nil
  v.plan.down = nil
end

function Board.Tools() return {} end
function Board.Choice(v) return v.plan.cell and tostring(v.plan.cell) or nil end
function Board.Hint(v) return "Your turn: click a free field. You are " .. TicTacToe.Mark(v.state, v.seat) .. "." end
function Board.Tip(v) return v.lines[1] or "Three in a row win." end
function Board.Wait(v)
  local turn = v.state and v.state.turn
  if turn == v.seat then return "Placing your " .. TicTacToe.Mark(v.state, turn) .. "..." end
  return turn and v.Name(turn) .. " is to move..." or ""
end

function Board.Score(v)
  local st = v.state
  local middle = not st.winner and (st.turn == v.seat and "Your turn" or v.Name(st.turn) .. "'s turn") or ""
  local mine, theirs = TicTacToe.Mark(st, v.seat), TicTacToe.Mark(st, 3 - v.seat)
  if not st.need then return mine, middle, theirs end
  return mine .. "  " .. st.wins[v.seat], middle ~= "" and middle .. ", first to " .. st.need or "First to " .. st.need, st.wins[3 - v.seat] .. "  " .. theirs
end

function Board.Event(v, e)
  local mine = e.seat == v.seat
  if e.k == "mark" then
    v.Say(v.Name(e.seat) .. (mine and " take " or " takes ") .. FIELDS[e.cell] .. ".")
  elseif e.k == "row" then
    v.canvas:Shake(5)
    v.Say(v.Name(e.seat) .. (mine and " have " or " has ") .. "three in a row.")
  elseif e.k == "full" then
    v.Say("No field left and no row: a draw.")
  end
end
