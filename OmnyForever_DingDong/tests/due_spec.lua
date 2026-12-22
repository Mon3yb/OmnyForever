local H = require("harness")
local ns = H.loadCore()
local Due = ns.Due

-- UTC epoch of 2026-12-<day> <hour>:<min>; 2026-12-22 (epoch day 20809) is a Tuesday.
local function at(day, hour, min) return (20809 + day - 22) * 86400 + hour * 3600 + (min or 0) * 60 end
local CITY, WILD = { mapID = 1453 }, { mapID = 1429 }
local opt = { reset = 7 * 3600, tz = 3600, later = 900, holdCombat = true } -- 07:00 UTC = 08:00 local
local function world(place, more)
  local w = { instance = "Open world", group = "Solo", character = "Omny Bonk", combat = false,
    At = function(p) return p.mapID == place.mapID end }
  for k, v in pairs(more or {}) do w[k] = v end
  return w
end
local function daily(more)
  local r = { on = true, every = "day", hours = 24, days = {}, conditions = { Place = { values = { CITY } } } }
  for k, v in pairs(more or {}) do r[k] = v end
  return r
end
local function read(r, s, w, now) return (Due.Read(r, s, w, now, opt)) end

print("Due")
H.test("a day runs from reset to reset and has the weekday it starts on", function()
  H.eq(Due.Weekday(Due.DayOf(at(22, 12), opt), opt), 2)
  H.eq(Due.Weekday(Due.DayOf(at(23, 6, 59), opt), opt), 2, "before the reset it is still Tuesday")
  H.eq(Due.Weekday(Due.DayOf(at(23, 7), opt), opt), 3)
  H.eq(Due.StartOf(Due.DayOf(at(23, 6, 59), opt), opt), at(22, 7))
end)
H.test("local midnight as the day's start, east and west of UTC", function()
  local east = { reset = 23 * 3600, tz = 3600 }
  H.eq(Due.Weekday(Due.DayOf(at(22, 22, 59), east), east), 2)
  H.eq(Due.Weekday(Due.DayOf(at(22, 23), east), east), 3)
  local west = { reset = 5 * 3600, tz = -5 * 3600 }
  H.eq(Due.Weekday(Due.DayOf(at(22, 5), west), west), 2)
end)
H.test("every day: waits for the place, shows, done until the next reset", function()
  local r, s = daily(), { since = 0 }
  local state, failing = Due.Read(r, s, world(WILD), at(22, 18), opt)
  H.eq({ state, failing }, { "wait", "Place" })
  H.eq(read(r, s, world(CITY), at(22, 18)), "announce")
  Due.Done(s, at(22, 18))
  H.eq(read(r, s, world(CITY), at(23, 6, 59)), "done")
  H.eq(read(r, s, world(CITY), at(23, 7)), "announce")
  H.eq(Due.Next(r, s, at(22, 18), opt), at(23, 7))
end)
H.test("switched off it does nothing", function()
  H.eq(read(daily({ on = false }), { since = 0 }, world(CITY), at(22, 18)), "off")
end)
H.test("Later comes back, the x stays away until the Conditions were left", function()
  local r, s = daily(), { since = 0 }
  Due.Later(s, at(22, 18), opt)
  H.eq(read(r, s, world(CITY), at(22, 18, 14)), "later")
  H.eq(read(r, s, world(CITY), at(22, 18, 15)), "announce")
  Due.Away(s)
  Due.Settle(r, s, world(CITY), at(22, 18, 16), opt)
  H.eq(read(r, s, world(CITY), at(22, 18, 16)), "list")
  Due.Settle(r, s, world(WILD), at(22, 18, 17), opt)
  H.eq(read(r, s, world(CITY), at(22, 18, 18)), "announce")
end)
H.test("a login forgets the x and ends a visit, Done and Later stay", function()
  local r, s = daily({ every = "visit", conditions = {} }), { since = 0 }
  Due.Done(s, at(22, 18))
  H.eq(read(r, s, world(CITY), at(22, 19)), "done")
  Due.Login(s)
  H.eq(read(r, s, world(CITY), at(22, 19)), "announce")
  local day, t = daily(), { since = 0 }
  Due.Later(t, at(22, 18), opt)
  Due.Login(t)
  H.eq(read(day, t, world(CITY), at(22, 18, 5)), "later")
end)
H.test("Undo makes it Due again", function()
  local r, s = daily(), { since = 0 }
  Due.Done(s, at(22, 18))
  Due.Undo(s)
  H.eq(read(r, s, world(CITY), at(22, 18)), "announce")
end)
H.test("combat holds it, unless the setting is off", function()
  local r, s, fight = daily(), { since = 0 }, world(CITY, { combat = true })
  H.eq(read(r, s, fight, at(22, 18)), "combat")
  H.eq((Due.Read(r, s, fight, at(22, 18), { reset = 0, tz = 0, holdCombat = false })), "announce")
end)
H.test("weekdays: only on the day", function()
  local r, s = daily({ every = "days", days = { 3 } }), { since = at(20, 12) }
  H.eq(Due.IsDue(r, s, at(22, 18), opt), false)
  H.eq(Due.Next(r, s, at(22, 18), opt), at(23, 7))
  H.eq(Due.IsDue(r, s, at(23, 18), opt), true)
  H.eq(Due.IsDue(r, s, at(24, 18), opt), false)
end)
H.test("weekdays that stay due: until done, then until the next one", function()
  local r, s = daily({ every = "days", days = { 3 }, keep = true }), { since = at(20, 12) }
  H.eq(Due.IsDue(r, s, at(22, 18), opt), false, "last Wednesday was before it was set up")
  H.eq(Due.IsDue(r, s, at(26, 18), opt), true)
  Due.Done(s, at(26, 18))
  H.eq(Due.IsDue(r, s, at(29, 18), opt), false)
  H.eq(Due.IsDue(r, s, at(30, 18), opt), true)
end)
H.test("no weekday chosen: never", function()
  local r, s = daily({ every = "days" }), { since = 0 }
  H.eq(Due.IsDue(r, s, at(22, 18), opt), false)
  H.eq(Due.Next(r, s, at(22, 18), opt), nil)
end)
H.test("cooldown: the hours after Done", function()
  local r, s = daily({ every = "after", hours = 48 }), { since = 0 }
  H.eq(Due.IsDue(r, s, at(22, 18), opt), true)
  Due.Done(s, at(22, 18))
  H.eq(Due.IsDue(r, s, at(24, 17, 59), opt), false)
  H.eq(Due.IsDue(r, s, at(24, 18), opt), true)
  H.eq(Due.Next(r, s, at(23, 0), opt), at(24, 18))
end)
H.test("every visit: done until the Conditions were left; once: for good", function()
  local r, s = daily({ every = "visit" }), { since = 0 }
  Due.Done(s, at(22, 18))
  Due.Settle(r, s, world(CITY), at(22, 19), opt)
  H.eq(read(r, s, world(CITY), at(22, 19)), "done")
  Due.Settle(r, s, world(WILD), at(22, 20), opt)
  H.eq(read(r, s, world(CITY), at(22, 21)), "announce")
  local once, t = daily({ every = "once" }), { since = 0 }
  Due.Done(t, at(22, 18))
  H.eq(Due.IsDue(once, t, at(30, 18), opt), false)
end)
H.test("Conditions: all must hold, Is not turns one round, no values never holds", function()
  local r = daily({ conditions = { Instance = { values = { "Dungeon", "Raid" } }, Group = { values = { "Solo" }, negated = true } } })
  H.eq(Due.Failing(r, world(CITY), 0, opt), "Instance")
  H.eq(Due.Failing(r, world(CITY, { instance = "Raid" }), 0, opt), "Group")
  H.eq(Due.Failing(r, world(CITY, { instance = "Raid", group = "Raid" }), 0, opt), nil)
  H.eq(Due.Failing(daily({ conditions = { Group = { values = {}, negated = true } } }), world(CITY), 0, opt), "Group")
  local alt = daily({ conditions = { Character = { values = { "Omny Bonk" } } } })
  H.eq(Due.Failing(alt, world(CITY), 0, opt), nil)
  H.eq(Due.Failing(alt, world(CITY, { character = "Other One" }), 0, opt), "Character")
end)
H.test("time of day is local, may run over midnight, equal hours are round the clock", function()
  local function time(from, to, now)
    return Due.Failing(daily({ conditions = { Time = { from = from, to = to } } }), world(CITY), now, opt)
  end
  H.eq(time(18, 23, at(22, 16, 59)), "Time")
  H.eq(time(18, 23, at(22, 17)), nil)
  H.eq(time(18, 23, at(22, 22)), "Time")
  H.eq(time(22, 2, at(22, 0, 30)), nil)
  H.eq(time(22, 2, at(22, 1)), "Time")
  H.eq(time(5, 5, at(22, 12)), nil)
end)
