local H = require("harness")
local test, eq, pick = H.test, H.eq, H.pick

local POLE, SWORD, SHIELD, HAT, BOOTS, HELM = 6256, 2001, 2002, 19972, 19969, 2003
local GLOVES_MINING, GLOVES = 3001, 3002
local A, B = 1001, 1002

local function snap(o)
  return {
    paused = false, now = o.now or 100,
    settings = { assignments = o.assignments, order = o.order, situations = o.situations },
    world = o.world or {},
    equipped = o.equipped, bags = o.bags or {}, twoHanded = o.twoHanded or { [POLE] = true },
    setSwap = o.setSwap,
  }
end
local function evaluate(o, engine)
  engine = engine or H.loadCore().Engine.new()
  return engine:Evaluate(snap(o)), engine
end

print("Fishing")

test("a fishing pole in the Main Hand makes Fishing active and adds the fishing gear", function()
  local r = evaluate({
    world = { fishingPole = true },
    assignments = { Fishing = { [1] = HAT, [8] = BOOTS } },
    equipped = { [1] = HELM, [16] = POLE }, bags = { [HAT] = true, [BOOTS] = true, [SWORD] = true, [SHIELD] = true },
  })
  eq(r.active, { "Fishing" })
  eq(r.actions, { { kind = "equip", slot = 1, itemID = HAT }, { kind = "equip", slot = 8, itemID = BOOTS } })
end)

test("while Fishing the pole stays in hand and the Off Hand is left alone", function()
  local r = evaluate({
    world = { fishingPole = true },
    assignments = { Fishing = {} },
    equipped = { [16] = POLE }, bags = { [SWORD] = true, [SHIELD] = true },
  })
  eq(r.resolved, { [16] = POLE })
  eq(r.actions, {})
end)

test("any Situation with a Fishing Pole Condition keeps the pole in hand when it leaves the Main Hand Unchanged", function()
  local tanaris = { kind = "zone", mapID = 1446, names = { "Tanaris" } }
  local situations = {
    DesertFishing = { name = "Desert fishing", conditions = {
      FishingPole = { negated = false }, Place = { negated = false, values = { tanaris } } } },
    NoPole = { name = "No pole", conditions = { FishingPole = { negated = true } } },
  }
  local function resolved(world)
    return evaluate({
      world = world, situations = situations, order = { "DesertFishing", "NoPole" },
      assignments = { DesertFishing = { [1] = HAT }, NoPole = {} },
      equipped = { [16] = POLE }, bags = { [HAT] = true, [SWORD] = true, [SHIELD] = true },
    }).resolved
  end
  eq(resolved({ fishingPole = true, instanceType = "none", mapID = 1446 }), { [1] = HAT, [16] = POLE })
  eq(resolved({ fishingPole = true, instanceType = "none", mapID = 1429 }), {},
    "outside Tanaris no Situation decides: the pole stays as the player put it on")
end)

-- An engine that has seen the player put the pole on by hand (helm, sword and
-- shield before) and has put the fishing hat on.
local function fishing()
  local remembered = {}
  local engine = H.loadCore().Engine.new(remembered)
  local assignments = { Fishing = { [1] = HAT } }
  evaluate({ assignments = assignments, equipped = { [1] = HELM, [16] = SWORD, [17] = SHIELD }, bags = { [POLE] = true, [HAT] = true } }, engine)
  local r = evaluate({ assignments = assignments, world = { fishingPole = true },
    equipped = { [1] = HELM, [16] = POLE }, bags = { [HAT] = true, [SWORD] = true, [SHIELD] = true }, now = 101 }, engine)
  eq(r.actions, { { kind = "equip", slot = 1, itemID = HAT } })
  eq(pick(remembered, 1, 16, 17), { [1] = HELM, [16] = SWORD, [17] = SHIELD }, "the pole remembers the weapons it replaced")
  evaluate({ assignments = assignments, world = { fishingPole = true },
    equipped = { [1] = HAT, [16] = POLE }, bags = { [HELM] = true, [SWORD] = true, [SHIELD] = true }, now = 102 }, engine)
  return engine, assignments
end

test("taking the pole off ends Fishing and the gear from before comes back, weapons included", function()
  local engine, assignments = fishing()
  local r = evaluate({ assignments = assignments, equipped = { [1] = HAT },
    bags = { [HELM] = true, [SWORD] = true, [SHIELD] = true, [POLE] = true }, now = 110 }, engine)
  eq(r.actions, { { kind = "equip", slot = 1, itemID = HELM }, { kind = "equip", slot = 16, itemID = SWORD },
    { kind = "equip", slot = 17, itemID = SHIELD } })
end)

