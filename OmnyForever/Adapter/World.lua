-- What the shared Conditions (Logic/Conditions.lua) ask the client: where the
-- player is, with whom, on what, and with which talents. Every call is
-- guarded: a function may be missing, it may error, a value may be secret.
local _, core = ...

OmnyForever.SharedConditions = core.SharedConditions

-- The events after which another Condition may hold. A client may not know
-- some of them: register each with pcall.
OmnyForever.WORLD_EVENTS = { "ZONE_CHANGED_NEW_AREA", "ZONE_CHANGED", "ZONE_CHANGED_INDOORS", "GROUP_ROSTER_UPDATE",
  "PLAYER_UPDATE_RESTING", "PLAYER_MOUNT_DISPLAY_CHANGED", "PLAYER_CONTROL_LOST", "PLAYER_CONTROL_GAINED",
  "ACTIVE_TALENT_GROUP_CHANGED", "PLAYER_SPECIALIZATION_CHANGED", "PLAYER_TALENT_UPDATE" }

-- Result `n` of fn(...), or nil unless it is a readable value of type `kind`.
local function read(kind, n, fn, ...)
  if type(fn) ~= "function" then return nil end
  local r = { pcall(fn, ...) }
  local v = r[n + 1]
  if not r[1] or (issecretvalue and issecretvalue(v)) or type(v) ~= kind then return nil end
  return v
end

-- The active talent group as the Talents window names it: the client's group
-- 1 is Primary, any other Secondary. nil: the client does not say.
local function talents()
  local group = read("number", 1, C_SpecializationInfo and C_SpecializationInfo.GetActiveSpecGroup)
    or read("number", 1, GetActiveTalentGroup)
  if not group or group < 1 then return nil end
  return group == 1 and "Primary" or "Secondary"
end

-- { talents ("Primary" | "Secondary" | nil), instanceType (GetInstanceInfo's: "none", "party", "raid", "pvp",
--   "arena"…), instanceID, mapID, zoneText, subZoneText, group ("Solo" | "Party" | "Raid"), resting, mounted, onTaxi }
function OmnyForever.World()
  return {
    talents = talents(),
    instanceType = read("string", 2, GetInstanceInfo) or read("string", 2, IsInInstance),
    instanceID = read("number", 8, GetInstanceInfo),
    mapID = read("number", 1, C_Map and C_Map.GetBestMapForUnit, "player"),
    zoneText = read("string", 1, GetRealZoneText),
    subZoneText = read("string", 1, GetSubZoneText),
    group = read("boolean", 1, IsInRaid) and "Raid" or read("boolean", 1, IsInGroup) and "Party" or "Solo",
    resting = read("boolean", 1, IsResting) or false,
    mounted = read("boolean", 1, IsMounted) or false,
    onTaxi = read("boolean", 1, UnitOnTaxi, "player") or false,
  }
end
