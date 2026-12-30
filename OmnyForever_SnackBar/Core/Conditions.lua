-- SnackBar: the Conditions of a Setup and which Setup shows (pure).
--
-- The Building Blocks a Setup can use: the ones shared with BetaCarrot (the
-- Core's Logic/Conditions.lua, which also has the rules: AND, OR, negated)
-- and SnackBar's own:
--   EquipmentSet  values: names of Blizzard equipment sets; holds when one
--                 of them is worn completely (the client's isEquipped)
-- Place values are names (or IDs) as text, any case: what the player typed or
-- ticked in the zone picker. A Setup without Conditions is never active, except
-- the Default Setup, which needs none: it shows when no other Setup is active.
--
-- The world: OmnyForever.World() plus sets = { [name] = true for each set worn }.
local _, ns = ...

local Shared = ns.SharedConditions or OmnyForever.SharedConditions

local Conditions = Shared.New({ "Talents", "InstanceType", "Group", "Resting", "Mounted", "EquipmentSet", "Place" }, {
  EquipmentSet = { name = "Equipment Set", desc = "Gear worn", values = true,
    note = "One of the game's equipment sets (character window), worn completely.",
    holds = function(values, world)
      for _, name in ipairs(values) do
        if world.sets and world.sets[name] then return true end
      end
      return false
    end },
})
ns.Conditions = Conditions

Conditions.PlaceEntry = Shared.PlaceEntry

-- The index of the Setup that shows: the pinned one when it exists, else the
-- first active one in the order of `setups` (the Default, last, has no
-- Conditions and is taken when none is active).
function Conditions.Choose(setups, world, pinned)
  if pinned then
    for i, s in ipairs(setups) do if s.name == pinned then return i end end
  end
  for i, s in ipairs(setups) do
    if not s.default and Conditions.Active(s.conditions, world) then return i end
  end
  for i, s in ipairs(setups) do if s.default then return i end end
  return 1
end

-- The Conditions in one line: "Primary talents, Raid or Dungeon, not Resting, set Tank".
function Conditions.Summary(conditions)
  local parts = {}
  for _, block in ipairs(Conditions.BLOCKS) do
    local c = type(conditions) == "table" and conditions[block]
    if type(c) == "table" then
      local text = Conditions.BLOCK[block].name
      if Conditions.HAS_VALUES[block] then
        local values = {}
        for i, v in ipairs(c.values or {}) do
          -- Names the player gave (a set, a place) stay as they are.
          values[i] = Conditions.BLOCK[block].options and Shared.VALUE_NAME[v] or v
        end
        local joined = table.concat(values, " or ")
        if #values == 0 then text = text .. ": pick one"
        elseif block == "Talents" then text = joined .. " talents"
        elseif block == "EquipmentSet" then text = "set " .. joined
        elseif block == "Group" then text = joined .. " (group)"
        else text = joined end
      end
      parts[#parts + 1] = (c.negated and "not " or "") .. text
    end
  end
  if #parts == 0 then return nil end
  return table.concat(parts, ", ")
end
