-- The Conditions BetaCarrot and SnackBar share (pure): the Building Blocks,
-- what they are called and when they hold.
--
-- `conditions` hold at most one Condition per Building Block:
--   conditions = { [block] = { negated = bool, values = list? } }
-- All Conditions must hold (AND); one with several values holds when one of
-- them matches (OR); `negated` turns it into "not". A block with values but
-- an empty list never holds (negated or not), nor does one the client says
-- nothing about; no Conditions at all are never active.
--
-- The shared blocks (Shared.BLOCKS):
--   Talents       values "Primary" | "Secondary": the active talent group (dual spec)
--   InstanceType  values "OpenWorld" | "Dungeon" | "Raid" | "Battleground"
--   Group         values "Solo" | "Party" | "Raid"
--   Resting       in an inn or a city                             (no values)
--   Mounted       on a mount, flight paths do not count           (no values)
--   Place         values: Place entries (Logic/Places.lua), or names as text
-- A block is { name, desc (one short line), note (its tooltip), options (its
-- values, in order), values (true: it needs some, but they are no fixed list),
-- holds(values, world, now) -> bool, or nil when unknown }.
--
-- Shared.New(order, own) -> a Module's Conditions: the blocks in `order`,
--   shared ones by their key, the Module's own from `own` = { [key] = block }.
--   BLOCKS, BLOCK = { [key] = block }, HAS_VALUES = { [key] = true },
--   Active(conditions, world, now) -> bool
-- `world` is OmnyForever.World() (Adapter/World.lua), plus what the Module's
-- own blocks need.
local _, core = ...
local Places = core.Places

local Shared = {}
core.SharedConditions = Shared

-- What the values are called, in every Module.
Shared.VALUE_NAME = {
  Primary = "Primary", Secondary = "Secondary",
  OpenWorld = "Open World", Dungeon = "Dungeon", Raid = "Raid", Battleground = "Battleground",
  Solo = "Solo", Party = "Party",
}

local function contains(list, value)
  for _, v in ipairs(list) do if v == value then return true end end
  return false
end

-- instanceType of GetInstanceInfo() -> value; an arena is none of them.
local INSTANCE_TYPE = { none = "OpenWorld", party = "Dungeon", raid = "Raid", pvp = "Battleground" }

-- The Zone List entry a name (enUS / deDE) or ID stands for, else a typed entry.
local listed = {}
for _, entry in ipairs(Places.ZoneList.ENTRIES) do
  listed[tostring(entry.mapID or entry.instanceID)] = entry
  for _, name in ipairs(entry.names) do listed[Places.Fold(name)] = entry end
end
function Shared.PlaceEntry(text)
  return listed[Places.Fold(text)] or Places.EntryFromText(text)
end

-- A Place kept as text (SnackBar) also matches a subzone inside an instance.
local function isAt(place, world)
  if type(place) == "table" then return Places.Matches(place, world) end
  if type(place) ~= "string" then return false end
  for _, here in ipairs({ world.zoneText or "", world.subZoneText or "" }) do
    if here ~= "" and Places.Fold(here) == Places.Fold(place) then return true end
  end
  local entry = Shared.PlaceEntry(place)
  return entry ~= nil and Places.Matches(entry, world)
end

Shared.BLOCKS = {
  Talents = { name = "Talents", desc = "The active talents", options = { "Primary", "Secondary" },
    note = "Which of your two talent sets is active: Primary or Secondary, as in the Talents window.",
    holds = function(values, world)
      if world.talents == nil then return nil end
      return contains(values, world.talents)
    end },
  InstanceType = { name = "Instance Type", desc = "Where you are",
    options = { "OpenWorld", "Dungeon", "Raid", "Battleground" },
    note = "Open World is everywhere outside an instance. Arenas are none of these.",
    holds = function(values, world)
      local current = INSTANCE_TYPE[world.instanceType or "none"]
      return current ~= nil and contains(values, current)
    end },
  Group = { name = "Group", desc = "Who is with you", options = { "Solo", "Party", "Raid" },
    note = "The kind of group you are in, wherever you are.",
    holds = function(values, world) return contains(values, world.group or "Solo") end },
  Resting = { name = "Resting", desc = "Inn or city",
    note = "In an inn or a city, where you gain rested experience.",
    holds = function(_, world) return world.resting == true end },
  Mounted = { name = "Mounted", desc = "On a mount",
    note = "On a mount. Flight paths do not count.",
    holds = function(_, world) return world.mounted == true and not world.onTaxi end },
  Place = { name = "Place", desc = "Zone or instance", values = true,
    note = "Zones, instances, or names you type, such as a subzone. In an instance a zone does not match, outside an"
      .. " instance does not.",
    holds = function(values, world)
      for _, place in ipairs(values) do
        if isAt(place, world) then return true end
      end
      return false
    end },
}

local function holds(block, condition, world, now)
  local values = type(condition.values) == "table" and condition.values or {}
  if (block.options or block.values) and #values == 0 then return false end
  local result = block.holds(values, world, now)
  if result == nil then return false end
  if condition.negated then return not result end
  return result and true or false
end

function Shared.New(order, own)
  local Conditions = { BLOCKS = order, BLOCK = {}, HAS_VALUES = {} }
  for _, key in ipairs(order) do
    local block = assert(own and own[key] or Shared.BLOCKS[key], "unknown Building Block: " .. tostring(key))
    Conditions.BLOCK[key] = block
    if block.options or block.values then Conditions.HAS_VALUES[key] = true end
  end

  function Conditions.Active(conditions, world, now)
    local any = false
    for _, key in ipairs(order) do
      local condition = type(conditions) == "table" and conditions[key]
      if type(condition) == "table" then
        if not holds(Conditions.BLOCK[key], condition, world, now) then return false end
        any = true
      end
    end
    return any
  end

  return Conditions
end
