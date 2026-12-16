-- GoldDigger: one Session (pure). A plain table, kept in GoldDiggerDB as it
-- is: its state ("running", "paused", "stopped"), its character and zone,
-- the money looted (copper), the items looted and the Away time. Its running time, Haul and
-- Rate are computed from it. Every time is seconds since 1970 (the wall clock), so that a
-- Session survives a reload and a logout.
local _, ns = ...

local ItemValue = ns.ItemValue

local Session = {}
ns.Session = Session

-- A running Session started at `now` by info.character in info.zone;
-- info.auto: started by itself (Auto-start) at the first loot.
function Session.Start(now, info)
  return {
    state = "running", character = info and info.character, zone = info and info.zone,
    auto = info and info.auto == true or nil,
    startedAt = now,
    banked = 0, -- running time before the current stretch
    resumedAt = now, -- start of the current stretch (while running)
    awayAt = nil, -- the character went Away (while running): the clock stands
    away = 0, -- seconds left out of the running time while Away
    money = 0,
    -- The looted items, one entry per item ID and price source, in the order
    -- first looted: { id, link, count, value (copper), source ("vendor" or "auction") }.
    -- An entry without value and source waits for the item's prices.
    items = {},
    -- The lines of the last Loot Burst, in the order first looted
    -- (Session.Recent), and when its last Haul event came (recentAt).
    recent = {},
  }
end

-- Where the running clock stands at `now`: at the leaving (Session.Leave)
-- or at going Away (Session.Away), whichever came first, else `now`.
local function clockAt(s, now)
  local t = now
  if type(s.leftAt) == "number" and s.leftAt < t then t = s.leftAt end
  if type(s.awayAt) == "number" and s.awayAt < t then t = s.awayAt end
  return t
end

-- Seconds the Session ran until `now`, paused time and Away time left out.
-- While the character is out of the world (Session.Leave) the clock stands
-- at the leaving, while Away at going Away.
function Session.RunningTime(s, now)
  if s.state ~= "running" then return s.banked end
  return s.banked + math.max(0, clockAt(s, now) - s.resumedAt)
end

-- The Away time of the current Away until `now` (at most until the leaving).
local function awayStretch(s, now)
  if type(s.awayAt) ~= "number" then return 0 end
  local t = now
  if type(s.leftAt) == "number" and s.leftAt < t then t = s.leftAt end
  return math.max(0, t - s.awayAt)
end

-- Adds the current Away until `now` to s.away and ends it.
local function comeBack(s, now)
  s.away = (type(s.away) == "number" and s.away or 0) + awayStretch(s, now)
  s.awayAt = nil
end

-- Ends the current stretch at `now` and moves to `state`.
local function halt(s, now, state)
  s.banked = Session.RunningTime(s, now)
  comeBack(s, now)
  s.state, s.resumedAt, s.leftAt = state, nil, nil
end

-- Each of these returns whether it changed the Session.

function Session.Pause(s, now)
  if s.state ~= "running" then return false end
  halt(s, now, "paused")
  return true
end

function Session.Resume(s, now)
  if s.state ~= "paused" then return false end
  s.state, s.resumedAt = "running", now
  return true
end

-- The character went Away (flagged AFK) at `now`: the clock stands until
-- Session.Back. Only while running.
-- At most this much idle time before the AFK flag is taken back (seconds).
Session.TAKE_BACK_MAX = 30 * 60

-- `since` (optional): the player's last activity before the flag; the idle
-- time from then on is taken back (Away from `since`, not before the
-- Session last ran, at most TAKE_BACK_MAX). Second result: the seconds
-- taken back.
function Session.Away(s, now, since)
  if s.state ~= "running" or s.awayAt then return false, 0 end
  local at = now
  if type(since) == "number" and type(now) == "number" and since < now then
    at = math.max(since, now - Session.TAKE_BACK_MAX)
    if type(s.resumedAt) == "number" and at < s.resumedAt then at = s.resumedAt end
    if at > now then at = now end
  end
  s.awayAt = at
  return true, (type(now) == "number" and now - at or 0)
end

-- The character is back from Away at `now`: the Away time goes to s.away
-- and the clock runs again.
function Session.Back(s, now)
  if s.state ~= "running" or not s.awayAt then return false end
  s.banked = Session.RunningTime(s, now)
  comeBack(s, now)
  s.resumedAt = now
  return true
end

-- The Away time until `now` (seconds).
function Session.AwayTime(s, now)
  local away = type(s.away) == "number" and s.away or 0
  if s.state == "running" then away = away + awayStretch(s, now) end
  return away
end

-- Since when the Session has had no Haul event while running: its last
-- Haul event (recentAt) or, when it ran again after that, its last resume.
function Session.IdleSince(s)
  local since = type(s.resumedAt) == "number" and s.resumedAt or s.startedAt or 0
  if type(s.recentAt) == "number" and s.recentAt > since then since = s.recentAt end
  return since
end

