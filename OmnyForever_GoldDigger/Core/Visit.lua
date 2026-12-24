-- GoldDigger: the Visit of a dungeon (pure), for Auto-start on dungeon entry.
-- A visit begins when the character enters a dungeon, lasts through death
-- and the ghost run, and ends when the character is alive outside. It says
-- when a Session is to be started (Starts), and whether an Auto-start
-- Session is held (Holds: it does not stop for lack of loot meanwhile). The
-- switch is the caller's: a visit is followed with it off, too.
--
-- `world`, what the client says now:
--   kind     where the character is: "party" (a dungeon), "none" (outside),
--            anything else (raid, battleground); nil when it cannot be read
--   name     the instance's name
--   ghost    false when the character is surely no ghost and not dead
--   session  the Session's state ("running", "paused"), false without one
local _, ns = ...

local Visit = {}
Visit.__index = Visit
ns.Visit = Visit

local IDLE_STEPS = { 1, 2, 3, 5, 10, 15, 20, 30, 45, 60, 90, 120 } -- minutes, of Auto-stop's - and +

-- The next step of Auto-stop's minutes, up (1) or down (-1).
function Visit.StepIdle(minutes, direction)
  return ns.Steps.Next(IDLE_STEPS, minutes, direction)
end

-- self.now: the visit, nil outside: { name, declined (no Session is to be
-- started during it: the player stopped one) }.
function Visit.New()
  return setmetatable({}, Visit)
end

-- The character is somewhere, after a loading screen or at a new zone.
-- `reloaded`: right after a /reload; without a Session the player stopped it
-- before. A visit does not end here but at the next Tick: right after a
-- loading screen the client may not know yet that the character is a ghost.
function Visit:Enter(world, reloaded)
  if world.kind == nil then return end
  if world.kind == "party" then
    local v = self.now
    if not v or (v.name and world.name and v.name ~= world.name) then
      self.now = { name = world.name, declined = reloaded == true and not world.session }
    end
  elseif world.kind ~= "none" then
    self.now = nil
  end
end

-- Time passes: alive outside the visit is over.
function Visit:Tick(world)
  if world.kind == "none" and world.ghost == false then self.now = nil end
end

-- The player stopped the Session: during this visit none starts by itself.
function Visit:Decline()
  if self.now then self.now.declined = true end
end

-- The player switched Auto-start on dungeon entry on: from now on, also in here.
function Visit:Want()
  if self.now then self.now.declined = false end
end

function Visit:Declined()
  return self.now ~= nil and self.now.declined == true
end

-- Whether a visit lasts, inside or as a ghost outside.
function Visit:Holds()
  return self.now ~= nil
end

-- Whether a Session is to be started now.
function Visit:Starts(world)
  return self.now ~= nil and not self.now.declined and world.kind == "party" and world.ghost == false and not world.session
end
