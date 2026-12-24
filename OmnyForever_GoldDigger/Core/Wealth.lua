-- GoldDigger: what the account owned on each day (pure): the Ledger's gold,
-- the worth of the Stock (the Hoard's ledger), both together (Net Worth)
-- and what its Sessions farmed that day.
local _, ns = ...
local Session = ns.Session

local Wealth = {}
ns.Wealth = Wealth

-- The first day a ledger has anything recorded on, nil when none.
local function firstDay(ledger)
  local first
  for _, c in pairs(ledger.characters) do
    for day in pairs(c.days) do
      if not first or day < first then first = day end
    end
  end
  return first
end

-- What `ledger` holds on each day from `from` to `today`: { [day] = { total,
-- who = { [character] = copper } } }. A day a character was not played it has
-- what it had before; before its first day its first value: a
-- character seen for the first time is no gain.
local function carried(ledger, from, today)
  local days = {}
  for day = from, today do days[day] = { total = 0, who = {} } end
  for character, c in pairs(ledger.characters) do
    local last, lastDay = c.first, nil
    for day, copper in pairs(c.days) do -- what it had going into `from`
      if day < from and (not lastDay or day > lastDay) then last, lastDay = copper, day end
    end
    for day = from, today do
      last = c.days[day] or last
      days[day].who[character], days[day].total = last, days[day].total + last
    end
  end
  return days
end

-- The days as of `today`, the oldest first (none when nothing is recorded):
--   { day, gold, change (of the gold against the day before), who ({
--   [character] = gold }), stock, net (nil before the Stock was first noted:
--   nothing is known of it), stockChange, farmed, looted (the coins in it),
--   sessions (how many) }
-- `sessions`: the Sessions, `dayOf(time)`: the day a time is on (nil: not known).
function Wealth.Days(gold, stock, sessions, today, dayOf)
  local list, from = {}, firstDay(gold)
  if not from or not today or from > today then return list end
  local golds = carried(gold, from, today)
  local stockFrom = firstDay(stock)
  local stocks = stockFrom and stockFrom <= today and carried(stock, math.max(from, stockFrom), today) or {}
  local before = 0
  for _, c in pairs(gold.characters) do before = before + c.first end
  local stockBefore
  for day = from, today do
    local g, st = golds[day], stocks[day]
    local d = { day = day, gold = g.total, who = g.who, change = g.total - before, farmed = 0, looted = 0, sessions = 0 }
    if st then
      d.stock, d.net = st.total, st.total + g.total
      if stockBefore then d.stockChange = st.total - stockBefore end
      stockBefore = st.total
    end
    before = g.total
    list[#list + 1] = d
  end
  for _, s in ipairs(sessions) do
    local day = dayOf(s.startedAt or s.stoppedAt)
    local d = day and list[day - from + 1]
    if d then
      d.farmed, d.looted, d.sessions = d.farmed + Session.Haul(s), d.looted + s.money, d.sessions + 1
    end
  end
  return list
end

-- What the last day says against `back` days before it (fewer when there
-- are fewer) for `field` ("gold", "stock", "net"): the change and over how
-- many days; nil when it is not known for two days.
function Wealth.Since(days, field, back)
  local last = days[#days]
  if not last or last[field] == nil then return nil end
  for i = math.max(1, #days - back), #days - 1 do
    if days[i][field] ~= nil then return last[field] - days[i][field], #days - i end
  end
  return nil
end

-- The gold and the Stock of day `d` cut to whole `unit` copper so that they
-- add up to its Net Worth cut the same way (as they are shown).
function Wealth.Parts(d, unit)
  local gold = math.floor(d.gold / unit) * unit
  return gold, math.floor(d.net / unit) * unit - gold
end

-- The lines of a chart up to `most` (copper): the step between them (at
-- most four steps) and the top one.
local STEPS = { 1, 2, 5, 10, 25, 50, 100, 250, 500, 1000, 2500, 5000, 10000, 25000, 50000, 100000, 250000 }
function Wealth.Scale(most)
  local step = STEPS[#STEPS] * 10000
  for _, g in ipairs(STEPS) do
    if most / (g * 10000) <= 3.4 then step = g * 10000; break end
  end
  return step, math.max(1, math.ceil(most / step)) * step
end
