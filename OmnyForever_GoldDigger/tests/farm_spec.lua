-- What a Session farmed: its legs, the guess for old Sessions, the runs, the
-- Farms with their usual Rate, what the player put right.
local H = require("harness")
local ns = H.loadCore()
local Session, Farm = ns.Session, ns.Farm

io.write("Farm\n")

local LUCK = 100000 -- 10g
local TANARIS, ZF, STRAT = { zone = "Tanaris" }, { zone = "Zul'Farrak" }, { zone = "Stratholme" }
local THEKA, BARON = 7272, 10440
local nextItem = 0

local function loot(s, from, group, id, count, vendor, at, place)
  Session.AddItem(s, { id = id, count = count }, { vendor = vendor }, at)
  Session.Credit(s, from, group, { looted = 1, item = id, count = count }, place)
end

-- Started in Tanaris, three minutes on the way, then 27 in Zul'Farrak with two runs.
local function evening()
  local s = Session.Start(0, { zone = "Tanaris", place = TANARIS })
  Session.Move(s, ZF, 180)
  for run = 1, 2 do
    loot(s, { kind = "mob", id = THEKA }, false, 100 + run, 1, 5000, 200 * run)
    Session.Credit(s, { kind = "gather", id = THEKA }, false, { looted = 1 })
  end
  loot(s, { kind = "mob", id = 5 }, false, 200, 10, 1000, 900)
  Session.Stop(s, 1800)
  return s
end

