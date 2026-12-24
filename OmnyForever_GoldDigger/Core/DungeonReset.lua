-- GoldDigger: the Dungeon Reset (pure). When the character leaves a dungeon
-- alive during a running Session with the switch "Auto reset instance" on,
-- the dungeon is reset after a countdown. This file knows the switch,
-- decides when to reset and what the Session window's strip says; the reset
-- itself (ResetInstances, all of the player's instances at once) is the
-- caller's, whenever Tick or Click returns true.
--
-- The switch is two choices: one for playing alone, kept for good, and one
-- for the group the character is in, off at first and forgotten when it
-- leaves the group: a run with others is never reset unasked. A group that
-- breaks up inside a dungeon leaves its choice to that visit (the stay).
--
-- After a death nothing is reset by itself. Alive again outside (the spirit
-- healer), the player is asked; walking back in as a ghost takes that away.
--
-- `world`, what the client says now:
--   kind     where the character is: "party" (a dungeon), "none" (outside),
--            anything else (raid, battleground); nil when it cannot be read
--   name     the instance's name
--   ghost    false when the character is surely no ghost and not dead
--   may      whether the character may reset: alone or leading the group
--   grouped  whether it is in a group
--   session  the Session's state ("running", "paused"), false without one
-- Times are in seconds.
local _, ns = ...

local DungeonReset = {}
ns.DungeonReset = DungeonReset

-- The countdown: time for Keep or to walk back in. 0 resets at once.
DungeonReset.DELAY, DungeonReset.DELAY_MAX = 8, 60
local STEPS = { 0, 1, 2, 3, 5, 8, 10, 15, 20, 30, 45, 60 } -- of the setting's - and +
DungeonReset.WAIT = 3 -- for the game's answer
DungeonReset.SHOW_DONE, DungeonReset.SHOW_DOUBT = 5, 15 -- how long an outcome shows
DungeonReset.AGAIN, DungeonReset.TRIES = 10, 3 -- after a refusal: every 10 s, three tries in all

local function validDelay(delay)
  if type(delay) ~= "number" or delay ~= delay then return DungeonReset.DELAY end
  return math.max(0, math.min(DungeonReset.DELAY_MAX, math.floor(delay)))
end

-- The next step of the setting from `delay`, up (1) or down (-1); `delay`
-- itself at the end.
function DungeonReset.Step(delay, direction)
  return ns.Steps.Next(STEPS, delay, direction)
end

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

-- self.stay: the dungeon the character is in: { name, choice (what the
-- group's switch said when it broke up in there, nil: it did not) }.
-- self.died: the stay it left as a ghost, until it is back in or alive.
-- self.strip: what the strip is about, nil when there is none: { state,
-- name (the dungeon left), grouped (whether it was left in a group), tries,
-- at (when the state ends, nil: never), ... } with the state
--   ask        waits for the player
--   countdown  resets at `at`
--   waiting    the reset is on its way; `reason`: why the game refused, if it did
--   done       reset; `reset`: the name the game gave
--   doubt      "someone is inside": the game says so, but mostly resets all the same
--   refused    not reset, `reason`; tried again at `at`
--   silent     no answer came
--
-- `kept` = { solo, group (the switch's two choices), delay (the countdown) }.
function DungeonReset.New(kept)
  return setmetatable({ solo = kept.solo == true, group = kept.group == true, delay = validDelay(kept.delay) }, Machine)
end

function Machine:SetDelay(delay)
  self.delay = validDelay(delay)
end

-- The group as it is now: one that was left takes its choice with it.
function Machine:Sync(world)
  if world.grouped then self.wasGrouped = true; return end
  if self.wasGrouped and self.stay then self.stay.choice = self.group end
  self.wasGrouped, self.group = false, false
end

-- Whether the switch is on for the way the character plays now.
function Machine:On(world)
  if world.grouped then return self.group end
  if self.stay and self.stay.choice ~= nil then return self.stay.choice end
  return self.solo
end

-- The player throws the switch: for this group, or for playing alone.
function Machine:Switch(world, on)
  if world.grouped then self.group = on == true; return end
  self.solo = on == true
  if self.stay then self.stay.choice = nil end
end

-- Whether the character is in a dungeon (the switch is about it).
function Machine:Inside()
  return self.stay ~= nil
end

-- Whether Tick has something to do.
function Machine:Active()
  return self.strip ~= nil or self.died ~= nil
end

-- Whether the strip does something by itself in a moment (a countdown, an
-- answer awaited, another try) or shows an outcome for a while: Auto-stop
-- waits for it. Not for a question to the player, which has no end.
function Machine:Timed()
  return self.strip ~= nil and self.strip.at ~= nil
end

-- Whether the character could reset, were it alive.
local function entitled(world)
  return world.may == true and (world.session == "running" or world.session == "paused")
end

-- The character is somewhere (after a loading screen).
function Machine:Look(world, now)
  if world.kind == nil then return end
  self:Sync(world)
  if world.kind ~= "none" then
    local stay = self.stay or self.died
    self.stay, self.died, self.strip = nil, nil, nil
    if world.kind == "party" then
      local name = world.name or "Dungeon"
      self.stay = stay and stay.name == name and stay or { name = name }
    end
    return
  end
  local stay, on = self.stay, self:On(world)
  self.stay = nil
  if not stay or not on or world.session ~= "running" or not entitled(world) then return end
  if world.ghost ~= false then
    self.died = stay
  else
    self.strip = { state = "countdown", name = stay.name, grouped = world.grouped, at = now + self.delay, tries = 0 }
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

-- Whether the strip still stands; else it is gone, or waits for the
-- character to be alive again.
function Machine:holds(world)
  local strip = self.strip
  local ok = entitled(world) and not (world.grouped and not strip.grouped)
  if ok and world.ghost == false then return true end
  self.strip = nil
  if ok then self.died = { name = strip.name } end
  return false
end

-- The player's click on Reset. True: reset now.
function Machine:Click(world, now)
  local strip = self.strip
  if not strip or strip.state == "waiting" or strip.state == "done" or not self:holds(world) then return false end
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
    local again = not strip.byHand and strip.tries < DungeonReset.TRIES
    strip.state, strip.at = "refused", again and now + DungeonReset.AGAIN or nil
  else
    strip.state, strip.at = "silent", now + DungeonReset.SHOW_DOUBT
  end
end

-- Outside after a death: once alive the player is asked.
function Machine:revive(world)
  if not entitled(world) then self.died = nil
  elseif world.ghost == false and world.kind == "none" then
    self.strip = { state = "ask", name = self.died.name, grouped = world.grouped, tries = 0 }
    self.died = nil
  end
end

-- Time passes. True: reset now.
function Machine:Tick(world, now)
  if self.died then self:revive(world); return false end
  local strip = self.strip
  if not strip then return false end
  local state = strip.state
  if state == "ask" or state == "countdown" or state == "refused" then
    if not self:holds(world) then return false end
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
-- (until it is tried again), share (of the countdown left, 0 to 1) and total
-- (the whole countdown in seconds), slots (whether LockedOut's Free Slots
-- belong beside it) }. The countdown does not name the dungeon: it is the one
-- just left.
function Machine:View(now)
  local strip = self.strip
  if not strip then return nil end
  local left = strip.at and math.max(0, strip.at - now)
  local state = strip.state
  if state == "ask" then
    return { text = "Reset " .. strip.name .. "?", tone = "accent", reset = "Reset", keep = "Keep", filled = "reset", slots = true }
  elseif state == "countdown" then
    return { text = string.format("Reset in %d s", math.ceil(left)), tone = "accent",
      reset = "Reset now", keep = "Keep", filled = "keep", slots = true, total = self.delay,
      share = self.delay > 0 and math.min(1, left / self.delay) or 0 }
  elseif state == "waiting" then
    return { text = "Resetting...", tone = "accent" }
  elseif state == "done" then
    return { text = strip.reset .. " has been reset", tone = "accent", slots = true }
  elseif state == "doubt" then
    return { text = "Someone inside, likely reset", tone = "away", reset = "Reset again", keep = "OK", filled = "keep" }
  elseif state == "refused" then
    return { text = REFUSED[strip.reason], tone = "away", reset = "Retry", keep = "Keep", filled = "reset",
      seconds = left and math.ceil(left), total = DungeonReset.AGAIN, share = left and math.min(1, left / DungeonReset.AGAIN) }
  end
  return { text = "No answer from the game", tone = "away", reset = "Retry", keep = "OK", filled = "keep" }
end
