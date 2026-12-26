local H = require("harness")
local ns = H.loadAll()
local Z = ns.Zeppelins

print("Zeppelin Hunt")

local function saltOf(seed) return Z.Salt(H.rng(seed)) end
local SALT = saltOf(7)
local FLEET = Z.Fleet(SALT)

local function cells(fleet)
  local out = {}
  for _, ship in ipairs(fleet) do for _, cell in ipairs(ship) do out[#out + 1] = cell end end
  table.sort(out)
  return out
end

-- Shoots field after field for both seats, and keeps the board of the seat who plays mine.
local function board(first, moves, seat, fleet, told)
  return Z.Replay(first, moves, { seat = seat, fleet = fleet, told = told })
end

H.test("a fleet is four zeppelins of 4, 3, 3 and 2 parts, nowhere twice, nowhere over the edge", function()
  local side = 0
  for seed = 1, 200 do
    local salt = saltOf(seed)
    H.ok(#salt == 14 and salt:match("^[a-z0-9]+$") ~= nil, salt)
    local fleet, seen = Z.Fleet(salt), {}
    for i, ship in ipairs(fleet) do
      H.eq(#ship, Z.FLEET[i])
      local way = ship[2] - ship[1]
      H.ok(way == 1 or way == 8, "across or down")
      for k, cell in ipairs(ship) do
        H.ok(cell >= 1 and cell <= 64 and not seen[cell], "on the board, once")
        H.eq(cell, ship[1] + (k - 1) * way, "in one line")
        if way == 1 then H.eq(math.floor((cell - 1) / 8), math.floor((ship[1] - 1) / 8), "not around the edge") end
        if seen[cell - 1] and cell % 8 ~= 1 and seen[cell - 1] ~= i then side = side + 1 end
        seen[cell] = i
      end
    end
    H.eq(#cells(fleet), Z.PARTS)
  end
  H.ok(side > 5, "some lie side by side")
end)

H.test("a placed fleet is written into the salt, a new one every time; a text without a map is none", function()
  local fleet = { { 1, 2, 3, 4 }, { 9, 10, 11 }, { 24, 32, 40 }, { 63, 64 } }
  local rnd = H.rng(1)
  local one, two = Z.SaltOf(fleet, rnd), Z.SaltOf(fleet, rnd)
  H.ok(one ~= two)
  H.eq({ Z.Fleet(one), Z.Fleet(two), one:sub(1, 8) == two:sub(1, 8) }, { fleet, fleet, true })
  H.eq({ Z.Fleet(nil), Z.Fleet(""), Z.Fleet("abc123def456"), Z.Fleet(("z"):rep(14)), Z.Fleet(one:sub(3, 4) .. one:sub(3)) }, {})
  H.eq(Z.Fleet(Z.SaltOf({ { 1, 2, 3, 4 }, { 4, 5, 6 }, { 24, 32, 40 }, { 63, 64 } }, rnd)), nil) -- on each other
end)

H.test("placing: inside the sky, not on another one; turned around the part that was clicked, or close by", function()
  local fleet = { { 1, 2, 3, 4 }, { 9, 10, 11 }, { 24, 32, 40 }, { 63, 64 } }
  H.eq({ Z.Cells(4, 5, 0), Z.Cells(3, 0, 6, true), Z.Cells(2, -1, 0) }, {})
  H.eq({ Z.Free(fleet, Z.Cells(4, 2, 0), 1), Z.Free(fleet, Z.Cells(4, 0, 1), 1), Z.Free(fleet, nil, 1) }, { true, false, false })
  H.eq({ Z.At(fleet[3]) }, { 7, 2, true })
  H.eq(Z.Turned(fleet, 2, 2), { 10, 18, 26 }) -- around field 10 it would lie on the first one: one lower
  H.eq(Z.Turned(fleet, 3, 1), { 22, 23, 24 }) -- over the edge: two to the left
  H.eq(Z.Turned({ { 1, 2, 3, 4 } }, 1, 2), { 2, 10, 18, 26 })
end)

H.test("answers: a miss, a hit, and the part that finishes a zeppelin", function()
  local ship = FLEET[4] -- the one of two
  local sky
  for i = 1, 64 do if not Z.PartOf(FLEET, i) then sky = i break end end
  H.eq(Z.Answers(FLEET, { sky }), "m")
  H.eq(Z.Answers(FLEET, { ship[1] }), "h")
  H.eq(Z.Answers(FLEET, { ship[1], sky, ship[2] }), "hms")
  H.eq(Z.Answers(FLEET, { ship[2], ship[1] }), "hs")
  H.eq(Z.Answers(FLEET, {}), "")
end)

H.test("shots and answers go through the wire and come back", function()
  H.eq(Z.Unpack(Z.Pack({})), {})
  H.eq(Z.Pack({}), "-")
  local all = {}
  for i = 1, 64 do all[i] = i end
  H.eq(#Z.Pack(all), 64, "one character a shot")
  H.eq(Z.Unpack(Z.Pack(all)), all)
  for _, told in ipairs({ "", "m", "hs", "mmm", "mhsm", "hhhssshhhmmmm" }) do
    H.eq(Z.UnpackAnswers(Z.PackAnswers(told), #told), told, told)
  end
  H.eq(#Z.PackAnswers(string.rep("h", 64)), 22, "three answers a character")
  H.eq(Z.UnpackAnswers("-", 0), "")
  for _, bad in ipairs({ { "-", 1 }, { "m", 1 }, { "0", 0 }, { "00", 1 }, { "|", 3 }, { ".", 3 } }) do
    H.eq(Z.UnpackAnswers(bad[1], bad[2]), nil, bad[1] .. " as " .. bad[2])
  end
  H.eq(Z.Unpack("|"), nil)
  H.eq(Z.Unpack(string.rep("0", 200)), nil)
end)

H.test("the whole message of a game played out stays below 255 bytes", function()
  local shots, told = {}, string.rep("h", 64)
  for i = 1, 128 do shots[i] = (i - 1) % 64 + 1 end
  local field = table.concat({ Z.Pack(shots), Z.PackAnswers(told), Z.Lock(SALT), SALT, "0123+", "0a1b2c3d" }, "~")
  local text = ns.Protocol.Encode("SG", "abcdefgh", ns.Side.HUNT, "r1", #shots, field, 1, "2.99.99.99")
  H.ok(#text <= 255, #text .. " bytes: " .. text:sub(1, 40) .. "...")
end)

-- Playing ---------------------------------------------------------------------------------------------------

H.test("three shots a turn, then the other one; whose shot it was never needs a fleet", function()
  local st = board(2, {}, 1, FLEET, "")
  H.eq({ st.turn, st.first }, { 2, 2 })
  for i = 1, 7 do H.ok(Z.Play(st, i), i) end
  H.eq(st.by, { 2, 2, 2, 1, 1, 1, 2 })
  H.eq(st.turn, 2)
  H.eq(st.shots, { { 4, 5, 6 }, { 1, 2, 3, 7 } })
  -- No fleet and no answers at all, and the turns are still the same ones.
  local blind = Z.Replay(2, { 1, 2, 3, 4, 5, 6, 7 }, {})
  H.eq(blind.by, st.by)
  H.eq(blind.turn, st.turn)
end)

H.test("no shot: a field shot before, beside the board, nothing, and one on a board that is over", function()
  local st = board(1, {}, 1, FLEET, "")
  H.ok(Z.Play(st, 10))
  for _, field in ipairs({ 10, 0, 65, 1.5, -1, "5" }) do H.ok(not Z.Play(st, field), tostring(field)) end
  H.eq(Z.Landing(st, 10), nil)
  H.eq(Z.Landing(st, 11), 11)
  -- The other seat may shoot the field I shot.
  H.ok(Z.Play(st, 11) and Z.Play(st, 12))
  H.eq(st.turn, 2)
  H.ok(Z.Play(st, 10), "theirs is another sky")
end)

-- A game between two fleets, seen through one seat's eyes: whose shot was whose never needs a fleet, so the
-- answers each side owes the other follow from the shots alone.
local S1, S2 = saltOf(21), saltOf(22)
local ONE, TWO = Z.Fleet(S1), Z.Fleet(S2)

local function shotsOf(first, moves)
  local blind = Z.Replay(first, moves, {})
  H.ok(blind ~= nil, "every move is a shot")
  return blind.shots
end

-- The board as seat sees it; hold back so many of the answers it is owed (a salvo that is still out).
local function seen(first, moves, seat, back)
  local shots = shotsOf(first, moves)
  local told = Z.Answers(seat == 1 and TWO or ONE, shots[seat])
  return Z.Replay(first, moves, { seat = seat, fleet = seat == 1 and ONE or TWO,
    told = told:sub(1, #told - (back or 0)) })
end

-- The shots of a game in which the hunter sinks the other fleet part by part and the other shoots open sky
-- (alsoHits: it hits too). It ends with the hunter's salvo number salvos.
local function game(first, hunter, salvos, alsoHits)
  local want, sky, moves, w, s = {}, {}, {}, 1, 1
  for _, cell in ipairs(hunter == 1 and TWO or ONE) do for _, c in ipairs(cell) do want[#want + 1] = c end end
  local theirs = hunter == 1 and ONE or TWO
  for i = 1, 64 do if not Z.PartOf(theirs, i) then sky[#sky + 1] = i end end
  local other = {}
  for _, cell in ipairs(theirs) do for _, c in ipairs(cell) do other[#other + 1] = c end end
  local o = 1
  for salvo = 1, salvos * 2 - (first == hunter and 1 or 0) do
    local shooting = (salvo % 2 == 1) == (first == hunter)
    for _ = 1, 3 do
      if shooting then
        moves[#moves + 1] = want[w] or sky[s]
        w, s = w + 1, want[w] and s or s + 1
      elseif alsoHits then
        moves[#moves + 1] = other[o] or sky[s]
        o, s = o + 1, other[o] and s or s + 1
      else
        moves[#moves + 1] = sky[s]
        s = s + 1
      end
    end
  end
  return moves
end

H.test("the one who began is done first: the other one gets one last salvo, then the first one has won", function()
  local moves = game(2, 2, 4) -- seat 2 begins and hunts: four salvos are twelve shots
  local st = seen(2, moves, 2)
  H.eq({ st.hits[2], st.lastSalvo, st.winner }, { 12, true, nil }, "after its fourth salvo it only waits")
  H.eq(st.turn, 1, "and the other one is to shoot")
  -- The other one shoots its last salvo into the sky.
  local after = {}
  for i, m in ipairs(moves) do after[i] = m end
  local sky = {}
  for i = 1, 64 do if not Z.PartOf(TWO, i) and not Z.PartOf(ONE, i) then sky[#sky + 1] = i end end
  for i = 1, 3 do after[#after + 1] = sky[#sky - i] end
  for _, seat in ipairs({ 1, 2 }) do
    local done = seen(2, after, seat)
    H.eq({ seat, done.winner, done.turn }, { seat, 2, nil }, "seat " .. seat .. " sees the same")
  end
end)

H.test("both fleets down in the same round: a draw", function()
  local moves = game(2, 2, 4, true) -- both hit everything they shoot at
  local st = seen(2, moves, 1)
  H.eq({ st.hits[2], st.lastSalvo, st.winner }, { 12, true, nil }, "the one who began is done, the other has nine")
  H.eq(st.hits[1], 9)
  local after, theirs = {}, {}
  for i, m in ipairs(moves) do after[i] = m end
  for _, ship in ipairs(TWO) do for _, c in ipairs(ship) do theirs[#theirs + 1] = c end end
  for i = 10, 12 do after[#after + 1] = theirs[i] end
  for _, seat in ipairs({ 1, 2 }) do
    H.eq(seen(2, after, seat).winner, "draw", "seat " .. seat)
  end
end)

H.test("whoever was not the first to shoot and is done first wins at once", function()
  local moves = game(2, 1, 4) -- seat 2 begins, seat 1 hunts
  for _, seat in ipairs({ 1, 2 }) do
    local st = seen(2, moves, seat)
    H.eq({ seat, st.hits[1], st.winner, st.turn }, { seat, 12, 1, nil })
  end
end)

H.test("without the answers to my last salvo I do not know that I am done", function()
  local moves = game(2, 2, 4)
  local waiting = seen(2, moves, 2, 3) -- the three answers of the fourth salvo are still out
  H.eq({ waiting.hits[2], waiting.unsure[2], waiting.lastSalvo, waiting.winner }, { 9, true, nil, nil })
  H.eq(waiting.turn, 1, "the other one is to shoot, as it would be either way")
  H.eq(seen(2, moves, 2, 0).winner, nil, "with them it is the flag, not the win")
  H.eq(seen(2, moves, 2, 0).lastSalvo, true)
end)

H.test("the answers to my own fleet are mine to give: a cheat is found when the salt is opened", function()
  local shots = { 1, 2, 3, ONE[4][1], ONE[4][2] }
  local told, down, lock = Z.Answers(ONE, shots), Z.Down(ONE, shots), Z.Lock(S1)
  H.eq(#down, 2)
  H.eq({ Z.Checks(lock, S1, shots, told, down) }, { true })
  H.eq({ Z.Checks(lock, S2, shots, told, down) }, { false, "lock" })
  H.eq({ Z.Checks(lock, nil, shots, told, down) }, { false, "lock" })
  H.eq({ Z.Checks(Z.Lock("nomap"), "nomap", shots, told, down) }, { false, "lock" })
  local lied = told:gsub("^.", function(c) return c == "m" and "h" or "m" end)
  H.eq({ Z.Checks(lock, S1, shots, lied, down) }, { false, "answers" })
  H.eq({ Z.Checks(lock, S1, shots, told, Z.Down(TWO, TWO[4])) }, { false, "answers" })
  H.eq({ Z.Checks(lock, S1, shots, "", "") }, { true }, "nothing said is nothing to catch")
end)

H.test("a zeppelin is down when its every part is hit", function()
  local shot, ship = {}, ONE[4]
  shot[ship[1]] = true
  H.eq(Z.Sunk(ONE, shot), {})
  shot[ship[2]] = true
  H.eq(Z.Sunk(ONE, shot), { [ship[1]] = true, [ship[2]] = true })
end)

H.test("what is down is said, for hits side by side may be two of them", function()
  local fleet = { { 1, 2, 3, 4 }, { 9, 10, 11 }, { 24, 32, 40 }, { 63, 64 } }
  local shots = { 1, 9, 10, 2, 3, 4, 63 }
  H.eq(Z.Answers(fleet, shots), "hhhhhsh")
  local down = Z.Down(fleet, shots)
  H.eq(Z.Downed(down), { fleet[1], fleet[1], fleet[1], fleet[1] })
  H.eq({ Z.IsDown(down, 1), Z.IsDown(down, 2), Z.IsDown("", 0), Z.IsDown("zz", 1), Z.IsDown("", 1) }, { true, false, true, false, false })
  shots[8], shots[9] = 11, 64
  local out = Z.Downed(Z.Down(fleet, shots))
  H.eq({ out[9], out[64], out[24], out[1] }, { fleet[2], fleet[4], nil, fleet[1] })
end)
