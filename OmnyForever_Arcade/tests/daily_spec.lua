local H = require("harness")
local ns = H.loadCore()
for _, f in ipairs({ "Deals", "Daily" }) do
  if not ns[f] then assert(loadfile("Core/" .. f .. ".lua"))("OmnyForever_Arcade", ns) end
end
local Deals, Daily = ns.Deals, ns.Daily

print("Daily and Deals")

local START = 1797984000 -- 2026-12-23 00:00:00 UTC

H.test("the number goes up at midnight UTC, across the end of a month and a year", function()
  H.eq({ Daily.Number(START), Daily.Number(START + 86399), Daily.Number(START + 86400) }, { 1, 1, 2 })
  H.eq({ Daily.Number(START - 1), Daily.Number(START - 86400 * 30), Daily.Number(0) }, { 1, 1, 1 })
  local jan1 = os.time({ year = 2027, month = 1, day = 1, hour = 12 }) -- noon here is the 1st in UTC nearly everywhere
  H.eq({ Daily.Number(1798761600 - 1), Daily.Number(1798761600), Daily.Number(jan1) }, { 9, 10, 10 })
end)

H.test("Left counts down to the next number", function()
  H.eq({ Daily.Left(START), Daily.Left(START + 86399), Daily.Left(START + 86400) }, { 86400, 1, 86400 })
  H.eq({ Daily.Left(START - 60), Daily.Left(START + 7 * 3600 + 42 * 60) }, { 60, 16 * 3600 + 18 * 60 }) -- never more than a day
end)

H.test("the line to share", function()
  H.eq(Daily.Line(12, 187, 194, 401.7), "Omny Arcade, Daily Solitaire #12: 187 moves (par 194) in 6:41.")
  H.eq(Daily.Line(1000, 1187, 194, 3725):match("in (.*)$"), "1:02:05.")
  H.ok(#Daily.Line(1000, 99999, 194, 359999) < 255 and not Daily.Line(1, 1, 1, 1):find("|", 1, true))
end)

H.test("a thousand dailies, each with its par, none of them in the free games or the race", function()
  local seen = {}
  for n = 1, 1000 do
    local seed, par = Deals.Daily(n)
    H.ok(seed >= 1 and seed <= 2147483646 and par > 100 and par < 230 and not seen[seed], "daily " .. n)
    seen[seed] = true
  end
  H.eq({ Deals.Daily(1001) }, { Deals.Daily(1) })
  for n = 0, 999 do
    local seed = Deals.Race(n)
    H.ok(seed and not seen[seed], "race " .. n)
    seen[seed] = true
  end
  H.eq({ Deals.Race(1000), Deals.Race(2147483646) }, { Deals.Race(0), Deals.Race(646) })
end)

H.test("released entries never move", function() -- change these only by appending behind the last entry
  H.eq({ { Deals.Daily(1) }, { Deals.Daily(2) }, { Deals.Daily(500) }, { Deals.Daily(1000) } }, { { 26698, 163 }, { 14314, 211 }, { 111206, 170 }, { 55046, 210 } })
  H.eq({ Deals.Race(0), Deals.Race(499), Deals.Race(999) }, { 27048, 112622, 112666 })
end)

H.test("the par changes from day to day", function()
  local close, run, longest, last = 0, 0, 0, nil
  for n = 1, 1000 do
    local _, par = Deals.Daily(n)
    if last and math.abs(par - last) < 8 then close, run = close + 1, run + 1 else run = 0 end
    last, longest = par, math.max(longest, run)
  end
  H.ok(close <= 10 and longest <= 1, close .. " close ones, " .. longest .. " in a row")
end)

H.test("a free deal comes from the list of its kind", function()
  local function at(v) return function() return v end end
  H.eq({ Deals.Free(1, at(0)), Deals.Free(nil, at(0.9999999)) }, { Deals.Race(0), Deals.Race(999) })
  local rnd, seen, n = H.rng(4), {}, 0
  for _ = 1, 300 do
    local seed = Deals.Free(3, rnd)
    if not seen[seed] then seen[seed], n = true, n + 1 end
  end
  H.ok(n > 200 and Deals.Free(3, at(0.9999999)) ~= nil)
end)
