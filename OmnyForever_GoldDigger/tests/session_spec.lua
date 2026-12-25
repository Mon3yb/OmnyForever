-- A Session: its states, its running time (paused time left out), its Haul
-- and its Rate. Times are seconds since 1970, money is copper.
local H = require("harness")
local ns = H.loadCore()
local Session = ns.Session

io.write("Session\n")

local function started(now)
  return Session.Start(now or 1000, { character = "Omny Bonk", zone = "Felwood" })
end

H.test("a started Session is running and knows its character, zone and start", function()
  local s = started(1000)
  H.eq({ s.state, s.character, s.zone, s.startedAt }, { "running", "Omny Bonk", "Felwood", 1000 })
  H.eq({ Session.RunningTime(s, 1000), Session.Haul(s), Session.Rate(s, 1000) }, { 0, 0, 0 })
end)

H.test("the running time grows while the Session runs", function()
  H.eq(Session.RunningTime(started(1000), 1090), 90)
end)

H.test("paused time does not count towards the running time", function()
  local s = started(1000)
  H.eq(Session.Pause(s, 1060), true)
  H.eq({ s.state, Session.RunningTime(s, 1500) }, { "paused", 60 })
  H.eq(Session.Resume(s, 2000), true)
  H.eq({ s.state, Session.RunningTime(s, 2030) }, { "running", 90 })
end)

H.test("pausing a paused Session and resuming a running one change nothing", function()
  local s = started(1000)
  H.eq(Session.Resume(s, 1010), false)
  Session.Pause(s, 1060)
  H.eq(Session.Pause(s, 1200), false)
  H.eq(Session.RunningTime(s, 1300), 60)
end)

H.test("a stopped Session keeps its running time and its end, and cannot go on", function()
  local s = started(1000)
  H.eq(Session.Stop(s, 1120), true)
  H.eq({ s.state, s.stoppedAt, Session.RunningTime(s, 9999) }, { "stopped", 1120, 120 })
  H.eq({ Session.Resume(s, 1200), Session.Pause(s, 1200), Session.Stop(s, 1200) }, { false, false, false })
end)

H.test("a paused Session stops with the running time it had", function()
  local s = started(1000)
  Session.Pause(s, 1060)
  Session.Stop(s, 5000)
  H.eq({ s.state, Session.RunningTime(s, 9999) }, { "stopped", 60 })
end)

H.test("looted money counts in the Haul of a running Session only", function()
  local s = started(1000)
  H.eq(Session.AddMoney(s, 250), true)
  Session.Pause(s, 1060)
  H.eq(Session.AddMoney(s, 999), false)
  Session.Resume(s, 1100)
  Session.AddMoney(s, 50)
  Session.Stop(s, 1200)
  H.eq(Session.AddMoney(s, 999), false)
  H.eq({ s.money, Session.Haul(s) }, { 300, 300 })
end)

H.test("money that is not a positive number is not counted", function()
  local s = started(1000)
  H.eq({ Session.AddMoney(s, 0), Session.AddMoney(s, -5), Session.AddMoney(s, "12"), Session.AddMoney(s, nil) },
    { false, false, false, false })
  H.eq(Session.Haul(s), 0)
end)

H.test("the Rate is the Haul per hour of running time", function()
  local s = started(1000)
  Session.AddMoney(s, 1000)
  H.eq(Session.Rate(s, 1000 + 1800), 2000) -- 10s in half an hour
  Session.Pause(s, 1000 + 1800)
  H.eq(Session.Rate(s, 99999), 2000, "a pause does not lower the Rate")
end)

H.test("the Rate is 0 before any running time has passed", function()
  local s = started(1000)
  Session.AddMoney(s, 1000)
  H.eq(Session.Rate(s, 1000), 0)
end)

H.test("a clock that jumps back never gives a negative running time", function()
  H.eq(Session.RunningTime(started(1000), 900), 0)
end)

