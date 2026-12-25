local H = require("harness")
local ns = H.loadCore()
local Names = ns.Names

local function book(db, locale) return Names.Open(db, locale) end

H.test("the name of an NPC, and whether it is still to be asked for again", function()
  local n = book({ names = { [1] = "Fluffy" } }, "enUS")
  n:Learn(3, "Bear")
  H.eq({ n:Of(3) }, { "Bear", true })
  H.eq({ n:Of(1) }, { "Fluffy", false })
  H.eq(n:Of(4), nil)
  n:Answer(1, "Wolf", 0)
  H.eq({ n:Of(1) }, { "Wolf", true })
end)

H.test("learning a name: kept in the saved book, a newer one replaces it", function()
  local db = {}
  local n = book(db, "enUS")
  n:Learn(5, "Bear"); n:Learn(5, "Big Bear"); n:Learn(nil, "x"); n:Learn(6, nil)
  H.eq(db.names, { [5] = "Big Bear" })
end)

H.test("a full book takes no new NPC, but a new name of one it has", function()
  local db = {}
  local n = book(db, "enUS")
  n.max = 1
  n:Learn(5, "Bear"); n:Learn(6, "Crab"); n:Learn(5, "Big Bear")
  H.eq(db.names, { [5] = "Big Bear" })
end)

H.test("a book of no or another language is asked again, name by name, none lost before", function()
  local db = { names = { [3] = "Rex", [4] = "Krabbe" } }
  local n = book(db, "enUS")
  H.eq({ db.namesLocale, db.namesStale }, { "enUS", { [3] = true, [4] = true } })
  H.eq(n:Next(0), 3)
  n:Answer(3, "Bear", 0)
  H.eq({ db.names[3], db.namesStale }, { "Bear", { [4] = true } })
  -- a logout before the rest was asked
  n = book(db, "enUS")
  H.eq({ n:Next(0), (n:Of(4)) }, { 4, "Krabbe" })
  n:Answer(4, "Crab", 0)
  H.eq({ db.names, db.namesStale }, { { [3] = "Bear", [4] = "Crab" }, nil })
  H.eq(book(db, "enUS"):Next(0), nil, "asked once, not at every login")
end)

H.test("a name learned from a unit needs no question any more", function()
  local db = { names = { [3] = "Rex" } }
  local n = book(db, "enUS")
  n:Learn(3, "Rex")
  H.eq({ db.namesStale, n:Next(0) }, {})
end)

H.test("a full book: a looted NPC it has no room for is asked for once in a load, not at every window", function()
  local n = book({}, "enUS")
  n.max = 0
  n:Want(7); n:Answer(7, "Crab", 0); n:Want(7)
  H.eq({ n:Waiting(), (n:Of(7)) }, { 0 })
end)

H.test("only an NPC without a name is asked for, once in the queue", function()
  local n = book({ names = { [3] = "Bear" }, namesLocale = "enUS" }, "enUS")
  n:Want(3); n:Want(7); n:Want(7); n:Want("x")
  H.eq(n:Waiting(), 1)
  H.eq(n:Next(0), 7)
  n:Answer(7, "Crab", 0)
  H.eq({ n:Waiting(), (n:Of(7)) }, { 0, "Crab" })
end)

H.test("what was looted now goes before the names asked again", function()
  local n = book({ names = { [3] = "Rex", [4] = "Tom" } }, "enUS")
  n:Want(9)
  H.eq(n:Next(0), 9)
end)

H.test("no answer: asked again later, three times in all, others in between", function()
  local n = book({}, "enUS")
  n:Want(8); n:Want(7) -- the last looted first
  H.eq(n:Next(0), 7); n:Answer(7, nil, 0)
  H.eq(n:Next(0), 8); n:Answer(8, "Crab", 0)
  H.eq(n:Next(Names.AGAIN[1] - 1), nil, "not yet")
  H.eq(n:Next(Names.AGAIN[1]), 7); n:Answer(7, nil, 10)
  H.eq(n:Next(10 + Names.AGAIN[2]), 7); n:Answer(7, nil, 40)
  H.eq({ n:Waiting(), n.given }, { 0, 1 })
  n:Want(7)
  H.eq(n:Next(1000), nil, "not again in this load")
end)

H.test("what the client hides is counted and tried again like no answer", function()
  local n = book({}, "enUS")
  n:Want(7); n:Next(0); n:Answer(7, nil, 0, "secret")
  H.eq({ n.secret, n.named, n:Waiting() }, { 1, 0, 1 })
end)

H.test("damaged saved data starts an empty book", function()
  local db = { names = "x", namesStale = 5 }
  book(db, "enUS"):Learn(3, "Bear")
  H.eq(db.names, { [3] = "Bear" })
end)
