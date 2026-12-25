-- Together: who the account often plays with (Regulars) and two players side
-- by side over their Shared Drops, from the History's stored Drops.
local H = require("harness")
local Together = H.loadCore().Together

-- The local time as the client's date() gives it: UTC here, so the test reads the same everywhere.
local function date(format, t) return os.date("!" .. format, t) end
local HOUR = 3600
local MONDAY = 1766361600 -- 2025-12-22 00:00 UTC

local function p(name, pick, roll, isWinner)
  return { name = name, class = "MAGE", pick = pick, roll = roll, isWinner = isWinner or nil }
end
local function drop(time, players, fields)
  local d = { key = "k", character = "Me Too", time = time, players = players }
  for k, v in pairs(fields or {}) do d[k] = v end
  return d
end

io.write("Together\n")

H.test("a day starts at 06:00: an evening past midnight is one day", function()
  local evening = Together.Day(MONDAY + 20 * HOUR, date)
  H.eq(evening, "2025-12-22")
  H.eq({ Together.Day(MONDAY + 24 * HOUR, date), Together.Day(MONDAY + 30 * HOUR - 1, date) }, { evening, evening })
  H.eq(Together.Day(MONDAY + 30 * HOUR, date), "2025-12-23")
  H.eq({ Together.Day(nil, date), Together.Day(MONDAY, function() end) }, {}, "no time, or a client that gives no date")
end)

H.test("a day starts at 06:00 also in the night the clocks change", function()
  -- Clocks go back an hour at `change`: before it UTC+2, after it UTC+1.
  local change = MONDAY + 25 * HOUR
  local function local_(format, t) return date(format, t + (t < change and 2 or 1) * HOUR) end
  H.eq(Together.Day(MONDAY + 28.5 * HOUR, local_), "2025-12-22", "05:30, 6.5 hours after midnight")
  -- And forward: UTC+1, then UTC+2.
  local function forward(format, t) return date(format, t + (t < change and 1 or 2) * HOUR) end
  H.eq({ Together.Day(MONDAY + 27.5 * HOUR, forward), Together.Day(MONDAY + 28 * HOUR, forward) }, { "2025-12-22", "2025-12-23" })
end)

H.test("a Regular was on Drops with an own character on 3 or more days, whatever the Pick", function()
  local drops = {}
  for day = 0, 2 do
    local t = MONDAY + (day * 24 + 20) * HOUR
    drops[#drops + 1] = drop(t, { p("Me Too", "Greed", 5), p("Ann", "No Roll"), p("Bob", "Need", 50, true) })
    drops[#drops + 1] = drop(t + 60, { p("Me Too", "No Roll"), p("Ann", "Pass"), p("Cid", "Greed", 7) })
  end
  drops[1].players[3] = nil -- Bob on two days only
  H.eq(Together.Regulars(drops, { "Me Too" }, date), { Ann = true, Cid = true })
end)

H.test("many Drops of one evening past midnight are one day", function()
  local drops = {}
  for hour = 19, 29 do drops[#drops + 1] = drop(MONDAY + hour * HOUR, { p("Me Too", "Pass"), p("Ann", "Pass") }) end
  H.eq(Together.Regulars(drops, { "Me Too" }, date), {})
end)

H.test("days with different own characters count together; a Drop no own character is listed on does not", function()
  local function on(day, own) return drop(MONDAY + (day * 24 + 12) * HOUR, { p(own, "Pass"), p("Ann", "Pass") }) end
  local own = { "Me Too", "Alt-DieAldor" }
  H.eq(Together.Regulars({ on(0, "Me Too"), on(1, "Alt"), on(2, "Me Too") }, own, date), { Ann = true })
  H.eq(Together.Regulars({ on(0, "Me Too"), on(1, "Alt"), on(2, "Stranger") }, own, date), {})
end)

H.test("own characters are never Regulars themselves", function()
  local drops = {}
  for day = 0, 3 do drops[#drops + 1] = drop(MONDAY + day * 24 * HOUR, { p("Me Too", "Pass"), p("Alt", "Pass") }) end
  H.eq(Together.Regulars(drops, { "Me Too", "Alt" }, date), {})
end)

-- Side by side -----------------------------------------------------------------------

local function compare(drops) return Together.Compare(drops, "Me Too", "Ann", date) end

H.test("Shared Drops: both picked Need, Greed or Pass; with their days and Boss Kills", function()
  local kill = { encounterID = 1, encounterStart = 10 }
  local c = compare({
    drop(MONDAY + 20 * HOUR, { p("Me Too", "Greed", 5), p("Ann", "Pass") }, kill),
    drop(MONDAY + 20 * HOUR, { p("Me Too", "Pass"), p("Ann-DieAldor", "Pass") }, kill), -- the same kill
    drop(MONDAY + 25 * HOUR, { p("Me Too", "Pass"), p("Ann", "Need", 3, true) }, { encounterID = 1, encounterStart = 20 }),
    drop(MONDAY + 50 * HOUR, { p("Me Too", "Pass"), p("Ann", "No Roll") }, { encounterID = 1, encounterStart = 30 }),
    drop(MONDAY + 50 * HOUR, { p("Me Too", nil), p("Ann", "Pass") }, { encounterID = 1, encounterStart = 30 }), -- hidden
    drop(MONDAY + 50 * HOUR, { p("Ann", "Pass") }, { encounterID = 1, encounterStart = 30 }),
  })
  H.eq({ c.shared, c.kills, c.days }, { 3, 2, 1 })
end)

H.test("the higher Roll, the Wins and the Average Roll count where both have the same Pick and a Roll", function()
  local c = compare({
    drop(1, { p("Me Too", "Greed", 80), p("Ann", "Greed", 20), p("Bob", "Greed", 90, true) }),
    drop(2, { p("Me Too", "Greed", 10), p("Ann", "Greed", 60, true) }),
    drop(3, { p("Me Too", "Need", 30, true), p("Ann", "Need", 10) }),
    drop(4, { p("Me Too", "Greed", 50, true), p("Ann", "Greed", 50) }), -- a tie
    drop(5, { p("Me Too", "Need", 1, true), p("Ann", "Greed", 99) }), -- not the same Pick
    drop(6, { p("Me Too", "Greed"), p("Ann", "Greed", 99, true) }), -- a hidden Roll
    drop(7, { p("Me Too", "Pass"), p("Ann", "Pass") }),
  })
  H.eq({ c.shared, c.samePick, c.ties }, { 7, 4, 1 })
  H.eq(c.you, { higher = 2, wins = 2, averageRoll = 42.5, needWins = 1 })
  H.eq(c.other, { higher = 1, wins = 1, averageRoll = 35, needWins = 0 })
  H.eq(c.bothNeed, 1)
end)

H.test("without Shared Drops everything is 0 and there is no Average Roll", function()
  local c = compare({ drop(1, { p("Me Too", "Pass"), p("Bob", "Pass") }) })
  H.eq({ c.shared, c.kills, c.days, c.samePick, c.ties, c.bothNeed }, { 0, 0, 0, 0, 0, 0 })
  H.eq(c.you, { higher = 0, wins = 0, needWins = 0 })
end)

H.test("no logged-in character known: no Shared Drops", function()
  H.eq(Together.Compare({ drop(1, { p("Ann", "Pass") }) }, nil, "Ann", date).shared, 0)
end)
