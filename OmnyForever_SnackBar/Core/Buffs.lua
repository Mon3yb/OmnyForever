-- SnackBar: which Buff belongs to which Snack, and how long each runs (pure).
--
-- A Snack is { itemID, name, spellID, spellName, food } (the spell the item
-- casts when used, from the client; either may be nil; food = whether it is
-- Food & Drink: true, false or nil when the client can't say). An Aura is a readable buff of
-- the player: { id (auraInstanceID), spellId, name, duration, expires,
-- fromPlayer (true, false or nil = unknown) }; times in the client's GetTime
-- seconds.
--
-- An Aura is the Snack's Buff when its spell is one the Snack has a Learned
-- Buff for, or the very spell the item casts, or (only for a Buff longer than
-- SHORT, as another rank) has that spell's name: every food casts a spell
-- named "Food", so a short Aura matches by its spell only. Food casts an
-- eating spell and its real Buff ("Well Fed") comes later from another
-- spell: the Tracker learns it as the first new (or refreshed) Aura of the player longer
-- than SHORT that turns up within LEARN_WINDOW seconds of using the Snack,
-- while the Snack is being eaten (its eating Aura runs) and has no Buff
-- longer than SHORT, for EAT_MIN seconds at least. Its eating Aura is a short Aura of its own spell, or
-- (Forever: "Nutritious Food" puts an Aura of another spell on you) a short
-- Aura that began within EAT_START seconds of using it. Only Food & Drink is
-- eaten: a potion with a short Buff of its own (Free Action Potion) learns
-- nothing this way, nor does food eaten together with a drink. When the
-- Tracker knows the client's name of Well Fed (tracker.wellFed), a food
-- learns only an Aura of that name (not a totem dropped while eating). Any
-- Snack learns an Aura named after its item (Dragonbreath Chili).
--
-- While the client hides the player's Auras (secret values in combat) the
-- Tracker keeps counting down the timers it last read, and a Snack used
-- meanwhile gets an Estimate from the full time of its Buff seen before
-- (a food: after the EAT seconds of eating, counted down as well). On
-- Forever this also happens out of combat (seen in a dungeon). When only
-- some Auras are hidden, the readable ones are read (a partial Read).
local _, ns = ...

local Buffs = {}
ns.Buffs = Buffs

Buffs.LEARN_WINDOW = 45 -- seconds after a use in which a new Aura is learned
Buffs.SHORT = 60 -- an eating or drinking Aura is shorter; a real Buff longer

Buffs.EAT = 10 -- seconds of eating until the food's Buff (Well Fed) comes
Buffs.EAT_START = 3 -- seconds between a use and the start of its eating Aura
Buffs.EAT_MIN = 2 -- seconds of eating before a new Aura can be the food's Buff
Buffs.EAT_GRACE = 5 -- seconds after the eating Aura ends in which its Buff may still come

-- Whether the Aura runs longer than SHORT (or for good): a real Buff.
local function long(aura)
  local duration = tonumber(aura.duration) or 0
  return duration <= 0 or duration > Buffs.SHORT
end

-- How aura is snack's Buff: "learned" (a Learned Buff), "own" (the item's
-- own spell), "name" (a long Aura with that spell's name), or nil when it is
-- not; learned = the Snack's Learned Buff or nil.
function Buffs.MatchKind(snack, aura, learned)
  local id = aura.spellId
  -- A Learned Buff counts only as a real Buff (long) and never as one of the
  -- player's own spells: older builds learned "Food", "Drink" or a class
  -- Buff cast right after (Lightning Shield after a rum) by mistake.
  if id and learned and learned.spells and learned.spells[id] and long(aura) and not aura.playerSpell then
    return "learned"
  end
  if id and snack.spellID and id == snack.spellID then return "own" end
  if aura.name and snack.spellName and aura.name == snack.spellName and long(aura) then return "name" end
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
  return setmetatable({ timers = {}, uses = {}, seen = nil, eating = {}, eatAura = {} }, Tracker)
end

-- Whether a short Aura that is not the Snack's by its spell is its eating
-- (Forever food): the one seen as such before, or one that began within
-- EAT_START of the Snack's last use. Remembered by the Aura's instance.
function Tracker:eatingAura(snack, aura)
  if aura.id == nil or long(aura) or snack.food == false then return false end
  if self.eatAura[snack.itemID] == aura.id then return true end
  local used = self.uses[snack.itemID]
  local start = (tonumber(aura.expires) or 0) - (tonumber(aura.duration) or 0)
  if used and math.abs(start - used) <= Buffs.EAT_START then
    self.eatAura[snack.itemID] = aura.id
    return true
  end
  return false
end

-- The Snack was used at now (its spell was cast, or its count dropped).
function Tracker:Used(itemID, now, how)
  self.uses[itemID] = now
  self.usedHow = self.usedHow or {}
  self.usedHow[itemID] = how
end

-- The Snacks that may learn a new Aura now: used within LEARN_WINDOW, their
-- Buff not known to be running (no timer, or only a SHORT one), and being
-- eaten for EAT_MIN seconds at least (eatingSince[itemID] = when their
-- eating Aura began: a Buff at the very start is another's). All of them when they cast the same spell (the same
-- food twice), else none when more than one (food and drink: which gave it?).
--
-- aura = the new Aura, nameOf[itemID] = the item's name, longNames = { [name]
-- = true } of the long Auras running now. When the eaten Snacks cast different
-- spells (food and Dragonbreath Chili eaten together), the Aura goes to the one
-- whose item has its name ("Dragonbreath Chili"), else to the only one whose
-- item does not name another running Aura (the food gets "Well Fed"), else to
-- none. A Snack used, not eaten, learns an Aura with its item's very name.
function Tracker:learnable(now, eatingSince, spellOf, aura, nameOf, longNames)
  local list, named = {}, nil
  for id, t in pairs(self.uses) do
    if now - t > Buffs.LEARN_WINDOW then
      self.uses[id] = nil
    else
      local timer = self.timers[id]
      local running = timer and (timer.permanent or timer.duration > Buffs.SHORT)
      local since = eatingSince[id]
      if not running and since and now - since >= Buffs.EAT_MIN then list[#list + 1] = id end
      if not running and aura and nameOf and nameOf[id] and nameOf[id] == aura.name then named = id end
    end
  end
  if named then return { named } end
  if self.wellFed and aura and aura.name ~= self.wellFed then return {} end
  -- Several eaten: the one used last wins when it was used clearly later
  -- (a second food started while eating the first; on Forever every food's
  -- eating is the one "Food" Aura). Used together (food and drink at once):
  -- see below.
  if #list > 1 then
    table.sort(list, function(a, b) return self.uses[a] > self.uses[b] end)
    if self.uses[list[1]] - self.uses[list[2]] >= Buffs.EAT_MIN then list = { list[1] } end
  end
  local same = true
  for i = 2, #list do
    if spellOf[list[i]] ~= spellOf[list[1]] then same = false end
  end
  if same then return list end
  local free = {}
  for _, id in ipairs(list) do
    if not (nameOf and nameOf[id] and longNames and longNames[nameOf[id]]) then free[#free + 1] = id end
  end
  if #free == 1 then return free end
  return {}
end

-- Whether the Snack is eaten for its Buff: it has a Learned Buff that
-- comes from another spell than the one the item casts (food; a flask's
-- own spell is its Buff).
function Buffs.Eaten(snack, learned)
  if not learned or not learned.spells or next(learned.spells) == nil then return false end
  return not (snack.spellID and learned.spells[snack.spellID])
end

-- Reads the player's Auras: sets every Snack's timer from them and learns
-- new Buffs. snacks = the Snacks; learnedOf(itemID) = its Learned Buff or
-- nil. partial = the client hid some of the Auras (these are the readable
-- ones): a Snack with none of them keeps the timer it had, and nothing is
-- learned. Returns two lists: learned = { { itemID, spellId,
-- name } } (new Learned Buffs, to store), durations = { { itemID, duration } }
-- (the full time of each running Buff, short ones too, to store for the
-- Estimate; for food the later, longer Buff wins while both run).
function Tracker:Read(snacks, auras, now, learnedOf, partial)
  local timers, matched, seen, eating, eatingSince, spellOf, nameOf, longNames = {}, {}, {}, {}, {}, {}, {}, {}
  local eatingEnds, knownBy = {}, {}
  local learnedBy = {} -- asked once per Snack, not once per Snack and Aura
  for _, snack in ipairs(snacks) do
    spellOf[snack.itemID], nameOf[snack.itemID] = snack.spellID, snack.name
    learnedBy[snack.itemID] = learnedOf(snack.itemID)
  end
  for _, aura in ipairs(auras) do
    if aura.name and long(aura) then longNames[aura.name] = true end
  end
  for _, aura in ipairs(auras) do
    -- by instance, with when it began: a refreshed Buff keeps its instance
    if aura.id ~= nil then seen[aura.id] = (tonumber(aura.expires) or 0) - (tonumber(aura.duration) or 0) end
    for _, snack in ipairs(snacks) do
      local learned = learnedBy[snack.itemID]
      local kind = Buffs.MatchKind(snack, aura, learned)
      if not kind and self:eatingAura(snack, aura) then kind = "own" end
      if kind then
        -- Another food's Learned Buff may be this food's too (foods of one
        -- stat share their Well Fed): only the item's own spell blocks learning.
        if kind ~= "learned" then matched[aura] = true else
          knownBy[aura] = snack.itemID
          -- the food that knows this Buff was itself just used: it is its
          -- Buff (a late Well Fed while another food is eaten), not the other's
          local used = self.uses[snack.itemID]
          if used and now - used <= Buffs.LEARN_WINDOW then matched[aura] = true end
        end
        timers[snack.itemID] = later(timers[snack.itemID], timerOf(aura))
        if kind == "own" and not long(aura) and snack.food ~= false then
          local since = (tonumber(aura.expires) or 0) - (tonumber(aura.duration) or 0)
          if not eatingSince[snack.itemID] or since > eatingSince[snack.itemID] then
            eatingSince[snack.itemID] = since
            eatingEnds[snack.itemID] = tonumber(aura.expires) or 0
          end
        end
        if isEating(kind, aura, learned) then
          eating[snack.itemID] = { buffAt = aura.expires - aura.duration + Buffs.EAT, ends = aura.expires }
        end
      end
    end
  end
  local durations = {}
  for id, t in pairs(timers) do
    if not t.permanent then durations[#durations + 1] = { itemID = id, duration = t.duration } end
  end
  table.sort(durations, function(a, b) return a.itemID < b.itemID end)
  if partial then
    -- Its Buff may be one of the hidden Auras: what was known stands.
    for id, t in pairs(self.timers) do
      if not timers[id] then
        timers[id] = t
        eating[id] = eating[id] or self.eating[id]
      end
    end
    for id, began in pairs(self.seen or {}) do
      if seen[id] == nil then seen[id] = began end
    end
    self.timers, self.eating, self.seen = timers, eating, seen
    return {}, durations
  end
  self.timers, self.eating = timers, eating
  durations = {}
  -- Eating now, or in the last read (Well Fed may come in the same update
  -- that ends the eating Aura), or eaten to the end up to EAT_GRACE seconds
  -- ago: a food with short eating (Roasted Boar Meat) gets its Buff only as
  -- its eating runs out, maybe a little later. Standing up early ends that.
  local eatingOrJust = {}
  for id, since in pairs(self.wasEating or {}) do eatingOrJust[id] = since end
  self.ate = self.ate or {}
  for id, since in pairs(eatingSince) do
    eatingOrJust[id] = since
    self.ate[id] = { since = since, ends = eatingEnds[id] or 0 }
  end
  for id, e in pairs(self.ate) do
    if not eatingSince[id] then
      local ranOut = e.ends > 0 and now >= e.ends - 1
      if ranOut and now - e.ends <= Buffs.EAT_GRACE then eatingOrJust[id] = eatingOrJust[id] or e.since
      elseif not ranOut or now - e.ends > Buffs.EAT_GRACE then self.ate[id] = nil end
    end
  end
  self.wasEating = eatingSince

  local learned = {}
  if self.seen then -- the first read after login knows no "new" Aura
    for _, aura in ipairs(auras) do
      local before = aura.id ~= nil and self.seen[aura.id]
      local new = aura.id ~= nil and (not before or seen[aura.id] > before + 1) -- new, or refreshed
      local why
      if new and long(aura) then
        if matched[aura] then why = "a Snack's Buff"
        elseif not aura.spellId then why = "no spell ID"
        elseif aura.fromPlayer == false then why = "not cast by you"
        elseif aura.playerSpell then why = "your own spell" end
      end
      if new and long(aura) and not why then
        local pending = 0
        for _, t in pairs(self.uses) do if now - t <= Buffs.LEARN_WINDOW then pending = pending + 1 end end
        local list = self:learnable(now, eatingOrJust, spellOf, aura, nameOf, longNames)
        for _, id in ipairs(list) do
          self.uses[id] = nil
          learned[#learned + 1] = { itemID = id, spellId = aura.spellId, name = aura.name }
          timers[id] = later(timers[id], timerOf(aura))
        end
        local eatingNow = 0
        for id in pairs(eatingOrJust) do if self.uses[id] then eatingNow = eatingNow + 1 end end
        why = #list > 0 and ("learned by " .. #list) or (pending == 0 and "nothing used in 45 s")
          or (string.format("%d used, %d eating: %s", pending, eatingNow, eatingNow == 0 and "none eating long enough" or "can't tell which"))
        if #list == 0 and knownBy[aura] then why = "already known by item " .. knownBy[aura] .. "; " .. why end
        if #list == 0 and pending > 0 then
          local ids = {}
          for id, t in pairs(self.uses) do ids[#ids + 1] = id .. "@" .. math.floor(now - t + 0.5) .. "s" .. (eatingOrJust[id] and "*" or "")
            .. (self.usedHow and self.usedHow[id] and ("(" .. self.usedHow[id] .. ")") or "") end
          table.sort(ids)
          why = why .. " [" .. table.concat(ids, " ") .. "]"
        end
      end
      if why then
        -- the last few new Buffs and what became of them, for /snack debug
        self.trace = self.trace or {}
        local values = type(aura.points) == "table" and #aura.points > 0 and (", values " .. table.concat(aura.points, "/")) or ""
        table.insert(self.trace, 1, string.format("%s (%s, %ds%s): %s", tostring(aura.name), tostring(aura.spellId),
          math.floor((tonumber(aura.duration) or 0) + 0.5), values, why))
        self.trace[7] = nil
      end
    end
  end
  self.seen = seen

  for id, t in pairs(timers) do
    if not t.permanent then durations[#durations + 1] = { itemID = id, duration = t.duration } end
  end
  table.sort(durations, function(a, b) return a.itemID < b.itemID end)
  return learned, durations
end

-- What the Tracker knows about the Snack, for /snack debug.
function Tracker:Debug(itemID, now)
  local used = self.uses[itemID]
  local eat = self.wasEating and self.wasEating[itemID]
  return "used " .. (used and (math.floor(now - used + 0.5) .. " s ago") or "not lately")
    .. ", eating " .. (eat and (math.floor(now - eat + 0.5) .. " s") or "no")
end

-- The Snack was used while the Auras cannot be read: its Buff runs for
-- duration (the full time seen before) from now, as an Estimate. eaten =
-- it is eaten for its Buff (Buffs.Eaten): the EAT seconds of eating are
-- counted down first, and the Buff runs from their end.
function Tracker:Estimate(itemID, now, duration, eaten)
  if type(duration) ~= "number" or duration <= 0 then return false end
  local start = now
  if eaten then
    start = now + Buffs.EAT
    self.eating[itemID] = { buffAt = start, ends = start, estimated = true }
  else
    self.eating[itemID] = nil
  end
  self.timers[itemID] = { expires = start + duration, duration = duration, estimated = true }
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
