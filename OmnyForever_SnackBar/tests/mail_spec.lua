-- Which stacks go into a mail.
local H = require("harness")
local ns = H.loadCore()
local Mail, Shopping = ns.Mail, ns.Shopping

print("Mail")

local function stack(slot, itemID, count) return { bag = 0, slot = slot, itemID = itemID, count = count } end
local function slots(plan)
  local list = {}
  for i, p in ipairs(plan.picks) do list[i] = p.stack.slot .. ":" .. p.amount .. (p.split and " split" or "") end
  return table.concat(list, ", ")
end

H.test("whole stacks go first, the rest comes off the smallest bigger one", function()
  local plan = Mail.Pick({ { itemID = 1, amount = 13 } }, { stack(1, 1, 5), stack(2, 1, 4), stack(3, 1, 5), stack(4, 1, 5), stack(5, 2, 5) }, 12)
  H.eq(slots(plan), "1:5, 3:5, 2:3 split")
  H.eq({ plan.items, plan.later, plan.short }, { 13, 0, 0 })
  H.eq(slots(Mail.Pick({ { itemID = 1, amount = 2 } }, { stack(1, 1, 20), stack(2, 1, 3) }, 12)), "2:2 split")
end)

H.test("never more than the mail holds or than asked for", function()
  local stacks = {}
  for i = 1, 14 do stacks[i] = stack(i, 1, 5) end
  local plan = Mail.Pick({ { itemID = 1, amount = 80 } }, stacks, 12)
  H.eq({ #plan.picks, plan.items, plan.later, plan.short }, { 12, 60, 10, 10 })
  local more = Mail.Pick({ { itemID = 1, amount = 12 } }, stacks, 9, { [1] = 10 })
  H.eq({ slots(more), more.items }, { "14:2 split", 2 })
  H.eq(#Mail.Pick({ { itemID = 1, amount = 12 } }, stacks, 9, { [1] = 12 }).picks, 0)
end)

H.test("the receivers are those with something to send, in order", function()
  local row = Shopping.WorkAll({ itemID = 1, parts = { { name = "Me", want = 0, owned = 9, me = true },
    { name = "A", want = 0, owned = 0 }, { name = "B", want = 5, owned = 0 }, { name = "C", want = 9, owned = 0 } } })
  H.eq(Mail.Receivers({ row }), { { name = "B", needs = { { itemID = 1, amount = 5 } } }, { name = "C", needs = { { itemID = 1, amount = 4 } } } })
  H.eq(Mail.Receivers({ { itemID = 1, send = 3 }, { itemID = 2, send = 0 } }, "B"), { { name = "B", needs = { { itemID = 1, amount = 3 } } } })
end)
