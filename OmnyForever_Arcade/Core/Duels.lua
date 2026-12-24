-- Arcade: the games for two (Games.lua) in a game night (Tables.lua). A round of them is played in
-- pairs: the host draws up who meets whom, each pair plays an ordinary match through its Session
-- (whispers, as in a Challenge, but nobody has to accept), and says in the group how it stands and
-- how it ended. The others watch. A match against a Training Dummy is played as Practice. Pure.
--
--   the pairs of a round: "12.34": seats 1 and 2, 3 and 4 of the round; whoever is missing has a break
--   RES|match|results|pair|round|score|score   by everybody who plays: how each pair ended as far as it is
--        known here ("-" not yet, 1 or 2 the first or second won, d drawn, x called off), and how the own match stands
--   WAT|match|pair|turn|pick|pick   a turn of a board game for those who watch: both clients compute the
--        same out of the same Picks, so a watching one can too. Turn 0: the two random numbers of the start
--   WNT|match|pair|turn             a watching client lacks that turn: please say it again. Pair 0: how did it all end?
--
-- The match adds: res = { [pair] = as above }, info = { [pair] = { round, score, score } },
--   film = { [pair] = { [turn] = "pick|pick" } }, pair and side (my pair, and whether I am the first or
--   second of it; nil: a break), watch (the pair I look at), saidAt, dirty.
local _, ns = ...

local Games, Tables = ns.Games, ns.Tables
local max, min = math.max, math.min

local Duels = { duel = true, name = "1v1" }
ns.Duels = Duels

Duels.BEAT = 5 -- seconds between two signs of life
Duels.MAKE_ROOM = 3 -- wins in a row after which the one who stays makes room
Duels.ALONE = 35 -- seconds of silence until a match against somebody is called off
local FIRST = "12dx-" -- of two results the one further ahead counts

-- Who meets whom -----------------------------------------------------------------------------

