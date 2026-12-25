-- What a saved Session's Places and Sources say to the farmer: Haul and
-- Rate per Place, the short ones folded into "On the way", and the value of
-- each Source ("Loot from").
local H = require("harness")
local ns = H.loadCore()
local Session, Breakdown = ns.Session, ns.Breakdown

io.write("Breakdown\n")

local GLEN = { zone = "Felwood", subzone = "Jadefire Glen" }
local RUN = { zone = "Felwood", subzone = "Jadefire Run" }
local ROAD = { zone = "Felwood", subzone = "Road" }
local CLOTH, LEATHER, ORE = 14047, 8170, 10620

-- A saved Session: 30 min at the Glen, 10 at the Run, 1 on the road; satyrs
-- (named and not), skinning, a vein.
local function farmed()
  local s = Session.Start(0, { place = GLEN })
  Session.AddItem(s, { id = CLOTH, count = 10, link = "[Runecloth]" }, { vendor = 100 }, 10)
  Session.AddItem(s, { id = LEATHER, count = 2 }, { vendor = 50 }, 20)
  Session.AddMoney(s, 500, 30)
  Session.Credit(s, { kind = "mob", id = 7105, name = "Jadefire Satyr" }, false, { looted = 3, money = 500, item = CLOTH, count = 8 })
  Session.Credit(s, { kind = "gather", id = 7105 }, false, { looted = 2, item = LEATHER, count = 2 })
  Session.Move(s, ROAD, 1800)
  Session.Move(s, RUN, 1860)
  Session.Credit(s, { kind = "mob", id = 7106 }, true, { looted = 1, item = CLOTH, count = 2 })
  Session.Stop(s, 2460)
  return s
end

H.test("each Place gets the Haul looted there and its Rate; short ones and those without loot are On the way", function()
  local b = Breakdown.Places(farmed(), 9999)
  H.eq(#b.rows, 2)
  H.eq({ b.rows[1].subzone, b.rows[1].seconds, b.rows[1].haul, b.rows[1].rate }, { "Jadefire Glen", 1800, 1400, 2800 })
  H.eq({ b.rows[2].subzone, b.rows[2].seconds, b.rows[2].haul, b.rows[2].rate }, { "Jadefire Run", 600, 200, 1200 })
  H.eq({ b.onTheWay.seconds, b.onTheWay.places, b.onTheWay.haul }, { 60, 1, 0 })
end)

H.test("a Place with less than 3 minutes shows no Rate", function()
  local s = Session.Start(0, { place = GLEN })
  Session.AddMoney(s, 100, 10)
  Session.Credit(s, { kind = "mob", id = 1 }, false, { looted = 1, money = 100 })
  Session.Stop(s, 150)
  local b = Breakdown.Places(s, 9999)
  H.eq({ #b.rows, b.rows[1].seconds, b.rows[1].rate, b.onTheWay }, { 1, 150, nil, nil })
end)

H.test("Loot from: one row per Source over all Places and groups, the most valuable first, with its value each", function()
  local rows = Breakdown.LootFrom(farmed())
  H.eq(#rows, 3)
  H.eq({ rows[1].kind, rows[1].id, rows[1].name, rows[1].looted, rows[1].value, rows[1].each, rows[1].group },
    { "mob", 7105, "Jadefire Satyr", 3, 1300, 433, false })
  H.eq({ rows[2].kind, rows[2].value, rows[2].group, rows[2].topLink }, { "mob", 200, true, "[Runecloth]" })
  H.eq({ rows[3].kind, rows[3].value, rows[3].each }, { "gather", 100, 50 })
end)

H.test("a Source's name comes from the name book when the Session has none", function()
  local rows = Breakdown.LootFrom(farmed(), function(kind, id) return kind == "mob" and id == 7106 and "Jadefire Rogue" or nil end)
  H.eq(rows[2].name, "Jadefire Rogue")
end)

H.test("a sure name goes before the one the Session kept, an unsure one after it", function()
  local function first(sure) return Breakdown.LootFrom(farmed(), function(_, id) return id == 7105 and "Teufelswaldsatyr" or nil, sure end)[1].name end
  H.eq({ first(true), first(false) }, { "Teufelswaldsatyr", "Jadefire Satyr" })
end)

H.test("a Source's label: its name; an NPC without one by its ID and its most valuable item; an object by its item", function()
  H.eq(Breakdown.Label({ kind = "mob", id = 7105, name = "Jadefire Satyr", topLink = "[Runecloth]" }), "Jadefire Satyr")
  H.eq(Breakdown.Label({ kind = "mob", id = 7267, topLink = "[Embrace of the Lycan]" }), "Unknown boss 7267 \194\183 Embrace of the Lycan")
  H.eq(Breakdown.Label({ kind = "mob", id = 7267 }), "Unknown boss 7267")
  H.eq(Breakdown.Label({ kind = "gather", id = 9097, topLink = "[Runecloth]" }), "Unknown mob 9097 \194\183 Runecloth")
  H.eq(Breakdown.Label({ kind = "object", id = 324, topLink = "[Mithril Ore]" }), "Mithril Ore")
  H.eq(Breakdown.Label({ kind = "object", id = 324 }), "Object 324")
  H.eq(Breakdown.Label({ kind = "hidden" }), "Loot in the instance")
  H.eq(Breakdown.Label({ kind = "share" }), "Group money")
  H.eq(Breakdown.Label({ kind = "roll" }), "Won rolls")
end)

H.test("an item not valued yet leaves its Source unvalued, not worth 0", function()
  local s = Session.Start(0, { place = GLEN })
  Session.AddItem(s, { id = ORE, count = 2 }, nil, 10)
  Session.Credit(s, { kind = "object", id = 324 }, false, { looted = 1, item = ORE, count = 2 })
  local rows = Breakdown.LootFrom(s)
  H.eq({ rows[1].value, rows[1].unvalued }, { 0, true })
end)

H.test("a Session from before 0.14.0 has neither Places nor Sources", function()
  local s = { state = "stopped", banked = 600, money = 100, items = {} }
  H.eq({ #Breakdown.Places(s, 0).rows, #Breakdown.LootFrom(s), Breakdown.Recorded(s) }, { 0, 0, false })
  H.eq(Breakdown.Recorded(farmed()), true)
end)
