-- Arcade: Racing Demon for two to five at a table (Tables.lua): everybody plays an own deck
-- (Demon.lua), all at once, onto shared piles in the middle: Aces start them, up to the King in one
-- suit, and whoever is first has it. Pure.
--
-- One client keeps the middle, at first the host's: only it says what lies there. A card I play
-- stays reserved where it was until the answer comes: taken, or too late. Its own cards wait as long
-- as a message travels, so its player has no head start. When it goes silent, the first seat left takes over.
-- Piles of a suit with the same top are alike, so a message names the card only, never the pile.
--
--   PUT|match|seat|state|demon|k|cards|flag   my cards for the middle that are not answered yet: the first
--       is my k-th ("h5cK..."; "-" none); demon: cards left in it; state: the newest middle I know; flag q: I quit
--   MID|match|term|host|n|piles|owners|counts|demons|answers|out|over   the whole middle, the n-th state of
--       this host (term: how often it changed hands). answers: "k:bits" per seat, the last six
--       answers up to its k-th card; out: who is gone, 0 or 1 each; over: "-", "e<seat>" (that demon is empty),
--       "t" (time), "s" (nobody could play for a minute), "l" (nobody else is left)
--
-- The match adds: mid = { term, host, n, piles = { { r, o } } (rank of the top, whose), cnt, dem, ack, out, over },
-- and what each client needs to talk about it. A hand also has pending = { { k, card, src, at } }, k, quit.
-- Actions: "draw"; "middle", place; "move", place, n, column; "auto", place, n (the middle, else a column); "quit".
local _, ns = ...

local Demon, Setup, Tables = ns.Demon, ns.Setup, ns.Tables
local max = math.max

local Middle = { name = "Racing Demon", blurb = "Own decks, shared piles in the middle. The fastest card counts." }
ns.Middle = Middle
Tables.GAMES.demon = Middle

Middle.STALE = 60 -- seconds without a card played to the middle: over
Middle.BEAT = 2 -- the middle is said again after so long
Middle.QUIET = 5 -- so long without a word from whoever keeps it: the window says so
Middle.TAKE_OVER = 10 -- and so long: another client keeps it
Middle.FAIR = 0.15 -- the keeper's own cards wait so long
Middle.PENDING = 6 -- cards on their way at most

local LIVE = "-"
local SUITS, RANKS = "hdsc", "A23456789TJQK"
local function cardText(card) return SUITS:sub(card.s, card.s) .. RANKS:sub(card.r, card.r) end
local function readCard(text) return { s = SUITS:find(text:sub(1, 1), 1, true), r = RANKS:find(text:sub(2, 2), 1, true), up = true } end

function Middle.Rules(set)
  return {
    "Two to five players, everybody with a deck of their own, all at once.",
    "In the middle: an Ace starts a pile, then its suit up to the King. Every pile is everybody's. The first card that fits counts, the other one comes back.",
    "Your columns go downwards, red on black and black on red. An empty one is filled from your demon.",
    "Click a card to send it to the middle, else onto a column; or drag it. The stock turns over " .. (set.draw == 3 and "three cards" or "one card") .. " at a time.",
    "1 point for each card of yours in the middle, 2 for each one gone from your demon (" .. set.cards .. " cards).",
    "Over as soon as one demon is empty, after " .. set.limit / 60 .. " minutes, or when nobody could play for a minute.",
  }
end

function Middle.Hand(m, seat)
  local h = Demon.Deal(m.seed, seat, m.set.cards, m.set.draw)
  h.pending, h.k = {}, 0
  return h
end

function Middle.Begin(c, m)
  local n, mid = #m.names, { term = 1, host = m.host0, n = 0, piles = {}, cnt = {}, dem = {}, ack = {}, out = {}, over = LIVE }
  for i = 1, 4 * n do mid.piles[i] = { r = 0, o = 0 } end
  m.mid, m.midAt, m.known, m.demons, m.quits, m.putAt, m.dirty, m.lastPlay, m.top = mid, c.now(), {}, {}, {}, {}, {}, m.startAt, 0
  for i = 1, n do
    mid.cnt[i], mid.dem[i], mid.ack[i], mid.out[i] = 0, m.set.cards, { k = 0, bits = "" }, 0
    m.known[i] = 0
  end
  for i in pairs(m.hands) do m.dirty[i] = true end
