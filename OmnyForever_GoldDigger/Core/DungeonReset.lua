-- GoldDigger: the Dungeon Reset (pure). When the character leaves a dungeon
-- alive during a running Session, the player is asked whether to reset it
-- (mode "ask") or it is reset after a countdown (mode "auto"). This file
-- decides when to reset and what the Session window's strip says; the reset
-- itself (ResetInstances, all of the player's instances at once) is the
-- caller's, whenever Tick or Click returns true.
--
-- `world`, what the client says now:
--   kind     where the character is: "party" (a dungeon), "none" (outside),
--            anything else (raid, battleground); nil when it cannot be read
--   name     the instance's name
--   ghost    false when the character is surely no ghost and not dead
--   may      whether the character may reset: alone or leading the group
--   session  the Session's state ("running", "paused"), false without one
-- Times are in seconds.
local _, ns = ...

local DungeonReset = {}
ns.DungeonReset = DungeonReset

DungeonReset.MODES = { "off", "ask", "auto" }
DungeonReset.COUNTDOWN = 8 -- until Auto resets: time for Keep or to walk back in
DungeonReset.WAIT = 3 -- for the game's answer
DungeonReset.SHOW_DONE, DungeonReset.SHOW_DOUBT = 5, 15 -- how long an outcome shows
DungeonReset.AGAIN, DungeonReset.TRIES = 10, 3 -- Auto after a refusal: every 10 s, three tries in all

-- The game's answers: its texts on Forever, used where the client gives none.
local ENGLISH = {
  { "success", "%s has been reset." },
  { "inside", "Cannot reset %s.  There are players still inside the instance." },
  { "offline", "Cannot reset %s.  There are players offline in your party." },
  { "zoning", "Cannot reset %s.  There are players in your party attempting to zone into an instance." },
}

-- What the game's message `text` answers to a reset: "success", "inside",
-- "offline" or "zoning", and the instance it names; nil for any other
-- message. `formats`: the client's own texts by the same keys.
function DungeonReset.Read(text, formats)
  if type(text) ~= "string" then return nil end
  for _, answer in ipairs(ENGLISH) do
    local pattern = ns.ClientText.Pattern(formats[answer[1]] or answer[2], { s = "(.+)", d = "(%d+)" })
    local name = text:match("^" .. pattern .. "$")
    if name then return answer[1], name end
  end
end

local Machine = {}
Machine.__index = Machine

local function validMode(mode)
  return (mode == "ask" or mode == "auto") and mode or "off"
end

-- self.inside: the dungeon the character is in. self.strip: what the strip
-- is about, nil when there is none: { state, name (the dungeon left), at
-- (when the state ends, nil: never), ... } with the state
--   ask        waits for the player
--   countdown  resets at `at`
--   waiting    the reset is on its way; `reason`: why the game refused, if it did
--   done       reset; `reset`: the name the game gave
--   doubt      "someone is inside": the game says so, but mostly resets all the same
--   refused    not reset, `reason`; Auto tries again at `at`
--   silent     no answer came
function DungeonReset.New(mode)
  return setmetatable({ mode = validMode(mode) }, Machine)
end

function Machine:SetMode(mode)
  self.mode = validMode(mode)
  local strip = self.strip
  if not strip then return end
  if self.mode == "off" then self.strip = nil
  elseif self.mode == "ask" then
    if strip.state == "countdown" then strip.state, strip.at = "ask", nil
    elseif strip.state == "refused" then strip.at = nil end
  end
end

-- Whether the character could reset now.
local function able(world)
  return world.ghost == false and world.may == true and (world.session == "running" or world.session == "paused")
end

-- The character is somewhere (after a loading screen).
function Machine:Look(world, now)
  if world.kind == nil then return end
  if world.kind ~= "none" then
    self.inside = world.kind == "party" and (world.name or "Dungeon") or nil
    self.strip = nil
    return
  end
  local name = self.inside
  self.inside = nil
  if not name or self.mode == "off" or world.session ~= "running" or not able(world) then return end
  if self.mode == "auto" then
    self.strip = { state = "countdown", name = name, at = now + DungeonReset.COUNTDOWN, tries = 0 }
  else
    self.strip = { state = "ask", name = name, tries = 0 }
  end
end

-- The player keeps the dungeon as it is (or has read the outcome).
function Machine:Keep()
  self.strip = nil
end

local function ask(strip, now)
  strip.state, strip.at, strip.reason = "waiting", now + DungeonReset.WAIT, nil
  strip.tries = strip.tries + 1
end

-- The player's click on Reset. True: reset now.
function Machine:Click(world, now)
  local strip = self.strip
  if not strip or strip.state == "waiting" or strip.state == "done" then return false end
  if not able(world) then self.strip = nil; return false end
  strip.byHand = true
  ask(strip, now)
  return true
end

-- What became of a reset the game did not confirm in time.
function Machine:settle(now)
  local strip = self.strip
  if strip.reason == "inside" then
    strip.state, strip.at = "doubt", now + DungeonReset.SHOW_DOUBT
  elseif strip.reason then
    local again = self.mode == "auto" and not strip.byHand and strip.tries < DungeonReset.TRIES
    strip.state, strip.at = "refused", again and now + DungeonReset.AGAIN or nil
  else
    strip.state, strip.at = "silent", now + DungeonReset.SHOW_DOUBT
  end
end

-- Time passes. True: reset now.
function Machine:Tick(world, now)
  local strip = self.strip
  if not strip then return false end
  local state = strip.state
  if state == "ask" or state == "countdown" or state == "refused" then
    if not able(world) then self.strip = nil; return false end
    if world.session ~= "running" and strip.at then -- a paused Session resets nothing by itself
      if state == "countdown" then strip.state = "ask" end
      strip.at = nil
    end
  elseif not world.session then
    self.strip = nil
    return false
  end
  if not strip.at or now < strip.at then return false end
  if state == "countdown" or state == "refused" then
    ask(strip, now)
    return true
  end
  if state == "waiting" then self:settle(now) else self.strip = nil end
  return false
end

-- The game answered a reset (Read), the Module's or one by the game's own
-- menu. All instances are reset at once, so several answers may come: those
-- about the dungeon just left count most.
function Machine:Answer(kind, name, now)
  local strip = self.strip
  if not strip then return end
  local own = name == strip.name
  if kind == "success" then
    if own or not strip.reason then
      if own or strip.reset ~= strip.name then strip.reset = name end
      strip.state, strip.at = "done", now + DungeonReset.SHOW_DONE
    end
  elseif strip.state == "waiting" then
    if own or not strip.reason then strip.reason = kind end
  elseif strip.state == "done" and own and strip.reset ~= name then
    strip.reason = kind
    self:settle(now)
  end
end

local REFUSED = { offline = "Not reset: someone is offline", zoning = "Not reset: someone is zoning" }

-- What the strip shows at `now`, nil when there is none: { text, tone
-- ("accent" or "away"), reset and keep (the buttons' labels; nil: no
-- buttons), filled (the button that stands out: "reset" or "keep"), seconds
-- (until Auto tries again), share (of the countdown left, 0 to 1), slots
-- (whether LockedOut's Free Slots belong beside it) }.
function Machine:View(now)
  local strip = self.strip
  if not strip then return nil end
  local left = strip.at and math.max(0, strip.at - now)
  local state = strip.state
  if state == "ask" then
    return { text = "Reset " .. strip.name .. "?", tone = "accent", reset = "Reset", keep = "Keep", filled = "reset", slots = true }
  elseif state == "countdown" then
    return { text = string.format("Reset in %d s: %s", math.ceil(left), strip.name), tone = "accent",
      reset = "Reset now", keep = "Keep", filled = "keep", slots = true, share = math.min(1, left / DungeonReset.COUNTDOWN) }
  elseif state == "waiting" then
    return { text = "Resetting...", tone = "accent" }
  elseif state == "done" then
    return { text = strip.reset .. " has been reset", tone = "accent", slots = true }
  elseif state == "doubt" then
    return { text = "Someone inside, likely reset", tone = "away", reset = "Reset again", keep = "OK", filled = "keep" }
  elseif state == "refused" then
    return { text = REFUSED[strip.reason], tone = "away", reset = "Retry", keep = "Keep", filled = "reset",
      seconds = left and math.ceil(left), share = left and math.min(1, left / DungeonReset.AGAIN) }
  end
  return { text = "No answer from the game", tone = "away", reset = "Retry", keep = "OK", filled = "keep" }
end
