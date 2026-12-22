-- The Want of a Snack and what to put on the Shopping List.
local H = require("harness")
local ns = H.loadCore()
local Shopping, Snacks = ns.Shopping, ns.Snacks

print("Shopping")

local function from(t, default) return function(id) return t[id] or default end end

H.test("only what is missing up to the Want is bought, in order", function()
  local plan = Shopping.Plan({ 1, 2, 3, 4 }, from({ 5, 20, 10 }, 0), from({ 1, 3, 12, 0 }, 0),
    from({ { name = "Flask" }, { name = "Potion" }, { name = "Squid" }, { name = "Bread" } }))
  H.eq(plan.buy, { { itemID = 1, name = "Flask", amount = 4 }, { itemID = 2, name = "Potion", amount = 17 } })
  H.eq({ plan.wanted, plan.unnamed, #plan.notSold }, { 3, 0, 0 })
  H.eq(Shopping.Text(plan.buy), "4x Flask, 17x Potion")
end)

H.test("soulbound items and items without a name stay off the list", function()
  local plan = Shopping.Plan({ 1, 2, 3 }, from({}, 5), from({}, 0),
    from({ { name = "Bound", bindType = 1 }, {}, { name = "On equip", bindType = 2 } }))
  H.eq(plan.notSold, { "Bound" })
  H.eq({ plan.unnamed, #plan.buy, plan.buy[1].itemID }, { 1, 1, 3 })
end)

H.test("the total counts what can be bought and what has no price", function()
  H.eq(Shopping.Total({ { want = 5, missing = 2, cost = 300 }, { want = 5, missing = 1 }, { want = 5, missing = 0 },
    { want = 0, missing = 0 }, { want = 3, missing = 3, notSold = true } }), { wanted = 4, buy = 2, items = 3, cost = 300, unpriced = 1 })
  H.eq({ Shopping.Money(23050), Shopping.Money(20000), Shopping.Money(4599), Shopping.Money(80), Shopping.Money(6 * 193796) },
    { "2g 30s 50c", "2g", "45s 99c", "80c", "116g 27s 76c" })
end)

H.test("the Want is kept per character, whole and within its range", function()
  local db = {}
  local store = Snacks.Open(db)
  H.eq(store:Want("Omny", 7), 0)
  H.eq(store:SetWant("Omny", 7, "20"), true)
  store:SetWant("Omny", 8, 5000)
  store:SetWant("Omny", 9, 3.7)
  H.eq({ store:Want("Omny", 7), store:Want("Omny", 8), store:Want("Omny", 9), store:Want("Bonk", 7) }, { 20, 999, 3, 0 })
  store:SetWant("Omny", 7, 0)
  H.eq(db.characters.Omny.want[7], nil)
  H.eq({ store:SetWant(nil, 7, 1), store:SetWant("Omny", 7, "x") }, { false, false })
  db.characters.Omny.want = "broken"
  H.eq(store:Want("Omny", 8), 0)
end)