-- Auto-stop: when a running Session that Auto-start began has had no Haul
-- event for `idle` seconds at `now`, the time to stop it at (its last loot,
-- so the idle tail does not count); nil otherwise.
function Session.AutoStopAt(s, now, idle)
  if not s.auto or s.state ~= "running" or type(idle) ~= "number" or idle <= 0 or type(now) ~= "number" then
    return nil
  end
  local since = Session.IdleSince(s)
  if now - since >= idle then return since end
  return nil
end

-- A saved Session does not keep its Loot Burst: only the window of a
-- current one shows it.
function Session.Stop(s, now)
  if s.state == "stopped" then return false end
  halt(s, now, "stopped")
  s.stoppedAt, s.recent, s.recentAt = now, nil, nil
  return true
end

-- How many lines of the Loot Burst the Session window shows (the rest are
-- summed up in one "+N more" line), and the most seconds between two Haul
-- events of one Loot Burst.
Session.RECENT = 3
Session.BURST_GAP = 5

-- The line of the Loot Burst `event` merges into: the money line for money,
-- the line of the same item for an item; nil when there is none.
local function lineOf(s, event)
  for _, line in ipairs(s.recent) do
    if (event.money and line.money) or (event.id and line.id == event.id) then return line end
  end
end

-- Notes a Haul event at `now`: it joins the current Loot Burst when it came
-- at most Session.BURST_GAP seconds after the last one, otherwise it starts
-- a new one. Money merges into one line, the same item into one line (its
-- count and value summed; no value while any part of it has none).
local function remember(s, event, now)
  local joins = type(now) == "number" and type(s.recentAt) == "number" and now - s.recentAt <= Session.BURST_GAP
    and now >= s.recentAt and type(s.recent) == "table"
  if not joins then s.recent = {} end
  s.recentAt = type(now) == "number" and now or nil
  local line = lineOf(s, event)
  if not line then
    s.recent[#s.recent + 1] = event
  elseif event.money then
    line.money = line.money + event.money
  else
    line.count = line.count + event.count
    line.value = line.value and event.value and line.value + event.value or nil
  end
end

-- Looted money (copper) counts while the Session runs; `now` (seconds since
-- 1970) places it in a Loot Burst.
function Session.AddMoney(s, copper, now)
  if s.state ~= "running" or type(copper) ~= "number" or copper <= 0 then return false end
  s.money = s.money + copper
  remember(s, { money = copper }, now)
  return true
end

-- The entry of item `id` valued at price source `source` (nil: the one
-- waiting for its prices), nil when there is none.
local function entry(items, id, source)
  for _, e in ipairs(items) do
    if e.id == id and e.source == source then return e end
  end
end

-- Adds `count` of an item, worth `value` at price source `source` (both nil:
-- its prices are not known yet), to its entry or as a new one.
local function hold(s, id, link, count, value, source)
  local e = entry(s.items, id, source)
  if not e then
    s.items[#s.items + 1] = { id = id, link = link, count = count, value = value, source = source }
    return
  end
  e.count = e.count + count
  if value then e.value = e.value + value end
end

-- A looted item ({ id, link, count }) counts while the Session runs, with
-- the Item Value its `prices` give (Core/ItemValue.lua), fixed here. `prices`
-- nil: the client does not know the item yet; it is held without a value
-- until Session.Value gives one. `now` places it in a Loot Burst.
function Session.AddItem(s, item, prices, now)
  if s.state ~= "running" or type(item) ~= "table" or type(item.id) ~= "number"
    or type(item.count) ~= "number" or item.count <= 0 then return false end
  local value, source
  if prices then value, source = ItemValue.Of(prices, item.count) end
  hold(s, item.id, item.link, item.count, value, source)
  remember(s, { id = item.id, link = item.link, count = item.count, value = value }, now)
  return true
end

-- The prices of item `id` are known now: what the Session holds of it
-- without a value gets its Item Value, whatever the Session's state (the
-- item was looted while it ran). Returns whether anything waited for it.
function Session.Value(s, id, prices)
  local waiting = prices and entry(s.items, id, nil)
  if not waiting then return false end
  -- Its line of the Loot Burst too, with the Item Value of the line's count.
  for _, line in ipairs(type(s.recent) == "table" and s.recent or {}) do
    if line.id == id and line.value == nil then line.value = ItemValue.Of(prices, line.count) end
  end
  local value, source = ItemValue.Of(prices, waiting.count)
  local valued = entry(s.items, id, source)
  if not valued then
    waiting.value, waiting.source = value, source -- in place: the list keeps the order first looted
    return true
  end
  valued.count, valued.value = valued.count + waiting.count, valued.value + value
  for i, e in ipairs(s.items) do
    if e == waiting then table.remove(s.items, i); break end
  end
  return true
end

-- Values the Session's items again at the prices known now: `pricesOf(id)`
-- gives an item's prices (Core/ItemValue.lua), nil while the client does
-- not know it. Each item it knows gets the Item Value of its count and the
-- price source that gives; one it does not know keeps what it had. An item
-- held at both price sources that now has one is held once, where it was
-- first looted. The money stays. `now`: noted as `repricedAt`. Returns
-- { before, after (the Haul in copper), kept (how many entries kept what
-- they had) }.
function Session.Reprice(s, pricesOf, now)
  local before, kept, items = Session.Haul(s), 0, {}
  for _, e in ipairs(s.items) do
    local prices = pricesOf(e.id)
    if prices then e.value, e.source = ItemValue.Of(prices, e.count) else kept = kept + 1 end
    local same = e.source and entry(items, e.id, e.source)
    if same then
      same.count, same.value = same.count + e.count, same.value + e.value
    else
      items[#items + 1] = e
    end
  end
  s.items, s.repricedAt = items, now
  return { before = before, after = Session.Haul(s), kept = kept }
end

-- The IDs of the items held without a value, as { [id] = true }.
function Session.Pending(s)
  local ids = {}
  for _, e in ipairs(s.items) do
    if e.source == nil then ids[e.id] = true end
  end
  return ids
end

-- The Item Value of every looted item together, in copper.
function Session.ItemsValue(s)
  local total = 0
  for _, e in ipairs(s.items) do total = total + (e.value or 0) end
  return total
end

-- How many items were looted, all of them together (a stack of 3 counts 3),
-- those still waiting for their prices too: the tab's "Items".
function Session.ItemCount(s)
  local total = 0
  for _, e in ipairs(s.items) do total = total + e.count end
  return total
end

-- The Haul in copper: the looted money plus the Item Value of every looted item.
function Session.Haul(s)
  return s.money + Session.ItemsValue(s)
end

-- The Rate: the Haul per hour of running time, in copper; 0 before any time has passed.
function Session.Rate(s, now)
  local seconds = Session.RunningTime(s, now)
  if seconds <= 0 then return 0 end
  return Session.Haul(s) * 3600 / seconds
end

-- The character leaves the world at `now` (a reload or a logout; which of
-- the two only shows when it comes back).
function Session.Leave(s, now)
  if s.state == "running" then s.leftAt = now end
end

-- The character is back. After a logout a running Session is paused as of
-- the leaving; after a reload it goes on, the reload counted. A running
-- Session that never saw the leaving (the client crashed) is paused with
-- what it had when it last resumed.
function Session.Return(s, afterLogout)
  if s.state ~= "running" then return end
  if afterLogout then
    halt(s, s.leftAt or s.resumedAt, "paused")
  else
    s.leftAt = nil
  end
end

-- What a line of the Loot Burst is worth: its money or its value; nil
-- while the item is not valued.
local function worth(line)
  return line.money or line.value
end

-- The lines of the last Loot Burst, the most valuable first: copies, the
-- burst's money as { money (copper) }, each item as { id, link, count,
-- value (its Item Value; nil while any of it is not valued) }. Lines of
-- equal worth keep the order first looted; lines without a value come last.
function Session.Recent(s)
  local rows, order = {}, {}
  for i, line in ipairs(type(s.recent) == "table" and s.recent or {}) do
    local row = {}
    for k, v in pairs(line) do row[k] = v end
    rows[i], order[row] = row, i
  end
  table.sort(rows, function(a, b)
    local wa, wb = worth(a) or -1, worth(b) or -1
    if wa ~= wb then return wa > wb end
    return order[a] < order[b]
  end)
  return rows
end

-- The Session window's ticker: the first Session.RECENT lines of
-- Session.Recent, and `more` = { lines, value (copper; the valued ones),
-- unvalued (some line has no value) } for the rest, nil when there is none.
function Session.Ticker(s)
  local rows, shown, more = Session.Recent(s), {}, nil
  for i, row in ipairs(rows) do
    if i <= Session.RECENT then
      shown[i] = row
    else
      more = more or { lines = 0, value = 0, unvalued = false }
      more.lines = more.lines + 1
      if worth(row) then more.value = more.value + worth(row) else more.unvalued = true end
    end
  end
  return shown, more
end

-- The Haul in its parts, in copper: { money, vendor (the Item Value of the
-- items valued at their vendor price), auction (of those valued at their
-- auction house price) }. An item waiting for its prices is in neither.
function Session.Split(s)
  local split = { money = s.money, vendor = 0, auction = 0 }
  for _, e in ipairs(s.items) do
    if e.source == "vendor" or e.source == "auction" then split[e.source] = split[e.source] + e.value end
  end
  return split
end

-- The looted items as rows for a list, the most valuable first: copies of
-- the entries ({ id, link, count, value, source }). Rows of equal value keep
-- the order first looted; an item waiting for its prices (no value) comes last.
function Session.ItemRows(s)
  local rows, order = {}, {}
  for i, e in ipairs(s.items) do
    local row = { id = e.id, link = e.link, count = e.count, value = e.value, source = e.source }
    rows[i], order[row] = row, i
  end
  table.sort(rows, function(a, b)
    local va, vb = a.value or -1, b.value or -1
    if va ~= vb then return va > vb end
    return order[a] < order[b]
  end)
  return rows
end
