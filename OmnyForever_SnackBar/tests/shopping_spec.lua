-- The Want of a Snack and what to put on the Shopping List.
local H = require("harness")
local ns = H.loadCore()
local Shopping, Snacks = ns.Shopping, ns.Snacks

print("Shopping")

local function row(t)
  t.want, t.bags, t.bank = t.want or 0, t.bags or 0, t.bank or 0
  return Shopping.Work(t)
end

H.test("only what is missing up to the Want is bought, in order", function()
  local plan = Shopping.Plan({ row({ itemID = 1, name = "Flask", want = 5, bags = 1 }),
    row({ itemID = 2, name = "Potion", want = 20, bags = 1, bank = 2 }), row({ itemID = 3, name = "Squid", want = 10, bags = 12 }),
    row({ itemID = 4, name = "Bread" }) })
  H.eq(plan.buy, { { itemID = 1, name = "Flask", amount = 4 }, { itemID = 2, name = "Potion", amount = 17 } })
  H.eq({ plan.wanted, plan.unnamed, #plan.notSold, #plan.send }, { 3, 0, 0, 0 })
  H.eq(Shopping.Text(plan.buy), "4x Flask, 17x Potion")
end)

H.test("soulbound items and items without a name stay off the list", function()
  local plan = Shopping.Plan({ row({ itemID = 1, name = "Bound", bindType = 1, want = 5, spare = 9 }), row({ itemID = 2, want = 5 }),
    row({ itemID = 3, name = "On equip", bindType = 2, want = 5 }) })
  H.eq(plan.notSold, { "Bound" })
  H.eq({ plan.unnamed, #plan.buy, plan.buy[1].itemID, #plan.send }, { 1, 1, 3, 0 })
end)

H.test("what is spare here is mailed first, the rest is bought", function()
  local some = row({ itemID = 1, name = "Potion", want = 30, bags = 4, bank = 6, spare = 8, price = 100 })
  H.eq({ some.missing, some.send, some.buy, some.cost }, { 20, 8, 12, 1200 })
  local all = row({ itemID = 2, name = "Flask", want = 5, spare = 38, price = 100 })
  H.eq({ all.send, all.buy, tostring(all.cost) }, { 5, 0, "nil" })
  local plan = Shopping.Plan({ some, all })
  H.eq({ Shopping.Text(plan.send), Shopping.Text(plan.buy) }, { "8x Potion, 5x Flask", "12x Potion" })
  H.eq(Shopping.Total({ some, all }), { wanted = 2, buy = 1, items = 12, send = 13, cost = 1200, unpriced = 0 })
end)

H.test("the total counts what can be bought and what has no price", function()
  H.eq(Shopping.Total({ row({ want = 5, bags = 3, price = 150 }), row({ want = 5, bags = 4 }), row({ want = 5, bags = 5 }), row({}),
    row({ want = 3, bindType = 1 }) }), { wanted = 4, buy = 2, items = 3, send = 0, cost = 300, unpriced = 1 })
  H.eq({ Shopping.Money(23050), Shopping.Money(20000), Shopping.Money(4599), Shopping.Money(80), Shopping.Money(6 * 193796) },
    { "2g 30s 50c", "2g", "45s 99c", "80c", "116g 27s 76c" })
end)

H.test("the other characters are those with a Snack in a Setup", function()
  local store = Snacks.Open({})
  store:Add("Omny", 1)
  store:Add("Zed", 1)
  store:Add("Bonk", 1)
  store:SetWant("Empty", 1, 5)
  H.eq(store:OtherCharacters("Omny"), { "Bonk", "Zed" })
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
