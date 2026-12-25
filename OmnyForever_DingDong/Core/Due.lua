-- DingDong: when a Reminder is Due and what it does right now. Pure.
-- Times are epoch seconds. The arguments:
--   r     a Reminder (Core/Book.lua)
--   s     its Progress: { since, doneAt, untilAt, away, awayAt, doneVisit }
--   w     the world: { instance, group, character, combat, At(place) -> bool }
--   opt   { reset = seconds after UTC midnight at which a day starts,
--           tz = local time minus UTC, later = seconds, holdCombat = bool,
--           cooldowns = DingDongDB.cooldowns, character = who is playing }
local _, ns = ...

local Due = {}
ns.Due = Due

local DAY = 86400

-- The Conditions in display order. An empty list of values never holds.
Due.BLOCKS = { "Place", "Instance", "Group", "Character", "Time" }

-- The number of the day (from start to start) that holds t, and its start.
function Due.DayOf(t, opt) return math.floor((t - opt.reset) / DAY) end
function Due.StartOf(day, opt) return day * DAY + opt.reset end

-- 1 = Monday ... 7 = Sunday: the local date on which the day starts.
function Due.Weekday(day, opt)
  return (math.floor((Due.StartOf(day, opt) + opt.tz) / DAY) + 3) % 7 + 1 -- 1970-01-01 was a Thursday
end

local function has(list, v)
  for _, x in ipairs(list or {}) do if x == v then return true end end
  return false
end

local FIELD = { Instance = "instance", Group = "group", Character = "character" }

local function holds(block, c, w, now, opt)
  local ok = false
  if block == "Time" then
    local hour = (now + opt.tz) % DAY / 3600
    if c.from == c.to then ok = true -- round the clock
    elseif c.from < c.to then ok = hour >= c.from and hour < c.to
    else ok = hour >= c.from or hour < c.to end -- over midnight
  else
    if #(c.values or {}) == 0 then return false end
    if block == "Place" then
      for _, place in ipairs(c.values) do if w.At(place) then ok = true end end
    else
      ok = has(c.values, w[FIELD[block]])
    end
  end
  if c.negated then return not ok end
  return ok
end

-- The first Condition that does not hold, nil when all do.
function Due.Failing(r, w, now, opt)
  for _, block in ipairs(Due.BLOCKS) do
    local c = r.conditions[block]
    if c and not holds(block, c, w, now, opt) then return block end
  end
end

-- For a Reminder on a profession cooldown: what is ready and what is still
-- running (Core/Cooldowns.lua). Only using it is Done: a doneAt does not count.
function Due.Cooldowns(r, now, opt)
  return ns.Cooldowns.Split(ns.Cooldowns.Of(opt.cooldowns, r, opt.character), now)
end

-- Whether it goes by a profession cooldown instead of hours after Done.
function Due.OnTimer(r) return r.every == "after" and r.timer ~= nil end

-- Whether it is Due by its Rhythm alone.
function Due.IsDue(r, s, now, opt)
  local today, done = Due.DayOf(now, opt), s.doneAt
  if r.every == "once" then return done == nil end
  if r.every == "visit" then return not s.doneVisit end
  if Due.OnTimer(r) then return #(Due.Cooldowns(r, now, opt)) > 0 end
  if r.every == "after" then return done == nil or now - done >= r.hours * 3600 end
  if r.every == "day" then return done == nil or Due.DayOf(done, opt) < today end
  -- Weekdays: on the day itself, or (keep) from the last chosen day until done.
  -- A day that was over before the Reminder was set up does not count.
  for back = 0, r.keep and 6 or 0 do
    local day = today - back
    if has(r.days, Due.Weekday(day, opt)) then
      return Due.StartOf(day + 1, opt) > s.since and (done == nil or done < Due.StartOf(day, opt))
    end
  end
  return false
end

-- When a done Reminder is Due again: every day, cooldown and chosen weekdays;
-- nil when no time can be told (every visit, once, no weekday).
function Due.Next(r, s, now, opt)
  if Due.OnTimer(r) then
    local _, running = Due.Cooldowns(r, now, opt)
    return running[1] and running[1].readyAt
  end
  if r.every == "after" then return s.doneAt and s.doneAt + r.hours * 3600 end
  local today = Due.DayOf(now, opt)
  if r.every == "day" then return Due.StartOf(today + 1, opt) end
  if r.every == "days" then
    for ahead = 1, 7 do
      if has(r.days, Due.Weekday(today + ahead, opt)) then return Due.StartOf(today + ahead, opt) end
    end
  end
end

-- Whether a cooldown got ready after the Reminder was put away: news.
local function news(r, s, now, opt)
  if not (s.awayAt and Due.OnTimer(r)) then return false end
  local ready = Due.Cooldowns(r, now, opt)
  return ready[#ready].readyAt > s.awayAt
end

-- What it does now: "off", "done" (not Due), "wait" (and the Condition that
-- does not hold), "later", "list" (put away), "combat" (held) or "announce".
function Due.Read(r, s, w, now, opt)
  if not r.on then return "off" end
  if not Due.IsDue(r, s, now, opt) then return "done" end
  local failing = Due.Failing(r, w, now, opt)
  if failing then return "wait", failing end
  if s.untilAt and now < s.untilAt then return "later" end
  if s.away and not news(r, s, now, opt) then return "list" end
  if w.combat and opt.holdCombat then return "combat" end
  return "announce"
end

-- Leaving the Conditions forgets that it was put away: the next visit
-- announces again (and an "every visit" Reminder is Due again).
function Due.Settle(r, s, w, now, opt)
  if Due.Failing(r, w, now, opt) then s.away, s.doneVisit = nil, nil end
end

-- A login (not a reload) is a new visit.
function Due.Login(s) s.away, s.doneVisit = nil, nil end

-- The answers.
function Due.Done(s, now) s.doneAt, s.doneVisit, s.untilAt, s.away = now, true, nil, nil end
function Due.Later(s, now, opt) s.untilAt, s.away = now + opt.later, nil end
function Due.Away(s, now) s.away, s.awayAt = true, now end
function Due.Undo(s) s.doneAt, s.doneVisit, s.untilAt, s.away = nil, nil, nil, nil end
