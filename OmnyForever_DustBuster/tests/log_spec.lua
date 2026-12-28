-- The Disenchants with their Gain, and the totals for the Session, today and in total.
local H = require("harness")
local ns = H.loadCore()
local Log, Watch = ns.Log, ns.Watch

print("Log")

local MANTLE = { id = 9881, link = "[Sorcerer Mantle]", level = 41, quality = 2, class = 4, vendor = 3464 }

H.test("a Disenchant's Gain is its Materials at auction house prices minus the cut, minus the vendor price", function()
  -- 0.95 × (3 × 1500 + 1 × 2500) = 6650; 6650 - 3464 = 3186
  local d = Log.Disenchant({ at = 100, day = "2026-12-10", character = "Ench Smith", item = MANTLE,
    materials = { { id = 11137, count = 3, price = 1500 }, { id = 11174, count = 1, price = 2500 } } })
  H.eq({ d.gain, d.bucket, d.itemID, d.vendor, d.unpriced }, { 3186, "2:armor:41-45", 9881, 3464, nil })
end)

H.test("a Material without a price counts as nothing and the Disenchant says so", function()
  local d = Log.Disenchant({ at = 1, day = "d", character = "c", item = MANTLE,
    materials = { { id = 11137, count = 2 } } })
  H.eq({ d.gain, d.unpriced }, { -3464, true })
end)