test("swapping the pole for another weapon by hand keeps that weapon; the rest comes back", function()
  local DAGGER = 2005
  local engine, assignments = fishing()
  local r = evaluate({ assignments = assignments, equipped = { [1] = HAT, [16] = DAGGER },
    bags = { [HELM] = true, [SWORD] = true, [SHIELD] = true, [POLE] = true }, twoHanded = { [POLE] = true }, now = 110 }, engine)
  eq(r.actions, { { kind = "equip", slot = 1, itemID = HELM }, { kind = "equip", slot = 17, itemID = SHIELD } })
end)

test("Main Hand and Off Hand trade one-handed weapons by exchanging the slots", function()
  local engine = H.loadCore().Engine.new({ [16] = SWORD, [17] = 2004 })
  local r = evaluate({ assignments = {}, equipped = { [16] = 2004, [17] = SWORD }, twoHanded = {} }, engine)
  eq(r.actions, { { kind = "swapSlots", slots = { 16, 17 } } })
end)

print("Gathering")

test("a gathering mouseover makes the Gathering Situation active for the Gathering Hold", function()
  local o = {
    assignments = { Mining = { [10] = GLOVES_MINING } },
    equipped = { [10] = GLOVES }, bags = { [GLOVES_MINING] = true },
    world = { gathering = { kind = "Mining", at = 100 } },
  }
  o.now = 105
  local r = evaluate(o)
  eq(r.active, { "Mining" })
  eq(r.actions, { { kind = "equip", slot = 10, itemID = GLOVES_MINING } })
  o.now = 111
  eq(evaluate(o).active, {}, "Gathering Hold (10 s) is over")
end)

test("Priority: Fishing > Mining > Herbalism > Skinning > Mounted", function()
  local r = evaluate({
    assignments = {}, equipped = {},
    world = { fishingPole = true, mounted = true, gathering = { kind = "Skinning", at = 100 } },
  })
  eq(r.active, { "Fishing", "Skinning", "Mounted" })
  eq(H.loadCore().Situations.ORDER, { "Fishing", "Mining", "Herbalism", "Skinning", "Battleground", "Desert",
    "Mounted", "UndeadArea", "Raid", "Dungeon" })
end)

test("tooltip text tells which Gathering Situation a mouseover is", function()
  local S = H.loadCore().Situations
  eq(S.GatheringKind({ "Copper Vein", "Mining" }), "Mining")
  eq(S.GatheringKind({ "Kupferader", "Bergbau" }), "Mining")
  eq(S.GatheringKind({ "Peacebloom", "Herbalism" }), "Herbalism")
  eq(S.GatheringKind({ "Friedensblume", "Kräuterkunde" }), "Herbalism")
  eq(S.GatheringKind({ "Plainstrider", "Level 3 Beast", "Skinnable" }), "Skinning")
  eq(S.GatheringKind({ "Ebenenschreiter", "Kürschnerbar" }), "Skinning")
  eq(S.GatheringKind({ "Rock Elemental", "Requires Mining" }), "Mining")
  eq(S.GatheringKind({ "Mining Pick" }), nil, "the name line alone does not count")
  eq(S.GatheringKind({ "Hogger", "Level 11 Elite" }), nil)
end)

print("Desert")

local CARROT, ROSE = 11122, 274648

test("riding in any Desert area makes Desert active, directly above Mounted", function()
  local function desertBy(world)
    world.mounted = true
    return evaluate({ assignments = {}, equipped = {}, world = world }).active[1] == "Desert"
  end
  for _, mapID in ipairs({ 1411, 1413, 1418, 1419, 1441, 1443, 1446, 1451 }) do
    eq(desertBy({ mapID = mapID }), true, "map ID " .. mapID)
  end
  for _, name in ipairs({ "Durotar", "The Barrens", "Brachland", "Badlands", "Ödland", "Blasted Lands",
    "Verwüstete Lande", "Thousand Needles", "Tausend Nadeln", "Desolace", "Tanaris", "Silithus" }) do
    eq(desertBy({ zoneText = name }), true, name)
  end
  eq(desertBy({ instanceType = "party", instanceID = 209 }), true, "Zul'Farrak by instance ID")
  eq(desertBy({ instanceType = "party", zoneText = "Zul'Farrak" }), true, "Zul'Farrak by name, inside the instance")
  eq(evaluate({ assignments = {}, equipped = {}, world = { mounted = true, mapID = 1446 } }).active,
    { "Desert", "Mounted" })
end)

