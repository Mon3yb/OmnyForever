-- Arcade: Zeppelin Hunt, the side game of the hidden fleet. Pure rules; who plays whom, and how it travels,
-- is Core/Side.lua's.
--
-- Four zeppelins (4 + 3 + 3 + 2 = 12 parts) hide in an 8 x 8 sky. Three shots a turn; whoever was invited
-- begins. All twelve parts hit does not win at once: if the one who began is done, the other one still gets
-- one last salvo, and both done is a draw.
--
-- Everybody places the own fleet; zeppelins may lie side by side, never on each other. Nobody sees the other's map and
-- nobody may move it once the shooting starts, and there is no server to keep either honest. So the map is written
-- into a **salt**: a code for each zeppelin and some random characters behind them, so nobody can guess it. Every
-- message carries Lock(salt), the hash of it, and once the board is over the salt itself; then the other client reads
-- the fleet out of it and Checks every answer it was given.
--
-- Both players' shots stand in **one list**, three of one and three of the other, so Side.lua can merge it as
-- it merges Five in a Row: whose shot number n was follows from the list alone and from nothing else, the
-- fleets included. What a shot hit only the one shot at knows, so every message carries besides the shots the
-- sender's answers to the receiver's (m miss, h hit, s the last part of a zeppelin) and, as hits side by side may be
-- two of them, a code for every zeppelin that is down (Down). My answers to their shots
-- I work out myself; theirs to mine I keep (told). While the answer to my last salvo is missing I do not know
-- whether I am done, and the board is not over, whatever I believe I have hit (unsure).
--
-- A board: kind, first (the seat that begins), turn (the seat to shoot, nil once it is over), moves and
--   by[n] (whose shot that was), shots[seat] and shot[seat][field], hits[seat] (parts of the other's fleet
--   hit, as far as this client knows), unsure[seat], salvo (shots of the running one), lastSalvo (the one who
--   began is done), winner (1, 2 or "draw"), last (the field shot last)
-- Mine (seat me) is written in my own salt; told are their answers to my shots, as far as they are here.
local _, ns = ...

local ceil, floor = math.ceil, math.floor

local Zeppelins = {}
ns.Zeppelins = Zeppelins

local W, H = 8, 8
local FIELDS = W * H
Zeppelins.FLEET = { 4, 3, 3, 2 } -- the lengths, laid in this order
Zeppelins.PARTS = 12 -- their sum: so many hits are a whole fleet
Zeppelins.SALVO = 3 -- shots a turn
Zeppelins.SALT = 14 -- characters of a salt: two for each zeppelin, the rest random
Zeppelins.KIND = { w = W, h = H, shoot = true, parts = Zeppelins.PARTS, salvo = Zeppelins.SALVO }

local PARTS, SALVO = Zeppelins.PARTS, Zeppelins.SALVO

-- The fleet ------------------------------------------------------------------------------------------------

local LETTERS = "0123456789abcdefghijklmnopqrstuvwxyz"

-- The fields of a zeppelin that long whose first part is at col and row (from 0 on); down: one below the other. nil
-- when it does not lie in the sky.
function Zeppelins.Cells(len, col, row, down)
  if col < 0 or row < 0 or col + (down and 1 or len) > W or row + (down and len or 1) > H then return nil end
  local cells = {}
  for i = 0, len - 1 do cells[i + 1] = row * W + col + 1 + i * (down and W or 1) end
  return cells
end

-- Where a zeppelin lies: col and row of its first part, and whether it goes down.
function Zeppelins.At(cells) return (cells[1] - 1) % W, floor((cells[1] - 1) / W), cells[2] - cells[1] == W end

-- Whether cells are free for zeppelin number skip (nil: for another one) of the fleet.
function Zeppelins.Free(fleet, cells, skip)
  if not cells then return false end
  for n, other in ipairs(fleet) do
    if n ~= skip then
      for _, a in ipairs(other) do for _, b in ipairs(cells) do if a == b then return false end end end
    end
  end
  return true
end

