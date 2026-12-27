-- DustBuster: the Disenchants. Each one with the item, its Bucket, its
-- vendor price, the Materials it gave priced as they were, and its Gain;
-- the totals for the Session, today and in total. Kept per account, the
-- newest Log.CAP.
local _, ns = ...

local Log = {}
ns.Log = Log

Log.CAP = 5000

-- A Disenchant from what was seen: args = { at (time), day ("YYYY-MM-DD",
-- local), character, item = { id, link, level, quality, class, vendor },
-- materials = { { id, count, price (copper, nil = none) }, ... } }.
-- Gain = the Materials' auction house value minus the cut, minus the item's
-- vendor price; a Material without a price counts as nothing (unpriced).
function Log.Disenchant(args)
  local item = args.item
  local sum, unpriced = 0, nil
  local materials = {}
  for i, m in ipairs(args.materials) do
    materials[i] = { id = m.id, count = m.count, price = m.price }
    if type(m.price) == "number" then sum = sum + m.count * m.price else unpriced = true end
  end
  local bucket = ns.Table.Bucket(item)
  local vendor = item.vendor or 0
  return {
    at = args.at, day = args.day, character = args.character,
    itemID = item.id, link = item.link, level = item.level, bucket = bucket and bucket.key or nil,
    vendor = vendor, materials = materials, unpriced = unpriced,
    gain = math.floor(sum * (1 - ns.Verdict.CUT)) - vendor,
  }
end

-- Adds Disenchant d to the end of `list`, dropping the oldest beyond `cap`
-- (default Log.CAP).
function Log.Add(list, d, cap)
  list[#list + 1] = d
  local over = #list - (cap or Log.CAP)
  if over > 0 then
    for _ = 1, over do table.remove(list, 1) end
  end
end

local function sum(t, d)
  t.gain = t.gain + (type(d.gain) == "number" and d.gain or 0)
  t.count = t.count + 1
end

-- The totals { session, today, total } (each { gain, count }) of `list` for
-- q = { character, since (the time its Session started), today (the day) }.
function Log.Totals(list, q)
  local out = { session = { gain = 0, count = 0 }, today = { gain = 0, count = 0 }, total = { gain = 0, count = 0 } }
  for _, d in ipairs(type(list) == "table" and list or {}) do
    if type(d) == "table" then
      sum(out.total, d)
      if q.today ~= nil and d.day == q.today then sum(out.today, d) end
      if d.character == q.character and type(d.at) == "number" and d.at >= q.since then sum(out.session, d) end
    end
  end
  return out
end

-- Starts character's Session at `now` on its login (isInitialLogin); a
-- reload keeps the one it has, a character without one starts it now.
function Log.StartSession(sessions, character, now, isInitialLogin)
  if isInitialLogin == true or sessions[character] == nil then sessions[character] = now end
end

-- The days as serial numbers (a day later is 1 more), so that days back need
-- no clock and no time zone.
local function serial(day)
  local y, m, d = tostring(day):match("^(%d+)-(%d+)-(%d+)$")
  if not y then return nil end
  y, m, d = tonumber(y), tonumber(m), tonumber(d)
  if m <= 2 then y, m = y - 1, m + 12 end
  return 365 * y + math.floor(y / 4) - math.floor(y / 100) + math.floor(y / 400) + math.floor((153 * (m - 3) + 2) / 5) + d
end

local function dayOf(n)
  local y = math.floor((n + 1) / 365.2425) + 1
  local function march(year) return serial(year .. "-03-01") end
  while march(y) > n do y = y - 1 end
  local rest = n - march(y)
  local m = math.floor((5 * rest + 2) / 153)
  local d = rest - math.floor((153 * m + 2) / 5) + 1
  m = m + 3
  if m > 12 then y, m = y + 1, m - 12 end
  return string.format("%04d-%02d-%02d", y, m, d)
end

-- The last `n` days up to `today` ("YYYY-MM-DD"), oldest first; empty when
-- today is not known.
function Log.Days(today, n)
  local out, last = {}, serial(today)
  if not last then return out end
  for i = n - 1, 0, -1 do out[#out + 1] = dayOf(last - i) end
  return out
end

-- The Disenchants of `list` in a stretch of time, newest first: q = { day }
-- (only that day) or { period, today, character, since } with period
-- "session" (character's since `since`), "today", "week" (the last 7 days)
-- or "total".
function Log.Select(list, q)
  local first = q.period == "week" and Log.Days(q.today, 7)[1] or nil
  local out = {}
  list = type(list) == "table" and list or {}
  for i = #list, 1, -1 do
    local d = list[i]
    local take
    if type(d) ~= "table" then take = false
    elseif q.day then take = d.day == q.day
    elseif q.period == "session" then take = d.character == q.character and type(d.at) == "number" and d.at >= q.since
    elseif q.period == "today" then take = q.today ~= nil and d.day == q.today
    elseif q.period == "week" then take = first ~= nil and type(d.day) == "string" and d.day >= first
    else take = true end
    if take then out[#out + 1] = d end
  end
  return out
end

-- The Gain and the number of the Disenchants in `list`: { gain, count }.
function Log.Sum(list)
  local out = { gain = 0, count = 0 }
  for _, d in ipairs(list) do sum(out, d) end
  return out
end

-- The Gain of each of `days`: { { day, gain, count }, ... } in their order.
function Log.PerDay(list, days)
  local out, by = {}, {}
  for i, day in ipairs(days) do
    out[i] = { day = day, gain = 0, count = 0 }
    by[day] = out[i]
  end
  for _, d in ipairs(type(list) == "table" and list or {}) do
    local t = type(d) == "table" and d.day and by[d.day]
    if t then sum(t, d) end
  end
  return out
end

-- The Materials the Disenchants in `list` gave: { { id, count, worth }, ... }
-- with what they are worth now (price(id): copper or nil; minus the cut; nil
-- without a price), the most worth first.
function Log.Materials(list, price)
  local out, by = {}, {}
  for _, d in ipairs(list) do
    for _, m in ipairs(type(d.materials) == "table" and d.materials or {}) do
      if type(m.id) == "number" and type(m.count) == "number" then
        local t = by[m.id]
        if not t then
          t = { id = m.id, count = 0 }
          by[m.id], out[#out + 1] = t, t
        end
        t.count = t.count + m.count
      end
    end
  end
  for _, t in ipairs(out) do
    local p = price(t.id)
    t.worth = p and math.floor(t.count * p * (1 - ns.Verdict.CUT)) or nil
  end
  table.sort(out, function(a, b)
    if (a.worth or -1) ~= (b.worth or -1) then return (a.worth or -1) > (b.worth or -1) end
    return a.id < b.id
  end)
  return out
end
