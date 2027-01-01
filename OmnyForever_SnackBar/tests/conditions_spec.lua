-- The Conditions of a Setup and which Setup shows.
local H = require("harness")
local ns = H.loadCore()
local Conditions = ns.Conditions

print("Conditions")

local RAID = { instanceType = "raid", zoneText = "Molten Core", group = "Raid", resting = false, sets = { Tank = true } }
local CITY = { instanceType = "none", zoneText = "Stormwind City", subZoneText = "Trade District", group = "Solo", resting = true,
  sets = {} }

local function c(block, values, negated) return { [block] = { values = values, negated = negated } } end

H.test("an instance type holds where the player is; the open world outside instances", function()
  H.eq(Conditions.Active(c("InstanceType", { "Raid", "Dungeon" }), RAID), true)
  H.eq(Conditions.Active(c("InstanceType", { "OpenWorld" }), CITY), true)
  H.eq(Conditions.Active(c("InstanceType", { "OpenWorld" }), RAID), false)
  H.eq(Conditions.Active(c("InstanceType", { "OpenWorld" }), { instanceType = "arena" }), false)
end)

H.test("not turns a Condition round", function()
  H.eq(Conditions.Active(c("InstanceType", { "Raid" }, true), CITY), true)
  H.eq(Conditions.Active({ Resting = { negated = true } }, CITY), false)
end)

H.test("group, resting, equipment set", function()
  H.eq(Conditions.Active(c("Group", { "Party", "Raid" }), RAID), true)
  H.eq(Conditions.Active(c("Group", { "Party" }), CITY), false)
  H.eq(Conditions.Active({ Resting = {} }, CITY), true)
  H.eq(Conditions.Active(c("EquipmentSet", { "Tank" }), RAID), true)
  H.eq(Conditions.Active(c("EquipmentSet", { "Tank" }), CITY), false)
end)

H.test("a place matches the zone or subzone, any case", function()
  H.eq(Conditions.Active(c("Place", { "trade district" }), CITY), true)
  H.eq(Conditions.Active(c("Place", { "MOLTEN CORE" }), RAID), true)
  H.eq(Conditions.Active(c("Place", { "Ironforge" }), CITY), false)
end)

H.test("all Conditions must hold; one without values never holds; none is never active", function()
  local both = { InstanceType = { values = { "Raid" } }, Group = { values = { "Raid" } } }
  H.eq(Conditions.Active(both, RAID), true)
  both.Group.values = { "Party" }
  H.eq(Conditions.Active(both, RAID), false)
  H.eq(Conditions.Active(c("InstanceType", {}), RAID), false)
  H.eq(Conditions.Active(c("InstanceType", {}, true), RAID), false)
  H.eq(Conditions.Active({}, RAID), false)
end)

H.test("Choose: the pinned Setup, else the first active one, else the Default", function()
  local setups = {
    { name = "Raid", conditions = c("InstanceType", { "Raid" }) },
    { name = "Tank", conditions = c("EquipmentSet", { "Tank" }) },
    { name = "Empty", conditions = {} },
    { name = "Default", default = true, conditions = {} },
  }
  H.eq(Conditions.Choose(setups, RAID), 1)
  H.eq(Conditions.Choose(setups, CITY), 4)
  H.eq(Conditions.Choose(setups, RAID, "Tank"), 2)
  H.eq(Conditions.Choose(setups, RAID, "Gone"), 1)
end)

H.test("Choose: a Setup for each set of talents", function()
  local setups = {
    { name = "Holy", conditions = c("Talents", { "Secondary" }) },
    { name = "Default", default = true, conditions = {} },
  }
  H.eq(Conditions.Choose(setups, { talents = "Secondary" }), 1)
  H.eq(Conditions.Choose(setups, { talents = "Primary" }), 2)
end)

H.test("the summary of a Setup's Conditions", function()
  H.eq(Conditions.Summary({ InstanceType = { values = { "Raid", "Dungeon" } }, Resting = { negated = true },
    EquipmentSet = { values = { "Tank" } } }), "Raid or Dungeon, not Resting, set Tank")
  H.eq(Conditions.Summary({ Talents = { values = { "Secondary" } }, Mounted = { negated = true }, Place = { values = { "Raid" } } }),
    "Secondary talents, not Mounted, Raid")
  H.eq(Conditions.Summary({ Group = { values = {} } }), "Group: pick one")
  H.eq(Conditions.Summary({}), nil)
end)

H.test("Place accepts legacy German names, catalogue IDs and unlisted map IDs", function()
  H.eq(Conditions.Active(c("Place", { "Geschmolzener Kern" }), RAID), true)
  H.eq(Conditions.Active(c("Place", { "409" }), RAID), true)
  H.eq(Conditions.Active(c("Place", { "Molten Core" }), { instanceType = "raid", instanceID = 409 }), true)
  H.eq(Conditions.Active(c("Place", { "99999" }), { mapID = 99999 }), true)
  H.eq(Conditions.Active(c("Place", { "99999" }, true), { mapID = 99999 }), false)
end)
