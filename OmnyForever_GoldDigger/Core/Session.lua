-- GoldDigger: one Session (pure). A plain table, kept in GoldDiggerDB as it
-- is: its state ("running", "paused", "stopped"), its character and zone,
-- the money looted (copper) and the items looted, the running time per Place,
-- the Away time and the Sources of its loot. Its running time, Haul and
-- Rate are computed from it. Every time is seconds since 1970 (the wall clock), so that a
-- Session survives a reload and a logout.
local _, ns = ...

local ItemValue = ns.ItemValue

local Session = {}
ns.Session = Session

-- A copy of a Place ({ mapID, zone, subzone }), nil for anything else.
local function copyPlace(p)
  if type(p) ~= "table" then return nil end
  return { mapID = type(p.mapID) == "number" and p.mapID or nil, zone = type(p.zone) == "string" and p.zone or nil,
    subzone = type(p.subzone) == "string" and p.subzone or nil }
end

-- Places are the same by zone and subzone; the map ID only tells two apart
-- when both have one (in an instance the client often gives none).
local function samePlace(a, b)
  if a == nil or b == nil or a.zone ~= b.zone or a.subzone ~= b.subzone then return false end
  return a.mapID == nil or b.mapID == nil or a.mapID == b.mapID
end

-- A running Session started at `now` by info.character in info.zone, at
-- info.place ({ mapID, zone, subzone }; nil: not known yet, Session.Move
-- gives it); info.auto: started by itself (Auto-start), at the first
-- loot or on entering a dungeon.
function Session.Start(now, info)
  local place = copyPlace(info and info.place)
  return {
    state = "running", character = info and info.character, zone = info and info.zone,
    auto = info and info.auto == true or nil,
    startedAt = now,
    banked = 0, -- running time before the current stretch
    resumedAt = now, -- start of the current stretch (while running)
    idleFrom = now, -- the last start or resume by hand (Session.IdleSince; coming back from Away is none)
    money = 0,
    -- The looted items, one entry per item ID and price source, in the order
    -- first looted: { id, link, count, value (copper), source ("vendor", "auction" or "ignored") }.
    -- An entry without value and source waits for the item's prices.
    items = {},
    -- The lines of the last Loot Burst, in the order first looted
    -- (Session.Recent), and when its last Haul event came (recentAt).
    recent = {},
    -- The running time per Place, in the order first seen: { mapID, zone,
    -- subzone, seconds }. The current stretch is added to it at every move,
    -- pause, Away and stop (Session.Places gives it up to now).
    places = {},
    place = place, -- where the character is now
    placeAt = place and now or nil, -- since when the running time there is not in `places` yet
    awayAt = nil, -- the character went Away (while running): the clock stands
    away = 0, -- seconds left out of the running time while Away
    -- The Sources of the loot: one entry per Source and Place, in the order
    -- first looted (Session.Credit).
    sources = {},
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

-- The entry of Place `p` in s.places, made when missing.
local function placeEntry(s, p)
  if type(s.places) ~= "table" then s.places = {} end
  for _, e in ipairs(s.places) do
    if samePlace(e, p) then
      if e.mapID == nil then e.mapID = p.mapID end
      return e
    end
  end
  local e = { mapID = p.mapID, zone = p.zone, subzone = p.subzone, seconds = 0 }
  s.places[#s.places + 1] = e
  return e
end

-- Adds the running time at the current Place up to `now` to s.places.
local function settle(s, now)
  if s.state ~= "running" or not s.place or type(s.placeAt) ~= "number" or type(now) ~= "number" then return end
  local t = clockAt(s, now)
  if t > s.placeAt then
    local e = placeEntry(s, s.place)
    e.seconds = e.seconds + (t - s.placeAt)
    s.placeAt = t
  end
end

-- Adds the Away time up to `now` to s.away and ends it.
local function comeBack(s, now)
  if type(s.awayAt) ~= "number" then s.awayAt = nil; return end
  local t = now
  if type(s.leftAt) == "number" and s.leftAt < t then t = s.leftAt end
  s.away = (type(s.away) == "number" and s.away or 0) + math.max(0, t - s.awayAt)
  s.awayAt = nil
end

-- Ends the current stretch at `now` and moves to `state`.
local function halt(s, now, state)
  settle(s, now)
  s.banked = Session.RunningTime(s, now)
  comeBack(s, now)
  s.state, s.resumedAt, s.leftAt, s.placeAt = state, nil, nil, nil
end

-- Each of these returns whether it changed the Session.

function Session.Pause(s, now)
  if s.state ~= "running" then return false end
  halt(s, now, "paused")
  s.pausedAt = type(now) == "number" and now or nil -- for how long the clock has stood
  return true
end

function Session.Resume(s, now)
  if s.state ~= "paused" then return false end
  s.state, s.resumedAt, s.idleFrom, s.pausedAt = "running", now, now, nil
  if s.place then s.placeAt = now end
  return true
end

-- The character is at Place `place` ({ mapID, zone, subzone }) from `now`
-- on: the running time until now goes to the Place before. Any state but
-- stopped; whether the Place changed.
function Session.Move(s, place, now)
  local p = copyPlace(place)
  if s.state == "stopped" or not p or (p.mapID == nil and p.zone == nil) then return false end
  if samePlace(s.place, p) then
    if s.place.mapID == nil then s.place.mapID = p.mapID end
    return false
  end
  settle(s, now)
  s.place = p
  if s.state == "running" then s.placeAt = now end
  return true
end

-- The character went Away (flagged AFK) at `now`: the clock stands until
-- Session.Back. Only while running.
-- At most this much idle time before the AFK flag is taken back (seconds).
-- The client flags the character AFK after about 5 minutes without input;
-- activity the Module does not see (chat, trade, the auction house, the
-- bags) must not be taken back beyond that.
Session.TAKE_BACK_MAX = 5 * 60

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
    if type(s.placeAt) == "number" and at < s.placeAt then at = s.placeAt end
    if at > now then at = now end
  end
  settle(s, at)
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
  if s.place then s.placeAt = now end
  return true
end

-- Since when the clock has stood (paused or Away; nil while it runs or
-- when a pause stored before 0.14.0 does not say).
function Session.StoodSince(s)
  if s.state == "paused" then return s.pausedAt end
  if s.state == "running" and type(s.awayAt) == "number" then return s.awayAt end
end

-- The Away time until `now` (seconds).
function Session.AwayTime(s, now)
  local away = type(s.away) == "number" and s.away or 0
  if s.state == "running" and type(s.awayAt) == "number" then
    local t = now
    if type(s.leftAt) == "number" and s.leftAt < t then t = s.leftAt end
    away = away + math.max(0, t - s.awayAt)
  end
  return away
end

-- Since when the Session has had no Haul event while running: its last
-- Haul event (recentAt) or, when it ran again after that, its last start or
-- resume by hand (idleFrom; coming back from Away does not count: Away is
-- idle too), or as long as a dungeon visit held it (heldAt, Session.Hold).
-- A Session stored before idleFrom: its last resume.
function Session.IdleSince(s)
  local from = type(s.idleFrom) == "number" and s.idleFrom or s.resumedAt
  local since = type(from) == "number" and from or s.startedAt or 0
  if type(s.recentAt) == "number" and s.recentAt > since then since = s.recentAt end
  if type(s.heldAt) == "number" and s.heldAt > since then since = s.heldAt end
  return since
end

-- Auto-stop: when a running Session that Auto-start began has had no Haul
-- event for `idle` seconds at `now`, the time to stop it at (its last loot
-- or the end of the dungeon visit that held it, so the idle tail does not
-- count); nil otherwise.
function Session.AutoStopAt(s, now, idle)
  if not s.auto or s.state ~= "running" or type(idle) ~= "number" or idle <= 0 or type(now) ~= "number" then
    return nil
  end
  local since = Session.IdleSince(s)
  if now - since >= idle then return since end
  return nil
end

-- The running time per Place until `now`: copies { mapID, zone, subzone,
-- seconds } in the order first seen, the current stretch included.
function Session.Places(s, now)
  local rows = {}
  for i, e in ipairs(type(s.places) == "table" and s.places or {}) do
    rows[i] = { mapID = e.mapID, zone = e.zone, subzone = e.subzone, seconds = e.seconds }
  end
  if s.state == "running" and s.place and type(s.placeAt) == "number" then
    local extra = clockAt(s, now) - s.placeAt
    if extra > 0 then
      for _, r in ipairs(rows) do
        if samePlace(r, s.place) then
          r.seconds, extra = r.seconds + extra, 0
          if r.mapID == nil then r.mapID = s.place.mapID end
          break
        end
      end
      if extra > 0 then
        rows[#rows + 1] = { mapID = s.place.mapID, zone = s.place.zone, subzone = s.place.subzone, seconds = extra }
      end
    end
  end
  return rows
end

-- The entry of Source `from` ({ kind, id, name }) at Place `p` and `group`
-- in s.sources, made when missing.
local function sourceEntry(s, from, group, p)
  if type(s.sources) ~= "table" then s.sources = {} end
  p = p or {}
  for _, e in ipairs(s.sources) do
    if e.kind == from.kind and e.id == from.id and e.group == group and samePlace(e, p) then
      if from.name and not e.name then e.name = from.name end
      if e.mapID == nil then e.mapID = p.mapID end
      return e
    end
  end
  local e = { kind = from.kind, id = from.id, name = from.name, mapID = p.mapID, zone = p.zone, subzone = p.subzone,
    group = group, looted = 0, money = 0, items = {},
    drops = from.kind == "mob" and {} or nil } -- [item ID] = on how many corpses it was (since 0.19.0; Core/Drops.lua)
  s.sources[#s.sources + 1] = e
  return e
end

-- Credits loot to its Source `from` ({ kind, id, name }, Core/Source.lua) at
-- Place `place` (nil: the current Place; the loot window's, when its loot
-- came later), in a group or solo (`group`): what = { looted (1: one more
-- corpse, node or container of it opened), money (copper), item (item ID),
-- count and drops (1: not yet counted on this corpse) }. Only while running, as the Haul; whether it counted.
function Session.Credit(s, from, group, what, place)
  if s.state ~= "running" or type(from) ~= "table" or type(from.kind) ~= "string" or type(what) ~= "table" then
    return false
  end
  local e = sourceEntry(s, from, group == true, copyPlace(place) or s.place)
  if type(what.looted) == "number" and what.looted > 0 then e.looted = e.looted + what.looted end
  if type(what.money) == "number" and what.money > 0 then e.money = e.money + what.money end
  if type(what.item) == "number" and type(what.count) == "number" and what.count > 0 then
    e.items[what.item] = (e.items[what.item] or 0) + what.count
    if e.drops and type(what.drops) == "number" then e.drops[what.item] = (e.drops[what.item] or 0) + what.drops end
  end
  return true
end

-- A saved Session does not keep its Loot Burst: only the window of a
-- current one shows it.
function Session.Stop(s, now)
  if s.state == "stopped" then return false end
  halt(s, now, "stopped")
  s.stoppedAt, s.recent, s.recentAt, s.mark, s.pausedAt, s.heldAt = now, nil, nil, nil, nil, nil
  return true
end

-- An Auto-start Session with less running time than this (seconds) up to
-- its last loot is dropped when it stops by itself, not saved: one pouch
-- opened in town, one corpse looted on the way.
Session.AUTO_MIN_TIME = 60

-- Whether anything was looted: an Auto-start Session without loot (a
-- dungeon only looked into) is dropped, too.
function Session.HasLoot(s)
  return s.money > 0 or #s.items > 0
end

-- Stops an Auto-start Session at its last loot, or at the last Session.Hold
-- when that came later (Auto-stop, a logout): its
-- running time, Away time and time per Place as they stood then (`mark`);
-- without a mark (no loot yet, or stored before it) at Session.IdleSince.
function Session.StopAtLastHaul(s)
  if s.state == "stopped" then return false end
  local m = s.mark
  if type(m) ~= "table" or type(m.at) ~= "number" then return Session.Stop(s, Session.IdleSince(s)) end
  Session.Stop(s, m.at)
  s.banked = type(m.banked) == "number" and m.banked or s.banked
  s.away = type(m.away) == "number" and m.away or s.away
  if type(m.places) == "table" then s.places = m.places end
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

-- An Auto-start Session notes at every Haul event and every Hold where its clocks stood
-- (`mark`: { at, banked, away, places }), so that stopping it at its last
-- loot (Session.StopAtLastHaul) also takes the idle tail out of the time
-- already settled since (moves, Away and back).
local function mark(s, now)
  if not s.auto or type(now) ~= "number" then return end
  s.mark = { at = now, banked = Session.RunningTime(s, now), away = Session.AwayTime(s, now),
    places = Session.Places(s, now) }
end

-- A dungeon visit holds the running Auto-start Session at `now`: it is not
-- idle, loot or not, and stopped by itself later it ends here at the
-- earliest. Whether it was held.
function Session.Hold(s, now)
  if not s.auto or s.state ~= "running" or type(now) ~= "number" then return false end
  s.heldAt = now
  mark(s, now)
  return true
end

-- Looted money (copper) counts while the Session runs; `now` (seconds since
-- 1970) places it in a Loot Burst.
function Session.AddMoney(s, copper, now)
  if s.state ~= "running" or type(copper) ~= "number" or copper <= 0 then return false end
  s.money = s.money + copper
  remember(s, { money = copper }, now)
  mark(s, now)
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
  mark(s, now)
  return true
end

-- `count` of item `id`, counted by Session.AddItem, stayed in a boss's corpse
-- for the mail (InstaYoink's Boss mail); negative: taken by hand after all.
function Session.LeaveForMail(s, id, count)
  if s.state ~= "running" or type(id) ~= "number" or type(count) ~= "number" then return end
  if type(s.mailed) ~= "table" then s.mailed = {} end
  local n = (s.mailed[id] or 0) + count
  s.mailed[id] = n > 0 and n or nil
end

-- The part of the Haul that was left for the mail, in copper; nil when
-- nothing was. An item held for more than what was left counts by its share.
function Session.MailValue(s)
  if type(s.mailed) ~= "table" or next(s.mailed) == nil then return nil end
  local total = 0
  for id, n in pairs(s.mailed) do
    local count, value = 0, 0
    for _, e in ipairs(s.items) do
      if e.id == id and not Session.USED[e.source] then count, value = count + e.count, value + (e.value or 0) end
    end
    if count > 0 then total = total + value * math.min(n, count) / count end
  end
  return math.floor(total + 0.5)
end

-- The marks of an item Used up (Session.Consume), in place of a price source.
Session.USED = { disenchanted = true, opened = true }

-- An item the Session holds was Used up at the player's hand: `how`
-- "disenchanted" or "opened" (a clam, a lockbox; the default). What came out
-- of it is looted and counted, so one of it stays among the items marked
-- `how` (in place of its price source), worth 0 in the Haul, with its Item
-- Value as `was` (nil while it had none); taken from the entry looted last.
-- It also leaves the Source it was credited to (the one credited last),
-- which keeps it as `used`: it dropped there all the same (Core/Drops.lua).
-- Only while running, as the loot that replaces it. Returns how many (0 or 1).
function Session.Consume(s, id, how)
  how = Session.USED[how] and how or "opened"
  if s.state ~= "running" or type(id) ~= "number" then return 0 end
  local from
  for i = #s.items, 1, -1 do
    local e = s.items[i]
    if e.id == id and not Session.USED[e.source] and e.count > 0 then from = i; break end
  end
  if not from then return 0 end
  local e = s.items[from]
  local was = e.value and math.floor(e.value / e.count + 0.5) or nil
  if e.value then e.value = e.value - was end
  e.count = e.count - 1
  if e.count == 0 then table.remove(s.items, from) end
  local used = entry(s.items, id, how)
  if used then
    used.count = used.count + 1
    if was then used.was = (used.was or 0) + was end
  else
    s.items[#s.items + 1] = { id = id, link = e.link, count = 1, value = 0, source = how, was = was }
  end
  for i = #(type(s.sources) == "table" and s.sources or {}), 1, -1 do
    local held = s.sources[i].items and s.sources[i].items[id]
    if held then
      local e = s.sources[i]
      e.items[id] = held > 1 and held - 1 or nil
      if type(e.used) ~= "table" then e.used = {} end
      e.used[id] = (e.used[id] or 0) + 1
      break
    end
  end
  return 1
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
-- they had) }. `only` (optional): this item ID alone (Session.Except).
function Session.Reprice(s, pricesOf, now, only)
  local before, kept, items = Session.Haul(s), 0, {}
  for _, e in ipairs(s.items) do
    local asked = only == nil or e.id == only
    local prices = asked and pricesOf(e.id) or nil
    if Session.USED[e.source] then
      if prices then e.was = (ItemValue.Of(prices, e.count)) end -- stays worth 0
    elseif prices then e.value, e.source = ItemValue.Of(prices, e.count) elseif asked then kept = kept + 1 end
    local same = e.source and entry(items, e.id, e.source)
    if same then
      same.count, same.value = same.count + e.count, same.value + e.value
      if e.was then same.was = (same.was or 0) + e.was end
    else
      items[#items + 1] = e
    end
  end
  s.items, s.repricedAt = items, now or s.repricedAt
  return { before = before, after = Session.Haul(s), kept = kept }
end

-- The Item Exception of item `id` changed: what the Session holds of it is
-- valued again at `prices`, in the Loot Burst too; nothing else changes.
-- Whether the client knew the item (`prices` nil: it keeps what it had).
function Session.Except(s, id, prices)
  if not prices then return false end
  Session.Reprice(s, function() return prices end, nil, id)
  for _, line in ipairs(type(s.recent) == "table" and s.recent or {}) do
    if line.id == id then line.value = ItemValue.Of(prices, line.count) end
  end
  return true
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
-- the entries ({ id, link, count, value, source, was }). Rows of equal value keep
-- the order first looted; an item waiting for its prices (no value) comes
-- after them, an ignored one (Item Exception) last. `by` "rarity": the
-- highest quality first, within one quality as above; an item whose link
-- names no quality comes after the poor ones, an ignored one still last.
function Session.ItemRows(s, by)
  local rows, order = {}, {}
  for i, e in ipairs(s.items) do
    local row = { id = e.id, link = e.link, count = e.count, value = e.value, source = e.source, was = e.was }
    rows[i], order[row] = row, i
  end
  local function rarity(row)
    return row.source == "ignored" and -2 or ns.Format.LinkQuality(row.link) or -1
  end
  table.sort(rows, function(a, b)
    if by == "rarity" then
      local qa, qb = rarity(a), rarity(b)
      if qa ~= qb then return qa > qb end
    end
    local va = a.source == "ignored" and -2 or a.value or -1
    local vb = b.source == "ignored" and -2 or b.value or -1
    if va ~= vb then return va > vb end
    return order[a] < order[b]
  end)
  return rows
end
