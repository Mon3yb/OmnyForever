-- Arcade: Solitaire Race for two to five at a table (Tables.lua). Everybody gets the same deal and
-- plays it at once; the first with all 52 cards home wins, the others go on for the places behind
-- until the last call is over. Pure.
--
-- Nobody is the host. Each client says where its own seats stand. How a seat ended (its Final)
-- never changes, everybody repeats the own one until all others have it, and hands on that of a
-- player who went silent; so all come to the same places. Unlike in the race of two (Race.lua) a
-- solver's moves are not sent along: a solution is believed.
--
--   TRN|match|seat|home|down|how|time|seen   where a seat stands. how: - (playing), s (solved), t (time
--       up), d (done), g (gave up), after time/100 seconds; seen: whose Finals this client has, 1 or 0 each
--
-- The match adds: known = { [seat] = { home, down, how, time } }, seen, said, dirty, call (when the
-- last call is over).
-- Actions: "board" (with the board after every change of it), "stop" (my count stays), "quit".
local _, ns = ...

local Deals, Setup, Solitaire, Tables = ns.Deals, ns.Setup, ns.Solitaire, ns.Tables
local floor, max, min = math.floor, math.max, math.min

local GroupRace = { name = "Solitaire Race", blurb = "Everybody gets the same deal. First with all 52 cards home wins." }
ns.GroupRace = GroupRace
Tables.GAMES.group = GroupRace

GroupRace.SAY_EVERY = 1 -- at most one message about a seat in so many seconds
GroupRace.SIGN_EVERY = 5 -- a sign of life
GroupRace.REPEAT = 3 -- a Final goes out again after so long, until all have it
local DOWN = 21 -- cards face down in a new deal

function GroupRace.Rules(set)
  return {
    "Two to five players play the same deal at the same time: Klondike, drawing " .. (set.draw == 3 and "three cards" or "one card") .. ". It can be solved.",
    "The first with all 52 cards home wins.",
    set.call == 0 and "With that the round is over. The others are ranked by their cards at home." or
      "The others have " .. set.call .. " seconds more then, for the places behind.",
    "After " .. set.limit / 60 .. " minutes more cards home are better, then fewer cards face down.",
    "Your best count is what stands: Undo and Start over are free and never lower it.",
    "Stop here keeps your count as it is. No Hint and no Hearthstone.",
  }
end

function GroupRace.Hand(m) return { st = GroupRace.Deal(m) } end

function GroupRace.Deal(m)
  local st = Solitaire.Deal(Deals.Race(m.seed, m.set.draw), m.set.draw)
  st.hearth = 0
  return st
end

function GroupRace.Begin(_, m)
  m.known, m.seen, m.said, m.dirty = {}, {}, {}, {}
  for i in ipairs(m.names) do m.known[i], m.seen[i] = { home = 0, down = DOWN, time = 0 }, "" end
end

local function say(c, m, seat)
  local k, seen = m.known[seat], {}
  for i, other in ipairs(m.known) do seen[i] = other.how and "1" or "0" end
  m.said[seat], m.dirty[seat] = c.now(), nil
  c:Say("TRN" .. seat, "TRN", m.id, seat, k.home, k.down, k.how or "-", string.format("%d", k.time * 100 + 0.5), table.concat(seen))
end

function GroupRace.Left(c, m)
  local left = m.set.limit - max(0, c.now() - m.startAt)
  return m.call and min(left, m.call - c.now()) or left
end

local function gone(c, m, seat) return not m.known[seat].how and c:Silent(m, seat) > Tables.GONE end
local function better(a, b)
  if a.home ~= b.home then return a.home > b.home end
  return a.down < b.down
end

-- A new Final is here: the others should know that I have it.
local function news(m) for seat in pairs(m.hands) do m.dirty[seat] = true end end

local function lastCall(c, m, seat)
  if m.call then return end
  m.call = c.now() + m.set.call
  if seat ~= m.me and #m.names > 2 and m.set.call > 0 then
    c:Tell(m.names[seat]:gsub("[<>]", "") .. " solved it. Last call: " .. m.set.call .. " seconds.", true)
  end
end

local function finish(c, m, seat, how)
  local k = m.known[seat]
  if k.how then return end
  k.how, k.time = how, floor(max(0, c.now() - m.startAt) * 100 + 0.5) / 100
  news(m)
  m.said[seat] = nil -- at once
  if how == "s" then lastCall(c, m, seat) end
end

function GroupRace.Act(c, m, seat, action, st)
  local k = m.known[seat]
  if k.how then return false end
  if action == "quit" then finish(c, m, seat, "g")
  elseif action == "stop" then finish(c, m, seat, "d")
  elseif action == "board" then
    m.hands[seat].st = st
    local count = { home = Solitaire.Home(st), down = Solitaire.Down(st) }
    if better(count, k) then
      k.home, k.down, m.dirty[seat] = count.home, count.down, true
      if k.home == 52 then finish(c, m, seat, "s") end
    end
  else return false end
  return true