end

function Middle.Keeps(m) return m.mid.host == m.me end
local function rank(m) return m.mid.term * 1000000 + m.mid.n end

-- The pile a card fits onto, nil when there is none.
local function placeFor(piles, card)
  local each = #piles / 4
  for i = (card.s - 1) * each + 1, card.s * each do if piles[i].r == card.r - 1 then return i end end
end

-- The middle as a seat sees it: the keeper's word and the own unanswered cards (pending) on top.
function Middle.View(m, seat)
  local piles = {}
  for i, p in ipairs(m.mid.piles) do piles[i] = { r = p.r, o = p.o } end
  for _, p in ipairs(m.hands[seat].pending) do
    local at = placeFor(piles, p.card)
    if at then piles[at] = { r = p.card.r, o = seat, pending = true } end
  end
  return piles
end

function Middle.Fits(m, seat, card) return placeFor(Middle.View(m, seat), card) ~= nil end

-- Whether the top card of a place is on its way to the middle. (The waste goes on at once.)
function Middle.Locked(h, place)
  if place == "w" then return false end
  for _, p in ipairs(h.pending) do if p.src == place then return true end end
  return false
end

-- Empty columns are filled from the demon.
local function fill(m, seat)
  local h = m.hands[seat]
  for _, pile in ipairs(h.cols) do
    if #pile == 0 and #h.demon > 0 and not Middle.Locked(h, "d") then pile[1] = table.remove(h.demon) end
  end
  m.dirty[seat] = true
end

-- Moves ------------------------------------------------------------------------------------

local act = {}

function act.quit(_, m, seat)
  m.hands[seat].quit, m.dirty[seat] = true, true
  return true
end

function act.draw(_, m, seat) return Demon.Draw(m.hands[seat]) end