test("Desert needs a mount: on foot, on a flight path or outside the desert it is not active", function()
  eq(evaluate({ assignments = {}, equipped = {}, world = { mapID = 1446 } }).active, {})
  eq(evaluate({ assignments = {}, equipped = {}, world = { mounted = true, onTaxi = true, mapID = 1446 } }).active,
    {})
  eq(evaluate({ assignments = {}, equipped = {}, world = { mounted = true, mapID = 1434 } }).active,
    { "Mounted" }, "Stranglethorn Vale is no desert")
  eq(evaluate({ assignments = {}, equipped = {}, world = { mounted = true, instanceType = "party", instanceID = 70,
    mapID = 1418 } }).active, { "Mounted", "Dungeon" }, "Uldaman lies in the Badlands but is no desert")
end)

test("in the desert the Desert Rose joins the Carrot that Mounted keeps in the other Trinket Slot", function()
  local r = evaluate({
    world = { mounted = true, mapID = 1446 },
    assignments = { Desert = { [14] = ROSE }, Mounted = { [13] = CARROT } },
    equipped = { [13] = CARROT, [14] = B }, bags = { [ROSE] = true, [A] = true },
  })
  eq(r.resolved, { [13] = CARROT, [14] = ROSE })
  eq(r.actions, { { kind = "equip", slot = 14, itemID = ROSE } })
end)

print("Battleground")

test("inside a battleground Battleground is active, nowhere else", function()
  local function active(world) return evaluate({ assignments = {}, equipped = {}, world = world }).active end
  eq(active({ instanceType = "pvp" }), { "Battleground" })
  eq(active({ instanceType = "arena" }), {}, "an arena is no battleground")
  eq(active({ instanceType = "none" }), {})
  eq(active({ instanceType = "party" }), { "Dungeon" })
  eq(active({ instanceType = "raid" }), { "Raid" })
end)

test("riding in a battleground: Battleground is above Mounted, its Unchanged slots fall through to Mounted", function()
  local PVP = 5001
  local function resolved(battleground)
    local r = evaluate({
      world = { mounted = true, instanceType = "pvp" },
      assignments = { Battleground = battleground, Mounted = { [13] = CARROT } },
      equipped = { [13] = A, [14] = B }, bags = { [CARROT] = true, [PVP] = true },
    })
    eq(r.active, { "Battleground", "Mounted" })
    return r.resolved
  end
  eq(resolved({}), { [13] = CARROT }, "empty Battleground Assignment: the Carrot still comes")
  eq(resolved({ [14] = PVP }), { [13] = CARROT, [14] = PVP }, "Trinket 1 Unchanged: the Carrot still comes")
  eq(resolved({ [13] = A, [14] = PVP }), { [13] = A, [14] = PVP }, "both Trinket Slots set: the Carrot never comes")
end)

print("Own changes and changes by hand")

test("the AddOn's own changes are not taken for changes by hand", function()
  local engine = H.loadCore().Engine.new()
  local assignments = { Mining = { [10] = GLOVES_MINING } }
  local o = { assignments = assignments, equipped = { [10] = GLOVES }, bags = { [GLOVES_MINING] = true },
    world = { gathering = { kind = "Mining", at = 100 } }, now = 101 }
  evaluate(o, engine) -- issues the mining gloves
  -- Hold over, mining gloves on: the gloves from before come back.
  local r = evaluate({ assignments = assignments, equipped = { [10] = GLOVES_MINING }, bags = { [GLOVES] = true },
    world = {}, now = 120 }, engine)
  eq(r.actions, { { kind = "equip", slot = 10, itemID = GLOVES } })
end)

test("a change by hand in a slot a Situation decides is a Hand Override", function()
  local engine = H.loadCore().Engine.new()
  local assignments = { Mounted = { [13] = 11122 } }
  evaluate({ assignments = assignments, world = { mounted = true }, equipped = { [13] = 11122 } }, engine)
  local r = evaluate({ assignments = assignments, world = { mounted = true }, equipped = { [13] = B },
    bags = { [11122] = true } }, engine)
  eq(r.handOverrides, { [13] = B })
  eq(r.actions, {})
end)