H.test("after a reload a running Session goes on, the reload counted", function()
  local s = started(1000)
  Session.Leave(s, 1060)
  H.eq(Session.RunningTime(s, 5000), 60, "nothing counts while the character is away")
  Session.Return(s, false)
  H.eq({ s.state, Session.RunningTime(s, 1070) }, { "running", 70 })
end)

H.test("after a logout a running Session is paused as of the logout", function()
  local s = started(1000)
  Session.Leave(s, 1060)
  Session.Return(s, true)
  H.eq({ s.state, Session.RunningTime(s, 90000) }, { "paused", 60 })
  Session.Resume(s, 90000)
  H.eq(Session.RunningTime(s, 90010), 70)
end)

H.test("a paused Session stays paused across a reload and a logout", function()
  local s = started(1000)
  Session.Pause(s, 1060)
  Session.Leave(s, 1100)
  Session.Return(s, false)
  H.eq({ s.state, Session.RunningTime(s, 2000) }, { "paused", 60 })
  Session.Leave(s, 2100)
  Session.Return(s, true)
  H.eq({ s.state, Session.RunningTime(s, 9000) }, { "paused", 60 })
end)

H.test("a running Session found after a logout it never saw (a crash) is paused without the time away", function()
  local s = started(1000)
  Session.Return(s, true)
  H.eq({ s.state, Session.RunningTime(s, 90000) }, { "paused", 0 })
end)

-- Looted items --------------------------------------------------------------------

local CLOTH = { id = 14047, link = "[Runecloth]", count = 3 }
local CLAW = { id = 7074, link = "[Chipped Claw]", count = 1 }

H.test("a looted item is held with its ID, link, count, Item Value and price source", function()
  local s = started(1000)
  H.eq(Session.AddItem(s, CLOTH, { vendor = 400 }), true)
  H.eq(s.items, { { id = 14047, link = "[Runecloth]", count = 3, value = 1200, source = "vendor" } })
end)

H.test("the Haul is the looted money plus the Item Value of every looted item", function()
  local s = started(1000)
  Session.AddMoney(s, 250)
  Session.AddItem(s, CLOTH, { vendor = 400 })
  Session.AddItem(s, CLAW, { vendor = 7 })
  H.eq({ Session.ItemsValue(s), Session.Haul(s) }, { 1207, 1457 })
  H.eq(Session.Rate(s, 1000 + 1800), 2914)
end)

H.test("the same item looted again adds to its count and value", function()
  local s = started(1000)
  Session.AddItem(s, CLOTH, { vendor = 400 })
  Session.AddItem(s, { id = 14047, link = "[Runecloth]", count = 2 }, { vendor = 400 })
  Session.AddItem(s, CLAW, { vendor = 7 })
  H.eq(s.items, { { id = 14047, link = "[Runecloth]", count = 5, value = 2000, source = "vendor" },
    { id = 7074, link = "[Chipped Claw]", count = 1, value = 7, source = "vendor" } })
end)

H.test("an item without a vendor price is held with the value 0", function()
  local s = started(1000)
  H.eq(Session.AddItem(s, CLAW, {}), true)
  H.eq({ s.items[1].value, s.items[1].source, Session.Haul(s) }, { 0, "vendor", 0 })
end)