function act.middle(c, m, seat, place)
  local h, pile = m.hands[seat], Demon.Pile(m.hands[seat], place)
  local card = pile and pile[#pile]
  if not card or Middle.Locked(h, place) or #h.pending >= Middle.PENDING or not Middle.Fits(m, seat, card) then return false end
  h.k = h.k + 1
  h.pending[#h.pending + 1] = { k = h.k, card = card, src = place, at = c.now() }
  if place == "w" then table.remove(pile) end -- a card that was too late comes back on top
  m.dirty[seat] = true
  return true
end

function act.move(_, m, seat, place, n, column)
  local h, pile = m.hands[seat], Demon.Pile(m.hands[seat], place)
  local onColumn = place:sub(1, 1) == "t"
  local card = pile and pile[#pile - n + 1]
  if not card or n < 1 or (n > 1 and not onColumn) or place == "t" .. column or Middle.Locked(h, place) or Middle.Locked(h, "t" .. column)
    or not Demon.Fits(h, card, column) then return false end
  local target, first = h.cols[column], #pile - n + 1
  for _ = 1, n do target[#target + 1] = table.remove(pile, first) end
  h.useful = true
  fill(m, seat)
  return true
end

function act.auto(c, m, seat, place, n)
  if n == 1 and act.middle(c, m, seat, place) then return true end
  local h, pile = m.hands[seat], Demon.Pile(m.hands[seat], place)
  for pass = 1, 2 do
    for column = 1, Demon.COLUMNS do
      -- A whole column into an empty one would change nothing.
      if (#h.cols[column] > 0) == (pass == 1) and (pass == 1 or not (place:sub(1, 1) == "t" and n == #pile)) and act.move(c, m, seat, place, n, column) then return true end
    end
  end
  return false
end

function Middle.Act(c, m, seat, action, place, ...)
  local h = m.hands[seat]
  if m.mid.over ~= LIVE or h.quit then return false end
  return act[action](c, m, seat, place, ...)
end

-- The keeper's answers for the cards of my seats.
local function settle(c, m)
  for seat, h in pairs(m.hands) do
    local ack, any = m.mid.ack[seat], false
    while h.pending[1] and h.pending[1].k <= ack.k do
      local p = table.remove(h.pending, 1)
      local at = #ack.bits - (ack.k - p.k)
      any = true
      if ack.bits:sub(at, at) == "1" then
        if p.src ~= "w" then table.remove(Demon.Pile(h, p.src)) end
        h.useful = true
        if seat == m.me then c.notify("take", p) end
      else
        if p.src == "w" then h.waste[#h.waste + 1] = p.card end
        if seat == m.me then
          c:Tell("Too late: " .. Middle.Taker(m, p.card) .. " was faster.", true)
          c.notify("late", p)
        end
      end
    end
    if any then fill(m, seat) end
  end
end

-- Who has played the card that mine came too late for.
function Middle.Taker(m, card)
  local each = #m.mid.piles / 4
  for i = (card.s - 1) * each + 1, card.s * each do
    local p = m.mid.piles[i]
    if p.r >= card.r and p.o ~= m.me and p.o > 0 then return (m.names[p.o]:gsub("[<>]", "")) end
  end
  return "somebody"
end

-- Messages ---------------------------------------------------------------------------------------

local function sayMiddle(c, m)
  local mid, piles, owners, answers = m.mid, {}, {}, {}
  m.midSaid, m.midDirty = c.now(), nil
  for i, p in ipairs(mid.piles) do piles[i], owners[i] = p.r == 0 and "0" or RANKS:sub(p.r, p.r), p.o end
  for i, a in ipairs(mid.ack) do answers[i] = a.k .. ":" .. a.bits end
  c:Say("MID", "MID", m.id, mid.term, mid.host, mid.n, table.concat(piles), table.concat(owners), table.concat(mid.cnt, "."), table.concat(mid.dem, "."),
    table.concat(answers, ","), table.concat(mid.out), mid.over)
end

local function sayMine(c, m, seat)
  local h, cards = m.hands[seat], {}
  m.putAt[seat], m.dirty[seat] = c.now(), nil
  for i, p in ipairs(h.pending) do cards[i] = cardText(p.card) end
  -- News are the keeper's business alone; that I am here, and what I know of the middle, everybody's now and then.
  m.putAllAt = m.putAllAt or {}
  local all = m.mid.over ~= LIVE or Middle.Quiet(c, m) > Middle.QUIET or c.now() - (m.putAllAt[seat] or -100) >= 5
  if all then m.putAllAt[seat] = c.now() end
  local text = { "PUT", m.id, seat, rank(m), #h.demon, h.pending[1] and h.pending[1].k or 0, cards[1] and table.concat(cards) or "-", h.quit and "q" or "-" }
  if all then c:Say("PUT" .. seat, unpack(text)) else c:SayTo(m.mid.host, "PUT" .. seat, unpack(text)) end
end

local function changed(m) m.mid.n, m.midDirty = m.mid.n + 1, true end
local function over(m, why)
  m.mid.over = why
  changed(m)
end

-- The keeper: what a seat says, or what one of my own does.
local function take(c, m, seat, demon, k, cards, quit)
  local mid = m.mid
  if mid.over ~= LIVE then return end
  if demon < mid.dem[seat] then -- it never grows: a greater one is old news
    mid.dem[seat] = demon
    changed(m)
  end
  if quit then m.quits[seat] = true end
  local ack = mid.ack[seat]
  for i = 1, #cards / 2 do
    if k + i - 1 > ack.k then -- the others are answered already
      local card = readCard(cards:sub(i * 2 - 1, i * 2))
      local at = placeFor(mid.piles, card)
      if at then
        mid.piles[at] = { r = card.r, o = seat }
        mid.cnt[seat], m.lastPlay = mid.cnt[seat] + 1, c.now()
      end
      ack.k, ack.bits = k + i - 1, (ack.bits .. (at and "1" or "0")):sub(-Middle.PENDING)
      changed(m)
    end
  end
  if demon == 0 then over(m, "e" .. seat) end
end

local function whole(text, limit)
  local n = text:match("^%d+$") and #text <= 9 and tonumber(text)
  return n and n <= limit and n or nil
end

local receive = {}

function receive.PUT(c, m, from, f)
  local seat, state, demon, k, cards = whole(f[2], #m.names), whole(f[3], 999999999), whole(f[4], m.set.cards), whole(f[5], 999999), f[6]
  if not seat or not state or not demon or not k or m.hands[seat] or from ~= (Tables.IsDummy(m.names[seat] or "") and m.host0 or seat) then return end
  if cards == "-" then cards = "" end
  if #cards > 2 * Middle.PENDING or cards:gsub("[hdsc][A2-9TJQK]", "") ~= "" then return end
  m.known[from], m.demons[seat] = state, demon
  if f[7] == "q" then m.quits[seat] = true end
  if not Middle.Keeps(m) then
    if state > max(m.top, rank(m)) then m.top, m.midAt = state, c.now() end -- they hear a keeper I do not hear
    return
  end
  take(c, m, seat, demon, k, cards, f[7] == "q")
  if cards ~= "" or (m.mid.over ~= LIVE and state < rank(m)) then m.midDirty = true end -- they still ask, or do not know the end
  c.notify("changed")
end

-- A middle out of a message, nil when it is none.
local function readMiddle(m, f)
  local n, mid = #m.names, { term = whole(f[2], 999), host = whole(f[3], #m.names), n = whole(f[4], 999999), piles = {}, cnt = {}, dem = {}, ack = {}, out = {}, over = f[11] }
  if not mid.term or not mid.host or mid.host == 0 or not mid.n or #f[5] ~= 4 * n or not f[6]:match("^[0-5]+$") or #f[6] ~= 4 * n or f[5]:find("[^0A2-9TJQK]") then return nil end
  for i = 1, 4 * n do mid.piles[i] = { r = RANKS:find(f[5]:sub(i, i), 1, true) or 0, o = tonumber(f[6]:sub(i, i)) } end
  for v in f[7]:gmatch("%d+") do mid.cnt[#mid.cnt + 1] = tonumber(v) end
  for v in f[8]:gmatch("%d+") do mid.dem[#mid.dem + 1] = tonumber(v) end
  for k, bits in f[9]:gmatch("(%d+):([01]*)") do mid.ack[#mid.ack + 1] = { k = tonumber(k), bits = bits } end
  for v in f[10]:gmatch("[01]") do mid.out[#mid.out + 1] = tonumber(v) end
  local who = mid.over:match("^e([1-5])$")
  if #mid.cnt ~= n or #mid.dem ~= n or #mid.ack ~= n or #mid.out ~= n or not (mid.over:match("^[%-tsl]$") or who and tonumber(who) <= n) then return nil end
  return mid
end

function receive.MID(c, m, from, f)
  local new, mid = readMiddle(m, f), m.mid
  if not new then return end
  if from == new.host and new.term >= mid.term then m.midAt = c.now() end
  if new.term < mid.term or (new.term == mid.term and (new.host > mid.host or (new.host == mid.host and new.n <= mid.n))) then return end
  if new.host ~= mid.host then c:Tell(m.names[new.host] .. " keeps the middle now.") end
  m.mid = new
  settle(c, m)
  c.notify("changed")
end

function Middle.Receive(c, m, from, msgType, f)
  if receive[msgType] then receive[msgType](c, m, from, f) end
end

-- Time ----------------------------------------------------------------------------------------------

function Middle.Left(c, m) return m.set.limit - max(0, c.now() - m.startAt) end

-- Seconds without a word from whoever keeps the middle.
function Middle.Quiet(c, m) return Middle.Keeps(m) and 0 or c.now() - m.midAt end

local function alive(c, m, seat)
  local h = m.hands[seat]
  if h then return not h.quit end
  return not m.quits[seat] and c:Silent(m, seat) < Tables.GONE
end

local function keep(c, m)
  local now, mid = c.now(), m.mid
  for seat, h in pairs(m.hands) do
    local p = h.pending[1]
    if p and now - p.at >= Middle.FAIR then take(c, m, seat, #h.demon, p.k, cardText(p.card))
    elseif not p and m.dirty[seat] then
      m.dirty[seat] = nil
      take(c, m, seat, #h.demon, 0, "", h.quit)
    end
  end
  if mid.over == LIVE and now > m.startAt then
    local left = 0
    for i in ipairs(m.names) do
      local out = alive(c, m, i) and 0 or 1
      if out == 0 then left = left + 1 end
      if mid.out[i] ~= out then
        mid.out[i] = out
        changed(m)
      end
    end
    if Middle.Left(c, m) <= 0 then over(m, "t")
    elseif now - m.lastPlay > Middle.STALE then over(m, "s")
    elseif left < 2 then over(m, "l") end
  end
  settle(c, m)
  local since, room = now - (m.midSaid or -100), c:Room()
  local wait = room > 5 and 0.1 or room > 2 and 0.5 or 1 -- few messages left: more news in one
  if (m.midDirty and since >= wait) or (since >= Middle.BEAT and now - (m.overAt or now) < 12) then sayMiddle(c, m) end
end

-- The keeper is silent: all tell each other the newest middle, then the first seat left takes over.
local function inherit(c, m, quiet)
  if not m.me then return end -- I only watch
  local now, first, behind = c.now(), nil, false
  for i, name in ipairs(m.names) do
    local near = i ~= m.me and not Tables.IsDummy(name) and c:Silent(m, i) < 4
    if near and m.known[i] < rank(m) then behind = true end
    if not first and i ~= m.mid.host and (i == m.me or near) then first = i end
  end
  if behind and now - (m.passAt or -100) > 2 then
    m.passAt = now
    sayMiddle(c, m)
  end
  if quiet <= Middle.TAKE_OVER or first ~= m.me then return end
  c:Tell(m.names[m.mid.host] .. " is gone. Your client keeps the middle now.")
  m.mid.term, m.mid.host, m.lastPlay = m.mid.term + 1, m.me, now
  for seat, demon in pairs(m.demons) do m.mid.dem[seat] = demon end
  for seat in pairs(m.hands) do m.dirty[seat] = true end
  changed(m)
  c.notify("changed")
end

function Middle.Tick(c, m)
  local now, live = c.now(), m.mid.over == LIVE
  if Middle.Keeps(m) then keep(c, m)
  else
    local quiet = Middle.Quiet(c, m)
    for seat, h in pairs(m.hands) do
      local since = now - (m.putAt[seat] or -100)
      local due
      if live then due = (m.dirty[seat] and since > 0.2) or (h.pending[1] and since >= 1) or since >= (quiet > Middle.QUIET and 1.5 or 5)
      else due = seat == m.me and since >= 3 and now - (m.overAt or now) < 10 end
      if due then sayMine(c, m, seat) end
    end
    if live and quiet > Middle.QUIET then inherit(c, m, quiet) end
  end
  if m.mid.over ~= LIVE and not m.over then c:Finished() end
end

function Middle.Points(m, cards, demon) return cards + 2 * (m.set.cards - demon) end

-- For the scores (Stats.FIELDS): my points, and whether I got rid of the demon.
function Middle.Detail(_, m)
  local cards, demon = m.mid.cnt[m.me], m.mid.dem[m.me]
  return { points = Middle.Points(m, cards, demon), emptied = demon == 0 and 1 or 0 }
end

function Middle.Standings(_, m)
  local mid, list = m.mid, {}
  for i, name in ipairs(m.names) do
    list[i] = { seat = i, name = name, cards = mid.cnt[i], demon = mid.dem[i], points = Middle.Points(m, mid.cnt[i], mid.dem[i]), gone = mid.out[i] == 1 }
  end
  local function alike(a, b) return a.gone == b.gone and a.points == b.points and a.demon == b.demon end
  table.sort(list, function(a, b)
    if a.gone ~= b.gone then return b.gone end
    if a.points ~= b.points then return a.points > b.points end
    if a.demon ~= b.demon then return a.demon < b.demon end
    return a.seat < b.seat
  end)
  for i, x in ipairs(list) do x.place = i > 1 and alike(list[i - 1], x) and list[i - 1].place or i end
  return list
end

Middle.RULES = Middle.Rules(Setup.Usual("demon"))