function Duels.Read(text, n)
  local list, seen = {}, {}
  for a, b in (text or ""):gmatch("(%d)(%d)") do
    a, b = tonumber(a), tonumber(b)
    if a == b or a < 1 or b < 1 or a > n or b > n or seen[a] or seen[b] then return nil end
    seen[a], seen[b], list[#list + 1] = true, true, { a, b }
  end
  local parts = {}
  for i, p in ipairs(list) do parts[i] = p[1] .. p[2] end
  return list[1] and table.concat(parts, ".") == text and list or nil
end

local function key(a, b)
  a, b = a:lower(), b:lower()
  return a < b and a .. "|" .. b or b .. "|" .. a
end

-- Everybody at once: as few repeated meetings as possible, breaks in turn, players before dummies.
local function allPairs(names, hist)
  local best, least
  local function cost(a, b)
    local da, db = Tables.IsDummy(names[a]), b and Tables.IsDummy(names[b])
    if not b then return da and 0 or 30000 + 100 * (hist.breaks and hist.breaks[names[a]:lower()] or 0) end
    if da and db then return 0 end -- two dummies do not play
    return (da or db) and 3000 or 10 * (hist.met and hist.met[key(names[a], names[b])] or 0)
  end
  local function try(free, list, sum)
    local a = free[1]
    if not a then
      if not least or sum < least then best, least = { unpack(list) }, sum end
      return
    end
    for i = 1, #free do -- i = 1: a break
      local rest = {}
      for n = 2, #free do if n ~= i then rest[#rest + 1] = free[n] end end
      local b = i > 1 and free[i] or nil
      if b then list[#list + 1] = { a, b } end
      try(rest, list, sum + cost(a, b))
      if b then list[#list] = nil end
    end
  end
  local all = {}
  for i in ipairs(names) do all[i] = i end
  try(all, {}, 0)
  return best
end

-- One match: the last winner stays, unless it was the third in a row, against whoever has waited longest.
local function winnerStays(names, hist)
  local order = {}
  for i in ipairs(names) do order[i] = i end
  local function rank(i)
    local name = names[i]
    if Tables.IsDummy(name) then return 1000000 + i end
    if hist.king and name:lower() == hist.king then return hist.streak < Duels.MAKE_ROOM and -1 or 500000 end
    local last, played = hist.last and hist.last[name:lower()] or 0, hist.played and hist.played[name:lower()] or 0
    return last * 1000 + min(played, 99) * 10 + i -- as long a wait: who has played less
  end
  table.sort(order, function(a, b) return rank(a) < rank(b) end)
  return { { min(order[1], order[2]), max(order[1], order[2]) } }
end

-- The pairs of the next round of T, for everybody who is in, as a text.
function Duels.Pairs(T, hist)
  local names, parts = {}, {}
  for _, seat in ipairs(T.seats) do if seat.num:match("^%d") then names[#names + 1] = seat.name end end
  local list = Tables.Who(T) == "p" and allPairs(names, hist) or winnerStays(names, hist)
  for _, p in ipairs(list) do
    if not (Tables.IsDummy(names[p[1]]) and Tables.IsDummy(names[p[2]])) then parts[#parts + 1] = p[1] .. p[2] end
  end
  return table.concat(parts, "."), names
end

-- Whether the next match follows by itself: while the winner stays and others wait.
function Duels.Goes(T)
  local n = 0
  for _, seat in ipairs(T.seats) do if not Tables.IsDummy(seat.name) and (seat.num == "-" or seat.num:match("^%d")) then n = n + 1 end end
  return n >= 3 and Tables.Who(T) == "s"
end

-- Keeps who has met whom. hist: { met = { ["a|b"] = times }, breaks, played = { [name] = times },
-- last = { [name] = number of the last match }, n, king (the last winner), streak }.
function Duels.Remember(hist, m)
  if not m.pairs then return end
  hist.met, hist.breaks, hist.last, hist.n = hist.met or {}, hist.breaks or {}, hist.last or {}, (hist.n or 0) + 1
  hist.played = hist.played or {}
  local list, busy = Duels.Read(m.pairs, #m.names), {}
  for _, p in ipairs(list) do
    local pair = key(m.names[p[1]], m.names[p[2]])
    hist.met[pair] = (hist.met[pair] or 0) + 1
    for side = 1, 2 do
      local name = m.names[p[side]]:lower()
      busy[p[side]], hist.last[name], hist.played[name] = true, hist.n, (hist.played[name] or 0) + 1
    end
  end
  for i, name in ipairs(m.names) do if not busy[i] then hist.breaks[name:lower()] = (hist.breaks[name:lower()] or 0) + 1 end end
  local side = #list == 1 and tonumber(m.res[1])
  local king = side and m.names[list[1][side]]:lower() or nil
  hist.streak = king and king == hist.king and (hist.streak or 0) + 1 or 1
  hist.king = king
end

-- A round ----------------------------------------------------------------------------------------

function Duels.List(m) return Duels.Read(m.pairs, #m.names) end

function Duels.Hand() return {} end

function Duels.Begin(c, m)
  m.res, m.info, m.film = {}, {}, {}
  for i, p in ipairs(Duels.List(m)) do
    m.res[i], m.info[i], m.film[i] = "-", { 0, 0, 0 }, {}
    if m.me == p[1] or m.me == p[2] then m.pair, m.side = i, m.me == p[1] and 1 or 2 end
  end
  if m.pair then
    local rival = m.names[Duels.List(m)[m.pair][3 - m.side]]
    c.notify("duel", { id = Duels.Id(m), game = m.game, side = m.side, opponent = rival, dummy = Tables.IsDummy(rival) })
  end
end

-- The id of my match's Session.
function Duels.Id(m) return "n" .. m.id .. "." .. m.pair end

function Duels.Busy(m) return m.pair ~= nil and m.res[m.pair] == "-" end
function Duels.Left() return 0 end

function Duels.Act(c, _, _, action)
  if action == "quit" then c.notify("giveup") end
  return true
end

-- A result heard or made here. Two that differ (one client called off, the other did not): all take the same.
local function settle(m, pair, result)
  if FIRST:find(result, 1, true) < FIRST:find(m.res[pair], 1, true) then
    m.res[pair] = result
    return true
  end
end

-- My match has ended ("win", "loss", "draw", anything else: called off).
function Duels.Ended(c, result)
  local m = c:Match()
  if not m or not m.pair or m.over then return end
  settle(m, m.pair, result == "win" and tostring(m.side) or result == "loss" and tostring(3 - m.side) or result == "draw" and "d" or "x")
  m.dirty = true
  c.notify("changed")
end

-- The score of a state: the first player's, the second's.
function Duels.Score(game, st)
  if game == "boom" then return st.guns[1].hp, st.guns[2].hp
  elseif game == "cards" then return st.players[1].hp, st.players[2].hp
  elseif game == "hockey" then return st.score[1], st.score[2] end
  return st.wins and st.wins[1] or 0, st.wins and st.wins[2] or 0
end

-- I have done something in my match myself (picked, given up): so I am not away.
function Duels.Acted(c)
  local m = c:Match()
  if m and m.pair and not m.over then m.acted = true end
end

-- A turn of my match is revealed (turn 0: the start): keeps it for those who watch, says it once.
function Duels.Turn(c, turn, pick1, pick2, state)
  local m = c:Match()
  if not m or not m.pair or m.over then return end
  if state then
    local a, b = Duels.Score(m.key, state)
    m.info[m.pair], m.dirty = { turn, max(0, a), max(0, b) }, true
  end
  if not Games.Get(m.game).board then return end
  m.film[m.pair][turn] = pick1 .. "|" .. pick2
  local T = c:Table()
  if T and #T.seats > 2 then c:Say("WAT" .. turn, "WAT", m.id, m.pair, turn, pick1, pick2) end
end

local function whole(text, limit)
  local n = text:match("^%d+$") and #text <= 4 and tonumber(text)
  return n and n <= limit and n or nil
end

-- Whether a player may tell how a pair ended: one of the two (in mine: the other one), or anybody once
-- nobody hears them any more.
local function knows(c, m, from, pair)
  local p = Duels.List(m)[pair]
  if from == p[1] or from == p[2] then return true end
  if pair == m.pair then return false end
  for side = 1, 2 do if not Tables.IsDummy(m.names[p[side]]) and c:Silent(m, p[side]) < 10 then return false end end
  return true
end

function Duels.Receive(c, m, from, msgType, f)
  local pair = whole(f[msgType == "RES" and 3 or 2], #m.res)
  if msgType == "RES" then
    if #f[2] ~= #m.res or f[2]:find("[^12dx%-]") then return end
    for i = 1, #m.res do
      if knows(c, m, from, i) then settle(m, i, f[2]:sub(i, i)) end
      if f[2]:sub(i, i) == "-" and m.res[i] ~= "-" then m.dirty = true end -- they do not know that yet
    end
    local round, a, b = whole(f[4], 9999), whole(f[5], 999), whole(f[6], 999)
    if pair and pair > 0 and round and a and b and round >= m.info[pair][1] then m.info[pair] = { round, a, b } end
    c.notify("changed")
  elseif msgType == "WAT" and pair and pair > 0 and pair ~= m.pair then
    local list, turn = Duels.List(m)[pair], whole(f[3], 200)
    if turn and (from == list[1] or from == list[2]) and not m.film[pair][turn] then
      m.film[pair][turn] = f[4] .. "|" .. f[5]
      c.notify("changed")
    end
  else Duels.Asked(c, m, msgType, f) end
end

-- Who says a pair's turns again: its first player, or the other one when that is a dummy.
local function speaks(m)
  local first = m.names[Duels.List(m)[m.pair][1]]
  return m.side == (Tables.IsDummy(first) and 2 or 1)
end

function Duels.Asked(c, m, msgType, f)
  local pair = whole(f[2], 9)
  if msgType ~= "WNT" or not m.pair or not pair then return end
  if pair == 0 then m.dirty = true end
  if pair ~= m.pair or not speaks(m) then return end
  local turn = whole(f[3], 200)
  local film = turn and m.film[m.pair][turn]
  if film then c:Say("WAT" .. turn, "WAT", m.id, m.pair, turn, film:match("^(.-)|(.*)$")) end
end

-- Looks at a pair (nil: at none any more). false when there is nothing to see of it.
function Duels.Watch(c, pair)
  local m = c:Match()
  if pair and (not m or not m.pairs or not Games.Get(m.game).board or not m.res[pair] or pair == m.pair) then return false end
  if m then m.watch = pair end
  return true
end

-- Asks for the first turn I lack of the pair I look at.
local function lack(c, m)
  local film, turn = m.film[m.watch], 0
  while film[turn] do turn = turn + 1 end
  if turn > m.info[m.watch][1] or c.now() - (m.askedAt or -100) < 1.5 then return end
  m.askedAt = c.now()
  c:Say("WNT", "WNT", m.id, m.watch, turn)
end

function Duels.Tick(c, m)
  local now = c.now()
  if m.pair and (not m.over or m.dirty or now - m.overAt < 10) then
    local since, mine = now - (m.saidAt or -100), m.info[m.pair]
    if (m.dirty and since >= 0.5) or since >= Duels.BEAT then
      m.saidAt, m.dirty = now, nil
      c:Say("RES", "RES", m.id, table.concat(m.res), m.pair, mine[1], mine[2], mine[3])
    end
  end
  if m.watch then lack(c, m) end
  if m.over then return end
  local open = false
  for i, p in ipairs(Duels.List(m)) do
    if m.res[i] == "-" then
      local quiet = {}
      for n = 1, 2 do quiet[n] = p[n] == m.me and 0 or Tables.IsDummy(m.names[p[n]]) and 1000 or c:Silent(m, p[n]) end
      if min(quiet[1], quiet[2]) > Duels.ALONE then m.res[i] = "x"
      elseif i == m.pair and quiet[3 - m.side] > Duels.ALONE and not Tables.IsDummy(m.names[p[3 - m.side]]) and not m.lonely then
        m.lonely = true
        c.notify("alone") -- they are gone: no need to wait for the Session to notice
      end
    end
    open = open or m.res[i] == "-"
  end
  local T = c:Table()
  if not open then return c:Finished() end
  if not m.pair and T and T.id == m.table and T.round > m.round and now - (m.askedAt or -100) > 3 then
    m.askedAt = now
    c:Say("WNT", "WNT", m.id, 0, 0)
  end
end

-- After a reload my match is gone (the Session is not kept).
function Duels.Restored(_, m)
  if m.pair and m.res[m.pair] == "-" then m.res[m.pair], m.dirty = "x", true end
  m.watch = nil
end

-- { seat, name, place, pair, result ("win", "loss", "draw", "off", "break") }, winners first.
function Duels.Standings(_, m)
  local list, pairOf = {}, {}
  for i, p in ipairs(Duels.List(m)) do pairOf[p[1]], pairOf[p[2]] = { i, 1 }, { i, 2 } end
  local PLACE = { win = 1, draw = 2, loss = 3, off = 4, ["break"] = 5 }
  for seat, name in ipairs(m.names) do
    local at = pairOf[seat]
    local res = at and m.res[at[1]]
    local result = not at and "break" or res == "d" and "draw" or res == tostring(at[2]) and "win" or res == tostring(3 - at[2]) and "loss" or "off"
    list[seat] = { seat = seat, name = name, place = PLACE[result], pair = at and at[1], result = result }
  end
  table.sort(list, function(a, b)
    if a.place ~= b.place then return a.place < b.place end
    return a.seat < b.seat
  end)
  return list
end
