-- Core/Pass.lua: one Yoink of a loot window, round by round until the
-- window closes.
local H = require("harness")
local ns = H.loadCore()
local Pass = ns.Pass

print("Pass")

local SOLO = { bop = "group", inGroup = false, master = false, threshold = 2, bagsFull = false }
local GROUP = { bop = "group", inGroup = true, master = false, threshold = 2, bagsFull = false }
local function boe(i) return { slot = i, kind = "item", quality = 2, bind = 2 } end
local function bop(i) return { slot = i, kind = "item", quality = 3, bind = 1 } end
local function money(i) return { slot = i, kind = "money" } end

H.test("the first round takes every slot, last to first", function()
  local plan = Pass.New():Round({ money(1), boe(2), boe(3) }, SOLO)
  H.eq(plan.take, { 3, 2, 1 })
  H.eq(plan.left, {})
  H.eq(plan.reveal, false)
end)

H.test("a BoP item in a group is Left Behind and the window shows; the rest is taken", function()
  local plan = Pass.New():Round({ bop(1), boe(2) }, GROUP)
  H.eq(plan.take, { 2 })
  H.eq(plan.left, { { slot = 1, reason = "bop" } })
  H.eq(plan.reveal, true)
end)

H.test("a slot still there in the next round is looted again", function()
  local pass = Pass.New()
  pass:Round({ boe(1), boe(2) }, SOLO)
  local plan = pass:Round({ boe(2) }, SOLO)
  H.eq(plan.take, { 2 })
  H.eq(plan.done, false)
end)

H.test("a slot still there after MAX_TRIES loots is a leftover: Left Behind, the window shows", function()
  local pass = Pass.New(2)
  pass:Round({ boe(1) }, SOLO)
  pass:Round({ boe(1) }, SOLO)
  local plan = pass:Round({ boe(1) }, SOLO)
  H.eq(plan.take, {})
  H.eq(plan.left, { { slot = 1, reason = "stuck" } })
  H.eq(plan.reveal, true)
  H.eq(plan.done, true)
end)

H.test("an empty window is done with nothing to show", function()
  local plan = Pass.New():Round({}, SOLO)
  H.eq(plan, { take = {}, wait = {}, left = {}, reveal = false, mail = false, done = true })
end)

H.test("mail: everything left stays for the mail, nothing else", function()
  local function mailed(i) return { slot = i, kind = "item", quality = 3, bind = 1, mail = {} } end
  H.eq(Pass.New():Round({ mailed(1), boe(2) }, SOLO).mail, true)
  local never = boe(3)
  never.id = 7
  H.eq(Pass.New():Round({ mailed(1), never }, { bop = "off", never = { [7] = true } }).mail, false)
end)

H.test("bags full in a later round: the items left are Left Behind, money still taken", function()
  local pass = Pass.New()
  pass:Round({ money(1), boe(2), boe(3) }, SOLO)
  local full = { bop = "group", inGroup = false, master = false, threshold = 2, bagsFull = true }
  local plan = pass:Round({ money(1), boe(2) }, full)
  H.eq(plan.take, { 1 })
  H.eq(plan.left, { { slot = 2, reason = "full" } })
end)

H.test("a locked slot waits: not looted, not shown yet, the pass is not done", function()
  local plan = Pass.New():Round({ { slot = 1, kind = "item", quality = 2, bind = 2, locked = true }, boe(2) }, SOLO)
  H.eq(plan.take, { 2 })
  H.eq(plan.wait, { 1 })
  H.eq(plan.left, {})
  H.eq(plan.reveal, false)
  local later = Pass.New():Round({ { slot = 1, kind = "item", quality = 2, bind = 2, locked = true } }, SOLO)
  H.eq(later.done, false)
end)

H.test("what a Round Left Behind is told with its slot, item and reason", function()
  local slots = { money(1), { slot = 2, kind = "item", id = 9467, quality = 3, bind = 2 }, boe(3),
    { slot = 4, kind = "item", quality = 3, bind = 2 } } -- slot 4: an item the client gave no link for
  local plan = { left = { { slot = 2, reason = "never" }, { slot = 4, reason = "never" }, { slot = 9, reason = "bop" } } }
  H.eq(Pass.Left(slots, plan), { { slot = 2, id = 9467, reason = "never" } })
  H.eq(Pass.Left(slots, { left = {} }), {})
  H.eq(Pass.Left(nil, nil), {})
end)
