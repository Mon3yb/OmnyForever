local H = require("harness")
local test, eq = H.test, H.eq

local CARROT, SEAL, A, B = 11122, 13209, 1001, 1002

local function card(slot, baseline, result, equipped)
  local core = H.loadCore()
  result = result or {}
  result.decidedBy = result.decidedBy or {}
  result.restoring = result.restoring or {}
  result.missing = result.missing or {}
  return core.BaselineView.Card(slot, baseline, result, equipped or {}, {})
end

print("Baseline view")

test("a slot without an entry is not known yet", function()
  eq(card(13, {}).kind, "unknown")
end)

test("an empty entry says nothing comes back", function()
  eq(card(13, { [13] = false }).kind, "empty")
end)

test("the Baseline item in its slot is worn now", function()
  eq(card(13, { [13] = A }, {}, { [13] = A }), { kind = "worn", itemID = A, text = "Worn now" })
end)

test("a slot a Situation decides says the item comes back when it ends", function()
  local c = card(13, { [13] = A }, { decidedBy = { [13] = "Mounted" } }, { [13] = CARROT })
  eq(c.kind, "situation")
  eq(c.text, "Comes back when Mounted ends")
end)

test("a Baseline item on its way back is coming back", function()
  eq(card(13, { [13] = A }, { restoring = { [13] = A } }, { [13] = CARROT }).kind, "coming")
end)

test("a missing Baseline item is marked missing", function()
  local c = card(14, { [14] = B }, { missing = { [14] = B } }, { [14] = SEAL })
  eq(c.kind, "missing")
  eq(c.text, "Missing: not in your bags. Comes back once it is.")
end)

test("anything else waits (worn next door, next to a two-handed weapon)", function()
  eq(card(17, { [17] = 2002 }, {}, { [16] = 6256 }).kind, "waiting")
end)
