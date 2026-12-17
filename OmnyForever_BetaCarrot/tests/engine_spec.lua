local H = require("harness")
local test, eq, pick = H.test, H.eq, H.pick

local CARROT, SEAL, RUNE, MARK = 11122, 13209, 19812, 23206
local A, B = 1001, 1002 -- trinkets the player wears

-- Builds a snapshot with sensible defaults; `o` overrides fields.
local function snap(o)
  o = o or {}
  return {
    paused = o.paused or false,
    now = o.now or 0,
    settings = {
      order = o.order,
      assignments = o.assignments or { Mounted = { [13] = CARROT } },
    },
    world = o.world or {},
    equipped = o.equipped or { [13] = A, [14] = B },
    bags = o.bags or { [CARROT] = true, [SEAL] = true },
    twoHanded = o.twoHanded,
    loading = o.loading,
  }
end

local function newEngine(remembered)
  return H.loadCore().Engine.new(remembered)
end

local function evaluate(o, engine)
  engine = engine or newEngine()
  return engine:Evaluate(snap(o)), engine
end

print("Engine")

test("mounting equips the Carrot on a Stick into Trinket Slot 1", function()
  local r = evaluate({ world = { mounted = true } })
  eq(r.active, { "Mounted" })
  eq(r.actions, { { kind = "equip", slot = 13, itemID = CARROT } })
  eq(r.decidedBy, { [13] = "Mounted" })
end)

test("a flight path does not count as Mounted", function()
  local r = evaluate({ world = { mounted = true, onTaxi = true } })
  eq(r.active, {})
  eq(r.actions, {})
end)

test("Stratholme, Scholomance and Naxxramas are an Undead Area (by instance ID)", function()
  eq(evaluate({ world = { instanceType = "party", instanceID = 329 } }).active, { "UndeadArea", "Dungeon" })
  eq(evaluate({ world = { instanceType = "party", instanceID = 289 } }).active, { "UndeadArea", "Dungeon" })
  eq(evaluate({ world = { instanceType = "raid", instanceID = 533 } }).active, { "UndeadArea", "Raid" })
end)

test("Undead Area falls back to the zone name when no instance ID is known", function()
  eq(evaluate({ world = { instanceType = "party", zoneText = "Scholomance" } }).active, { "UndeadArea", "Dungeon" })
end)

test("other instances are only Raid or Dungeon", function()
  eq(evaluate({ world = { instanceType = "raid", instanceID = 409 } }).active, { "Raid" })
  eq(evaluate({ world = { instanceType = "party", instanceID = 230 } }).active, { "Dungeon" })
end)

test("each Trinket Slot is decided by the highest active Situation that is not Unchanged", function()
  local assignments = {
    Mounted = { [13] = CARROT },             -- slot 2 Unchanged
    UndeadArea = { [13] = SEAL, [14] = RUNE },
  }
  local r = evaluate({
    world = { mounted = true, instanceType = "party", instanceID = 329 },
    assignments = assignments, bags = { [CARROT] = true, [SEAL] = true, [RUNE] = true },
  })
  eq(r.resolved, { [13] = CARROT, [14] = RUNE })
end)

test("Unchanged everywhere leaves the Trinket Slot alone", function()
  local r = evaluate({ assignments = { Mounted = { [13] = CARROT } }, world = {} })
  eq(r.resolved, {})
  eq(r.actions, {})
end)

test("an item already in the other Trinket Slot is moved by exchanging the slots", function()
  -- Carrot sits in slot 2, Mounted wants it in slot 1.
  local r = evaluate({ world = { mounted = true }, equipped = { [13] = A, [14] = CARROT }, bags = {} })
  eq(r.actions, { { kind = "swapSlots", slots = { 13, 14 } } })
end)

test("after an exchange the remaining slot is filled from the bags", function()
  local r = evaluate({
    world = { mounted = true },
    assignments = { Mounted = { [13] = A, [14] = SEAL } },
    equipped = { [13] = B, [14] = A }, bags = { [SEAL] = true },
  })
  eq(r.actions, { { kind = "swapSlots", slots = { 13, 14 } }, { kind = "equip", slot = 14, itemID = SEAL } })
end)

test("the same item is never requested for both Trinket Slots (higher Priority wins)", function()
  -- Mounted wants the Carrot in slot 2, Undead Area (lower) wants it in slot 1.
  local r = evaluate({
    world = { mounted = true, instanceType = "party", instanceID = 329 },
    assignments = { Mounted = { [14] = CARROT }, UndeadArea = { [13] = CARROT, [14] = B } },
    equipped = { [13] = A, [14] = B },
  })
  eq(r.resolved, { [14] = CARROT })
  eq(r.actions, { { kind = "equip", slot = 14, itemID = CARROT } })
end)

