local H = require("harness")
local ns = H.loadCore()
for _, f in ipairs({ "Spider", "Deals", "Daily", "Book" }) do
  if not ns[f] then assert(loadfile("Core/" .. f .. ".lua"))("OmnyForever_Arcade", ns) end
end
local Book, Solitaire, Spider, Daily = ns.Book, ns.Solitaire, ns.Spider, ns.Daily

print("Book")

local function fresh(solitaire) OmnyArcadeDB = { solitaire = solitaire } end
local function played(draws, draw)
  local st = Solitaire.Deal(7, draw)
  for _ = 1, draws do Solitaire.Draw(st) end
  return st
end

H.test("a fresh book: defaults, nothing saved", function()
  fresh()
  H.eq({ Book.Variant(), Book.Option("faces"), Book.Option("clock") }, { "k1", "classic", true })
  H.eq(Book.Record("s4"), { played = 0, won = 0 })
  H.ok(Book.Game("klondike") == nil and Book.Game("spider") == nil and Book.Game("daily") == nil and Book.Daily(1) == nil
    and not Book.DailyOpen(1))
  H.eq(#Book.VARIANTS, 5)
end)

H.test("before the login nothing breaks and nothing is written", function()
  OmnyArcadeDB = nil
  Book.SetVariant("s2")
  Book.SetOption("clock", false)
  H.eq({ Book.Variant(), Book.Option("clock"), Book.Record("k1").played }, { "k1", true, 0 })
  H.ok(OmnyArcadeDB == nil)
end)

H.test("variant and options are kept, nonsense is not", function()
  fresh()
  Book.SetVariant("s2")
  Book.SetVariant("freecell")
  Book.SetOption("faces", "four")
  Book.SetOption("clock", false)
  Book.SetOption("vegas", true)
  H.eq({ Book.Variant(), Book.Option("faces"), Book.Option("clock") }, { "s2", "four", false })
  H.ok(OmnyArcadeDB.solitaire.options.vegas == nil)
  OmnyArcadeDB.solitaire.options.faces, OmnyArcadeDB.solitaire.variant = "gold", 3
  H.eq({ Book.Option("faces"), Book.Variant() }, { "classic", "k1" })
end)

H.test("old data: the open game becomes the Klondike save, the results go to k1", function()
  local text = Solitaire.Save(played(3))
  fresh({ game = text, secs = 61.5, counted = true, played = 9, won = 4, bestMoves = 120, bestTime = 200.5,
    days = { ["20261222"] = { moves = 130, secs = 300 } } })
  H.eq(Book.Game("klondike"), { variant = "k1", home = 0, total = 52, moves = 3, secs = 61.5 })
  H.eq(Book.Record("k1"), { played = 9, won = 4, bestMoves = 120, bestTime = 200.5 })
  H.eq(Book.Slot("klondike").counted, true)
  local d = OmnyArcadeDB.solitaire
  H.ok(d.game == nil and d.days == nil and d.played == nil and d.secs == nil and d.v == 2)
  Book.Played("k1") -- not taken over a second time
  H.eq({ Book.Record("k1").played, Book.Game("klondike").moves }, { 10, 3 })
end)

H.test("old data: an open old daily goes on as a normal game", function()
  fresh({ game = Solitaire.Save(played(1)), secs = 5, counted = true, day = "20261222", played = 1 })
  H.eq(Book.Game("klondike").moves, 1)
  H.ok(Book.Slot("daily") == nil and OmnyArcadeDB.solitaire.day == nil and Book.Slot("klondike").number == nil)
end)

H.test("old data: broken or finished games are dropped", function()
  fresh({ game = "junk", played = 2 })
  H.ok(Book.Slot("klondike") == nil and Book.Game("klondike") == nil)
  H.eq(Book.Record("k1").played, 2)
  fresh({}) -- a book opened once, never played
  H.eq(Book.Record("k1").played, 0)
end)

H.test("a save per kind, none touches another", function()
  fresh()
  local spider = Spider.Deal(5, 2)
  Spider.Row(spider)
  Book.Put("klondike", { variant = "k3", game = Solitaire.Save(played(2, 3)), secs = 10 })
  Book.Put("spider", { variant = "s2", game = Spider.Save(spider), secs = 20 })
  Book.Put("daily", { variant = "k1", number = 4, game = Solitaire.Save(played(5)), secs = 30 })
  H.eq({ Book.Game("klondike").moves, Book.Game("spider").moves, Book.Game("daily").moves }, { 2, 1, 5 })
  H.eq({ Book.Game("klondike").variant, Book.Board("klondike").draw, Book.Game("spider").total, Book.Board("spider").suits },
    { "k3", 3, 104, 2 })
  Book.Put("spider", nil)
  H.ok(Book.Game("spider") == nil and Book.Game("klondike") and Book.DailyOpen(4) and not Book.DailyOpen(5))
end)

H.test("a deal without a move is no game under way; a broken save is none", function()
  fresh()
  Book.Put("klondike", { variant = "k1", game = Solitaire.Save(played(0)), secs = 0 })
  H.ok(Book.Board("klondike") ~= nil and Book.Game("klondike") == nil)
  Book.Put("klondike", { variant = "s1", game = Solitaire.Save(played(1)) })
  H.ok(Book.Game("klondike") == nil, "a Spider variant in the Klondike place")
  Book.Put("spider", { variant = "s1", game = Solitaire.Save(played(1)) })
  H.ok(Book.Game("spider") == nil, "a Klondike board in the Spider place")
end)

H.test("results per variant: played, won, the bests on their own", function()
  fresh()
  Book.Played("s1")
  Book.Played("s1")
  H.eq({ Book.Solved("s1", 100, 300) }, { false, false })
  H.eq({ Book.Solved("s1", 120, 250) }, { false, true })
  H.eq({ Book.Solved("s1", 90, 400) }, { true, false })
  H.eq(Book.Record("s1"), { played = 2, won = 3, bestMoves = 90, bestTime = 250 })
  H.eq(Book.Record("s2"), { played = 0, won = 0 })
end)

H.test("the daily: the first solution counts, also when a later one is better", function()
  fresh()
  Book.Put("daily", { variant = "k1", number = 3, game = Solitaire.Save(played(5)), secs = 30 })
  H.ok(Book.DailyOpen(3))
  H.eq(Book.DailySolved(3, 180, 400.9), true)
  H.eq(Book.DailySolved(3, 100, 60), false)
  H.eq(Book.Daily(3), { moves = 180, secs = 400 })
  H.ok(not Book.DailyOpen(3), "practice is not under way")
  H.eq(Book.Record("k1"), { played = 0, won = 0 })
end)

H.test("60 daily results are kept, across the new year", function()
  fresh()
  local day = 1797984000 -- 2026-12-23, number 1
  for i = 0, 69 do Book.DailySolved(Daily.Number(day + i * 86400), 100 + i, 60) end -- into March 2027
  local n = 0
  for _ in pairs(OmnyArcadeDB.solitaire.daily) do n = n + 1 end
  H.eq(n, 60)
  H.ok(Book.Daily(10) == nil and Book.Daily(11).moves == 110 and Book.Daily(70).moves == 169)
  local newYear = Daily.Number(1798761600)
  H.eq(newYear, 10)
  fresh()
  Book.DailySolved(newYear - 1, 150, 60)
  Book.DailySolved(newYear, 151, 60)
  H.eq({ Book.Daily(newYear - 1).moves, Book.Daily(newYear).moves }, { 150, 151 })
end)

H.test("what no game can have written is cleaned out once, the rest stays", function()
  local daily = Solitaire.Save(played(5))
  fresh({ v = 2, variant = {}, options = { faces = "gold", solvable = "yes", safe = true, [3] = 1 },
    results = { k1 = { played = "7", won = 1, bestMoves = 0, bestTime = "x" }, s1 = 4, freecell = { played = 1 } },
    daily = { { moves = 123 }, true, { moves = "150", secs = 80 }, old = { moves = 111, secs = 4 }, [4.5] = { moves = 1, secs = 1 } },
    saves = { klondike = 5, spider = { variant = "s1", game = "junk" }, daily = { number = "6", game = daily, secs = "x", counted = 1 }, chess = {} } })
  H.eq({ Book.Variant(), Book.Option("faces"), OmnyArcadeDB.solitaire.options.safe == nil }, { "k1", "classic", true })
  H.eq(Book.Record("k1"), { played = 7, won = 1 })
  H.eq(Book.Record("s1"), { played = 0, won = 0 })
  local d = OmnyArcadeDB.solitaire
  H.eq({ d.results.freecell, d.options[3], d.saves.klondike, d.saves.spider, d.saves.chess }, {})
  H.ok(Book.Daily(1) == nil and Book.Daily(2) == nil and d.daily.old == nil and d.daily[4] == nil)
  H.eq(Book.Daily(3), { moves = 150, secs = 80 })
  H.ok(Book.DailyOpen(6) and Book.Slot("daily").secs == 0 and Book.Slot("daily").counted == nil)
  H.eq({ Book.DailySolved(1, 111, 12), Book.DailySolved(2, 112, 12), Book.DailySolved(3, 1, 1) }, { true, true, false })
end)

H.test("before 0.5.0 two options stood in the settings: they become the last choice for a new deal", function()
  fresh({ v = 2, options = { faces = "four", solvable = false, safe = true }, saves = { klondike = { variant = "k1", game = Solitaire.Save(played(1)) } } })
  H.eq({ Book.Option("faces"), Book.Slot("klondike").safe }, { "four", true })
  H.eq(ns.Setup.Chosen("klondike"), { solvable = 0, safe = 1, move = 0 })
  H.eq(Book.Slot("spider"), nil)
  ns.Setup.Choose("klondike", "safe", 0)
  Book.Variant()
  H.eq(ns.Setup.Chosen("klondike"), { solvable = 0, safe = 0, move = 0 })
end)

H.test("old counters as texts are numbers after the cleaning", function()
  fresh({ played = "7", won = 1 })
  H.eq(Book.Record("k1"), { played = 7, won = 1 })
  Book.Played("k1")
  H.eq(Book.Record("k1").played, 8)
end)

H.test("a save under other rules than its variant's is none", function()
  fresh({ v = 2, saves = { daily = { variant = "k3", number = 1, game = Solitaire.Save(played(1, 3)) },
    klondike = { variant = "k1", game = Solitaire.Save(played(1, 3)) }, spider = { variant = "s1", game = Spider.Save(Spider.Deal(5, 2)) } } })
  H.ok(Book.Slot("daily") == nil and Book.Slot("klondike") == nil and Book.Slot("spider") == nil)
  local st = Spider.Deal(5, 1)
  st.tab[3][#st.tab[3]].up = false
  Book.Put("spider", { variant = "s1", game = Spider.Save(st) })
  H.ok(Book.Board("spider") == nil, "a column that ends face down")
end)

OmnyArcadeDB = nil
