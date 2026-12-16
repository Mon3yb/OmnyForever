-- SnackBar: which Buff belongs to which Snack, and how long each runs (pure).
--
-- A Snack is { itemID, spellID, spellName } (the spell the item casts when
-- used, from the client; either may be nil). An Aura is a readable buff of
-- the player: { id (auraInstanceID), spellId, name, duration, expires,
-- fromPlayer (true, false or nil = unknown) }; times in the client's GetTime
-- seconds.
--
-- An Aura is the Snack's Buff when its spell is one the Snack has a Learned
-- Buff for, or the very spell the item casts, or has that spell's name. Food
-- casts an eating spell ("Food") and its real Buff ("Well Fed") comes later
-- from another spell: the Tracker learns it as the first new Aura of the
-- player that turns up within LEARN_WINDOW seconds of using the Snack, while
-- the Snack has no Buff longer than SHORT seconds.
--
-- While the client hides the player's Auras (secret values in combat) the
-- Tracker keeps counting down the timers it last read, and a Snack used
-- meanwhile gets an Estimate from the full time of its Buff seen before.
local _, ns = ...

local Buffs = {}
ns.Buffs = Buffs

Buffs.LEARN_WINDOW = 45 -- seconds after a use in which a new Aura is learned
Buffs.SHORT = 60 -- an eating or drinking Aura is shorter; a real Buff longer

Buffs.EAT = 10 -- seconds of eating until the food's Buff (Well Fed) comes

-- How aura is snack's Buff: "learned" (a Learned Buff), "own" (the item's
-- own spell, by ID or name), or nil when it is not; learned = the Snack's
-- Learned Buff or nil.
function Buffs.MatchKind(snack, aura, learned)
  local id = aura.spellId
  if id and learned and learned.spells and learned.spells[id] then return "learned" end
  if id and snack.spellID and id == snack.spellID then return "own" end
  if aura.name and snack.spellName and aura.name == snack.spellName then return "own" end
  return nil
end

-- Whether aura is snack's Buff.
function Buffs.Match(snack, aura, learned)
  return Buffs.MatchKind(snack, aura, learned) ~= nil
end

-- Whether a hit is the eating of a food: the item's own spell, short, on a
-- Snack whose real Buff comes from another spell (it has a Learned Buff).
local function isEating(kind, aura, learned)
  local duration = tonumber(aura.duration) or 0
  return kind == "own" and duration > 0 and duration <= Buffs.SHORT and learned ~= nil and learned.spells ~= nil
    and next(learned.spells) ~= nil
end

-- The timer an Aura gives: { expires, duration } or { permanent = true }.
local function timerOf(aura)
  local duration, expires = tonumber(aura.duration) or 0, tonumber(aura.expires) or 0
  if duration <= 0 or expires <= 0 then return { permanent = true, spellId = aura.spellId, name = aura.name } end
  return { expires = expires, duration = duration, spellId = aura.spellId, name = aura.name }
end

-- The later of two timers (a permanent one wins).
local function later(a, b)
  if not a then return b end
  if a.permanent then return a end
  if b.permanent then return b end
  return (b.expires > a.expires) and b or a
end

local Tracker = {}
Tracker.__index = Tracker

function Buffs.Tracker()
  return setmetatable({ timers = {}, uses = {}, seen = nil, eating = {} }, Tracker)
end

-- The Snack was used at now (its spell was cast, or its count dropped).
function Tracker:Used(itemID, now)
  self.uses[itemID] = now
end

-- The most recently used Snack within LEARN_WINDOW whose Buff is not known
-- to be running (no timer, or only a SHORT one such as eating).
function Tracker:learnable(now)
  local best, at
  for id, t in pairs(self.uses) do
    if now - t > Buffs.LEARN_WINDOW then
      self.uses[id] = nil
    else
      local timer = self.timers[id]
      local running = timer and (timer.permanent or timer.duration > Buffs.SHORT)
      if not running and (not at or t > at) then best, at = id, t end
    end
  end
  return best
end

-- Reads the player's Auras (all readable): sets every Snack's timer from
-- them and learns new Buffs. snacks = the Snacks; learnedOf(itemID) = its
-- Learned Buff or nil. Returns two lists: learned = { { itemID, spellId,
-- name } } (new Learned Buffs, to store), durations = { { itemID, duration } }
-- (the full time of each running Buff, short ones too, to store for the
-- Estimate; for food the later, longer Buff wins while both run).
function Tracker:Read(snacks, auras, now, learnedOf)
  local timers, matched, seen, eating = {}, {}, {}, {}
  for _, aura in ipairs(auras) do
    if aura.id ~= nil then seen[aura.id] = true end
    for _, snack in ipairs(snacks) do
      local learned = learnedOf(snack.itemID)
      local kind = Buffs.MatchKind(snack, aura, learned)
      if kind then
        matched[aura] = true
        timers[snack.itemID] = later(timers[snack.itemID], timerOf(aura))
        if isEating(kind, aura, learned) then
          eating[snack.itemID] = { buffAt = aura.expires - aura.duration + Buffs.EAT, ends = aura.expires }
        end
      end
    end
  end
  self.timers, self.eating = timers, eating

  local learned = {}
  if self.seen then -- the first read after login knows no "new" Aura
    for _, aura in ipairs(auras) do
      local new = aura.id ~= nil and not self.seen[aura.id]
      if new and not matched[aura] and aura.spellId and aura.fromPlayer ~= false then
        local id = self:learnable(now)
        if id then
          self.uses[id] = nil
          learned[#learned + 1] = { itemID = id, spellId = aura.spellId, name = aura.name }
          timers[id] = later(timers[id], timerOf(aura))
        end
      end
    end
  end
  self.seen = seen

  local durations = {}
  for id, t in pairs(timers) do
    if not t.permanent then durations[#durations + 1] = { itemID = id, duration = t.duration } end
  end
  table.sort(durations, function(a, b) return a.itemID < b.itemID end)
  return learned, durations
end

-- The Snack was used while the Auras cannot be read: its Buff runs for
-- duration (the full time seen before) from now, as an Estimate.
function Tracker:Estimate(itemID, now, duration)
  if type(duration) ~= "number" or duration <= 0 then return false end
  self.timers[itemID] = { expires = now + duration, duration = duration, estimated = true }
  return true
end

-- Seconds the player still has to eat the Snack for its Buff, or nil
-- (not eating, or eaten long enough, or the eating ends before).
function Tracker:EatLeft(itemID, now)
  local e = self.eating[itemID]
  if not e or now >= e.ends then return nil end
  local left = e.buffAt - now
  if left <= 0 then return nil end
  return left
end

-- The Snack's timer now: { remaining, duration, estimated } or
-- { permanent = true }, nil when none runs (an ended one is dropped).
function Tracker:Timer(itemID, now)
  local t = self.timers[itemID]
  if not t then return nil end
  if t.permanent then return { permanent = true, name = t.name } end
  local remaining = t.expires - now
  if remaining <= 0 then
    self.timers[itemID] = nil
    return nil
  end
  return { remaining = remaining, duration = t.duration, estimated = t.estimated == true, name = t.name }
end
