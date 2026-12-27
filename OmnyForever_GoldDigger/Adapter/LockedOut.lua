-- GoldDigger: what LockedOut (an optional dependency) says of the hourly
-- Limit of new instances, from its public table OmnyForever_LockedOut: the
-- Free Slots for the Dungeon Reset's strip, the count and when the next slot
-- frees up for the Session window's row. Read at the time of asking;
-- guarded: it may be missing, older, error or give something else.
local _, ns = ...

local Slots = {}
ns.Slots = Slots

-- What LockedOut's public function `name` gives; nothing without it.
local function ask(name)
  local lockedOut = rawget(_G, "OmnyForever_LockedOut")
  local fn = type(lockedOut) == "table" and lockedOut[name]
  if type(fn) ~= "function" then return nil end
  local ok, a, b, c = pcall(fn)
  if ok then return a, b, c end
end

-- The Free Slots and the Limit; nil without LockedOut or while it cannot say.
function Slots.Free()
  local free, limit = ask("FreeSlots")
  if type(free) == "number" and type(limit) == "number" then return free, limit end
end

-- How many new instances the character entered this hour, the Limit, and the
-- seconds until the next slot frees up (nil: none counts down); nil without
-- LockedOut, with one that has no Status yet, or while it cannot say.
function Slots.Status()
  local count, limit, nextFreeIn = ask("Status")
  if type(count) ~= "number" or type(limit) ~= "number" then return nil end
  return count, limit, type(nextFreeIn) == "number" and nextFreeIn or nil
end

-- "12:34", rounded up as LockedOut does: 0:00 only when the time is over.
local function countdown(seconds)
  seconds = math.max(0, math.ceil(seconds))
  return string.format("%d:%02d", math.floor(seconds / 60), seconds % 60)
end

-- The Session window's row for Status' answer (pure): { left ("Instances
-- 3/5"), right ("next free in 12:34", "" when none counts down), short
-- ("3/5", for the compact bar), full (the Limit is reached) }; nil without a
-- count.
function Slots.Row(count, limit, nextFreeIn)
  if not count then return nil end
  local short = string.format("%d/%d", count, limit)
  return { left = "Instances " .. short, short = short, full = count >= limit,
    right = nextFreeIn and ("next free in " .. countdown(nextFreeIn)) or "" }
end
