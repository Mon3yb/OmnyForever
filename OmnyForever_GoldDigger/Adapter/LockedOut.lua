-- GoldDigger: how many new instances the character may still enter this
-- hour, from LockedOut's public OmnyForever_LockedOut.FreeSlots (an optional
-- dependency), for the Dungeon Reset's strip. Read at the time of asking;
-- guarded: it may be missing, error or give something else.
local _, ns = ...

local Slots = {}
ns.Slots = Slots

-- The Free Slots and the Limit; nil without LockedOut or while it cannot say.
function Slots.Free()
  local lockedOut = rawget(_G, "OmnyForever_LockedOut")
  local fn = type(lockedOut) == "table" and lockedOut.FreeSlots
  if type(fn) ~= "function" then return nil end
  local ok, free, limit = pcall(fn)
  if ok and type(free) == "number" and type(limit) == "number" then return free, limit end
end
