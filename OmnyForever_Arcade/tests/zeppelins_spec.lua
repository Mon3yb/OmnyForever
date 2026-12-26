local H = require("harness")
local ns = H.loadAll()
local Z = ns.Zeppelins

print("Zeppelin Hunt")

local SALT = "abc123def456"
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
  for _, salt in ipairs({ SALT, "zzzzzzzzzzzz", "000000000000", "a", "the longest salt there could be" }) do
    local fleet = Z.Fleet(salt)
    local lengths = {}
    for i, ship in ipairs(fleet) do
      lengths[i] = #ship
      local way = #ship > 1 and ship[2] - ship[1] or 1
      H.ok(way == 1 or way == 8, salt .. ": across or down")
      for k, cell in ipairs(ship) do
        H.ok(cell >= 1 and cell <= 64, salt .. ": on the board")
        H.eq(cell, ship[1] + (k - 1) * way, salt .. ": in one line")
        if way == 1 then H.eq(math.floor((cell - 1) / 8), math.floor((ship[1] - 1) / 8), salt .. ": not around the edge") end
      end
    end
    H.eq(lengths, { 4, 3, 3, 2 }, salt)
    H.eq(#cells(fleet), Z.PARTS, salt .. ": twelve parts")
    local seen = {}
    for _, cell in ipairs(cells(fleet)) do
      H.ok(not seen[cell], salt .. ": " .. cell .. " only once")
      seen[cell] = true
    end
  end
end)

H.test("the same salt always draws the same fleet, another one another", function()
  H.eq(Z.Fleet(SALT), FLEET)
  local same = 0
  for i = 1, 20 do
    local other = Z.Fleet("salt" .. i)
    if H.show(other) == H.show(FLEET) then same = same + 1 end
  end
  H.ok(same <= 1, "twenty other salts gave the same map " .. same .. " times")
end)

H.test("a salt is twelve letters, and a new one every time", function()
  local random, seen = H.rng(3), {}
  for _ = 1, 20 do
    local salt = Z.Salt(random)
    H.eq(#salt, 12)
    H.ok(salt:match("^[a-z0-9]+$") ~= nil, salt)
    H.ok(not seen[salt], "twice: " .. salt)
    seen[salt] = true
  end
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
  local field = table.concat({ Z.Pack(shots), Z.PackAnswers(told), Z.Lock(SALT), SALT }, "~")
  local text = ns.Protocol.Encode("SG", "abcdefgh", "zeppelins", "p", #shots, field, 1, "2.9.9.9")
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
local ONE, TWO = Z.Fleet("fleetofseatone"), Z.Fleet("fleetofseattwo")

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
  local shots = { 1, 2, 3 }
  local told = Z.Answers(ONE, shots)
  local lock = Z.Lock("fleetofseatone")
  H.eq({ Z.Checks(lock, "fleetofseatone", shots, told) }, { true })
  H.eq({ Z.Checks(lock, "fleetofseattwo", shots, told) }, { false, "lock" })
  H.eq({ Z.Checks(lock, nil, shots, told) }, { false, "lock" })
  H.eq({ Z.Checks(lock, "", shots, told) }, { false, "lock" })
  local lied = told:gsub("^.", function(c) return c == "m" and "h" or "m" end)
  H.eq({ Z.Checks(lock, "fleetofseatone", shots, lied) }, { false, "answers" })
  H.eq({ Z.Checks(lock, "fleetofseatone", shots, "") }, { true }, "nothing said is nothing to catch")
end)

H.test("a zeppelin is down when its every part is hit", function()
  local shot, ship = {}, ONE[4]
  shot[ship[1]] = true
  H.eq(Z.Sunk(ONE, shot), {})
  shot[ship[2]] = true
  H.eq(Z.Sunk(ONE, shot), { [ship[1]] = true, [ship[2]] = true })
end)

H.test("no two zeppelins lie side by side, so the answers alone say which are down", function()
  for n = 1, 300 do
    local fleet, ship, shots = Z.Fleet("side" .. n), {}, {}
    for i, list in ipairs(fleet) do
      for _, cell in ipairs(list) do ship[cell], shots[#shots + 1] = i, cell end
    end
    for cell, i in pairs(ship) do
      if cell % 8 ~= 0 then H.ok(not ship[cell + 1] or ship[cell + 1] == i, n .. ": beside") end
      H.ok(not ship[cell + 8] or ship[cell + 8] == i, n .. ": below")
    end
    local count = 0
    for cell, list in pairs(Z.Downed(shots, Z.Answers(fleet, shots))) do
      count = count + 1
      H.eq(#list, #fleet[ship[cell]], n .. ": the whole zeppelin")
    end
    H.eq(count, 12)
  end
  H.eq(Z.Downed({ ONE[4][1] }, "h"), {})
  H.eq(Z.Downed({ 1, 2 }, ""), {}, "nothing is known before the answers are there")
end)