test("the state between a slot exchange and the next evaluation is not taken for a change by hand", function()
  local engine = H.loadCore().Engine.new()
  local assignments = { Mounted = { [13] = 11122 } }
  evaluate({ assignments = assignments, equipped = { [13] = A, [14] = B } }, engine)
  -- The player moved the Carrot to slot 14 by hand: their own gear, it stays.
  eq(evaluate({ assignments = assignments, equipped = { [13] = A, [14] = 11122 }, bags = { [B] = true }, now = 199 }, engine).actions, {})
  local r1 = evaluate({ assignments = assignments, world = { mounted = true },
    equipped = { [13] = A, [14] = 11122 }, bags = { [B] = true }, now = 200 }, engine)
  eq(r1.actions, { { kind = "swapSlots", slots = { 13, 14 } } })
  local r2 = evaluate({ assignments = assignments, world = { mounted = true },
    equipped = { [13] = 11122, [14] = A }, bags = { [B] = true }, now = 200.5 }, engine)
  eq(r2.handOverrides, {})
  eq(r2.actions, {}, "Trinket 2 waits: the Carrot it remembers is in use next door")
  local r3 = evaluate({ assignments = assignments, equipped = { [13] = 11122, [14] = A }, bags = { [B] = true }, now = 205 }, engine)
  eq(r3.actions, { { kind = "swapSlots", slots = { 13, 14 } } }, "dismounted: both come back with one exchange")
end)

test("an equip still in flight when a higher Situation starts is not taken for a Hand Override", function()
  local engine = H.loadCore().Engine.new()
  local assignments = { Mining = { [10] = GLOVES_MINING }, Fishing = { [10] = 3201 } }
  local mining = { gathering = { kind = "Mining", at = 100 } }
  evaluate({ assignments = assignments, world = mining, equipped = { [10] = GLOVES },
    bags = { [GLOVES_MINING] = true }, now = 100 }, engine) -- issues the mining gloves
  -- Looked at again before the server confirmed: the old gloves are still on.
  evaluate({ assignments = assignments, world = mining, equipped = { [10] = GLOVES },
    bags = { [GLOVES_MINING] = true }, now = 100.5 }, engine)
  -- Fishing (higher) starts; then our mining gloves arrive.
  local fishing = { fishingPole = true, gathering = mining.gathering }
  local r = evaluate({ assignments = assignments, world = fishing, equipped = { [10] = GLOVES_MINING },
    bags = { [3201] = true, [GLOVES] = true }, now = 101 }, engine)
  eq(r.handOverrides, {})
  eq(r.actions, { { kind = "equip", slot = 10, itemID = 3201 } })
end)

-- Two sets over Head, Hands and Trinket 1; Mounted puts the Carrot in Trinket 1.
local HELM_B, GLOVES_B, CARROT = 2103, 3103, 11122
local SET_A = { [1] = HELM, [10] = GLOVES, [13] = A }
local SET_B = { [1] = HELM_B, [10] = GLOVES_B, [13] = B }
local ALL_BAGS = { [HELM] = true, [GLOVES] = true, [A] = true, [HELM_B] = true, [GLOVES_B] = true, [B] = true,
  [CARROT] = true }
local MOUNTED = { mounted = true }

test("an item that only sat in a slot when BetaCarrot last swapped counts as by hand later (no half set)", function()
  -- 3.0.0 counted every slot's item at the time of a swap as its own, for good.
  local engine = H.loadCore().Engine.new()
  local assignments = { Mounted = { [13] = CARROT }, Dungeon = { [1] = HELM_B } }
  local dungeon = { mounted = true, instanceType = "party", instanceID = 36 }
  evaluate({ assignments = assignments, equipped = SET_A, bags = ALL_BAGS, now = 0 }, engine)
  evaluate({ assignments = assignments, world = MOUNTED, equipped = SET_A, bags = ALL_BAGS, now = 10 }, engine)
  evaluate({ assignments = assignments, world = MOUNTED, equipped = { [1] = HELM, [10] = GLOVES, [13] = CARROT },
    bags = ALL_BAGS, now = 11 }, engine)
  -- Still mounted, the player puts set B on by hand and rides into a dungeon
  -- whose Assignment wants the helmet of set B (already on).
  evaluate({ assignments = assignments, world = MOUNTED, equipped = SET_B, bags = ALL_BAGS, now = 20 }, engine)
  evaluate({ assignments = assignments, world = dungeon, equipped = SET_B, bags = ALL_BAGS, now = 30 }, engine)
  -- Set A again by hand: its helmet sat in the Head slot when the Carrot came.
  local r = evaluate({ assignments = assignments, world = dungeon, equipped = SET_A, bags = ALL_BAGS, now = 40 }, engine)
  eq(r.actions, {}, "nothing of set A is swapped back to set B")
  eq(r.handOverrides, { [1] = HELM, [13] = A })
end)

