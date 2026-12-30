-- The Conditions BetaCarrot and SnackBar share (Logic/Conditions.lua).
local H = require("harness")
local ns = {}
assert(loadfile("Logic/Places.lua"))("OmnyForever", ns)
assert(loadfile("Logic/Conditions.lua"))("OmnyForever", ns)
local Shared = ns.SharedConditions
local ALL = { "Talents", "InstanceType", "Group", "Resting", "Mounted", "Place" }

print("Shared Conditions")

local model = Shared.New(ALL)
local function active(block, values, world, negated)
  return model.Active({ [block] = { values = values, negated = negated } }, world)
end

H.test("Talents: Primary or Secondary, either, or not", function()
  local primary, secondary = { talents = "Primary" }, { talents = "Secondary" }
  H.eq(active("Talents", { "Primary" }, primary), true)
  H.eq(active("Talents", { "Primary" }, secondary), false)
  H.eq(active("Talents", { "Secondary" }, secondary), true)
  H.eq(active("Talents", { "Primary", "Secondary" }, secondary), true)
  H.eq(active("Talents", { "Primary" }, secondary, true), true)
  H.eq(active("Talents", { "Primary" }, primary, true), false)
end)

H.test("while the client does not say which talents are active, the Condition never holds, not even negated", function()
  H.eq(active("Talents", { "Primary" }, {}), false)
  H.eq(active("Talents", { "Primary" }, {}, true), false)
end)

H.test("Mounted: not on a flight path", function()
  H.eq(active("Mounted", nil, { mounted = true }), true)
  H.eq(active("Mounted", nil, { mounted = true, onTaxi = true }), false)
  H.eq(active("Mounted", nil, {}, true), true)
end)

H.test("Group and Resting", function()
  H.eq(active("Group", { "Solo" }, {}), true)
  H.eq(active("Group", { "Party", "Raid" }, { group = "Raid" }), true)
  H.eq(active("Resting", nil, { resting = true }), true)
  H.eq(active("Resting", nil, { resting = false }), false)
end)

H.test("a Place as an entry follows the Place rule; as text it also finds a subzone inside an instance", function()
  local inside = { instanceType = "raid", instanceID = 409, zoneText = "Molten Core", subZoneText = "Ragnaros' Lair" }
  H.eq(active("Place", { { kind = "name", text = "Ragnaros' Lair" } }, inside), false)
  H.eq(active("Place", { "ragnaros' lair" }, inside), true)
  H.eq(active("Place", { "Geschmolzener Kern" }, inside), true)
  H.eq(active("Place", { "Tanaris" }, { mapID = 1446 }), true)
  H.eq(active("Place", { "" }, { zoneText = "", subZoneText = "" }), false)
end)

H.test("a Module takes the blocks it wants, in its order, and adds its own", function()
  local own = Shared.New({ "Resting", "Hat" }, { Hat = { name = "Hat", options = { "Red" },
    holds = function(values, world) return values[1] == world.hat end } })
  H.eq(own.BLOCKS, { "Resting", "Hat" })
  H.eq(own.HAS_VALUES, { Hat = true })
  H.eq(own.Active({ Hat = { values = { "Red" } }, Resting = {} }, { hat = "Red", resting = true }), true)
  H.eq(own.Active({ Hat = { values = {} } }, { hat = "Red" }), false)
  H.eq(own.Active({ Mounted = {} }, { mounted = true }), false) -- not one of its blocks
  H.eq(own.Active(nil, {}), false)
  H.eq(pcall(Shared.New, { "Nope" }), false)
end)