test("the same item set for both slots by one Situation goes to slot 1", function()
  local r = evaluate({ world = { mounted = true }, assignments = { Mounted = { [13] = SEAL, [14] = SEAL } } })
  eq(r.resolved, { [13] = SEAL })
end)

test("a trinket that is not in the bags leaves the slot unchanged and is reported once", function()
  local engine = newEngine()
  local r1 = evaluate({ world = { mounted = true }, bags = {} }, engine)
  eq(r1.actions, {})
  eq(r1.notices, { { kind = "missing", itemID = CARROT } })
  local r2 = evaluate({ world = { mounted = true }, bags = {} }, engine)
  eq(r2.notices, {}, "no spam on the next evaluation")
end)

test("a missing trinket is reported again after it has been found in between", function()
  local engine = newEngine()
  evaluate({ world = { mounted = true }, bags = {} }, engine)
  evaluate({ world = { mounted = true }, bags = { [CARROT] = true } }, engine)
  local r = evaluate({ world = { mounted = true }, bags = {} }, engine)
  eq(r.notices, { { kind = "missing", itemID = CARROT } })
end)

test("in combat a required swap becomes a Pending Swap with one notice", function()
  local engine = newEngine()
  local fight = { inCombat = true, mounted = true }
  local r1 = evaluate({ world = fight }, engine)
  eq(r1.actions, {})
  eq(r1.pending, { stillEquipped = { A }, wanted = { CARROT } })
  eq(r1.notices, { { kind = "pending", stillEquipped = { A }, wanted = { CARROT } } })
  local r2 = evaluate({ world = fight }, engine)
  eq(r2.pending, { stillEquipped = { A }, wanted = { CARROT } })
  eq(r2.notices, {}, "same Pending Swap is not announced twice")
end)

test("the Pending Swap is carried out when combat ends", function()
  local engine = newEngine()
  evaluate({ world = { inCombat = true, mounted = true } }, engine)
  local r = evaluate({ world = { mounted = true } }, engine)
  eq(r.actions, { { kind = "equip", slot = 13, itemID = CARROT } })
  eq(r.pending, nil)
  eq(r.notices, { { kind = "pendingDone" } })
end)

test("a Pending Swap that is no longer needed is dropped silently", function()
  local engine = newEngine()
  evaluate({ world = { inCombat = true, mounted = true } }, engine)
  local r = evaluate({ world = { inCombat = true } }, engine)
  eq(r.pending, nil)
  eq(r.notices, {})
  eq(r.actions, {})
end)

test("while Paused nothing is swapped", function()
  local r = evaluate({ paused = true, world = { mounted = true } })
  eq(r.actions, {})
  eq(r.pending, nil)
  eq(r.active, { "Mounted" }, "Situations are still reported for the tooltip")
end)

test("a Pending Swap does not promise trinkets that are missing", function()
  local r = evaluate({
    world = { inCombat = true, mounted = true },
    assignments = { Mounted = { [13] = CARROT, [14] = SEAL } },
    equipped = { [13] = A, [14] = B }, bags = { [SEAL] = true },
  })
  eq(r.pending, { stillEquipped = { B }, wanted = { SEAL } })
end)