print("Blizzard Equipment Sets")

test("a set that is still being put on is neither compared nor swapped back", function()
  local remembered = {}
  local engine = H.loadCore().Engine.new(remembered)
  local assignments = { Mounted = { [13] = CARROT } }
  evaluate({ assignments = assignments, world = MOUNTED, equipped = SET_A, bags = ALL_BAGS, now = 0 }, engine)
  evaluate({ assignments = assignments, world = MOUNTED, equipped = { [1] = HELM, [10] = GLOVES, [13] = CARROT },
    bags = ALL_BAGS, now = 1 }, engine)
  -- Only the trinket of set B has arrived so far.
  local r = evaluate({ assignments = assignments, world = MOUNTED, setSwap = "running",
    equipped = { [1] = HELM, [10] = GLOVES, [13] = B }, bags = ALL_BAGS, now = 2 }, engine)
  eq(r.waiting, true)
  eq(r.actions, {})
  eq(r.notices, {})
  eq(remembered[13], A, "nothing is learned while the set is on its way")
end)

test("a finished set is the player's: kept by hand where a Situation decides, and it stays when the Situation ends", function()
  local remembered = {}
  local engine = H.loadCore().Engine.new(remembered)
  local assignments = { Mounted = { [13] = CARROT } }
  evaluate({ assignments = assignments, world = MOUNTED, equipped = SET_A, bags = ALL_BAGS, now = 0 }, engine)
  evaluate({ assignments = assignments, world = MOUNTED, equipped = { [1] = HELM, [10] = GLOVES, [13] = CARROT },
    bags = ALL_BAGS, now = 1 }, engine)
  evaluate({ assignments = assignments, world = MOUNTED, setSwap = "running",
    equipped = { [1] = HELM_B, [10] = GLOVES, [13] = CARROT }, bags = ALL_BAGS, now = 2 }, engine)
  local r = evaluate({ assignments = assignments, world = MOUNTED, setSwap = "done",
    equipped = SET_B, bags = ALL_BAGS, now = 3 }, engine)
  eq(r.actions, {})
  eq(r.handOverrides, { [13] = B })
  eq(remembered[13], B, "the set's trinket is the Baseline now, not the one from before the Carrot")
  local off = evaluate({ assignments = assignments, equipped = SET_B, bags = ALL_BAGS, now = 10 }, engine)
  eq(off.actions, {}, "dismounting keeps the whole set")
end)

test("a set puts an item back that BetaCarrot is still bringing: it counts as the player's", function()
  local remembered = {}
  local engine = H.loadCore().Engine.new(remembered)
  local assignments = { Mounted = { [13] = CARROT } }
  evaluate({ assignments = assignments, world = MOUNTED, equipped = SET_B, bags = ALL_BAGS, now = 0 }, engine)
  evaluate({ assignments = assignments, world = MOUNTED, equipped = { [1] = HELM_B, [10] = GLOVES_B, [13] = CARROT },
    bags = ALL_BAGS, now = 1 }, engine)
  -- Dismounted: B is issued back into Trinket 1; the player uses set A before it lands.
  local back = evaluate({ assignments = assignments, equipped = { [1] = HELM_B, [10] = GLOVES_B, [13] = CARROT },
    bags = ALL_BAGS, now = 5 }, engine)
  eq(back.actions, { { kind = "equip", slot = 13, itemID = B } })
  evaluate({ assignments = assignments, setSwap = "running", equipped = { [1] = HELM, [10] = GLOVES_B, [13] = CARROT },
    bags = ALL_BAGS, now = 5.5 }, engine)
  local r = evaluate({ assignments = assignments, setSwap = "done", equipped = SET_A, bags = ALL_BAGS, now = 6 }, engine)
  eq(r.actions, {}, "set A stays whole")
  eq(remembered[13], A, "set A's trinket is the Baseline")
  -- Mounting again keeps set A's trinket as the Baseline, not B.
  evaluate({ assignments = assignments, world = MOUNTED, equipped = SET_A, bags = ALL_BAGS, now = 20 }, engine)
  eq(remembered[13], A)
end)

