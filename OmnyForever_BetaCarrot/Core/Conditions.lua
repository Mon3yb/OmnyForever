-- BetaCarrot: Conditions (pure Lua, no WoW API).
--
-- A Situation's `conditions` hold at most one Condition per building block:
--   conditions = { [block] = { negated = bool, values = list? } }
-- Building blocks (BLOCKS, in display order):
--   Mounted       on a mount, flight paths do not count          (no values)
--   InstanceType  values "OpenWorld" | "Dungeon" | "Raid" | "Battleground"
--   Place         values: Place entries (see below)
--   FishingPole   a fishing pole in the Main Hand                (no values)
--   Gathering     values "Mining" | "Herbalism" | "Skinning" (mouseover, Gathering Hold)
-- A Situation is active when all its Conditions hold (AND); a Condition with
-- several values holds when one of them matches (OR); `negated` turns it into
-- "not". A Condition of a block with values but an empty list never holds
-- (negated or not), and a Situation without Conditions is never active.
--
-- Place entries (the Place rule: inside an instance only instance entries
-- match, outside only zone entries):
--   { kind = "zone", mapID, names }          a zone (uiMapID, enUS / deDE names)
--   { kind = "instance", instanceID, names } an instance (instance ID, names)
--   { kind = "current", mapID, instanceID, name }  "Add current zone" for a zone
--       the Zone List does not know: an instance entry when taken inside an
--       instance (instanceID set), a zone entry otherwise
--   { kind = "name", text }    typed: zone or subzone name outside, the instance
--                              name inside; any case, any language
--   { kind = "id", id }        typed: uiMapID outside, instance ID inside
-- IDs match first; names (the zone text, case-insensitive) are the fallback.
--
-- Conditions.Active(conditions, world, now) -> bool
-- Conditions.EntryFromText(text, places) -> entry | nil
-- Conditions.EntryFromWorld(world, places) -> entry | nil
--   `places` is a list of zone / instance entries (the Zone List): a typed name
--   or number, or the zone the player stands in, that is in it becomes that
--   entry (EntryFromWorld: an entry whose ID matches before one matching by
--   name); otherwise a "name" / "id" / "current" entry.
-- Conditions.SameValue(a, b) -> bool   the same value / Place entry (kind and ID)
-- Conditions.Fold(text) -> text for case-insensitive comparison (umlauts too)
local _, ns = ...

local Conditions = {}
ns.Conditions = Conditions

Conditions.BLOCKS = { "Mounted", "InstanceType", "Place", "FishingPole", "Gathering" }

-- Blocks whose Condition needs at least one value.
Conditions.HAS_VALUES = { InstanceType = true, Place = true, Gathering = true }

-- Seconds a Gathering Condition holds after the last mouseover.
Conditions.GATHERING_HOLD = 10

-- instanceType of GetInstanceInfo() -> Instance Type value.
local INSTANCE_TYPE = { party = "Dungeon", raid = "Raid", pvp = "Battleground" }

local places = ns.Places or OmnyForever.Places
local inInstance, placeMatches = places.InInstance, places.Matches
for _, name in ipairs({ "Fold", "SameValue", "EntryFromText", "EntryFromWorld" }) do
  Conditions[name] = places[name]
end

local function contains(list, value)
  for _, v in ipairs(list) do if v == value then return true end end
  return false
end

local HOLDS = {
  Mounted = function(_, world) return world.mounted and not world.onTaxi or false end,
  FishingPole = function(_, world) return world.fishingPole or false end,
  InstanceType = function(values, world)
    local current = "OpenWorld"
    if inInstance(world) then current = INSTANCE_TYPE[world.instanceType] end -- an arena is none of them
    return current ~= nil and contains(values, current)
  end,
  Place = function(values, world)
    for _, entry in ipairs(values) do
      if placeMatches(entry, world) then return true end
    end
    return false
  end,
  Gathering = function(values, world, now)
    local gathering = world.gathering
    if not gathering or (now or 0) - gathering.at >= Conditions.GATHERING_HOLD then return false end
    return contains(values, gathering.kind)
  end,
}

local function holds(block, condition, world, now)
  local values = condition.values or {}
  if Conditions.HAS_VALUES[block] and #values == 0 then return false end
  local result = HOLDS[block](values, world, now)
  if condition.negated then return not result end
  return result
end

function Conditions.Active(conditions, world, now)
  local any = false
  for _, block in ipairs(Conditions.BLOCKS) do
    local condition = conditions and conditions[block]
    if condition then
      if not holds(block, condition, world, now) then return false end
      any = true
    end
  end
  return any
end
