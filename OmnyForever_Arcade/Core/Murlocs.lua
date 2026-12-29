-- Arcade: Crazy Murlocs for two to ten at a table (Tables.lua): the rules are in MurlocCards.lua, this is
-- how several clients play one round. Pure.
--
-- Nobody keeps the round. All have the same seed and the same log of moves, and the round is that log
-- replayed, over all hands of a match. Every move has one author: the client that plays the seat whose move is due
-- (the host's plays the dummies). Whoever has one card left and did not call yet is due before the
-- next player, so the call has its place in the log too.
--
--   CRZ|match|have|from|moves   have: "<n>.<sum>", so many moves I know and their checksum, "q" behind it: I quit;
--       moves: from move <index> on, from: "<index>.<sum of those before it>", two characters each
--
-- A message begins with the oldest move somebody still listening has not confirmed, so a lost one is made
-- good by the next. It goes out with every move of mine, when somebody shows that they know less than
-- I do (one after the other, so not all answer), and every few seconds. Now and then an older part of a long log
-- goes out too, for somebody who only watches (m.me is nil: they never speak, so nobody knows what they lack).
--
-- A player silent for Tables.GONE is played on by the first seat still heard; those moves are marked. When the
-- silent one comes back with another move at the same place, two logs differ: everywhere the one goes on
-- that has finished the round, else the one with the greater number where they part, and marked moves have the
-- greater ones. So all come to the same log, whoever hears what first.
--
-- The match adds: log (numbers, see below), st (the round), agreed = { [seat] = so many moves they have like me },
-- quits (who said so: a dummy plays on for them), away, missed, calling ("Mrgl!" goes with my next card), and when things happened.
-- With the house rule "jump in" there may be two moves for one place in the log: the one of whose turn it is, and a card
-- thrown in from another seat. The jump has the greater number, so it counts, and the other move is taken back.
-- Actions: "play", card, pick (Cards.Choice); "jump", card, pick; "draw" (one card, or all that are pending); "pass" (ends the turn); "call"; "back" (I am here again); "quit".
local _, ns = ...

local Cards, Protocol, Setup, Tables = ns.MurlocCards, ns.Protocol, ns.Setup, ns.Tables
local floor, max, min = math.floor, math.max, math.min

local Murlocs = { name = "Crazy Murlocs", ROOM = 10, blurb = "Same colour, number or sign. First with no cards left wins. Do not forget to call Mrgl!" }
ns.Murlocs = Murlocs
Tables.GAMES.murlocs = Murlocs

Murlocs.TURN = 25 -- seconds for a turn
Murlocs.PAY = 15 -- when cards have to be taken or answered
Murlocs.DREW = 9 -- after a card drawn at least so many are left
Murlocs.LONG = 45 -- but no turn is longer
Murlocs.CALL = 3 -- and for the call after the last but one card
Murlocs.STEP = 0.35 -- between two moves of dummies, so one can see them
Murlocs.JUMP = 1.5 -- a dummy waits so long while a player holds a card to jump in with
Murlocs.PAUSE = 6 -- between two hands
Murlocs.AWAY = 2 -- so many turns missed in a row: my client plays for me
Murlocs.QUICK = { TURN = 15, LONG = 25, AWAY = 1 } -- the same from Cards.MANY players on: nobody should wait for minutes
Murlocs.BEAT = 5 -- a sign of life
Murlocs.OLD = 8 -- so often an older part of a log that is too long for one message
Murlocs.FORGET = 0.12 -- how often a dummy forgets to call

-- One of these numbers for so many players.
function Murlocs.Pace(n, what) return n >= Cards.MANY and Murlocs.QUICK[what] or Murlocs[what] end
local pace = Murlocs.Pace

-- The house rule "jump in" for so many players: 1 on, 0 off. Usually it is on with many.
local function jumps(set, n) return set.jump == 2 and (n >= Cards.MANY and 1 or 0) or set.jump end

-- n: how many play, nil: not known yet.
function Murlocs.Rules(set, n)
  local w = Cards.WORDS
  local rules = {
    "Get rid of your cards. Play the same colour, number or sign as the card on top. Cannot or do not want to? "
      .. (({ "Draw one card", [3] = "Draw up to three cards", [9] = "Draw until one fits (only when you cannot play)" })[set.draws] or "Draw as many cards as you like")
      .. ", then play any card that fits, or end your turn. Nothing happens by itself.",
    w.skip .. ": the next player misses a turn. " .. w.back .. ": play runs the other way (with two players like " .. w.skip .. ").",
    w.two .. ": the next player takes two cards (a click on the stock) and misses the turn. " .. w.four .. ": takes four, and you pick the colour."
      .. (set.stack == 2 and " Unless they answer with the same sign, " .. w.two .. " on " .. w.two .. " or " .. w.four .. " on " .. w.four .. ": then it adds up for the one after."
        or set.stack == 3 and " Unless they answer with any " .. w.two .. " or " .. w.four .. ", whatever its colour: then it adds up for the one after." or ""),
    w.wild .. ": fits everything, and you pick the colour.",
    "One card left: call Mrgl!, before you play the last but one or within " .. Murlocs.CALL .. " seconds after. Forgot? Two more cards.",
    set.points == 0 and "First with no cards left wins. The others rank by what they still hold: numbers count as printed, " .. w.skip .. ", " .. w.back .. " and " .. w.two .. " 20, wild ones 40."
      or "First with no cards left gets what the others still hold: numbers as printed, " .. w.skip .. ", " .. w.back .. " and " .. w.two .. " 20, wild ones 40. First to " .. set.points .. " points wins.",
  }
  if n and jumps(set, n) == 1 or not n and set.jump > 0 then
    rules[#rules + 1] = "Jump in" .. ((n or set.jump == 1) and "" or " (with six or more players)") .. ": you hold the very same card as the one on top, colour and number or sign? Play it at any time, also out of turn. Play goes on from you. Not with wild ones."
  end
  if set.swap > 0 then
    rules[#rules + 1] = "A 7 swaps your hand with a player of your choice." .. (set.swap == 2 and " A 1 passes all hands on to the next player." or "") .. " With a single card out of a swap you need not call."
  end
  if set.last == 1 then rules[#rules + 1] = "The last card has to be a number." end
  rules[#rules + 1] = "Everybody sits somewhere else in every hand. With six or more players there are 156 cards instead of 104, and less time for a turn."
  return rules
end

-- The log ----------------------------------------------------------------------------------------
-- A move is a number, its place in the list of all there are: a card played (which, the pick, whether called with it), DRAW, PASS, CALL,
-- FORGOT, QUIT + seat, or a card thrown in (from JUMP on: which, the pick); MARK on top when somebody else's client made it.
local MOVES, CODE, MARK = {}, {}, 2000

local function nameOf(what, id, pick, call) return table.concat({ what, id or 0, pick or 0, call and 1 or 0 }, " ") end
local function add(what, id, pick, call)
  MOVES[#MOVES + 1] = { what = what, id = id, pick = pick, call = call }
  CODE[nameOf(what, id, pick, call)] = #MOVES
  return #MOVES
end
-- With every pick a card may ask for: a colour; whose hand, or none when that rule is off.
local function addCard(what, id, call)
  local card = Cards.ALL[id]
  if card.s > 0 then add(what, id, nil, call) end
  for pick = 1, card.s == 0 and #Cards.COLORS or card.r == 7 and Murlocs.ROOM - 1 or 0 do add(what, id, pick, call) end
end
for id = 1, #Cards.ALL do
  addCard("play", id, false)
  addCard("play", id, true)
end
local DRAW, PASS, CALL, FORGOT = add("draw"), add("pass"), add("call"), add("forgot")
local QUIT, JUMP = #MOVES, #MOVES + Murlocs.ROOM + 1
for seat = 1, Murlocs.ROOM do add("quit", seat) end
for id = 1, #Cards.ALL do if Cards.ALL[id].s > 0 then addCard("jump", id) end end
assert(#MOVES < MARK)

local function playCode(id, pick, call) return CODE[nameOf("play", id, pick, call)] end
local function jumpCode(id, pick) return CODE[nameOf("jump", id, pick)] end

-- Makes a move of the log in a round; false when it is none now.
local function apply(st, code)
  if st.over and not st.done then Cards.Deal(st) end
  local seat, marked, move = Cards.Due(st), code >= MARK, MOVES[code % MARK]
  if not seat or not move then return false end
  local what, ok = move.what, nil
  if what == "play" then ok = Cards.Play(st, move.id, move.pick, move.call)
  elseif what == "jump" then
    seat = Cards.Holder(st, move.id)
    ok = Cards.Jump(st, move.id, move.pick)
  elseif what == "draw" then ok = Cards.Draw(st)
  elseif what == "pass" then ok = Cards.Pass(st)
  elseif what == "call" then ok = Cards.Call(st)
  elseif what == "forgot" then ok = Cards.Forgot(st)
  else return Cards.Quit(st, move.id) end
  if ok then st.kept[seat] = marked and st.human[seat] end
  return ok
end

local function replay(m, n)
  local human = {}
  for i, name in ipairs(m.names) do human[i] = not Tables.IsDummy(name) end
  local st = Cards.New({ seed = m.seed, human = human, size = m.set.hand, goal = m.set.points,
    stack = m.set.stack, jump = jumps(m.set, #m.names), draws = m.set.draws, swap = m.set.swap, last = m.set.last })
  for i = 1, n do apply(st, m.log[i]) end
  return st
end

-- Numbers as text: all characters a message may carry in a field.
local DIGITS, VALUE = {}, {}
for byte = 33, 126 do
  local char = string.char(byte)
  if not char:find("[|~,]") then DIGITS[#DIGITS + 1], VALUE[char] = char, #DIGITS end
end
local BASE = #DIGITS
local function text(n, length)
  local out = ""
  for _ = 1, length do n, out = floor(n / BASE), DIGITS[n % BASE + 1] .. out end
  return out
end
local function read(chars)
  local n = 0
  for i = 1, #chars do n = n * BASE + (VALUE[chars:sub(i, i)] or 0) end
  return n
end

-- A checksum of the first n moves.
local function sum(log, n)
  local h = 7
  for i = 1, n do h = (h * 8191 + log[i] + 1) % 753571 end
  return text(h, 3)
end

-- Who plays what -----------------------------------------------------------------------------------

function Murlocs.Hand() return {} end -- the cards are in m.st

function Murlocs.Begin(c, m)
  m.log, m.agreed, m.quits, m.missed, m.grewAt = {}, {}, {}, 0, c.now()
  m.st = replay(m, 0)
  for i, human in ipairs(m.st.human) do if human and i ~= m.me then m.company = true end end -- somebody to talk to
  m.said = c.now() - Murlocs.BEAT + 0.2 * (m.me or 0) -- soon, but not all at once
end

local function heard(c, m, seat) return seat == m.me or c.now() - m.heard[seat] <= Tables.GONE end
local function here(c, m, seat) return m.st.human[seat] and not m.quits[seat] and heard(c, m, seat) end

-- The seat whose client plays a seat when all is well; nil when that one does not play along.
local function owner(m, seat)
  if m.st.human[seat] then return seat end
  return m.host0
end

-- The seat whose client is to make the move due at seat.
local function author(c, m, seat)
  local own = owner(m, seat)
  if own and here(c, m, own) then return own end
  for other = 1, #m.names do if here(c, m, other) then return other end end
end

local function changed(c, m)
  m.grewAt = c.now()
  c.notify("changed")
end

-- A move of this client for the seat that is due, or for one that jumps in.
local function make(c, m, code, jumper)
  local seat = jumper or Cards.Due(m.st)
  if (code <= FORGOT or jumper) and owner(m, seat) ~= m.me then code = code + MARK end
  if not apply(m.st, code) then return false end
  m.log[#m.log + 1] = code
  m.dirty = true
  if seat == m.me then m.calling = nil end
  changed(c, m)
  return true
end

-- Whether I can call now: with two cards in my turn, or right after the last but one.
function Murlocs.CanCall(m)
  local st = m.st
  if not m.me or Cards.Due(st) ~= m.me then return false end
  return st.owes == m.me or (#st.hands[m.me] == 2 and not m.calling and (st.pending == 0 or #Cards.Playable(st) > 0))
end

-- With three or more others every beat may cost as many whispers.
local function beat(c) return c:Listeners() > 2 and 2 * Murlocs.BEAT or Murlocs.BEAT end

-- Whether something may go out at once and some room is left. To many by whisper there is never room for more than two such
-- messages in a row.
local function roomy(c) return c:Room() > (c:Listeners() > 5 and 1 or 3) end

-- The card I may play out of turn now, or nil. Not while I hear nobody: the others may be further on, and all
-- they did since would be taken back.
function Murlocs.CanJump(c, m)
  if not m.me or m.away or m.quits[m.me] then return nil end
  local id = Cards.Twin(m.st, m.me)
  if not id or not m.company then return id end
  for other, at in pairs(m.heard) do
    if other ~= m.me and not Tables.IsDummy(m.names[other]) and c.now() - at <= beat(c) + 3 then return id end
  end
end

local act = {}

local function validPick(st, seat, id, pick)
  local choice = Cards.Choice(st, seat, id)
  if choice == "color" then return Cards.COLORS[pick] ~= nil end
  return not choice or Cards.Other(st, seat, pick) ~= nil
end

function act.play(c, m, id, pick)
  local st = m.st
  if st.owes > 0 or not Cards.ALL[id] or not validPick(st, m.me, id, pick) then return false end
  return make(c, m, playCode(id, Cards.Choice(st, m.me, id) and pick or nil, m.calling and #st.hands[m.me] == 2))
end
function act.jump(c, m, id, pick)
  if not id or Murlocs.CanJump(c, m) ~= id or not validPick(m.st, m.me, id, pick) then return false end
  return make(c, m, jumpCode(id, Cards.Choice(m.st, m.me, id) and pick or nil), m.me)
end
function act.draw(c, m) return make(c, m, DRAW) end
function act.pass(c, m) return make(c, m, PASS) end
function act.call(c, m)
  if not Murlocs.CanCall(m) then return false end
  if m.st.owes == m.me then return make(c, m, CALL) end
  m.calling = true
  return true
end

function Murlocs.Act(c, m, seat, action, ...)
  if not seat or seat ~= m.me or m.quits[seat] then return false end
  if action == "quit" then
    m.quits[seat], m.dirty = true, true
    return true
  elseif action == "back" then
    if not m.away then return false end
    m.away, m.missed, m.turnKey = nil, 0, nil
    return true
  end
  if m.away or (Cards.Due(m.st) ~= seat and action ~= "jump") or not act[action](c, m, ...) then return false end
  m.missed = 0
  return true
end

-- Messages -------------------------------------------------------------------------------------------

-- The other players who may still listen: { seat, ... }.
local function listeners(c, m)
  local list = {}
  for i, name in ipairs(m.names) do if i ~= m.me and not Tables.IsDummy(name) and heard(c, m, i) then list[#list + 1] = i end end
  return list
end

-- How many moves all who listen have.
local function common(c, m)
  local least = #m.log
  for _, seat in ipairs(listeners(c, m)) do least = min(least, m.agreed[seat] or 0) end
  return least
end

local function room(m) return floor((Tables.MAX - #Protocol.Encode("CRZ", m.id, "99999.xxxq", "99999.xxx", "")) / 2) end

-- As many moves as fit, from the one after base on.
local function part(c, m, key, base)
  local n, moves = #m.log, {}
  for i = base + 1, min(n, base + room(m)) do moves[#moves + 1] = text(m.log[i], 2) end
  c:Say(key, "CRZ", m.id, n .. "." .. sum(m.log, n) .. (m.quits[m.me] and "q" or ""), base + 1 .. "." .. sum(m.log, base), table.concat(moves))
end

-- From the oldest move somebody lacks; when there is room left, the last ones before it too.
local function say(c, m)
  m.said, m.dirty, m.askAt = c.now(), nil, nil
  part(c, m, "CRZ", min(common(c, m), max(0, #m.log - room(m))))
end

-- Of a log longer than a message, now and then an older part: for somebody who only watches and came late.
local function sayOld(c, m)
  m.old, m.oldAt = (m.old or m.me) + 1, c.now()
  part(c, m, "CRZ old", room(m) * (m.old % math.ceil(#m.log / room(m) - 1)))
end

-- Something is missing here or there: speak soon, everybody at another time.
local function ask(c, m, from, soon)
  if not m.me then return end
  local order = m.me > from and m.me - 1 or m.me
  m.askAt = min(m.askAt or math.huge, c.now() + (soon and 0.1 or 0.3) + 0.35 * order)
end

-- Goes over to another log that is the same as mine up to n - 1. false when mine goes on.
local function switch(c, m, n, moves, at)
  local st, fresh = replay(m, n - 1), {}
  local gone = m.log[n] or MARK
  local mine = m.me and gone < MARK and (gone < JUMP and Cards.Due(st) or gone >= JUMP and Cards.Holder(st, MOVES[gone].id)) == m.me -- the move that may go was mine
  for i = at, #moves do
    if not apply(st, moves[i]) then break end
    fresh[#fresh + 1] = moves[i]
  end
  if not fresh[1] then return false end
  if st.done ~= m.st.done then
    if not st.done then return false end
  elseif fresh[1] < m.log[n] then return false end
  local kept = m.me and m.st.kept[m.me]
  for i = #m.log, n, -1 do m.log[i] = nil end
  for _, code in ipairs(fresh) do m.log[#m.log + 1] = code end
  for seat, has in pairs(m.agreed) do m.agreed[seat] = min(has, n - 1) end
  m.st, m.turnKey, m.calling = st, nil, nil
  if mine and fresh[1] >= JUMP and fresh[1] < MARK then c:Tell("Somebody has jumped in first: your move is taken back.") end
  if m.me and st.kept[m.me] and not kept then c:Tell("Nobody heard you for a while: somebody else's client played for you.", true) end
  return true
end

local function readMessage(f)
  local have, check, quit = f[2]:match("^(%d%d?%d?%d?%d?)%.(...)(q?)$")
  local from, before = f[3]:match("^(%d%d?%d?%d?%d?)%.(...)$")
  if not have or not from or tonumber(from) < 1 or #f[4] % 2 ~= 0 then return nil end
  local moves = {}
  for pair in f[4]:gmatch("..") do moves[#moves + 1] = read(pair) end
  return { have = tonumber(have), check = check, quit = quit == "q", base = tonumber(from) - 1, before = before, moves = moves }
end

function Murlocs.Receive(c, m, seat, msgType, f)
  local msg = msgType == "CRZ" and readMessage(f)
  if not msg then return end
  if msg.quit then m.quits[seat] = true end
  local log, moves, had = m.log, msg.moves, m.agreed[seat] or 0
  local proven, grown -- how far their log is surely the same as mine
  if msg.base <= #log and sum(log, msg.base) == msg.before then
    proven = msg.base
    local i = 1
    while moves[i] and log[proven + 1] == moves[i] do proven, i = proven + 1, i + 1 end
    if moves[i] and log[proven + 1] then grown = switch(c, m, proven + 1, moves, i)
    else
      while moves[i] and apply(m.st, moves[i]) do log[#log + 1], i, grown = moves[i], i + 1, true end
    end
    if grown then proven = #log
    elseif proven == #log and msg.base <= common(c, m) then m.askAt = nil end -- somebody else has answered
  end
  local alike = msg.have <= #log and sum(log, msg.have) == msg.check
  if alike then m.agreed[seat] = msg.have
  elseif proven then m.agreed[seat] = msg.have > #log and max(had, proven) or proven
  else m.agreed[seat] = floor(min(had, msg.have) / 2) end -- the logs part before that: where?
  local now = c.now()
  if msg.have > #log then ask(c, m, seat, true)
  elseif not alike or msg.have < #log then
    if now - m.grewAt > 1 then ask(c, m, seat) end -- else they may just not have heard it yet
  elseif m.over and now - m.said > 2.5 then ask(c, m, seat) end -- they may not know that I have it all
  if grown then changed(c, m) end
end

local function talk(c, m, now)
  if not m.me or not m.company or (m.over and now - m.overAt > 40) then return end
  local since, lack = now - m.said, common(c, m) < #m.log
  local due = (m.dirty and (roomy(c) or since >= 1)) or (m.askAt and now >= m.askAt)
  if m.over then due = due or since >= (lack and 3 or listeners(c, m)[1] and math.huge or beat(c))
  else
    due = due or since >= beat(c)
    local seat = Cards.Due(m.st)
    local next = seat and author(c, m, seat)
    -- My move was the last one, and whoever is next has not shown that they know: once more.
    if m.mine == #m.log and next and next ~= m.me and (m.agreed[next] or 0) < #m.log and since >= 2 then due, m.mine = true, nil end
  end
  if due then
    if m.dirty then m.mine = #m.log end
    say(c, m)
  end
  if #m.log > room(m) and now - (m.oldAt or m.startAt) >= Murlocs.OLD and roomy(c) and now - (m.overAt or now) < 15 then sayOld(c, m) end
end

-- Time --------------------------------------------------------------------------------------------------

-- My own seat, when I let the time run out: take what is pending, else draw what I have to and end the turn. Twice in a
-- row: I am away.
local function timeout(c, m)
  local st, turns = m.st, m.st.turns
  if st.pending > 0 then make(c, m, DRAW)
  else
    while st.turns == turns and not Cards.CanEnd(st) and Cards.CanDraw(st) do make(c, m, DRAW) end
    if st.turns == turns then make(c, m, PASS) end
  end
  m.missed = m.missed + 1
  if m.missed >= pace(st.n, "AWAY") then m.away = true end
  c.notify("changed")
end

-- What happens to me when the time is up: "take", cards; "draw"; "pass". For the words beside the clock.
function Murlocs.Threat(m)
  local st = m.st
  if st.pending > 0 then return "take", min(st.pending, #st.stock + #st.pile - 1) end
  return Cards.CanEnd(st) and "pass" or "draw"
end

local function think(c, m)
  local what, id, pick = Cards.Think(m.st, c.random)
  if what ~= "play" then return make(c, m, what == "draw" and DRAW or PASS) end
  make(c, m, playCode(id, pick, #m.st.hands[m.st.turn] == 2 and c.random() >= Murlocs.FORGET))
end

-- Whether a player who is there could jump in now: a dummy leaves them the time for it.
local function mayJump(c, m)
  for seat = 1, m.st.n do
    if Cards.Twin(m.st, seat) and here(c, m, seat) and not (seat == m.me and m.away) then return true end
  end
  return false
end

-- A dummy that holds the twin of the top card throws it in, most of the time. True when one did.
local function jumpIn(c, m, now)
  local st = m.st
  if not m.jumpAt or now < m.jumpAt then return false end
  for seat = 1, st.n do
    local id = not st.human[seat] and Cards.Twin(st, seat)
    if id then return author(c, m, seat) == m.me and make(c, m, jumpCode(id, Cards.Pick(st, seat, id)), seat) end
  end
  return false
end

local function play(c, m, now)
  local st = m.st
  if st.over then
    m.overKey, m.pauseAt = st.no, m.overKey == st.no and m.pauseAt or now
    if now - m.pauseAt >= Murlocs.PAUSE then
      Cards.Deal(st)
      c.notify("changed")
    end
    return
  end
  local seat, key = Cards.Due(st), st.no .. "." .. st.turns
  if st.owes > 0 then
    if not m.owedAt then m.owedAt, m.turnKey = now, nil end -- the next turn's clock starts after the call
  else
    m.owedAt = nil
    if key ~= m.turnKey then
      m.turnKey, m.turnAt, m.drew = key, now, 0
      m.dueAt = now + (st.pending > 0 and Murlocs.PAY or pace(st.n, "TURN"))
      m.botAt = now + (mayJump(c, m) and Murlocs.JUMP or Murlocs.STEP)
      m.jumpAt = st.jump == 1 and c.random() < 0.7 and now + Murlocs.STEP * 0.8 or nil
      if seat ~= m.me then m.calling = nil end -- somebody has jumped in
    elseif #st.drew ~= m.drew then
      m.drew, m.dueAt = #st.drew, min(m.turnAt + pace(st.n, "LONG"), max(m.dueAt, now + Murlocs.DREW))
    end
  end
  if not m.me then return end
  if m.quits[m.me] then
    if seat == m.me and not st.quit[seat] then return make(c, m, QUIT + seat) end
    if author(c, m, seat) then return end
    -- Nobody plays on: everybody who has quit writes that down, whoever is due, always the first of them.
    for other = 1, #m.names do if m.quits[other] and not st.quit[other] then return make(c, m, QUIT + other) end end
    return
  end
  if jumpIn(c, m, now) then return end
  if author(c, m, seat) ~= m.me then return end
  for other in pairs(m.quits) do if not st.quit[other] then return make(c, m, QUIT + other) end end
  local own = seat == m.me and not m.away
  if st.owes > 0 then
    if now - m.owedAt >= (own and Murlocs.CALL or Murlocs.STEP) then make(c, m, FORGOT) end
  elseif own then
    if now >= m.dueAt then timeout(c, m) end
  elseif now >= m.botAt then
    think(c, m)
    m.botAt = now + Murlocs.STEP -- when it is still on
  end
end

function Murlocs.Tick(c, m)
  local now = c.now()
  if not m.over and now >= m.startAt then
    if not m.st.done then play(c, m, now) end
    -- Whoever only watches cannot ask for the end when it got lost: with nobody heard any more it is over.
    if m.st.done or (not m.me and not listeners(c, m)[1]) then
      c:Finished()
      if m.me then m.askAt = min(m.askAt or math.huge, now + 0.3 * m.me) end -- the others should know that I have it
    end
  end
  talk(c, m, now)
end

-- Seconds left for what is awaited, and how many there were: the call, the turn, the next hand.
function Murlocs.Clock(c, m)
  local now, st = c.now(), m.st
  if st.over then return Murlocs.PAUSE - (m.overKey == st.no and now - m.pauseAt or 0), Murlocs.PAUSE end
  if st.owes > 0 then return Murlocs.CALL - (m.owedAt and now - m.owedAt or 0), Murlocs.CALL end
  local all = st.pending > 0 and Murlocs.PAY or pace(st.n, "TURN")
  return m.turnKey and max(0, m.dueAt - now) or all, all
end
function Murlocs.Left(c, m) return (Murlocs.Clock(c, m)) end

-- The end -------------------------------------------------------------------------------------------------

-- By what is left in the hand (a single hand) or by points. Who quit, and whose last move somebody else's client made, comes last.
function Murlocs.Standings(_, m)
  local st, list = m.st, {}
  for seat, name in ipairs(m.names) do
    list[seat] = { seat = seat, name = name, points = st.points[seat], cards = #st.hands[seat], left = Cards.Left(st, seat), gone = st.quit[seat] or st.kept[seat] }
  end
  local function alike(a, b) return a.gone and b.gone or a.gone == b.gone and a.points == b.points and (st.goal > 0 or a.left == b.left) end
  table.sort(list, function(a, b)
    if a.gone ~= b.gone then return b.gone end
    if not alike(a, b) then
      if st.goal > 0 then return a.points > b.points end
      return a.left < b.left
    end
    return a.seat < b.seat
  end)
  for i, x in ipairs(list) do x.place = i > 1 and alike(list[i - 1], x) and list[i - 1].place or max(i, x.gone and 2 or 1) end
  return list
end

function Murlocs.Cards(m) return (select(2, Cards.Played(m.st))) end -- put down by all, in all hands

-- My round in numbers, for the scores; nil when I only watched.
function Murlocs.Detail(_, m)
  local st, seat = m.st, m.me
  if not seat then return nil end
  local single = st.goal == 0
  return { left = single and Cards.Left(st, seat) or nil, points = not single and st.points[seat] or nil, forgot = st.forgot[seat], hit = st.hit[seat], turns = st.turns }
end

Murlocs.RULES = Murlocs.Rules(Setup.Usual("murlocs"))