-- Zeppelin n turned around its part (1: the first); when there is no room, the nearest place within two fields. nil: none.
function Zeppelins.Turned(fleet, n, part)
  local cells = fleet[n]
  local col, row, down = Zeppelins.At(cells)
  if down then col, row = col - part + 1, row + part - 1 else col, row = col + part - 1, row - part + 1 end
  local best, least
  for x = -2, 2 do
    for y = -2, 2 do
      local there, far = Zeppelins.Cells(#cells, col + x, row + y, not down), math.abs(x) + math.abs(y)
      if (not least or far < least) and Zeppelins.Free(fleet, there, n) then best, least = there, far end
    end
  end
  return best
end

local BASE = #LETTERS
-- Zeppelin n of a fleet as two characters: which, where and which way.
local function code(n, cells)
  local v = (n - 1) * FIELDS * 2 + (cells[1] - 1) * 2 + (cells[2] - cells[1] == W and 1 or 0)
  return LETTERS:sub(floor(v / BASE) + 1, floor(v / BASE) + 1) .. LETTERS:sub(v % BASE + 1, v % BASE + 1)
end
-- Its number and fields out of that, nil when it is none.
local function decode(text)
  local a, b = LETTERS:find(text:sub(1, 1), 1, true), LETTERS:find(text:sub(2, 2), 1, true)
  local v = a and b and #text == 2 and (a - 1) * BASE + b - 1
  local n = v and floor(v / (FIELDS * 2)) + 1
  local len = n and Zeppelins.FLEET[n]
  if not len then return nil end
  v = v % (FIELDS * 2)
  local field = floor(v / 2)
  local cells = Zeppelins.Cells(len, field % W, floor(field / W), v % 2 == 1)
  if cells then return n, cells end
end

-- The secret of this fleet, new every time. random(): [0, 1).
function Zeppelins.SaltOf(fleet, random)
  local out = {}
  for n, cells in ipairs(fleet) do out[n] = code(n, cells) end
  for i = #out + 1, #out + Zeppelins.SALT - 2 * #fleet do
    local at = floor(random() * BASE) + 1
    out[i] = LETTERS:sub(at, at)
  end
  return table.concat(out)
end

-- The secret of a fleet that lies anywhere.
function Zeppelins.Salt(random)
  local fleet = {}
  for n, len in ipairs(Zeppelins.FLEET) do
    local cells
    repeat cells = Zeppelins.Cells(len, floor(random() * W), floor(random() * H), random() < 0.5) until Zeppelins.Free(fleet, cells)
    fleet[n] = cells
  end
  return Zeppelins.SaltOf(fleet, random)
end

function Zeppelins.Lock(salt) return ns.Hash.Of(salt) end

-- The map in that salt: { { field, ... }, ... }, one list of fields for each zeppelin. nil when it is none.
function Zeppelins.Fleet(salt)
  if type(salt) ~= "string" or #salt ~= Zeppelins.SALT then return nil end
  local fleet = {}
  for i = 1, #Zeppelins.FLEET do
    local n, cells = decode(salt:sub(2 * i - 1, 2 * i))
    if n ~= i or not Zeppelins.Free(fleet, cells) then return nil end
    fleet[i] = cells
  end
  return fleet
end

-- The zeppelin that field is a part of, nil for the open sky.
function Zeppelins.PartOf(fleet, field)
  for _, cells in ipairs(fleet or {}) do
    for _, cell in ipairs(cells) do if cell == field then return cells end end
  end
end

-- What the fleet's owner answers to those shots, in their order: "m" a miss, "h" a hit, "s" the part that
-- finishes a zeppelin.
function Zeppelins.Answers(fleet, shots)
  local down, out = {}, {}
  for i, field in ipairs(shots) do
    local cells = Zeppelins.PartOf(fleet, field)
    if not cells then
      out[i] = "m"
    else
      down[field] = true
      local whole = true
      for _, cell in ipairs(cells) do whole = whole and down[cell] end
      out[i] = whole and "s" or "h"
    end
  end
  return table.concat(out)
end

-- What the fleet's owner says of the zeppelins that went down by those shots: their codes, in the order they fell.
function Zeppelins.Down(fleet, shots)
  local hit, said, out = {}, {}, {}
  for _, field in ipairs(shots) do
    hit[field] = true
    for n, cells in ipairs(fleet) do
      local whole = not said[n]
      for _, cell in ipairs(cells) do whole = whole and hit[cell] end
      if whole then said[n], out[#out + 1] = true, code(n, cells) end
    end
  end
  return table.concat(out)
end

-- Whether text is one of n zeppelins that are down.
function Zeppelins.IsDown(text, n)
  if #text ~= 2 * n then return false end
  for i = 1, n do if not decode(text:sub(2 * i - 1, 2 * i)) then return false end end
  return true
end

-- The fields of the zeppelins that are down after those shots ({ [field] = true }), for a fleet I know.
function Zeppelins.Sunk(fleet, shot)
  local sunk = {}
  for _, cells in ipairs(fleet or {}) do
    local whole = true
    for _, cell in ipairs(cells) do whole = whole and shot[cell] end
    if whole then for _, cell in ipairs(cells) do sunk[cell] = true end end
  end
  return sunk
end

-- The same out of what Down says, for theirs: { [field] = the fields of its zeppelin }.
function Zeppelins.Downed(down)
  local out = {}
  for i = 1, #down, 2 do
    local _, cells = decode(down:sub(i, i + 1))
    for _, cell in ipairs(cells or {}) do out[cell] = cells end
  end
  return out
end

-- Whether salt is the one that was locked in, and whether told and down fit the fleet in it. true, or false and
-- why: "lock" (another map, or none) or "answers" (something was not true). shots: mine, told: their answers to them.
function Zeppelins.Checks(lock, salt, shots, told, down)
  local fleet = Zeppelins.Fleet(salt)
  if not fleet or Zeppelins.Lock(salt) ~= lock then return false, "lock" end
  local known = {}
  for i = 1, #told do known[i] = shots[i] end
  if Zeppelins.Answers(fleet, known) ~= told or Zeppelins.Down(fleet, known) ~= (down or "") then return false, "answers" end
  return true
end

-- The board ------------------------------------------------------------------------------------------------

-- who: seat (mine), fleet (mine, nil before it is drawn), told (their answers to my shots, as far as they are here).
function Zeppelins.New(first, who)
  who = who or {}
  return { kind = Zeppelins.KIND, first = first, turn = first, moves = {}, by = {}, shots = { {}, {} },
    shot = { {}, {} }, hits = { 0, 0 }, unsure = { false, false }, salvo = 0,
    me = who.seat, fleet = who.fleet, told = who.told or "" }
end

-- Whether a shot at field is one now; the field itself, as Five.Landing does.
function Zeppelins.Landing(st, field)
  if not st.turn then return nil end
  if type(field) ~= "number" or field % 1 ~= 0 or field < 1 or field > FIELDS then return nil end
  return not st.shot[st.turn][field] and field or nil
end

-- Shoots at field for the seat whose turn it is. false when that is no shot.
function Zeppelins.Play(st, field)
  if Zeppelins.Landing(st, field) ~= field then return false end
  local seat = st.turn
  local n, mine = #st.moves + 1, #st.shots[seat] + 1
  st.moves[n], st.by[n], st.last = field, seat, field
  st.shots[seat][mine], st.shot[seat][field] = field, true
  if seat == st.me then
    local letter = st.told:sub(mine, mine)
    if letter == "" then st.unsure[seat] = true
    elseif letter ~= "m" then st.hits[seat] = st.hits[seat] + 1 end
  elseif st.fleet then
    if Zeppelins.PartOf(st.fleet, field) then st.hits[seat] = st.hits[seat] + 1 end
  else
    st.unsure[seat] = true
  end
  -- A salvo is three shots, or fewer when the sky holds no more field for this seat.
  st.salvo = st.salvo + 1
  if st.salvo < SALVO and mine < FIELDS then return true end
  st.salvo = 0
  local done = not st.unsure[seat] and st.hits[seat] >= PARTS
  if done and seat == st.first then
    st.lastSalvo = true -- the other one still gets one salvo
  elseif done then
    st.winner = st.lastSalvo and "draw" or seat
  elseif st.lastSalvo and seat ~= st.first and not st.unsure[seat] then
    st.winner = st.first
  end
  st.turn = not st.winner and 3 - seat or nil
  return true
end

-- The board after moves, nil when they are not all shots.
function Zeppelins.Replay(first, moves, who)
  local st = Zeppelins.New(first, who)
  for _, field in ipairs(moves) do if not Zeppelins.Play(st, field) then return nil end end
  return st
end

-- Shots and answers as text ----------------------------------------------------------------------------------
-- A field is one of 64, so one shot is one character. An answer is one of three, so three of them are one.

local ABC = "0123456789ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz_."
local VALUE = {}
for i = 1, 64 do VALUE[ABC:sub(i, i)] = i - 1 end
local SAID, LETTER = { m = 0, h = 1, s = 2 }, { [0] = "m", [1] = "h", [2] = "s" }

function Zeppelins.Pack(moves)
  if not moves[1] then return "-" end
  local out = {}
  for i, field in ipairs(moves) do out[i] = ABC:sub(field, field) end
  return table.concat(out)
end

-- The shots of such a text, nil when it is none.
function Zeppelins.Unpack(text)
  if text == "-" then return {} end
  if #text > FIELDS * 2 then return nil end
  local moves = {}
  for i = 1, #text do
    local v = VALUE[text:sub(i, i)]
    if not v then return nil end
    moves[i] = v + 1
  end
  return moves
end

function Zeppelins.PackAnswers(told)
  if told == "" then return "-" end
  local out = {}
  for i = 1, #told, 3 do
    local n = 0
    for j = i, i + 2 do n = n * 3 + (SAID[told:sub(j, j)] or 0) end
    out[#out + 1] = ABC:sub(n + 1, n + 1)
  end
  return table.concat(out)
end

-- The n answers of such a text, nil when it is none of that many.
function Zeppelins.UnpackAnswers(text, n)
  if n == 0 then return text == "-" and "" or nil end
  if text == "-" or #text ~= ceil(n / 3) then return nil end
  local out = {}
  for i = 1, #text do
    local v = VALUE[text:sub(i, i)]
    if not v or v > 26 then return nil end
    out[#out + 1] = LETTER[floor(v / 9)] .. LETTER[floor(v / 3) % 3] .. LETTER[v % 3]
  end
  local told = table.concat(out):sub(1, n)
  return Zeppelins.PackAnswers(told) == text and told or nil
end

-- How many salvos those shots were, for the scores.
function Zeppelins.Salvos(shots) return ceil(#shots / SALVO) end

Zeppelins.FIELDS = FIELDS
