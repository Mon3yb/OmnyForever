-- SnackBar: the Conditions of a Setup and which Setup shows (pure).
--
-- A Setup's `conditions` hold at most one Condition per Building Block:
--   conditions = { [block] = { negated = bool, values = list } }
-- Building Blocks (BLOCKS, in display order):
--   InstanceType  values "OpenWorld" | "Dungeon" | "Raid" | "Battleground"
--   Group         values "Solo" | "Party" | "Raid"
--   Resting       in an inn or a city (rested area)                  (no values)
--   EquipmentSet  values: names of Blizzard equipment sets; holds when one
--                 of them is worn completely (the client's isEquipped)
--   Place         values: zone, subzone or instance names the player typed
--                 (or took with "Add current zone"), any case
-- As in BetaCarrot: a Setup is active when all its Conditions hold (AND); a
-- Condition with several values holds when one of them matches (OR);
-- `negated` turns it into "not". A Condition of a block with values but an
-- empty list never holds (negated or not), and a Setup without Conditions is
-- never active, except the Default Setup, which needs none: it shows when no
-- other Setup is active.
--
-- The world: { instanceType (GetInstanceInfo's: "none", "party", "raid",
-- "pvp", "arena"…), zone, subZone, group ("Solo", "Party", "Raid"), resting,
-- sets = { [name] = true for each set worn } }.
local _, ns = ...

local Conditions = {}
ns.Conditions = Conditions

Conditions.BLOCKS = { "InstanceType", "Group", "Resting", "EquipmentSet", "Place" }
Conditions.HAS_VALUES = { InstanceType = true, Group = true, EquipmentSet = true, Place = true }
Conditions.OPTIONS = {
  InstanceType = { "OpenWorld", "Dungeon", "Raid", "Battleground" },
  Group = { "Solo", "Party", "Raid" },
}
Conditions.LABELS = {
  InstanceType = "Instance type", Group = "Group", Resting = "Resting", EquipmentSet = "Equipment set", Place = "Place",
  OpenWorld = "Open World", Dungeon = "Dungeon", Raid = "Raid", Battleground = "Battleground", Solo = "Solo",
  Party = "Party",
}

local INSTANCE_TYPE = { none = "OpenWorld", party = "Dungeon", raid = "Raid", pvp = "Battleground" }

local function fold(text) return type(text) == "string" and text:lower() or nil end

-- Keep existing Setup strings intact. Resolve catalogue aliases once, and
-- continue to accept free-form subzone names (including inside instances).
local Places = ns.Places or OmnyForever.Places
local byName = {}
for _, entry in ipairs(Places.ZoneList.ENTRIES) do
  byName[tostring(entry.mapID or entry.instanceID)] = entry
  for _, name in ipairs(entry.names) do byName[Places.Fold(name)] = entry end
end
function Conditions.PlaceEntry(text)
  return byName[Places.Fold(text)] or Places.EntryFromText(text)
end

local function contains(list, value)
  for _, v in ipairs(list) do if v == value then return true end end
  return false
end

local HOLDS = {
  InstanceType = function(values, world)
    local current = INSTANCE_TYPE[world.instanceType or "none"] -- an arena is none of them
    return current ~= nil and contains(values, current)
  end,
  Group = function(values, world) return contains(values, world.group or "Solo") end,
  Resting = function(_, world) return world.resting == true end,
  EquipmentSet = function(values, world)
    for _, name in ipairs(values) do
      if world.sets and world.sets[name] then return true end
    end
    return false
  end,
  Place = function(values, world)
    local zone, subZone = fold(world.zone), fold(world.subZone)
    local location = { zoneText = world.zone, subZoneText = world.subZone,
      instanceType = world.instanceType, instanceID = world.instanceID, mapID = world.mapID }
    for _, name in ipairs(values) do
      local n = fold(name)
      if n and (n == zone or n == subZone) then return true end
      if n then
        local entry = Conditions.PlaceEntry(name)
        if entry and Places.Matches(entry, location) then return true end
      end
    end
    return false
  end,
}

local function holds(block, condition, world)
  local values = type(condition.values) == "table" and condition.values or {}
  if Conditions.HAS_VALUES[block] and #values == 0 then return false end
  local result = HOLDS[block](values, world)
  if condition.negated then return not result end
  return result
end

-- Whether conditions hold in world (false for no Conditions at all).
function Conditions.Active(conditions, world)
  local any = false
  for _, block in ipairs(Conditions.BLOCKS) do
    local c = type(conditions) == "table" and conditions[block]
    if type(c) == "table" then
      any = true
      if not holds(block, c, world) then return false end
    end
  end
  return any
end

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

local function label(v) return Conditions.LABELS[v] or v end

-- The Conditions in one line: "Raid or Dungeon, not Resting, set Tank".
function Conditions.Summary(conditions)
  local parts = {}
  for _, block in ipairs(Conditions.BLOCKS) do
    local c = type(conditions) == "table" and conditions[block]
    if type(c) == "table" then
      local text
      if Conditions.HAS_VALUES[block] then
        local values = {}
        for i, v in ipairs(c.values or {}) do values[i] = label(v) end
        if #values == 0 then
          text = label(block) .. ": pick one"
        else
          local joined = table.concat(values, " or ")
          if block == "EquipmentSet" then joined = "set " .. joined
          elseif block == "Group" then joined = joined .. " (group)" end
          text = joined
        end
      else
        text = label(block)
      end
      parts[#parts + 1] = (c.negated and "not " or "") .. text
    end
  end
  if #parts == 0 then return nil end
  return table.concat(parts, ", ")
end