end

local function whole(text, limit)
  local n = text:match("^%d+$") and #text <= 6 and tonumber(text)
  return n and n <= limit and n or nil
end

function GroupRace.Receive(c, m, from, msgType, f)
  if msgType ~= "TRN" then return end
  local seat, home, down, how, time = whole(f[2], #m.names), whole(f[3], 52), whole(f[4], DOWN), f[5], whole(f[6], 999999)
  if not seat or seat == 0 or not home or not down or not time or not how:match("^[%-stdg]$") or (how == "s") ~= (home == 52) then return end
  m.seen[from] = f[7]
  local k = m.known[seat]
  if m.hands[seat] or k.how then return end
  local count = { home = home, down = down }
  if how ~= "-" then
    k.home, k.down, k.how, k.time = home, down, how, time / 100
    news(m)
    if how == "s" then lastCall(c, m, seat) end
  elseif better(count, k) and from == (Tables.IsDummy(m.names[seat]) and m.host0 or seat) then
    k.home, k.down = home, down
  else return end
  c.notify("changed")
end

-- Whether the place of a seat cannot change any more: all others are through, and it is ahead of
-- everybody who did not solve it.
local function decided(c, m, seat)
  local mine = m.known[seat]
  for i, k in ipairs(m.known) do
    if i ~= seat then
      if not k.how and not gone(c, m, i) then return false end
      if (k.how == "t" or k.how == "d") and not better(mine, k) then return false end
    end
  end
  return true
end

-- Whether somebody who still listens lacks the Final of a seat.
local function lacks(c, m, seat)
  for i, name in ipairs(m.names) do
    if i ~= m.me and not Tables.IsDummy(name) and c:Silent(m, i) < Tables.GONE and m.seen[i]:sub(seat, seat) ~= "1" then return true end
  end
  return false
end

function GroupRace.Tick(c, m)
  local now = c.now()
  if now >= m.startAt and not m.over then
    for seat in pairs(m.hands) do
      if not m.known[seat].how then
        if GroupRace.Left(c, m) <= 0 then finish(c, m, seat, "t") elseif decided(c, m, seat) then finish(c, m, seat, "d") end
      end
    end
    local through = true
    for i, k in ipairs(m.known) do if not k.how and not gone(c, m, i) then through = false end end
    if through then c:Finished() end
  end
  if m.over and now - m.overAt > 40 then return end
  for seat, k in ipairs(m.known) do
    local since = now - (m.said[seat] or -100)
    if m.hands[seat] then
      if (m.dirty[seat] and since >= GroupRace.SAY_EVERY * (c:Listeners() > 2 and 2 or 1)) or (k.how and since >= GroupRace.REPEAT and lacks(c, m, seat))
        or (since >= GroupRace.SIGN_EVERY * (c:Listeners() > 2 and 2 or 1) and not m.over and (seat == m.me or not k.how)) then say(c, m, seat) end
    elseif k.how and c:Silent(m, seat) > 4 and since >= GroupRace.REPEAT + seat and lacks(c, m, seat) then
      say(c, m, seat) -- they went silent: I hand their Final on
    end
  end
end

-- For the scores (Stats.FIELDS): how my side ended.
function GroupRace.Detail(_, m)
  local k = m.known[m.me]
  return { home = k.home, solved = k.how == "s" and 1 or 0, secs = k.how == "s" and k.time or nil }
end

-- Whoever is gone comes last, without a count: not everybody may have heard the same last one.
function GroupRace.Standings(c, m)
  local list = {}
  for i, k in ipairs(m.known) do
    list[i] = { seat = i, name = m.names[i], home = k.home, down = k.down, how = k.how, time = k.time, gone = gone(c, m, i) }
  end
  local function rank(x) return x.how == "s" and 0 or x.gone and 3 or x.how == "g" and 2 or 1 end
  local function ahead(a, b) -- true, false, nil for alike
    local ra, rb = rank(a), rank(b)
    if ra ~= rb then return ra < rb end
    if ra == 3 then return nil end
    if ra == 0 then if a.time == b.time then return nil end return a.time < b.time end
    if better(a, b) then return true elseif better(b, a) then return false end
  end
  table.sort(list, function(a, b)
    local first = ahead(a, b)
    if first == nil then return a.seat < b.seat end
    return first
  end)
  for i, x in ipairs(list) do x.place = i > 1 and ahead(list[i - 1], x) == nil and list[i - 1].place or i end
  return list
end

GroupRace.RULES = GroupRace.Rules(Setup.Usual("group"))