test("issued actions are not repeated while the equipment change is still in flight", function()
  local engine = newEngine()
  local r1 = evaluate({ world = { mounted = true }, now = 10 }, engine)
  eq(#r1.actions, 1)
  local r2 = evaluate({ world = { mounted = true }, now = 10.5 }, engine)
  eq(r2.actions, {}, "same state shortly after: wait for the server")
  local r3 = evaluate({ world = { mounted = true }, now = 13 }, engine)
  eq(r3.actions, { { kind = "equip", slot = 13, itemID = CARROT } }, "retry after the grace period")
end)

test("a changed situation is acted on immediately even while a change is in flight", function()
  local engine = newEngine()
  evaluate({ world = { mounted = true }, now = 10 }, engine)
  local r = evaluate({ world = {}, equipped = { [13] = CARROT, [14] = B }, bags = { [A] = true }, now = 10.2 }, engine)
  eq(r.actions, { { kind = "equip", slot = 13, itemID = A } })
end)

test("a missing trinket is not reported again just because it was not requested in between", function()
  local engine = newEngine()
  evaluate({ world = { mounted = true }, bags = {} }, engine) -- reported
  evaluate({ world = {}, bags = {} }, engine)                  -- dismounted
  local r = evaluate({ world = { mounted = true }, bags = {} }, engine)
  eq(r.notices, {})
end)

test("while the equipment is busy nothing is issued and the swap follows right after", function()
  local engine = newEngine()
  local s = snap({ world = { mounted = true }, now = 10 })
  s.busy = true
  eq(engine:Evaluate(s).actions, {})
  local r = evaluate({ world = { mounted = true }, now = 10.5 }, engine)
  eq(r.actions, { { kind = "equip", slot = 13, itemID = CARROT } })
end)

print("Priority")

test("with Dungeon moved above Mounted, mounting in a dungeon keeps the Dungeon trinkets", function()
  local order = { "Fishing", "Mining", "Herbalism", "Skinning", "Dungeon", "Desert", "Mounted",
    "UndeadArea", "Raid" }
  local r = evaluate({
    order = order,
    world = { mounted = true, instanceType = "party" },
    assignments = { Mounted = { [13] = CARROT }, Dungeon = { [13] = A, [14] = B } },
  })
  eq(r.active, { "Dungeon", "Mounted" })
  eq(r.resolved, { [13] = A, [14] = B })
  eq(r.actions, {})
end)

test("a Situation moved above Mounted still leaves its Unchanged slots to Mounted", function()
  local order = { "Fishing", "Mining", "Herbalism", "Skinning", "Dungeon", "Desert", "Mounted",
    "UndeadArea", "Raid" }
  local r = evaluate({
    order = order,
    world = { mounted = true, instanceType = "party" },
    assignments = { Mounted = { [13] = CARROT }, Dungeon = {} },
  })
  eq(r.resolved, { [13] = CARROT })
end)

-- Free Slots and Remembered Items ------------------------------------------------

print("Free Slots and Remembered Items")

test("a trinket put on by hand in a Free Slot stays, even one another Situation assigns", function()
  -- The 2.4.0 bug: Open World swapped Trinket 2 back because Undead Area assigns the Seal.
  local assignments = { Mounted = { [13] = CARROT }, UndeadArea = { [14] = SEAL } }
  local engine = newEngine()
  evaluate({ assignments = assignments }, engine)
  local r = evaluate({ assignments = assignments, equipped = { [13] = A, [14] = SEAL }, bags = { [B] = true } }, engine)
  eq(r.resolved, {})
  eq(r.actions, {})
  eq(r.notices, {})
end)

test("while Mounted decides Trinket 1, a trinket put into Trinket 2 by hand stays", function()
  local engine = newEngine()
  evaluate({ world = { mounted = true }, equipped = { [13] = CARROT, [14] = B }, bags = { [A] = true } }, engine)
  local r = evaluate({ world = { mounted = true }, equipped = { [13] = CARROT, [14] = A }, bags = { [B] = true } }, engine)
  eq(r.actions, {})
  eq(r.handOverrides, {})
end)

test("dismounting brings back what was in the slot before the Carrot came", function()
  local remembered = {}
  local engine = newEngine(remembered)
  evaluate({ world = { mounted = true } }, engine)
  eq(pick(remembered, 13, 14), { [13] = A, [14] = B }, "Trinket 1 from before the Carrot; Trinket 2 learned as worn")
  local r = evaluate({ equipped = { [13] = CARROT, [14] = B }, bags = { [A] = true }, now = 5 }, engine)
  eq(r.actions, { { kind = "equip", slot = 13, itemID = A } })
  eq(r.restoring, { [13] = A })
  evaluate({ equipped = { [13] = A, [14] = B }, bags = { [CARROT] = true }, now = 6 }, engine)
  eq(remembered[13], A, "it stays the Baseline once it is back")
end)

test("a Situation that ends while its item is still on the way still brings the Remembered Item back", function()
  local remembered = {}
  local engine = newEngine(remembered)
  evaluate({ world = { mounted = true }, now = 1 }, engine) -- Carrot issued, A remembered
  -- Dismounted 0.3 s later: the slot still shows A (locked), the Carrot has not arrived.
  local s = snap({ equipped = { [13] = A, [14] = B }, now = 1.3 })
  s.busy = true
  eq(engine:Evaluate(s).actions, {})
  eq(remembered[13], A, "the Baseline stays while the Carrot is still on its way")
  local r = evaluate({ equipped = { [13] = CARROT, [14] = B }, bags = { [A] = true }, now = 1.6 }, engine)
  eq(r.actions, { { kind = "equip", slot = 13, itemID = A } })
end)

test("an issued change that never arrives leaves the Baseline as it is", function()
  local remembered = {}
  local engine = newEngine(remembered)
  evaluate({ world = { mounted = true }, now = 1 }, engine)
  evaluate({ equipped = { [13] = A, [14] = B }, now = 1.3 }, engine)
  local r = evaluate({ equipped = { [13] = A, [14] = B }, now = 5 }, engine) -- the server never confirmed it
  eq(r.actions, {})
  eq(pick(remembered, 13, 14), { [13] = A, [14] = B })
end)

test("a later Situation in the same slot does not replace the Remembered Item", function()
  local remembered = {}
  local engine = newEngine(remembered)
  local order = { "UndeadArea", "Mounted" }
  local assignments = { Mounted = { [13] = CARROT }, UndeadArea = { [13] = SEAL } }
  evaluate({ order = order, assignments = assignments, world = { mounted = true } }, engine)
  local r1 = evaluate({ order = order, assignments = assignments,
    world = { mounted = true, instanceType = "party", instanceID = 329 },
    equipped = { [13] = CARROT, [14] = B }, bags = { [A] = true, [SEAL] = true }, now = 5 }, engine)
  eq(r1.actions, { { kind = "equip", slot = 13, itemID = SEAL } })
  eq(remembered[13], A)
  local r2 = evaluate({ order = order, assignments = assignments,
    equipped = { [13] = SEAL, [14] = B }, bags = { [A] = true, [CARROT] = true }, now = 10 }, engine)
  eq(r2.actions, { { kind = "equip", slot = 13, itemID = A } })
end)

test("an empty slot is remembered as empty: the Situation's item stays when it ends", function()
  local remembered = {}
  local engine = newEngine(remembered)
  evaluate({ world = { mounted = true }, equipped = { [14] = B } }, engine)
  eq(remembered[13], false)
  local r = evaluate({ equipped = { [13] = CARROT, [14] = B }, now = 5 }, engine)
  eq(r.actions, {})
  eq(remembered[13], false, "stays empty in the Baseline: the Carrot stays")
end)

test("a hand change in a Free Slot wins over its Remembered Item", function()
  local remembered = {}
  local engine = newEngine(remembered)
  local assignments = { Mounted = { [14] = A } } -- moves A from Trinket 1 to Trinket 2
  local r1 = evaluate({ assignments = assignments, world = { mounted = true }, bags = {} }, engine)
  eq(r1.actions, { { kind = "swapSlots", slots = { 13, 14 } } })
  eq(pick(remembered, 13, 14), { [13] = A, [14] = B })
  local r2 = evaluate({ assignments = assignments, world = { mounted = true },
    equipped = { [13] = B, [14] = A }, bags = {}, now = 5 }, engine)
  eq(r2.actions, {}, "Trinket 1 waits: its Remembered Item is in use next door")
  local r3 = evaluate({ assignments = assignments, world = { mounted = true },
    equipped = { [13] = SEAL, [14] = A }, bags = { [B] = true }, now = 6 }, engine)
  eq(r3.actions, {})
  eq(pick(remembered, 13, 14), { [13] = SEAL, [14] = B }, "the Seal put on by hand is Trinket 1's Baseline now")
  local r4 = evaluate({ assignments = assignments, equipped = { [13] = SEAL, [14] = A }, bags = { [B] = true }, now = 7 }, engine)
  eq(r4.actions, { { kind = "equip", slot = 14, itemID = B } })
end)

test("Remembered Items in both Trinket Slots come back with one exchange", function()
  local r = evaluate({ assignments = {}, equipped = { [13] = B, [14] = A }, bags = {} }, newEngine({ [13] = A, [14] = B }))
  eq(r.actions, { { kind = "swapSlots", slots = { 13, 14 } } })
end)

test("a Baseline item that is gone is reported once, kept, and the slot stays as it is", function()
  local remembered = { [13] = A }
  local engine = newEngine(remembered)
  local r1 = evaluate({ equipped = { [13] = CARROT, [14] = B }, bags = {} }, engine)
  eq(r1.actions, {})
  eq(r1.notices, { { kind = "baselineMissing", slot = 13, itemID = A } })
  eq(r1.missing, { [13] = A })
  eq(remembered[13], A, "kept in the Baseline")
  local r2 = evaluate({ equipped = { [13] = CARROT, [14] = B }, bags = {} }, engine)
  eq(r2.notices, {})
  local back = evaluate({ equipped = { [13] = CARROT, [14] = B }, bags = { [A] = true } }, engine)
  eq(back.actions, { { kind = "equip", slot = 13, itemID = A } }, "it comes back once it is in the bags again")
end)

test("a Baseline item the player wears in the other Free Slot is left there", function()
  local remembered = { [13] = A }
  local r = evaluate({ equipped = { [13] = CARROT, [14] = A }, bags = {} }, newEngine(remembered))
  eq(r.actions, {})
  eq(r.notices, {})
  eq(r.missing, {})
end)

test("in combat a Remembered Item waits as a Pending Swap", function()
  local r = evaluate({ world = { inCombat = true }, equipped = { [13] = CARROT, [14] = B }, bags = { [A] = true } },
    newEngine({ [13] = A }))
  eq(r.actions, {})
  eq(r.pending, { stillEquipped = { CARROT }, wanted = { A } })
end)

test("a two-handed Main Hand keeps the Remembered Off Hand waiting", function()
  local POLE, SWORD, SHIELD = 6256, 2001, 2002
  local remembered = { [16] = SWORD, [17] = SHIELD }
  local engine = newEngine(remembered)
  local r1 = evaluate({ assignments = { Fishing = { [16] = POLE } }, world = { fishingPole = true },
    equipped = { [16] = POLE }, bags = { [SWORD] = true, [SHIELD] = true }, twoHanded = { [POLE] = true } }, engine)
  eq(r1.actions, {})
  local r2 = evaluate({ assignments = { Fishing = { [16] = POLE } }, world = { fishingPole = false },
    equipped = { [16] = POLE }, bags = { [SWORD] = true, [SHIELD] = true }, twoHanded = { [POLE] = true }, now = 5 }, engine)
  eq(r2.actions, { { kind = "equip", slot = 16, itemID = SWORD }, { kind = "equip", slot = 17, itemID = SHIELD } })
end)

test("equipping a two-handed weapon remembers the Off Hand it pushes off", function()
  local POLE, SWORD, SHIELD = 6256, 2001, 2002
  local remembered = {}
  local engine = newEngine(remembered)
  local o = { order = { "Mounted" }, assignments = { Mounted = { [16] = POLE } }, world = { mounted = true },
    equipped = { [16] = SWORD, [17] = SHIELD }, bags = { [POLE] = true }, twoHanded = { [POLE] = true } }
  evaluate(o, engine)
  eq(pick(remembered, 16, 17), { [16] = SWORD, [17] = SHIELD })
end)

test("a change made while Paused counts as a change by hand when BetaCarrot resumes", function()
  local remembered = {}
  local engine = newEngine(remembered)
  evaluate({ world = { mounted = true } }, engine) -- Carrot comes, A remembered
  evaluate({ world = { mounted = true }, equipped = { [13] = CARROT, [14] = B }, bags = { [A] = true }, now = 5 }, engine)
  evaluate({ paused = true, world = { mounted = true }, equipped = { [13] = CARROT, [14] = B }, now = 6 }, engine)
  evaluate({ paused = true, equipped = { [13] = SEAL, [14] = B }, now = 7 }, engine)
  local r = evaluate({ equipped = { [13] = SEAL, [14] = B }, bags = { [A] = true, [CARROT] = true }, now = 8 }, engine)
  eq(r.actions, {})
  eq(remembered[13], SEAL, "the Seal is Trinket 1's Baseline now")
end)

test("resuming without a change brings the Remembered Item back", function()
  local engine = newEngine()
  evaluate({ world = { mounted = true } }, engine)
  evaluate({ world = { mounted = true }, equipped = { [13] = CARROT, [14] = B }, bags = { [A] = true }, now = 5 }, engine)
  evaluate({ paused = true, equipped = { [13] = CARROT, [14] = B }, now = 6 }, engine)
  local r = evaluate({ equipped = { [13] = CARROT, [14] = B }, bags = { [A] = true }, now = 8 }, engine)
  eq(r.actions, { { kind = "equip", slot = 13, itemID = A } })
end)

-- Hand Override -----------------------------------------------------------------

print("Hand Override")

local SCHOLO = { instanceType = "party", instanceID = 289 }
local UNDEAD = { UndeadArea = { [13] = SEAL } }

-- An engine that has put the Undead Area equipment on (SEAL in slot 1, A remembered).
local function inScholo()
  local engine = newEngine()
  evaluate({ world = {}, assignments = UNDEAD }, engine)
  evaluate({ world = SCHOLO, assignments = UNDEAD, now = 1 }, engine)
  evaluate({ world = SCHOLO, assignments = UNDEAD, equipped = { [13] = SEAL, [14] = B }, bags = { [A] = true }, now = 2 }, engine)
  return engine
end

test("an item put on by hand in a slot a Situation decides is kept (Hand Override)", function()
  local engine = inScholo()
  local r = evaluate({ world = SCHOLO, assignments = UNDEAD, equipped = { [13] = MARK, [14] = B }, bags = { [SEAL] = true, [A] = true } }, engine)
  eq(r.actions, {})
  eq(r.resolved[13], MARK)
  eq(r.handOverrides, { [13] = MARK })
  eq(r.notices, { { kind = "handOverride", slot = 13, itemID = MARK, situation = "UndeadArea" } })
end)

test("the Hand Override lasts across evaluations and combat without new notices", function()
  local engine = inScholo()
  local hand = { [13] = MARK, [14] = B }
  evaluate({ world = SCHOLO, assignments = UNDEAD, equipped = hand, bags = { [SEAL] = true } }, engine)
  local inCombat = { instanceType = "party", instanceID = 289, inCombat = true }
  local r1 = evaluate({ world = inCombat, assignments = UNDEAD, equipped = hand, bags = { [SEAL] = true } }, engine)
  eq(r1.pending, nil)
  local r2 = evaluate({ world = SCHOLO, assignments = UNDEAD, equipped = hand, bags = { [SEAL] = true }, now = 60 }, engine)
  eq(r2.actions, {})
  eq(r2.notices, {})
end)

test("when its Situation ends, the Hand Override ends and the Remembered Item comes back", function()
  local engine = inScholo()
  local hand = { [13] = MARK, [14] = B }
  evaluate({ world = SCHOLO, assignments = UNDEAD, equipped = hand, bags = { [SEAL] = true, [A] = true } }, engine)
  local r = evaluate({ world = {}, assignments = UNDEAD, equipped = hand, bags = { [SEAL] = true, [A] = true } }, engine)
  eq(r.actions, { { kind = "equip", slot = 13, itemID = A } })
  eq(r.handOverrides, {})
  -- Back in Scholomance the configured item comes back.
  local r2 = evaluate({ world = SCHOLO, assignments = UNDEAD, equipped = { [13] = A, [14] = B },
    bags = { [SEAL] = true, [MARK] = true }, now = 10 }, engine)
  eq(r2.actions, { { kind = "equip", slot = 13, itemID = SEAL } })
end)

test("changing the deciding Assignment ends the Hand Override", function()
  local engine = inScholo()
  local hand = { [13] = MARK, [14] = B }
  evaluate({ world = SCHOLO, assignments = UNDEAD, equipped = hand, bags = { [SEAL] = true } }, engine)
  local changed = { UndeadArea = { [13] = RUNE } }
  local r = evaluate({ world = SCHOLO, assignments = changed, equipped = hand, bags = { [SEAL] = true, [RUNE] = true } }, engine)
  eq(r.actions, { { kind = "equip", slot = 13, itemID = RUNE } })
end)

test("putting the configured item back by hand ends the Hand Override", function()
  local engine = inScholo()
  evaluate({ world = SCHOLO, assignments = UNDEAD, equipped = { [13] = MARK, [14] = B }, bags = { [SEAL] = true } }, engine)
  evaluate({ world = SCHOLO, assignments = UNDEAD, equipped = { [13] = SEAL, [14] = B }, bags = { [MARK] = true } }, engine)
  -- Same hand item again later: a fresh Hand Override with a fresh notice.
  local r = evaluate({ world = SCHOLO, assignments = UNDEAD, equipped = { [13] = MARK, [14] = B }, bags = { [SEAL] = true } }, engine)
  eq(r.actions, {})
  eq(r.notices, { { kind = "handOverride", slot = 13, itemID = MARK, situation = "UndeadArea" } })
end)

test("our own swap into a Situation is not taken for a Hand Override", function()
  local engine = newEngine()
  evaluate({ world = {}, assignments = UNDEAD }, engine)
  local r1 = evaluate({ world = SCHOLO, assignments = UNDEAD, bags = { [SEAL] = true } }, engine)
  eq(r1.actions, { { kind = "equip", slot = 13, itemID = SEAL } })
  local r2 = evaluate({ world = SCHOLO, assignments = UNDEAD, equipped = { [13] = SEAL, [14] = B }, bags = { [A] = true } }, engine)
  eq(r2.handOverrides, {})
  eq(r2.notices, {})
end)

test("the partner slot never takes the item kept by hand", function()
  local assignments = { UndeadArea = { [13] = SEAL, [14] = MARK } }
  local engine = newEngine()
  evaluate({ world = SCHOLO, assignments = assignments, equipped = { [13] = SEAL, [14] = RUNE } }, engine)
  -- MARK put into slot 1 by hand; Undead Area wants MARK in slot 2.
  local r = evaluate({ world = SCHOLO, assignments = assignments, equipped = { [13] = MARK, [14] = RUNE }, bags = { [SEAL] = true } }, engine)
  eq(r.handOverrides[13], MARK)
  eq(r.actions, {})
end)

test("ClearHandOverrides brings the configured item back and keeps the Remembered Items", function()
  local engine = inScholo()
  local hand = { [13] = MARK, [14] = B }
  evaluate({ world = SCHOLO, assignments = UNDEAD, equipped = hand, bags = { [SEAL] = true } }, engine)
  engine:ClearHandOverrides()
  local r = evaluate({ world = SCHOLO, assignments = UNDEAD, equipped = hand, bags = { [SEAL] = true } }, engine)
  eq(r.actions, { { kind = "equip", slot = 13, itemID = SEAL } })
  eq(r.notices, {}, "a cleared Hand Override is not detected again")
  local out = evaluate({ world = {}, assignments = UNDEAD, equipped = { [13] = SEAL, [14] = B }, bags = { [A] = true }, now = 10 }, engine)
  eq(out.actions, { { kind = "equip", slot = 13, itemID = A } })
end)

test("pausing drops Hand Overrides", function()
  local engine = inScholo()
  local hand = { [13] = MARK, [14] = B }
  evaluate({ world = SCHOLO, assignments = UNDEAD, equipped = hand, bags = { [SEAL] = true } }, engine)
  evaluate({ paused = true, world = SCHOLO, assignments = UNDEAD, equipped = hand }, engine)
  local r = evaluate({ world = SCHOLO, assignments = UNDEAD, equipped = hand, bags = { [SEAL] = true } }, engine)
  eq(r.actions, { { kind = "equip", slot = 13, itemID = SEAL } })
end)

-- Loading -------------------------------------------------------------------------

print("Loading")

-- The 3.0.1 bug: Scholomance -> Stratholme, and the Undead Area trinket stayed on
-- outside. Right after a loading screen one snapshot saw no map (Undead Area
-- not active, the slot free) and empty bags or empty slots.
local IRONFORGE = { instanceType = "none", mapID = 1455 }

test("a loading snapshot with empty bags does not forget the Remembered Item", function()
  local engine = inScholo()
  local r = evaluate({ loading = true, world = {}, assignments = UNDEAD, equipped = { [13] = SEAL, [14] = B },
    bags = {}, now = 5 }, engine)
  eq(r.loading, true)
  eq(r.actions, {})
  eq(r.notices, {})
  local out = evaluate({ world = IRONFORGE, assignments = UNDEAD, equipped = { [13] = SEAL, [14] = B },
    bags = { [A] = true }, now = 8 }, engine)
  eq(out.actions, { { kind = "equip", slot = 13, itemID = A } })
end)

test("a loading snapshot with empty slots is not taken for a change by hand", function()
  local engine = inScholo()
  evaluate({ loading = true, world = {}, assignments = UNDEAD, equipped = {}, bags = {}, now = 5 }, engine)
  local out = evaluate({ world = IRONFORGE, assignments = UNDEAD, equipped = { [13] = SEAL, [14] = B },
    bags = { [A] = true }, now = 8 }, engine)
  eq(out.actions, { { kind = "equip", slot = 13, itemID = A } })
  eq(out.notices, {})
end)

test("nothing is issued while loading, the swap follows once the state is readable", function()
  local engine = newEngine()
  local r = evaluate({ loading = true, world = { mounted = true } }, engine)
  eq(r.actions, {})
  local after = evaluate({ world = { mounted = true }, now = 1 }, engine)
  eq(after.actions, { { kind = "equip", slot = 13, itemID = CARROT } })
end)

-- Baseline --------------------------------------------------------------------------

print("Baseline")

test("Free Slots without an entry learn what they hold (empty ones as empty)", function()
  local baseline = {}
  evaluate({ assignments = {}, equipped = { [13] = A, [14] = B, [1] = 2003 } }, newEngine(baseline))
  eq(baseline, { [1] = 2003, [8] = false, [10] = false, [13] = A, [14] = B, [16] = false, [17] = false })
end)

test("a trinket put on by hand in a Free Slot becomes its Baseline and comes back after a Situation", function()
  local C = 1003
  local baseline = {}
  local engine = newEngine(baseline)
  evaluate({ equipped = { [13] = A, [14] = B }, bags = { [C] = true, [CARROT] = true }, now = 0 }, engine)
  evaluate({ equipped = { [13] = C, [14] = B }, bags = { [A] = true, [CARROT] = true }, now = 1 }, engine)
  eq(baseline[13], C)
  evaluate({ world = { mounted = true }, equipped = { [13] = C, [14] = B }, bags = { [A] = true, [CARROT] = true }, now = 2 }, engine)
  local r = evaluate({ equipped = { [13] = CARROT, [14] = B }, bags = { [A] = true, [C] = true }, now = 5 }, engine)
  eq(r.actions, { { kind = "equip", slot = 13, itemID = C } })
end)

test("taking the Baseline item off by hand empties the Baseline: nothing is put back", function()
  local baseline = {}
  local engine = newEngine(baseline)
  evaluate({ equipped = { [13] = A, [14] = B }, now = 0 }, engine)
  local r = evaluate({ equipped = { [14] = B }, bags = { [A] = true }, now = 1 }, engine)
  eq(r.actions, {})
  eq(baseline[13], false)
end)

test("taking a Situation's leftover item off by hand brings the Baseline item back", function()
  local baseline = { [13] = A, [14] = B }
  local engine = newEngine(baseline)
  -- No item for Trinket 1 in the bags yet: the Carrot stays (A is in the bank).
  evaluate({ equipped = { [13] = CARROT, [14] = B }, bags = {}, now = 0 }, engine)
  local r = evaluate({ equipped = { [14] = B }, bags = { [A] = true, [CARROT] = true }, now = 1 }, engine)
  eq(r.actions, { { kind = "equip", slot = 13, itemID = A } })
  eq(baseline[13], A)
end)

test("moving the Baseline trinket into the other slot by hand leaves the pushed-out one for its old slot", function()
  local baseline = {}
  local engine = newEngine(baseline)
  evaluate({ equipped = { [13] = A, [14] = B }, now = 0 }, engine)
  evaluate({ world = { mounted = true }, equipped = { [13] = A, [14] = B }, now = 1 }, engine) -- Carrot comes
  -- Mounted, the player puts A into Trinket 2 (B goes into the bags).
  evaluate({ world = { mounted = true }, equipped = { [13] = CARROT, [14] = A }, bags = { [B] = true }, now = 5 }, engine)
  eq(pick(baseline, 13, 14), { [13] = B, [14] = A })
  local r = evaluate({ equipped = { [13] = CARROT, [14] = A }, bags = { [B] = true, [CARROT] = true }, now = 8 }, engine)
  eq(r.actions, { { kind = "equip", slot = 13, itemID = B } })
end)

test("a two-handed weapon put on by hand keeps the Off Hand's Baseline for later", function()
  local STAFF, SWORD, SHIELD = 2010, 2001, 2002
  local baseline = {}
  local engine = newEngine(baseline)
  local o = { assignments = {}, twoHanded = { [STAFF] = true } }
  local function at(now, equipped, bags)
    o.now, o.equipped, o.bags = now, equipped, bags
    return evaluate(o, engine)
  end
  at(0, { [16] = SWORD, [17] = SHIELD }, { [STAFF] = true })
  local r1 = at(1, { [16] = STAFF }, { [SWORD] = true, [SHIELD] = true })
  eq(r1.actions, {})
  eq(pick(baseline, 16, 17), { [16] = STAFF, [17] = SHIELD })
  local r2 = at(2, { [16] = SWORD }, { [STAFF] = true, [SHIELD] = true })
  eq(r2.actions, { { kind = "equip", slot = 17, itemID = SHIELD } }, "back to one hand: the shield comes back")
end)

test("the Baseline survives every trip: Scholomance, loading screens, Stratholme, Ironforge", function()
  local baseline = {}
  local engine = newEngine(baseline)
  local strat = { instanceType = "party", instanceID = 329 }
  evaluate({ world = IRONFORGE, assignments = UNDEAD, equipped = { [13] = A, [14] = B }, now = 0 }, engine)
  evaluate({ world = SCHOLO, assignments = UNDEAD, equipped = { [13] = A, [14] = B }, now = 10 }, engine)
  local t = 20
  for _, world in ipairs({ SCHOLO, IRONFORGE, strat, strat }) do
    evaluate({ loading = true, world = {}, assignments = UNDEAD, equipped = {}, bags = {}, now = t }, engine)
    evaluate({ world = world, assignments = UNDEAD, equipped = { [13] = SEAL, [14] = B }, bags = { [A] = true },
      now = t + 5 }, engine)
    t = t + 10
  end
  eq(baseline[13], A)
end)

print("Baseline (review 2026-12-17)")

test("a Situation's item that lands after a newer swap was issued is still ours, not the Baseline", function()
  local GLOVES, OLD_GLOVES = 2001, 2002
  local baseline = {}
  local engine = newEngine(baseline)
  local assignments = { Mounted = { [13] = CARROT, [10] = GLOVES } }
  evaluate({ assignments = assignments, world = { mounted = true }, equipped = { [13] = A, [14] = B, [10] = OLD_GLOVES },
    bags = { [CARROT] = true, [GLOVES] = true } }, engine)
  -- The gloves have arrived, the Carrot is still on its way; dismounted: the old gloves are issued.
  evaluate({ assignments = assignments, now = 0.5, equipped = { [13] = A, [14] = B, [10] = GLOVES },
    bags = { [CARROT] = true, [OLD_GLOVES] = true } }, engine)
  local r = evaluate({ assignments = assignments, now = 1, equipped = { [13] = CARROT, [14] = B, [10] = GLOVES },
    bags = { [A] = true, [OLD_GLOVES] = true } }, engine)
  eq(baseline[13], A)
  eq(r.actions, { { kind = "equip", slot = 10, itemID = OLD_GLOVES }, { kind = "equip", slot = 13, itemID = A } },
    "the Carrot that landed late goes again (the old gloves are still on their way)")
end)

test("an Off Hand that empties before the two-handed Main Hand shows is not taken off by hand", function()
  local POLE, SWORD, SHIELD = 3001, 3002, 3003
  local baseline = {}
  local engine = newEngine(baseline)
  local o = { order = { "Mounted" }, assignments = { Mounted = { [16] = POLE } }, twoHanded = { [POLE] = true } }
  local function at(now, mounted, equipped, bags)
    o.now, o.world, o.equipped, o.bags = now, { mounted = mounted }, equipped, bags
    return evaluate(o, engine)
  end
  at(0, true, { [16] = SWORD, [17] = SHIELD }, { [POLE] = true })
  at(0.2, true, { [16] = SWORD }, { [POLE] = true, [SHIELD] = true })
  at(0.4, true, { [16] = POLE }, { [SWORD] = true, [SHIELD] = true })
  local r = at(5, false, { [16] = POLE }, { [SWORD] = true, [SHIELD] = true })
  eq(pick(baseline, 16, 17), { [16] = SWORD, [17] = SHIELD })
  eq(r.actions, { { kind = "equip", slot = 16, itemID = SWORD }, { kind = "equip", slot = 17, itemID = SHIELD } })
end)