test("BetaCarrot's own change that lands while a set is running is not taken for the set's", function()
  local remembered = {}
  local engine = H.loadCore().Engine.new(remembered)
  local assignments = { Mounted = { [13] = CARROT } }
  evaluate({ assignments = assignments, equipped = SET_A, bags = ALL_BAGS, now = 0 }, engine)
  -- Mounting issues the Carrot; before it lands the player uses a set without a trinket.
  evaluate({ assignments = assignments, world = MOUNTED, equipped = SET_A, bags = ALL_BAGS, now = 1 }, engine)
  evaluate({ assignments = assignments, world = MOUNTED, setSwap = "running",
    equipped = { [1] = HELM_B, [10] = GLOVES, [13] = CARROT }, bags = ALL_BAGS, now = 1.5 }, engine)
  local r = evaluate({ assignments = assignments, world = MOUNTED, setSwap = "done",
    equipped = { [1] = HELM_B, [10] = GLOVES_B, [13] = CARROT }, bags = ALL_BAGS, now = 2 }, engine)
  eq(r.actions, {})
  eq(r.handOverrides, {})
  eq(remembered[13], A, "the Carrot was ours: the trinket from before still comes back")
  local off = evaluate({ assignments = assignments, equipped = { [1] = HELM_B, [10] = GLOVES_B, [13] = CARROT },
    bags = ALL_BAGS, now = 10 }, engine)
  eq(off.actions, { { kind = "equip", slot = 13, itemID = A } })
end)

test("a set that finishes while Paused is taken as a set on resume", function()
  local remembered = {}
  local engine = H.loadCore().Engine.new(remembered)
  local assignments = { Mounted = { [13] = CARROT } }
  evaluate({ assignments = assignments, world = MOUNTED, equipped = SET_A, bags = ALL_BAGS, now = 0 }, engine)
  evaluate({ assignments = assignments, world = MOUNTED, equipped = { [1] = HELM, [10] = GLOVES, [13] = CARROT },
    bags = ALL_BAGS, now = 1 }, engine)
  local paused = snap({ assignments = assignments, world = MOUNTED, setSwap = "done", equipped = SET_B, bags = ALL_BAGS,
    now = 5 })
  paused.paused = true
  engine:Evaluate(paused)
  local r = evaluate({ assignments = assignments, world = MOUNTED, equipped = SET_B, bags = ALL_BAGS, now = 6 }, engine)
  eq(r.handOverrides, { [13] = B })
  eq(remembered[13], B)
  eq(evaluate({ assignments = assignments, equipped = SET_B, bags = ALL_BAGS, now = 10 }, engine).actions, {},
    "dismounting keeps the whole set")
end)

test("a set with a fishing pole remembers the weapons from before, as a pole put on by hand does", function()
  local remembered = {}
  local engine = H.loadCore().Engine.new(remembered)
  local assignments = { Fishing = { [1] = HAT } }
  local bags = { [POLE] = true, [HAT] = true }
  evaluate({ assignments = assignments, equipped = { [1] = HELM, [16] = SWORD, [17] = SHIELD }, bags = bags, now = 0 }, engine)
  local r = evaluate({ assignments = assignments, world = { fishingPole = true }, setSwap = "done",
    equipped = { [1] = HAT, [16] = POLE }, bags = { [HELM] = true, [SWORD] = true, [SHIELD] = true }, now = 3 }, engine)
  eq(r.actions, {})
  eq(pick(remembered, 1, 16, 17), { [1] = HAT, [16] = SWORD, [17] = SHIELD },
    "the hat of the set is the player's; the weapons come back")
end)

print("Priority order")

test("the player's order decides the order of the active Situations", function()
  local Situations = H.loadCore().Situations
  local order = { "Dungeon", "Fishing", "Mining", "Herbalism", "Skinning", "Desert", "Mounted",
    "UndeadArea", "Raid" }
  eq(Situations.Detect({ mounted = true, instanceType = "party" }, { order = order }, 0),
    { "Dungeon", "Mounted" })
  eq(Situations.Detect({ mounted = true, instanceType = "party" }, {}, 0),
    { "Mounted", "Dungeon" }, "without a saved order the default Priority applies")
end)
