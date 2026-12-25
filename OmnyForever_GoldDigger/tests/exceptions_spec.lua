-- Item Exceptions: an item that is ignored or always worth its vendor price.
local H = require("harness")
local ns = H.loadCore()
local Exceptions, ItemValue, Session, Sessions, Hoard = ns.Exceptions, ns.ItemValue, ns.Session, ns.Sessions, ns.Hoard

io.write("Exceptions\n")

local SCROLL, CLOTH = 4424, 14047
local function prices(rule) return { vendor = 10, auction = 100, bind = 0, exception = rule } end

H.test("the exceptions are kept per account, broken ones dropped, listed by name", function()
  local db = { exceptions = { [1] = { rule = "nonsense" }, [2] = "x", y = { rule = "ignore" }, [3] = { rule = "vendor" } } }
  local ex = Exceptions.Open(db)
  H.eq(db.exceptions, { [3] = { rule = "vendor" } })
  H.eq(ex:Set(SCROLL, "ignore", "|cffffffff|Hitem:4424|h[A Scroll]|h|r"), true)
  H.eq(ex:Set(SCROLL, "ignore"), false, "nothing changed")
  H.eq({ ex:Rule(SCROLL), ex:Rule(3), ex:Rule(99) }, { "ignore", "vendor" })
  H.eq({ ex:List()[1].name, ex:List()[2].name }, { "A Scroll", "Item 3" })
  H.eq(ex:Set(3, "best"), false, "no such rule")
  H.eq(ex:Set(3, nil), true)
  H.eq(#ex:List(), 1)
  H.eq(Exceptions.Open({}):List(), {})
end)

H.test("ignored is worth 0, vendor never the auction price", function()
  H.eq({ ItemValue.Of(prices(), 2) }, { 200, "auction" })
  H.eq({ ItemValue.Of(prices("vendor"), 2) }, { 20, "vendor" })
  H.eq({ ItemValue.Of(prices("ignore"), 2) }, { 0, "ignored" })
end)

H.test("a current Session values that item again at once, a saved one at a Reprice", function()
  local db = {}
  local sessions = Sessions.Open(db)
  local function farm(who)
    sessions:Start(who, "Felwood", 0)
    sessions:AddItem(who, { id = SCROLL, count = 2 }, prices(), 10)
    sessions:AddItem(who, { id = CLOTH, count = 1 }, prices(), 10)
  end
  farm("A Saved"); sessions:Stop("A Saved", 100)
  farm("B Running")
  farm("C Paused"); sessions:Pause("C Paused", 50)
  sessions:Except(SCROLL, prices("ignore"))
  local running = db.current["B Running"]
  H.eq({ Session.Haul(running), Session.Haul(db.current["C Paused"]), Session.Haul(db.saved[1]) }, { 100, 100, 300 })
  H.eq({ running.repricedAt, Session.ItemCount(running) }, { nil, 3 }, "no Reprice, still looted")
  H.eq(running.recent[1].value, 0, "the Loot Burst's line, too")
  sessions:Reprice(function(id) return prices(id == SCROLL and "ignore" or nil) end, 200)
  H.eq(Session.Haul(db.saved[1]), 100)
  sessions:Except(SCROLL, prices())
  H.eq(Session.Haul(running), 300, "taken back")
  sessions:Except(SCROLL, nil)
  H.eq(Session.Haul(running), 300, "the client does not know it: as it was")
end)

H.test("an ignored item stays among the items, at the end, and in no part of the split", function()
  local s = Session.Start(0, {})
  Session.AddItem(s, { id = SCROLL, count = 1 }, prices("ignore"), 1)
  Session.AddItem(s, { id = 5, count = 1 }, nil, 1)
  Session.AddItem(s, { id = 6, count = 1 }, { vendor = 0 }, 1)
  local ids = {}
  for i, row in ipairs(Session.ItemRows(s)) do ids[i] = row.id end
  H.eq(ids, { 6, 5, SCROLL })
  H.eq(Session.Split(s), { money = 0, vendor = 0, auction = 0 })
  H.eq(Session.Pending(s), { [5] = true }, "it waits for no price")
end)

H.test("the Hoard leaves an ignored item out and counts it, a soulbound one too", function()
  local view = Hoard.View({ { character = "A", bags = { { id = SCROLL, count = 3, bound = true }, { id = CLOTH, count = 1 } }, mail = { { id = SCROLL, count = 1 } } } },
    function(id) return prices(id == SCROLL and "ignore" or nil) end)
  H.eq({ view.total, #view.items, view.ignored, view.worthless }, { 100, 1, 1, 0 })
  H.eq(view.ignoredItems, { { id = SCROLL, name = "", bags = 3, bank = 0, mail = 1, count = 4 } }, "listed once, with where it lies")
end)

H.test("the ignored items of the Hoard are by name and follow the filter", function()
  local function stack(id, name, count) return { id = id, link = "|cnIQ1:|Hitem:" .. id .. "|h[" .. name .. "]|h|r", count = count } end
  local holders = { { character = "A", bags = { stack(1, "Pelt", 2) }, bank = { stack(2, "Claw", 1) }, mail = {} },
    { character = "B", bags = { stack(1, "Pelt", 5) }, mail = {} } }
  local function names(only)
    local list = {}
    for i, row in ipairs(Hoard.View(holders, function() return prices("ignore") end, only).ignoredItems) do list[i] = row.name .. row.count end
    return list
  end
  H.eq(names(), { "Claw1", "Pelt7" })
  H.eq(names({ character = "A" }), { "Claw1", "Pelt2" })
  H.eq(names({ character = "A", place = "bags" }), { "Pelt2" })
  H.eq(names({ place = "mail" }), {})
end)

H.test("the exceptions can be listed for one rule", function()
  local list = ns.Exceptions.Open({ exceptions = { [1] = { rule = "ignore" }, [2] = { rule = "vendor" }, [3] = { rule = "ignore" } } })
  H.eq({ #list:List(), #list:List("ignore"), #list:List("vendor") }, { 3, 2, 1 })
  H.eq(list:List("vendor")[1].id, 2)
end)