H.test("a Session is what its loot fell in, not where it was started; bosses count the runs", function()
  local r = Farm.Read(evening(), 1800, LUCK)
  H.eq(#r.legs, 1)
  H.eq({ r.legs[1].place, r.legs[1].group, r.legs[1].time, r.legs[1].haul, r.legs[1].runs }, { "Zul'Farrak", false, 1800, 20000, 2 })
  H.eq({ r.way, r.boxes, r.recorded }, { 0, nil, true })
end)

local function tour()
  local s = Session.Start(0, { zone = "Tanaris", place = ZF })
  loot(s, { kind = "mob", id = THEKA }, false, 1, 1, 30000, 10)
  Session.Move(s, TANARIS, 600)
  Session.Move(s, STRAT, 800)
  loot(s, { kind = "mob", id = BARON }, true, 2, 1, 150000, 900)
  loot(s, { kind = "mob", id = BARON }, true, 3, 1, 20000, 900)
  for _ = 1, 6 do loot(s, { kind = "container", id = 77 }, true, 4, 1, 1000, 950) end
  Session.Stop(s, 2000)
  return s
end

H.test("two dungeons are two legs, the way between them and the boxes opened belong to neither", function()
  local s = tour()
  local book = Farm.Book({ s }, LUCK)
  local r = book.of[s]
  H.eq({ r.name, r.group, r.runs, r.way }, { "2 dungeons", nil, 3, 200 })
  H.eq({ r.legs[1].place, r.legs[1].time, r.legs[1].haul, r.legs[1].group }, { "Zul'Farrak", 600, 30000, false })
  H.eq({ r.legs[2].place, r.legs[2].time, r.legs[2].haul, r.legs[2].luck, r.legs[2].group }, { "Stratholme", 1200, 170000, 150000, true })
  H.eq(r.boxes, { count = 6, value = 6000 })
  H.eq(#book.farms, 2)
end)

H.test("the usual Rate leaves out lucky finds and spans every Session of a Farm", function()
  local a, b = evening(), evening()
  Session.AddItem(b, { id = 9, count = 1 }, { vendor = 0 }, 0) -- stopped: nothing is added
  b.items[#b.items + 1] = { id = 9, count = 1, value = 500000, source = "auction" }
  local book = Farm.Book({ a, b }, LUCK)
  local f = book.farms[1]
  H.eq({ f.place, f.group, f.sessions, f.time, f.haul, f.luck, f.rate }, { "Zul'Farrak", false, 2, 3600, 540000, 500000, 40000 })
  H.eq({ f.runs, f.runTime, f.runHaul }, { 4, 900, 10000 })
  H.eq(book.byKey["Zul'Farrak|alone"], f)
end)

local function old(zone, ids, money)
  local s = Session.Start(0, { zone = zone })
  for _, id in ipairs(ids) do Session.AddItem(s, { id = id, count = 1 }, { vendor = 100 }, 10) end
  Session.Stop(s, 1200)
  s.places, s.sources = {}, {}
  s.money = money or 0
  return s
end

H.test("an old Session is guessed from its loot, and told apart from a sure one", function()
  local new, right = evening(), old("Zul'Farrak", { 301, 302, 303 })
  local wrong = old("Tanaris", { 101, 200, 301, 302, 999 })
  local other = old("Felwood", { 101, 200, 301, 998, 999 })
  local few = old("Tanaris", { 101, 200 })
  local book = Farm.Book({ new, right, wrong, other, few }, LUCK)
  H.eq(book.of[wrong].guess, { place = "Zul'Farrak", hits = 4, of = 5, from = "Tanaris" })
  H.eq({ book.of[wrong].name, book.of[wrong].group }, { "Zul'Farrak", false })
  H.eq({ book.of[right].name, book.of[right].guess }, { "Zul'Farrak", nil })
  H.eq({ book.of[other].name, book.of[other].guess, book.of[other].group }, { "Felwood", nil, nil })
  H.eq({ book.of[few].name, book.of[few].guess }, { "Tanaris", nil })
end)

H.test("a short Session where the old ones were started does not make them sure", function()
  local tanaris = Session.Start(0, { zone = "Tanaris", place = TANARIS })
  loot(tanaris, { kind = "mob", id = 5 }, false, 999, 1, 100, 10)
  Session.Stop(tanaris, 60)
  local wrong, there = old("Tanaris", { 101, 200, 301, 302, 999 }), old("Tanaris", { 999, 998, 997, 996, 995 })
  local book = Farm.Book({ evening(), old("Zul'Farrak", { 101, 301, 302 }), tanaris, wrong, there }, LUCK)
  H.eq(book.of[wrong].guess, { place = "Zul'Farrak", hits = 4, of = 5, from = "Tanaris" })
  H.eq({ book.of[there].name, book.of[there].guess }, { "Tanaris", nil }, "one that fits there stays there")
end)

H.test("on a tour a few boxes count where they were opened, and what fell on the way is told", function()
  local s = Session.Start(0, { zone = "Zul'Farrak", place = ZF })
  loot(s, { kind = "mob", id = THEKA }, false, 1, 1, 1000, 10)
  loot(s, { kind = "container", id = 9 }, false, 2, 1, 300, 20)
  Session.Move(s, TANARIS, 600)
  loot(s, { kind = "mob", id = 5 }, false, 3, 1, 50, 610)
  Session.Move(s, STRAT, 700)
  loot(s, { kind = "mob", id = BARON }, true, 4, 1, 2000, 710)
  Session.Stop(s, 1300)
  local r = Farm.Book({ s }, LUCK).of[s]
  H.eq({ #r.legs, r.legs[1].haul, r.legs[2].haul, r.boxes, r.way, r.wayHaul }, { 2, 1300, 2000, nil, 100, 50 })
end)

H.test("the player puts a Farm right; it is kept on the Session and can be taken back", function()
  local s = old("Tanaris", { 1, 2, 3 })
  Farm.Fix(s, "  Zul'Farrak ", true)
  H.eq(s.farm, { name = "Zul'Farrak", group = true })
  local book = Farm.Book({ s }, LUCK)
  H.eq({ book.of[s].name, book.of[s].group, book.of[s].fixed }, { "Zul'Farrak", true, true })
  Farm.Fix(s, "  ")
  H.eq(s.farm, nil)
end)

H.test("a Session with little time anywhere is where most of its loot fell", function()
  local s = Session.Start(0, { zone = "Tanaris", place = TANARIS })
  Session.Move(s, ZF, 100)
  loot(s, { kind = "mob", id = 5 }, true, 1, 1, 100, 110)
  Session.Stop(s, 200)
  local r = Farm.Book({ s }, LUCK).of[s]
  H.eq({ r.name, r.group, r.time }, { "Zul'Farrak", true, 200 })
end)

H.test("the running Session: on the way until something is looted or a dungeon entered", function()
  local book = Farm.Book({ evening() }, LUCK)
  local s = Session.Start(0, { zone = "Tanaris", place = TANARIS })
  local r = Farm.Live(s, 60, LUCK, book, false)
  H.eq({ r.name, r.onTheWay, r.usual }, { "Tanaris", true, nil })
  Session.Move(s, ZF, 100)
  r = Farm.Live(s, 110, LUCK, book, true)
  H.eq({ r.name, r.onTheWay }, { "Zul'Farrak", nil })
  r = Farm.Live(s, 110, LUCK, book, true, true)
  H.eq({ r.group, r.usual }, { true, nil }, "in a group it is another Farm, before the first loot, too")
  loot(s, { kind = "mob", id = THEKA }, false, 1, 1, 100, 120)
  r = Farm.Live(s, 130, LUCK, book, true)
  H.eq({ r.name, r.group, r.runs, r.usual }, { "Zul'Farrak", false, 1, 40000 })
end)

H.test("the choices for a Farm: what it is read as, where it was started, then the others", function()
  local new, wrong = evening(), old("Tanaris", { 101, 102, 200 })
  local far = old("Felwood", { 7 })
  local book = Farm.Book({ new, wrong, far }, LUCK)
  H.eq(Farm.Choices(wrong, book, 9), { "Tanaris", "Zul'Farrak", "Felwood" })
  H.eq(Farm.Choices(wrong, book, 2), { "Tanaris", "Zul'Farrak" })
end)

H.test("Sessions sort by Farm from A to Z and by time", function()
  local db = {}
  local sessions = ns.Sessions.Open(db)
  local a, b = old("Zangarmarsh", {}), old("Azshara", {})
  a.banked = 5
  db.saved[1], db.saved[2] = a, b
  sessions:SortBy("farm")
  local function zone(s) return s.zone end
  H.eq(sessions:Sorted(zone)[1].zone, "Azshara")
  sessions:SortBy("farm")
  H.eq(sessions:Sorted(zone)[1].zone, "Zangarmarsh")
  sessions:SortBy("time")
  H.eq(sessions:Sorted(zone)[1].zone, "Azshara")
end)