H.test("the log keeps the newest Disenchants up to its cap", function()
  local list = {}
  for i = 1, 7 do Log.Add(list, { at = i }, 5) end
  H.eq({ #list, list[1].at, list[5].at }, { 5, 3, 7 })
end)

local function d(at, day, character, gain) return { at = at, day = day, character = character, gain = gain } end

H.test("totals: the Session is the character's since its login, today the calendar day, total everything", function()
  local list = {
    d(100, "2026-12-09", "Ench Smith", 500),
    d(200, "2026-12-10", "Ench Smith", 1000),
    d(300, "2026-12-10", "Omny Bonk", -200),
    d(400, "2026-12-10", "Ench Smith", 300),
  }
  H.eq(Log.Totals(list, { character = "Ench Smith", since = 250, today = "2026-12-10" }), {
    session = { gain = 300, count = 1 },
    today = { gain = 1100, count = 3 },
    total = { gain = 1600, count = 4 },
  })
end)

H.test("without a calendar day nothing counts as today", function()
  H.eq(Log.Totals({ d(1, nil, "c", 5) }, { character = "c", since = 0 }).today, { gain = 0, count = 0 })
end)

H.test("the Session starts at the character's login and a reload keeps it", function()
  local sessions = {}
  Log.StartSession(sessions, "Ench Smith", 100, true)
  Log.StartSession(sessions, "Ench Smith", 200, false)
  H.eq(sessions["Ench Smith"], 100, "reload")
  Log.StartSession(sessions, "Ench Smith", 300, true)
  H.eq(sessions["Ench Smith"], 300, "a new login")
  Log.StartSession(sessions, "Omny Bonk", 400, false)
  H.eq(sessions["Omny Bonk"], 400, "no Session known yet: it starts now")
end)

H.test("no Disenchants: all totals are zero", function()
  H.eq(Log.Totals({}, { character = "x", since = 0, today = "d" }).total, { gain = 0, count = 0 })
  H.eq(Log.Totals(nil, { character = "x", since = 0, today = "d" }).today, { gain = 0, count = 0 })
end)

print("Watch")

H.test("cast start, success, then the loot window: one Disenchant", function()
  local w = Watch.New()
  w:Start(10, MANTLE)
  w:Succeeded(13)
  H.eq(w:Loot(14, { { id = 11137, count = 3 } }), { item = MANTLE, materials = { { id = 11137, count = 3 } } })
  H.eq(w:Loot(15, { { id = 11137, count = 3 } }), nil, "the same Disenchant is not counted twice")
end)

H.test("a loot window without a cast is no Disenchant", function()
  local w = Watch.New()
  H.eq({ w:Loot(1, { { id = 2589, count = 1 } }) }, { nil, "no cast" })
end)

H.test("loot before the cast's success counts when the success follows", function()
  local w = Watch.New()
  w:Start(10, MANTLE)
  H.eq({ w:Loot(12.9, { { id = 11137, count = 1 } }) }, { nil, "waiting for the cast's success" })
  H.eq(w:Succeeded(13), { item = MANTLE, materials = { { id = 11137, count = 1 } } })
  H.eq(w:State(), "idle")
end)

H.test("a success with no loot yet returns nothing and waits", function()
  local w = Watch.New()
  w:Start(10, MANTLE)
  H.eq(w:Succeeded(13), nil)
  H.eq(w:State(), "waiting for loot")
end)

H.test("a cast that fails or is interrupted is forgotten", function()
  local w = Watch.New()
  w:Start(10, MANTLE)
  w:Failed()
  w:Succeeded(13)
  H.eq(w:Loot(14, { { id = 11137, count = 1 } }), nil)
end)

H.test("loot more than 5 seconds after the cast is not its Materials", function()
  local w = Watch.New()
  w:Start(10, MANTLE)
  w:Succeeded(13)
  H.eq({ w:Loot(18.5, { { id = 11137, count = 1 } }) }, { nil, "loot too late" })
end)

H.test("a cast without a known item is left out", function()
  local w = Watch.New()
  w:Start(10, nil)
  w:Succeeded(13)
  H.eq({ w:Loot(14, { { id = 11137, count = 1 } }) }, { nil, "no item found" })
end)

H.test("an empty loot window keeps waiting (auto loot may open it twice)", function()
  local w = Watch.New()
  w:Start(10, MANTLE)
  w:Succeeded(13)
  H.eq(w:Loot(13.5, {}), nil)
  H.eq(w:Loot(14, { { id = 11137, count = 2 } }).materials, { { id = 11137, count = 2 } })
end)

H.test("what the watch is waiting for, for /dust debug", function()
  local w = Watch.New()
  H.eq(w:State(), "idle")
  w:Start(10, MANTLE)
  H.eq(w:State(), "casting")
  w:Succeeded(13)
  H.eq(w:State(), "waiting for loot")
end)

H.test("the last days, over the ends of months and years", function()
  H.eq(Log.Days("2027-01-02", 4), { "2026-12-30", "2026-12-31", "2027-01-01", "2027-01-02" })
  H.eq(Log.Days("2028-03-01", 3), { "2028-02-28", "2028-02-29", "2028-03-01" })
  H.eq(Log.Days("2027-03-01", 2), { "2027-02-28", "2027-03-01" })
  H.eq(Log.Days(nil, 3), {})
  local days = Log.Days("2026-12-27", 1500)
  local ok = #days == 1500
  for i = 2, #days do if days[i] <= days[i - 1] then ok = false end end
  H.eq({ ok, days[1500] }, { true, "2026-12-27" })
end)

local PERIODS = {
  { day = "2026-12-10", at = 10, character = "A", gain = 5, materials = { { id = 11137, count = 3 } } },
  { day = "2026-12-20", at = 20, character = "A", gain = -2, materials = { { id = 11137, count = 1 }, { id = 11174, count = 1 } } },
  { day = "2026-12-26", at = 26, character = "B", gain = 7, materials = { { id = 11176, count = 2 } } },
  { day = "2026-12-26", at = 27, character = "A", gain = 1, materials = { { id = 11176, count = 1 } } },
}

H.test("the Disenchants of a period or one day, newest first", function()
  local function gains(q)
    q.today, q.character, q.since = "2026-12-26", "A", 15
    local out = {}
    for i, d in ipairs(Log.Select(PERIODS, q)) do out[i] = d.gain end
    return out
  end
  H.eq(gains({ period = "total" }), { 1, 7, -2, 5 })
  H.eq(gains({ period = "week" }), { 1, 7, -2 })
  H.eq(gains({ period = "today" }), { 1, 7 })
  H.eq(gains({ period = "session" }), { 1, -2 })
  H.eq(gains({ period = "today", day = "2026-12-10" }), { 5 })
  H.eq(Log.Select(nil, { period = "total" }), {})
end)

H.test("their sum and the Gain per day", function()
  H.eq(Log.Sum(PERIODS), { gain = 11, count = 4 })
  H.eq(Log.PerDay(PERIODS, { "2026-12-25", "2026-12-26" }),
    { { day = "2026-12-25", gain = 0, count = 0 }, { day = "2026-12-26", gain = 8, count = 2 } })
end)

H.test("their Materials at today's worth, minus the cut, the most worth first", function()
  local prices = { [11137] = 100, [11176] = 1000 }
  H.eq(Log.Materials(PERIODS, function(id) return prices[id] end),
    { { id = 11176, count = 3, worth = 2850 }, { id = 11137, count = 4, worth = 380 }, { id = 11174, count = 1 } })
end)
