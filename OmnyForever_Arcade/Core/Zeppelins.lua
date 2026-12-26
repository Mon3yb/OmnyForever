-- Arcade: Zeppelin Hunt, the side game of the hidden fleet. Pure rules; who plays whom, and how it travels,
-- is Core/Side.lua's.
--
-- Four zeppelins (4 + 3 + 3 + 2 = 12 parts) hide in an 8 x 8 sky. Three shots a turn; whoever was invited
-- begins. All twelve parts hit does not win at once: if the one who began is done, the other one still gets
-- one last salvo, and both done is a draw.
--
-- Nobody sees the other's map and nobody may move it once the shooting starts, and there is no server to
-- keep either honest. So a fleet is not placed but **drawn from a salt**: Fleet(salt) is pure, which fixes
-- the map the moment the salt does. Every message carries Lock(salt), and once the board is over the salt
-- itself; then the other client draws the same fleet and Checks every answer it was given.
--
-- Both players' shots stand in **one list**, three of one and three of the other, so Side.lua can merge it as
-- it merges Five in a Row: whose shot number n was follows from the list alone and from nothing else, the
-- fleets included. What a shot hit only the one shot at knows, so every message carries besides the shots the
-- sender's answers to the receiver's (m miss, h hit, s the last part of a zeppelin). My answers to their shots
-- I work out myself; theirs to mine I keep (told). While the answer to my last salvo is missing I do not know
-- whether I am done, and the board is not over, whatever I believe I have hit (unsure).
--
-- A board: kind, first (the seat that begins), turn (the seat to shoot, nil once it is over), moves and
--   by[n] (whose shot that was), shots[seat] and shot[seat][field], hits[seat] (parts of the other's fleet
--   hit, as far as this client knows), unsure[seat], salvo (shots of the running one), lastSalvo (the one who
--   began is done), winner (1, 2 or "draw"), last (the field shot last)
-- Mine (seat me) is drawn from my own salt; told are their answers to my shots, as far as they are here.
local _, ns = ...

local ceil, floor, min = math.ceil, math.floor, math.min

local Zeppelins = {}
ns.Zeppelins = Zeppelins

local W, H = 8, 8
local FIELDS = W * H
Zeppelins.FLEET = { 4, 3, 3, 2 } -- the lengths, laid in this order
Zeppelins.PARTS = 12 -- their sum: so many hits are a whole fleet
Zeppelins.SALVO = 3 -- shots a turn
Zeppelins.SALT = 12 -- characters of a salt
Zeppelins.KIND = { w = W, h = H, shoot = true, parts = Zeppelins.PARTS, salvo = Zeppelins.SALVO }

local PARTS, SALVO = Zeppelins.PARTS, Zeppelins.SALVO

-- The fleet ------------------------------------------------------------------------------------------------

local LETTERS = "abcdefghijklmnopqrstuvwxyz0123456789"

-- A new secret of mine. random(): [0, 1).
function Zeppelins.Salt(random)
  local out = {}
  for i = 1, Zeppelins.SALT do
    local at = floor(random() * #LETTERS) + 1
    out[i] = LETTERS:sub(at, at)
  end
  return table.concat(out)
end

function Zeppelins.Lock(salt) return ns.Hash.Of(salt) end

-- Numbers from the salt, the same ones in every client. Not random enough for anything but a map.
local M = 2147483648
local function stream(salt)
  local hex = ns.Hash.Of(salt)
  local seed = (tonumber(hex:sub(1, 8), 16) + tonumber(hex:sub(9, 16), 16)) % M
  return function(n)
    seed = (seed * 1103515245 + 12345) % M
    return floor(seed / 65536) % n
  end
end

-- The fields right beside one: left, right, above, below.
local function beside(field)
  local out, col = {}, (field - 1) % W
  if col > 0 then out[1] = field - 1 end
  if col < W - 1 then out[#out + 1] = field + 1 end
  if field > W then out[#out + 1] = field - W end
  if field <= FIELDS - W then out[#out + 1] = field + W end
  return out
end

-- Every place a zeppelin of that length still has: across or down, never over or right beside one that lies
-- already (corner to corner they may). So hits side by side are always one zeppelin, and Downed needs no map.
local function places(used, len)
  local out = {}
  for row = 0, H - 1 do
    for col = 0, W - 1 do
      for _, way in ipairs({ 1, W }) do
        if (way == 1 and col + len <= W) or (way == W and row + len <= H) then
          local cells, free = {}, true
          for i = 0, len - 1 do
            cells[i + 1] = row * W + col + 1 + i * way
            if used[cells[i + 1]] then free = false end
          end
          if free then out[#out + 1] = cells end
        end
      end
    end
  end
  return out
end

-- Four zeppelins at the left edge, for the one salt in a thousand million that finds no place.
local PLAIN = { { 1, 2, 3, 4 }, { 17, 18, 19 }, { 33, 34, 35 }, { 49, 50 } }

-- The map of that salt: { { field, ... }, ... }, one list of fields for each zeppelin. Always the same.
function Zeppelins.Fleet(salt)
  local rnd = stream(salt)
  for _ = 1, 50 do
    local used, fleet, ok = {}, {}, true
    for _, len in ipairs(Zeppelins.FLEET) do
      local list = places(used, len)
      if not list[1] then
        ok = false
        break
      end
      local cells = list[rnd(#list) + 1]
      for _, cell in ipairs(cells) do
        used[cell] = true
        for _, near in ipairs(beside(cell)) do used[near] = true end
      end
      fleet[#fleet + 1] = cells
    end
    if ok then return fleet end
  end
  return PLAIN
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

-- The same from the answers alone, for theirs: { [field] = the fields of its zeppelin }, where it is down.
function Zeppelins.Downed(shots, told)
  local hit, out = {}, {}
  for i = 1, min(#shots, #told) do if told:sub(i, i) ~= "m" then hit[shots[i]] = true end end
  for i = 1, min(#shots, #told) do
    if told:sub(i, i) == "s" and not out[shots[i]] then
      local cells, n = { shots[i] }, 1
      out[shots[i]] = cells
      while cells[n] do
        for _, near in ipairs(beside(cells[n])) do
          if hit[near] and not out[near] then
            cells[#cells + 1], out[near] = near, cells
          end
        end
        n = n + 1
      end
    end
  end
  return out
end

-- Whether salt is the one that was locked in, and whether told fits the fleet it draws. true, or false and
-- why: "lock" (another map) or "answers" (one of them was not true). shots: mine, told: their answers to them.
function Zeppelins.Checks(lock, salt, shots, told)
  if type(salt) ~= "string" or #salt == 0 or Zeppelins.Lock(salt) ~= lock then return false, "lock" end
  local answers = Zeppelins.Answers(Zeppelins.Fleet(salt), shots)
  if answers:sub(1, #told) ~= told then return false, "answers" end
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