H.test("items count in a running Session only", function()
  local s = started(1000)
  Session.Pause(s, 1060)
  H.eq(Session.AddItem(s, CLOTH, { vendor = 400 }), false)
  Session.Stop(s, 1100)
  H.eq(Session.AddItem(s, CLOTH, { vendor = 400 }), false)
  H.eq({ #s.items, Session.Haul(s) }, { 0, 0 })
end)

H.test("what is no item (no ID, no positive count) is not counted", function()
  local s = started(1000)
  H.eq({ Session.AddItem(s, { link = "[Runecloth]", count = 2 }, { vendor = 400 }),
    Session.AddItem(s, { id = 14047, count = 0 }, { vendor = 400 }), Session.AddItem(s, nil, { vendor = 400 }) },
    { false, false, false })
  H.eq(#s.items, 0)
end)

H.test("an item whose prices are not known yet is held without a value and valued once they are", function()
  local s = started(1000)
  H.eq(Session.AddItem(s, CLOTH, nil), true)
  Session.AddItem(s, { id = 14047, link = "[Runecloth]", count = 2 }, nil)
  H.eq(s.items, { { id = 14047, link = "[Runecloth]", count = 5 } })
  H.eq({ Session.Haul(s), Session.Pending(s) }, { 0, { [14047] = true } })
  H.eq(Session.Value(s, 7074, { vendor = 7 }), false, "another item's prices change nothing")
  H.eq(Session.Value(s, 14047, { vendor = 400 }), true)
  H.eq(s.items, { { id = 14047, link = "[Runecloth]", count = 5, value = 2000, source = "vendor" } })
  H.eq({ Session.Haul(s), Session.Pending(s) }, { 2000, {} })
  H.eq(Session.Value(s, 14047, { vendor = 999 }), false, "an Item Value is fixed once it is known")
  H.eq(Session.Haul(s), 2000)
end)

H.test("an item valued later keeps its place among the items, in the order first looted", function()
  local s = started(1000)
  Session.AddItem(s, CLOTH, nil)
  Session.AddItem(s, CLAW, { vendor = 7 })
  Session.Value(s, 14047, { vendor = 400 })
  H.eq({ s.items[1].id, s.items[1].value, s.items[2].id }, { 14047, 1200, 7074 })
end)

H.test("an item valued later joins what was already valued of it", function()
  local s = started(1000)
  Session.AddItem(s, CLOTH, nil)
  Session.AddItem(s, CLOTH, { vendor = 400 })
  H.eq(#s.items, 2)
  Session.Pause(s, 1060)
  H.eq(Session.Value(s, 14047, { vendor = 400 }), true, "also while the Session is paused: the item was looted while it ran")
  H.eq(s.items, { { id = 14047, link = "[Runecloth]", count = 6, value = 2400, source = "vendor" } })
end)

H.test("the same item looted at the auction price and at the vendor price is held once per price source", function()
  local s = Session.Start(1000, { character = "Omny Bonk" })
  Session.AddItem(s, { id = 14047, link = "[Runecloth]", count = 3 }, { vendor = 400, auction = 1500, bind = 0 })
  Session.AddItem(s, { id = 14047, link = "[Runecloth]", count = 2 }, { vendor = 400, bind = 0 })
  Session.AddItem(s, { id = 14047, link = "[Runecloth]", count = 1 }, { vendor = 400, auction = 1600, bind = 0 })
  H.eq(s.items, { { id = 14047, link = "[Runecloth]", count = 4, value = 6100, source = "auction" },
    { id = 14047, link = "[Runecloth]", count = 2, value = 800, source = "vendor" } })
  H.eq(Session.Haul(s), 6900)
end)

H.test("the Haul splits into money, vendor-valued items and auction-valued items", function()
  local s = Session.Start(1000)
  H.eq(Session.Split(s), { money = 0, vendor = 0, auction = 0 })
  Session.AddMoney(s, 250)
  Session.AddItem(s, { id = 14047, link = "[Runecloth]", count = 3 }, { vendor = 400, auction = 1500, bind = 0 })
  Session.AddItem(s, { id = 7074, link = "[Chipped Claw]", count = 2 }, { vendor = 7 })
  Session.AddItem(s, { id = 16802, link = "[Arcanist Belt]", count = 1 }, { vendor = 2500, auction = 90000, bind = 1 })
  Session.AddItem(s, { id = 8846, link = "[Gromsblood]", count = 5 }, nil) -- waits for its prices: in no part yet
  H.eq(Session.Split(s), { money = 250, vendor = 2514, auction = 4500 })
  H.eq(Session.Haul(s), 250 + 2514 + 4500, "the parts add up to the Haul")
end)

H.test("the item rows list the looted items, the most valuable first", function()
  local s = Session.Start(1000)
  H.eq(Session.ItemRows(s), {})
  Session.AddItem(s, { id = 7074, link = "[Chipped Claw]", count = 2 }, { vendor = 7 })
  Session.AddItem(s, { id = 14047, link = "[Runecloth]", count = 3 }, { vendor = 400, auction = 1500, bind = 0 })
  Session.AddItem(s, { id = 16802, link = "[Arcanist Belt]", count = 1 }, { vendor = 2500 })
  H.eq(Session.ItemRows(s), {
    { id = 14047, link = "[Runecloth]", count = 3, value = 4500, source = "auction" },
    { id = 16802, link = "[Arcanist Belt]", count = 1, value = 2500, source = "vendor" },
    { id = 7074, link = "[Chipped Claw]", count = 2, value = 14, source = "vendor" },
  })
  H.eq(s.items[1].id, 7074, "the Session keeps the order first looted")
end)

H.test("item rows of equal value keep the order first looted; an item waiting for its prices comes last", function()
  local s = Session.Start(1000)
  Session.AddItem(s, { id = 8846, link = "[Gromsblood]", count = 5 }, nil)
  Session.AddItem(s, { id = 11078, link = "[Relic Coffer Key]", count = 1 }, { vendor = 0, bind = 4 })
  Session.AddItem(s, { id = 1, link = "[A]", count = 1 }, { vendor = 50 })
  Session.AddItem(s, { id = 2, link = "[B]", count = 1 }, { vendor = 50 })
  Session.AddItem(s, { id = 3, link = "[C]", count = 1 }, { vendor = 50 })
  local ids = {}
  for i, row in ipairs(Session.ItemRows(s)) do ids[i] = row.id end
  H.eq(ids, { 1, 2, 3, 11078, 8846 })
  H.eq(Session.ItemRows(s)[5], { id = 8846, link = "[Gromsblood]", count = 5 }, "no value and no price source yet")
end)

H.test("item rows by rarity: the highest quality first, the most valuable first within one; no quality, then ignored last", function()
  local s = Session.Start(1000)
  local function add(id, link, prices) Session.AddItem(s, { id = id, link = link, count = 1 }, prices) end
  add(1, "|cnIQ0:|Hitem:1|h[Grey]|h|r", { vendor = 900 })
  add(2, "|cnIQ4:|Hitem:2|h[Ignored epic]|h|r", { ignore = true, vendor = 5000 })
  add(3, "[No quality]", { vendor = 9000 })
  add(4, "|cnIQ3:|Hitem:4|h[Blue, waiting]|h|r", nil)
  add(5, "|cnIQ3:|Hitem:5|h[Blue]|h|r", { vendor = 10 })
  add(6, "|cnIQ3:|Hitem:6|h[Blue, dearer]|h|r", { vendor = 20 })
  add(7, "|cnIQ3:|Hitem:7|h[Blue, as dear]|h|r", { vendor = 20 })
  add(8, "|cnIQ4:|Hitem:8|h[Epic]|h|r", { vendor = 1 })
  s.items[2].source = "ignored"
  local function ids(by)
    local list = {}
    for i, row in ipairs(Session.ItemRows(s, by)) do list[i] = row.id end
    return list
  end
  H.eq(ids("rarity"), { 8, 6, 7, 5, 4, 1, 3, 2 })
  H.eq(ids(), { 3, 1, 6, 7, 5, 8, 4, 2 }, "by value when not told otherwise")
  H.eq(ids("value"), ids())
end)

H.test("the same item held at both price sources gives two rows", function()
  local s = Session.Start(1000)
  Session.AddItem(s, { id = 14047, link = "[Runecloth]", count = 1 }, { vendor = 400 })
  Session.AddItem(s, { id = 14047, link = "[Runecloth]", count = 2 }, { vendor = 400, auction = 1500, bind = 0 })
  H.eq(Session.ItemRows(s), {
    { id = 14047, link = "[Runecloth]", count = 2, value = 3000, source = "auction" },
    { id = 14047, link = "[Runecloth]", count = 1, value = 400, source = "vendor" },
  })
end)

H.test("the item count is every looted item together, valued or still waiting for its prices", function()
  local s = Session.Start(1000)
  H.eq(Session.ItemCount(s), 0)
  Session.AddItem(s, { id = 14047, link = "[Runecloth]", count = 3 }, { vendor = 400 })
  Session.AddItem(s, { id = 14047, link = "[Runecloth]", count = 2 }, { vendor = 400, auction = 1500, bind = 0 })
  Session.AddItem(s, { id = 8846, link = "[Gromsblood]", count = 4 }, nil)
  Session.AddItem(s, { id = 7074, link = "[Chipped Claw]", count = 1 }, { vendor = 7 })
  H.eq(Session.ItemCount(s), 10)
end)

-- The Loot Burst (the Session window's loot ticker) ---------------------------------

local CLOTH2 = { id = 14047, link = "[Runecloth]", count = 2 }
local CLAW1 = { id = 7074, link = "[Chipped Claw]", count = 1 }
local BELT = { id = 16802, link = "[Arcanist Belt]", count = 1 }

H.test("Haul events at most 5 seconds apart are one Loot Burst, the most valuable line first", function()
  local s = Session.Start(1000)
  H.eq(Session.Recent(s), {})
  Session.AddItem(s, CLAW1, { vendor = 7 }, 1000)
  Session.AddMoney(s, 1403, 1002)
  Session.AddItem(s, CLOTH2, { vendor = 400 }, 1004)
  H.eq(Session.Recent(s), { { money = 1403 }, { id = 14047, link = "[Runecloth]", count = 2, value = 800 },
    { id = 7074, link = "[Chipped Claw]", count = 1, value = 7 } })
end)

H.test("the gap chains: looting corpse after corpse is one Loot Burst", function()
  local s = Session.Start(1000)
  Session.AddMoney(s, 10, 1000)
  Session.AddItem(s, CLAW1, { vendor = 7 }, 1004)
  Session.AddItem(s, CLOTH2, { vendor = 400 }, 1008)
  H.eq(#Session.Recent(s), 3)
end)

H.test("a Haul event more than 5 seconds after the last starts a new Loot Burst", function()
  local s = Session.Start(1000)
  Session.AddItem(s, BELT, { vendor = 2500 }, 1000)
  Session.AddMoney(s, 50, 1006)
  H.eq(Session.Recent(s), { { money = 50 } })
end)

H.test("an event without a time starts a Loot Burst of its own", function()
  local s = Session.Start(1000)
  Session.AddMoney(s, 50, 1000)
  Session.AddMoney(s, 70)
  Session.AddMoney(s, 30, 1001)
  H.eq(Session.Recent(s), { { money = 30 } })
end)

H.test("the same item merges into one line, all money into one", function()
  local s = Session.Start(1000)
  Session.AddItem(s, CLOTH2, { vendor = 400 }, 1000)
  Session.AddMoney(s, 30, 1000)
  Session.AddItem(s, { id = 14047, link = "[Runecloth]", count = 3 }, { vendor = 400 }, 1001)
  Session.AddMoney(s, 20, 1002)
  H.eq(Session.Recent(s), { { id = 14047, link = "[Runecloth]", count = 5, value = 2000 }, { money = 50 } })
end)

H.test("lines of equal worth keep the order first looted, lines without a value come last", function()
  local s = Session.Start(1000)
  Session.AddItem(s, { id = 8846, link = "[Gromsblood]", count = 2 }, nil, 1000)
  Session.AddItem(s, { id = 1, link = "[A]", count = 1 }, { vendor = 50 }, 1000)
  Session.AddItem(s, { id = 2, link = "[B]", count = 1 }, { vendor = 50 }, 1000)
  H.eq(Session.Recent(s), { { id = 1, link = "[A]", count = 1, value = 50 }, { id = 2, link = "[B]", count = 1, value = 50 },
    { id = 8846, link = "[Gromsblood]", count = 2 } })
end)

H.test("an item not valued yet gets the value of its line's count and moves up", function()
  local s = Session.Start(1000)
  Session.AddMoney(s, 300, 1000)
  Session.AddItem(s, { id = 8846, link = "[Gromsblood]", count = 2 }, nil, 1001)
  Session.AddItem(s, { id = 8846, link = "[Gromsblood]", count = 1 }, nil, 1002)
  H.eq(Session.Recent(s)[2], { id = 8846, link = "[Gromsblood]", count = 3 })
  Session.Value(s, 8846, { vendor = 250 })
  H.eq(Session.Recent(s), { { id = 8846, link = "[Gromsblood]", count = 3, value = 750 }, { money = 300 } })
end)

H.test("a line is not valued while any part of it is not", function()
  local s = Session.Start(1000)
  Session.AddItem(s, { id = 8846, link = "[Gromsblood]", count = 2 }, nil, 1000)
  Session.AddItem(s, { id = 8846, link = "[Gromsblood]", count = 1 }, { vendor = 250 }, 1001)
  H.eq(Session.Recent(s), { { id = 8846, link = "[Gromsblood]", count = 3 } })
end)

H.test("Recent gives copies: changing them changes nothing", function()
  local s = Session.Start(1000)
  Session.AddMoney(s, 300, 1000)
  Session.Recent(s)[1].money = 1
  H.eq(Session.Recent(s), { { money = 300 } })
end)

H.test("the ticker shows the 3 most valuable lines and sums the rest in one", function()
  local s = Session.Start(1000)
  for id = 1, 3 do Session.AddItem(s, { id = id, link = "[" .. id .. "]", count = 1 }, { vendor = id * 100 }, 1000) end
  local shown, more = Session.Ticker(s)
  H.eq({ #shown, more }, { 3, nil }, "3 lines: no more")
  Session.AddItem(s, { id = 4, link = "[4]", count = 1 }, { vendor = 5 }, 1000)
  shown, more = Session.Ticker(s)
  H.eq({ shown[1].id, shown[3].id, more }, { 3, 1, { lines = 1, value = 5, unvalued = false } }, "4 lines: +1 more")
  for id = 5, 12 do Session.AddItem(s, { id = id, link = "[" .. id .. "]", count = 1 }, { vendor = 1 }, 1001) end
  Session.AddItem(s, { id = 13, link = "[13]", count = 1 }, nil, 1001)
  shown, more = Session.Ticker(s)
  H.eq(more, { lines = 10, value = 13, unvalued = true }, "13 lines: 3 shown, 10 more, one of them not valued")
end)

H.test("a paused Session adds nothing and keeps its Loot Burst", function()
  local s = Session.Start(1000)
  Session.AddMoney(s, 300, 1000)
  Session.Pause(s, 1001)
  H.eq(Session.AddMoney(s, 99, 1002), false)
  H.eq(Session.Recent(s), { { money = 300 } })
  Session.Resume(s, 1100)
  Session.AddMoney(s, 5, 1101)
  H.eq(Session.Recent(s), { { money = 5 } }, "the first event after the gap starts a new one")
end)

H.test("a stopped Session no longer keeps its Loot Burst", function()
  local s = Session.Start(1000)
  Session.AddMoney(s, 300, 1000)
  Session.Stop(s, 1100)
  H.eq({ s.recent, s.recentAt, Session.Recent(s) }, { nil, nil, {} })
end)

-- Repricing: a saved Session's items valued again at the prices known now
-- (an Item Value fixed when looted can be wrong, as a lone auction listing
-- far above the market).
io.write("Session.Reprice\n")

local SPIRIT, CLOTH = 4424, 4338

-- A stopped Session (started at 1000, ran an hour) with 3 copper of money
-- and the given items looted at the given prices.
local function stoppedWith(loot)
  local s = started(1000)
  Session.AddMoney(s, 300)
  for _, l in ipairs(loot) do Session.AddItem(s, { id = l.id, link = "[" .. l.id .. "]", count = l.count }, l.prices) end
  Session.Stop(s, 4600)
  return s
end

H.test("repricing values every item again at the prices known now; the Haul and Rate follow", function()
  local s = stoppedWith({
    { id = SPIRIT, count = 1, prices = { vendor = 100, auction = 390000, bind = 0 } },
    { id = CLOTH, count = 10, prices = { vendor = 25, auction = 500, bind = 0 } },
  })
  H.eq(Session.Haul(s), 300 + 390000 + 5000)
  local now = { [SPIRIT] = { vendor = 100, auction = 134, bind = 0 }, [CLOTH] = { vendor = 25, auction = 520, bind = 0 } }
  local result = Session.Reprice(s, function(id) return now[id] end, 9000)
  H.eq(Session.ItemRows(s), {
    { id = CLOTH, link = "[4338]", count = 10, value = 5200, source = "auction" },
    { id = SPIRIT, link = "[4424]", count = 1, value = 134, source = "auction" },
  })
  H.eq({ Session.Haul(s), Session.Rate(s, 99999) }, { 300 + 134 + 5200, 300 + 134 + 5200 })
  H.eq(result, { before = 300 + 390000 + 5000, after = 300 + 134 + 5200, kept = 0 })
  H.eq(s.repricedAt, 9000)
end)

H.test("an item the client does not know now keeps its value and price source", function()
  local s = stoppedWith({
    { id = SPIRIT, count = 1, prices = { vendor = 100, auction = 390000, bind = 0 } },
    { id = CLOTH, count = 10, prices = { vendor = 25, auction = 500, bind = 0 } },
  })
  local result = Session.Reprice(s, function(id) return id == CLOTH and { vendor = 25, bind = 0 } or nil end, 9000)
  H.eq(Session.ItemRows(s), {
    { id = SPIRIT, link = "[4424]", count = 1, value = 390000, source = "auction" },
    { id = CLOTH, link = "[4338]", count = 10, value = 250, source = "vendor" },
  })
  H.eq(result.kept, 1)
end)

H.test("an item held at both price sources that now has one is held once, where it was first looted", function()
  local s = stoppedWith({
    { id = SPIRIT, count = 1, prices = { vendor = 100, bind = 0 } },
    { id = CLOTH, count = 10, prices = { vendor = 25, auction = 500, bind = 0 } },
    { id = SPIRIT, count = 2, prices = { vendor = 100, auction = 390000, bind = 0 } },
  })
  Session.Reprice(s, function() return { vendor = 100, auction = 200, bind = 0 } end, 9000)
  H.eq(s.items, {
    { id = SPIRIT, link = "[4424]", count = 3, value = 600, source = "auction" },
    { id = CLOTH, link = "[4338]", count = 10, value = 2000, source = "auction" },
  })
end)

H.test("an item still waiting for its prices is valued when the client knows it now", function()
  local s = stoppedWith({ { id = SPIRIT, count = 2 } })
  local result = Session.Reprice(s, function() return { vendor = 100, auction = 134, bind = 0 } end, 9000)
  H.eq({ s.items[1].value, s.items[1].source, result.kept }, { 268, "auction", 0 })
end)

H.test("a pause notes when it began, so the window can say how long the clock has stood", function()
  local s = Session.Start(1000, {})
  H.eq(Session.StoodSince(s), nil)
  Session.Away(s, 1100)
  H.eq(Session.StoodSince(s), 1100)
  Session.Pause(s, 1200)
  H.eq({ s.pausedAt, Session.StoodSince(s) }, { 1200, 1200 })
  Session.Resume(s, 1300)
  H.eq({ s.pausedAt, Session.StoodSince(s) }, { nil, nil })
end)

-- Used up (0.15.2): an item disenchanted or opened from the bags stays in
-- the Session's items, marked as such and worth 0 in the Haul (`was`: its
-- Item Value), since what came out of it is looted (counted) in its stead.
local GREEN, DUST = 9999, 10940

H.test("a disenchanted item stays among the items, marked, worth 0 in the Haul", function()
  local s = started(1000)
  Session.AddItem(s, { id = GREEN, link = "[Green]", count = 2 }, { vendor = 1500 }, 1001)
  Session.Credit(s, { kind = "mob", id = 7105 }, false, { looted = 1, item = GREEN, count = 2 })
  H.eq(Session.Consume(s, GREEN, "disenchanted"), 1)
  H.eq(s.items, { { id = GREEN, link = "[Green]", count = 1, value = 1500, source = "vendor" },
    { id = GREEN, link = "[Green]", count = 1, value = 0, source = "disenchanted", was = 1500 } })
  H.eq({ Session.Haul(s), Session.ItemCount(s), s.sources[1].items[GREEN] }, { 1500, 2, 1 })
  H.eq(Session.Consume(s, GREEN, "disenchanted"), 1)
  H.eq(s.items, { { id = GREEN, link = "[Green]", count = 2, value = 0, source = "disenchanted", was = 3000 } })
  H.eq({ Session.Haul(s), s.sources[1].items[GREEN] }, { 0, nil })
  H.eq(Session.Split(s), { money = 0, vendor = 0, auction = 0 })
end)

H.test("the mats of a disenchanted item replace it in the Haul", function()
  local s = started(1000)
  Session.AddItem(s, { id = GREEN, count = 1 }, { vendor = 1500 }, 1001)
  Session.AddItem(s, { id = DUST, count = 2 }, { vendor = 0, auction = 1200 }, 1010)
  Session.Consume(s, GREEN, "disenchanted")
  H.eq(Session.Haul(s), 2400)
end)

H.test("an opened clam is marked opened; a used up item is not used up again", function()
  local s = started(1000)
  Session.AddItem(s, { id = GREEN, count = 1 }, { vendor = 1500 }, 1001)
  H.eq(Session.Consume(s, GREEN), 1)
  H.eq({ s.items[1].source, Session.Consume(s, GREEN) }, { "opened", 0 })
end)

H.test("an item the Session does not hold, or a Session not running, uses up nothing", function()
  local s = started(1000)
  H.eq(Session.Consume(s, GREEN, "disenchanted"), 0)
  Session.AddItem(s, { id = GREEN, count = 1 }, { vendor = 1500 }, 1001)
  Session.Pause(s, 1050)
  H.eq({ Session.Consume(s, GREEN, "disenchanted"), Session.Haul(s) }, { 0, 1500 })
end)

H.test("a used up item waiting for its prices is marked without a was", function()
  local s = started(1000)
  Session.AddItem(s, { id = GREEN, count = 3 }, nil, 1001)
  H.eq(Session.Consume(s, GREEN, "disenchanted"), 1)
  H.eq({ s.items[1].count, s.items[1].value, s.items[2].count, s.items[2].value, s.items[2].was }, { 2, nil, 1, 0, nil })
end)

H.test("a Reprice keeps a used up item at 0 and reprices its was", function()
  local s = started(1000)
  Session.AddItem(s, { id = GREEN, count = 1 }, { vendor = 1500 }, 1001)
  Session.Consume(s, GREEN, "disenchanted")
  Session.Reprice(s, function() return { vendor = 1500, auction = 4000 } end, 2000)
  H.eq({ #s.items, s.items[1].value, s.items[1].source, s.items[1].was, Session.Haul(s) }, { 1, 0, "disenchanted", 4000, 0 })
end)
