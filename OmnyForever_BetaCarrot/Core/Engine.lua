-- BetaCarrot: decision core (pure Lua, no WoW API).
--
-- Interface:
--   local engine = ns.Engine.new(remembered)
--   local result = engine:Evaluate(snapshot)
--
-- remembered  { [slot] = itemID | false } the Remembered Items (BetaCarrotDB.remembered;
--             kept up to date in place, so they survive a reload). false = the
--             slot was empty: nothing comes back there.
--
-- snapshot (built by the WoW adapter; Equipment Slot keys are inventory slot IDs, see Slots):
--   paused      true while BetaCarrot is Paused: Situations are still
--               detected and resolved, but nothing is swapped
--   now         time in seconds (GetTime())
--   settings    { order?, situations?, assignments = { [Situation] = { [slot] = itemID? } } }
--               (see Situations.Detect; the Presets when situations is missing)
--               a missing entry means Unchanged
--   world       see Situations.Detect, plus inCombat
--   equipped    { [slot] = itemID? }
--   bags        { [itemID] = true } for every item in the bags
--   twoHanded   { [itemID] = true } for two-handed weapons among equipped/bag items
--   busy        true while the cursor holds an item or an Equipment Slot is locked
--   setSwap     nil, "running" while a Blizzard Equipment Set is being put on
--               (Equipment Manager), or "done" for the first evaluation after it
--   loading     true while the game state is not readable (loading screen and
--               the moments after it): nothing is decided, see Evaluate
--
-- result:
--   active      active Situation keys, highest Priority first
--   resolved    { [slot] = itemID } what BetaCarrot wants in each slot: the resolved
--               Assignment, Hand Overrides and Remembered Items coming back
--               (nil = left as it is)
--   actions     ordered list for the adapter to carry out right now:
--                 { kind = "swapSlots", slots = { a, b } }  exchange two partner slots
--                 { kind = "equip", slot = n, itemID = id } equip from the bags
--   waiting     true while a Blizzard Equipment Set is being put on: nothing
--               is issued, compared or forgotten until it has finished
--   loading     true for a loading snapshot: nothing is issued, compared,
--               remembered or forgotten (empty bags or slots there are not real)
--   pending     nil, or { stillEquipped = {ids}, wanted = {ids} } while a
--               Pending Swap waits for combat to end
--   restoring   { [slot] = itemID } Remembered Items that come back into Free Slots
--   handOverrides { [slot] = itemID } items kept by hand (Hand Override);
--               resolved holds them too
--   notices     things to tell the player exactly once:
--                 { kind = "missing", itemID }          item not in the bags
--                 { kind = "pending", stillEquipped, wanted }
--                 { kind = "pendingDone" }
--                 { kind = "handOverride", slot, itemID, situation }
--                 { kind = "notRestored", slot, itemID }  Remembered Item gone (forgotten)
--
-- engine:ClearHandOverrides() drops every Hand Override (the configured items
-- come back on the next evaluation); the Remembered Items stay.
--
-- Free Slot: an Equipment Slot no active Situation decides. BetaCarrot leaves it
-- to the player: what they put on there by hand stays. Before BetaCarrot
-- changes a slot that has no Remembered Item, it remembers what was in it; once
-- the slot is free again, that item comes back.
--
-- The engine remembers what it already reported, which actions it issued and
-- what was equipped last time, so the adapter can call Evaluate on every
-- event without spamming, repeating an equipment change that is still in
-- flight, or mistaking its own changes for the player's.
local _, ns = ...

local Slots = ns.Slots

local Engine = {}
Engine.__index = Engine
ns.Engine = Engine

-- Seconds to wait for the server to confirm an issued equipment change before
-- the same actions are issued again.
Engine.IN_FLIGHT_SECONDS = 2

function Engine.new(remembered)
  return setmetatable({
    remembered = remembered or {}, -- [slot] = itemID | false (Remembered Items)
    reportedMissing = {}, -- [itemID] = true while the "missing" notice was shown
    pendingKey = nil,     -- identity of the current Pending Swap
    issuedKey = nil,      -- identity of the last issued actions (+ equipment)
    issuedAt = nil,       -- snapshot.now when they were issued
    expected = {},        -- [slot] = { [itemID] = true } items our issued actions put there (any step);
                          -- only slots the actions change, dropped once the actions are done
    expectedFinal = nil,  -- [slot] = itemID | false each changed slot holds when the actions are done
    setWhilePaused = nil, -- true when a Blizzard Equipment Set finished while Paused
    arriving = {},        -- [slot] = { [itemID] = true } of those, the ones not there yet (in flight)
    lastEquipped = nil,   -- equipment seen by the previous unpaused evaluation
    handOverrides = {},   -- [slot] = { itemID, situation, wanted } (Hand Override)
  }, Engine)
end

function Engine:ClearHandOverrides()
  self.handOverrides = {}
end

local function isTwoHanded(snapshot, itemID)
  return itemID ~= nil and snapshot.twoHanded ~= nil and snapshot.twoHanded[itemID] == true
end

local function copySlots(t)
  local c = {}
  for _, slot in ipairs(Slots.ORDER) do c[slot] = t[slot] end
  return c
end

local function actionsKey(equipped, actions)
  local parts = {}
  for _, slot in ipairs(Slots.ORDER) do parts[#parts + 1] = tostring(equipped[slot]) end
  for _, a in ipairs(actions) do
    parts[#parts + 1] = a.kind .. ":" .. tostring(a.slot or (a.slots and a.slots[1])) .. ":" .. tostring(a.itemID)
  end
  return table.concat(parts, "|")
end

-- For each Equipment Slot, the highest active Situation that is not Unchanged
-- decides. Returns resolved items and, per slot, the deciding Situation.
--  * An active Situation with a Fishing Pole Condition that leaves the Main
--    Hand Unchanged keeps the Main Hand on the equipped fishing pole.
--  * The same item is never requested for two partner slots: the slot decided
--    by the higher Priority keeps it (ties go to the first slot of the pair).
--  * A two-handed Main Hand leaves the Off Hand Unchanged.
local function resolve(active, assignments, snapshot)
  local resolved, decidedBy, position = {}, {}, {}
  for _, slot in ipairs(Slots.ORDER) do
    for i, situation in ipairs(active) do
      local itemID = assignments[situation] and assignments[situation][slot]
      if not itemID and slot == Slots.MAIN_HAND and ns.Situations.KeepsFishingPole(snapshot.settings, situation) then
        itemID = snapshot.equipped[slot]
      end
      if itemID then
        resolved[slot], decidedBy[slot], position[slot] = itemID, situation, i
        break
      end
    end
  end
  for _, pair in ipairs(Slots.PAIRS) do
    local a, b = pair[1], pair[2]
    if resolved[a] and resolved[a] == resolved[b] then
      local loser = position[b] < position[a] and a or b
      resolved[loser], decidedBy[loser] = nil, nil
    end
  end
  if isTwoHanded(snapshot, resolved[Slots.MAIN_HAND] or snapshot.equipped[Slots.MAIN_HAND]) then
    resolved[Slots.OFF_HAND], decidedBy[Slots.OFF_HAND] = nil, nil
  end
  return resolved, decidedBy
end

-- Turns the resolved Assignment into equipment actions. An item that already
-- sits in the partner slot is moved by exchanging the slots, never by
-- equipping it a second time (Unique-Equipped).
local function plan(resolved, equipped, bags)
  local actions, missing = {}, {}
  local now = copySlots(equipped)
  for _, pair in ipairs(Slots.PAIRS) do
    local a, b = pair[1], pair[2]
    local wantsOther =
      (resolved[a] and resolved[a] ~= now[a] and resolved[a] == now[b]) or
      (resolved[b] and resolved[b] ~= now[b] and resolved[b] == now[a])
    if wantsOther then
      actions[#actions + 1] = { kind = "swapSlots", slots = { a, b } }
      now[a], now[b] = now[b], now[a]
    end
  end
  for _, slot in ipairs(Slots.ORDER) do
    local target = resolved[slot]
    if target and target ~= now[slot] then
      if bags[target] then
        actions[#actions + 1] = { kind = "equip", slot = slot, itemID = target }
      else
        missing[#missing + 1] = target
      end
    end
  end
  return actions, missing
end

-- The equipment after the actions have been carried out.
local function applyActions(equipped, actions)
  local final = copySlots(equipped)
  for _, action in ipairs(actions) do
    if action.kind == "swapSlots" then
      local a, b = action.slots[1], action.slots[2]
      final[a], final[b] = final[b], final[a]
    else
      final[action.slot] = action.itemID
    end
  end
  return final
end

-- Every item each changed slot holds before or at some step of the actions
-- (the adapter may carry them out across several evaluations), and what each
-- changed slot holds at the end. Slots the actions do not change are left
-- out: an item that merely sat there must not count as ours later (putting
-- it back by hand, or with a Blizzard Equipment Set, would otherwise not be
-- the player's change, and BetaCarrot would swap half of the set back).
local function expectedSteps(equipped, actions)
  local expected, final, now = {}, {}, copySlots(equipped)
  local function note(slot)
    if now[slot] then
      expected[slot] = expected[slot] or {}
      expected[slot][now[slot]] = true
    end
  end
  for _, action in ipairs(actions) do
    if action.kind == "swapSlots" then
      local a, b = action.slots[1], action.slots[2]
      now[a], now[b] = now[b], now[a]
      note(a); note(b)
    else
      now[action.slot] = action.itemID
      note(action.slot)
    end
  end
  for slot in pairs(expected) do
    final[slot] = now[slot] or false
    -- The item still there until the server confirms counts as in flight too.
    if equipped[slot] then expected[slot][equipped[slot]] = true end
  end
  return expected, final
end

-- What a Pending Swap would change: equipped items that leave and items that come in.
local function describePending(equipped, actions)
  local final = applyActions(equipped, actions)
  local function notIn(from, to)
    local inTo = {}
    for _, slot in ipairs(Slots.ORDER) do if to[slot] then inTo[to[slot]] = true end end
    local list = {}
    for _, slot in ipairs(Slots.ORDER) do
      local itemID = from[slot]
      if itemID and not inTo[itemID] then list[#list + 1] = itemID end
    end
    return list
  end
  return { stillEquipped = notIn(equipped, final), wanted = notIn(final, equipped) }
end

local function pendingKey(pending)
  return table.concat(pending.stillEquipped, ",") .. ">" .. table.concat(pending.wanted, ",")
end

local function isEquipped(equipped, itemID)
  for _, slot in ipairs(Slots.ORDER) do if equipped[slot] == itemID then return true end end
  return false
end

-- Each missing item is reported once, until it has been seen again
-- (in the bags or equipped).
function Engine:missingNotices(missing, snapshot, notices)
  for itemID in pairs(self.reportedMissing) do
    if snapshot.bags[itemID] or isEquipped(snapshot.equipped, itemID) then
      self.reportedMissing[itemID] = nil
    end
  end
  for _, itemID in ipairs(missing) do
    if not self.reportedMissing[itemID] then
      self.reportedMissing[itemID] = true
      notices[#notices + 1] = { kind = "missing", itemID = itemID }
    end
  end
end

-- Did the player put this item on by hand since the last evaluation?
function Engine:changedByHand(snapshot, slot)
  local last = self.lastEquipped
  local itemID = snapshot.equipped[slot]
  return last and itemID and itemID ~= last[slot]
    and not (self.expected[slot] and self.expected[slot][itemID]) or false
end

-- Hand Override: an item put on by hand in a slot a Situation decides stays
-- there while that Situation decides the slot with the same item.
function Engine:updateHandOverrides(snapshot, resolved, decidedBy, notices)
  for slot, o in pairs(self.handOverrides) do
    if decidedBy[slot] ~= o.situation or resolved[slot] ~= o.wanted
      or snapshot.equipped[slot] ~= o.itemID then
      self.handOverrides[slot] = nil
    end
  end
  for _, slot in ipairs(Slots.ORDER) do
    local itemID, decider = snapshot.equipped[slot], decidedBy[slot]
    if decider and itemID ~= resolved[slot] and self:changedByHand(snapshot, slot) then
      self.handOverrides[slot] = { itemID = itemID, situation = decider, wanted = resolved[slot] }
      notices[#notices + 1] = { kind = "handOverride", slot = slot, itemID = itemID, situation = decider }
    end
  end
end

-- Puts the Hand Override items into the resolved Assignment; the partner slot
-- gives up an item that is kept by hand next door.
function Engine:applyHandOverrides(resolved)
  local kept = {}
  for slot, o in pairs(self.handOverrides) do
    resolved[slot], kept[slot] = o.itemID, o.itemID
  end
  for slot, itemID in pairs(kept) do
    local partner = Slots.PARTNER[slot]
    if partner and not kept[partner] and resolved[partner] == itemID then resolved[partner] = nil end
  end
  return kept
end

function Engine:remember(slot, itemID)
  if self.remembered[slot] == nil then self.remembered[slot] = itemID or false end
end

-- The Fishing Pole rule: a pole put into the Main Hand by hand that an active
-- Situation keeps there replaced the weapons BetaCarrot did not change, so
-- they are remembered as they were before.
function Engine:rememberFishingPole(snapshot, active)
  if not snapshot.world.fishingPole or not self:changedByHand(snapshot, Slots.MAIN_HAND) then return end
  for _, key in ipairs(active) do
    if ns.Situations.KeepsFishingPole(snapshot.settings, key) then
      self:remember(Slots.MAIN_HAND, self.lastEquipped[Slots.MAIN_HAND])
      self:remember(Slots.OFF_HAND, self.lastEquipped[Slots.OFF_HAND])
      return
    end
  end
end

-- Items our issued actions bring into a slot are in flight until the slot
-- holds one of them or the in-flight grace period is over.
function Engine:settleArrivals(snapshot)
  if self.issuedAt and (snapshot.now or 0) - self.issuedAt >= Engine.IN_FLIGHT_SECONDS then
    self.arriving = {}
    return
  end
  for slot, items in pairs(self.arriving) do
    if items[snapshot.equipped[slot] or false] then self.arriving[slot] = nil end
  end
end

-- A slot that holds its final item is done, and so is one that holds an item
-- our actions never put there (the player took over): from then on a change
-- in that slot is the player's again.
function Engine:dropDoneExpected(equipped)
  local final = self.expectedFinal
  if not final then return end
  for slot, itemID in pairs(final) do
    local now = equipped[slot]
    if (now or false) == itemID or (now and not self.expected[slot][now]) then
      final[slot], self.expected[slot] = nil, nil
    end
  end
  if not next(final) then self.expectedFinal = nil end
end

-- After a Blizzard Equipment Set: in every slot the set put an item into,
-- the set replaces the Remembered Item (decided slots too: the Hand Override
-- keeps the set's item, and once the Situation ends it stays there instead
-- of the item from before). An item our own issued change brought in while
-- the set was running is ours, not the set's; a slot the set left empty
-- keeps its memory. (The set's items count as changed by hand anyway: our
-- expected items only cover the slots our actions change.)
function Engine:forgetReplacedBySet(snapshot)
  local last = self.lastEquipped
  if not last then return end
  for _, slot in ipairs(Slots.ORDER) do
    local itemID = snapshot.equipped[slot]
    local ours = self.expected[slot] and self.expected[slot][itemID]
    if itemID and itemID ~= last[slot] and not ours then self.remembered[slot] = nil end
  end
end

-- Forgets the Remembered Items of Free Slots that need nothing back: an empty
-- one, one that is back (and no issued change is still on its way into the
-- slot), one where the player put something on by hand, one the player wears
-- in the other Free Slot, and one that is gone (told once).
function Engine:forget(snapshot, decidedBy, notices)
  local equipped, remembered = snapshot.equipped, self.remembered
  for _, slot in ipairs(Slots.ORDER) do
    local itemID = remembered[slot]
    if itemID ~= nil and not decidedBy[slot] then
      local partner = Slots.PARTNER[slot]
      local wornNextDoor = partner and equipped[partner] == itemID
      local keep
      if itemID == false then
        keep = false
      elseif equipped[slot] == itemID then
        keep = self.arriving[slot] ~= nil -- not back yet: what we issued has not arrived
      elseif equipped[slot] and self:changedByHand(snapshot, slot) then
        keep = false -- the player's own gear now
      elseif snapshot.bags[itemID] then
        keep = true
      elseif wornNextDoor then
        keep = decidedBy[partner] ~= nil or remembered[partner] ~= nil -- else the player moved it there
      else
        keep = false
        notices[#notices + 1] = { kind = "notRestored", slot = slot, itemID = itemID }
      end
      if not keep then remembered[slot] = nil end
    end
  end
end

-- Remembered Items come back into Free Slots (not into a slot whose partner
-- needs the same item, and no Off Hand next to a two-handed Main Hand).
function Engine:restore(resolved, decidedBy, snapshot)
  local restoring = {}
  for _, slot in ipairs(Slots.ORDER) do
    local itemID = self.remembered[slot]
    if itemID and not decidedBy[slot] and resolved[slot] == nil and snapshot.equipped[slot] ~= itemID then
      local partner = Slots.PARTNER[slot]
      if not (partner and resolved[partner] == itemID) then
        resolved[slot], restoring[slot] = itemID, itemID
      end
    end
  end
  if restoring[Slots.OFF_HAND] and isTwoHanded(snapshot, resolved[Slots.MAIN_HAND] or snapshot.equipped[Slots.MAIN_HAND]) then
    resolved[Slots.OFF_HAND], restoring[Slots.OFF_HAND] = nil, nil
  end
  return restoring
end

-- Before BetaCarrot changes a slot it remembers what is in it (a two-handed
-- weapon also pushes the Off Hand off).
function Engine:rememberBefore(snapshot, actions)
  local equipped = snapshot.equipped
  for _, action in ipairs(actions) do
    if action.kind == "swapSlots" then
      self:remember(action.slots[1], equipped[action.slots[1]])
      self:remember(action.slots[2], equipped[action.slots[2]])
    else
      self:remember(action.slot, equipped[action.slot])
      if action.slot == Slots.MAIN_HAND and isTwoHanded(snapshot, action.itemID) then
        self:remember(Slots.OFF_HAND, equipped[Slots.OFF_HAND])
      end
    end
  end
end

function Engine:Evaluate(snapshot)
  local active = ns.Situations.Detect(snapshot.world, snapshot.settings, snapshot.now or 0)
  local resolved, decidedBy = resolve(active, snapshot.settings.assignments, snapshot)
  local result = { active = active, resolved = resolved, actions = {}, notices = {}, handOverrides = {},
    restoring = {} }
  if snapshot.loading then
    -- Right after a loading screen the map, the bags and the slots can read
    -- empty: such a snapshot would forget Remembered Items or look like a
    -- change by hand. lastEquipped stays; look again once it is readable.
    result.loading = true
    result.handOverrides = self:applyHandOverrides(resolved)
    return result
  end
  if snapshot.paused then
    -- lastEquipped stays: what changes while Paused counts as by hand on resume.
    self.pendingKey, self.handOverrides = nil, {}
    -- A set that finishes while Paused is taken on resume (with what else changed).
    if snapshot.setSwap == "done" then self.setWhilePaused = true end
    return result
  end
  if snapshot.setSwap == "running" then
    -- A Blizzard Equipment Set arrives slot by slot: a half-done set is
    -- neither compared nor swapped back. Look again once it has finished.
    result.waiting = true
    result.handOverrides = self:applyHandOverrides(resolved)
    return result
  end
  if snapshot.setSwap == "done" or self.setWhilePaused then
    self:forgetReplacedBySet(snapshot)
    self.setWhilePaused = nil
  end

  self:updateHandOverrides(snapshot, resolved, decidedBy, result.notices)
  self:rememberFishingPole(snapshot, active)
  self:settleArrivals(snapshot)
  self:forget(snapshot, decidedBy, result.notices)
  self:dropDoneExpected(snapshot.equipped)
  self.lastEquipped = copySlots(snapshot.equipped)
  result.handOverrides = self:applyHandOverrides(resolved)
  result.restoring = self:restore(resolved, decidedBy, snapshot)

  local actions, missing = plan(resolved, snapshot.equipped, snapshot.bags)
  self:missingNotices(missing, snapshot, result.notices)

  if #actions == 0 then
    self.pendingKey = nil
    return result
  end

  if snapshot.world.inCombat then
    local pending = describePending(snapshot.equipped, actions)
    local key = pendingKey(pending)
    if key ~= self.pendingKey then
      result.notices[#result.notices + 1] =
        { kind = "pending", stillEquipped = pending.stillEquipped, wanted = pending.wanted }
      self.pendingKey = key
    end
    result.pending = pending
    return result
  end

  if self.pendingKey then
    result.notices[#result.notices + 1] = { kind = "pendingDone" }
    self.pendingKey = nil
  end
  if snapshot.busy then
    return result -- cursor or slots busy: nothing issued, so nothing is held back
  end
  local key = actionsKey(snapshot.equipped, actions)
  local now = snapshot.now or 0
  if key == self.issuedKey and now - self.issuedAt < Engine.IN_FLIGHT_SECONDS then
    return result -- still in flight; repeating a slot exchange would undo it
  end
  self.issuedKey, self.issuedAt = key, now
  self.expected, self.expectedFinal = expectedSteps(snapshot.equipped, actions)
  self.arriving = {}
  for slot, items in pairs(self.expected) do
    for itemID in pairs(items) do
      if itemID ~= snapshot.equipped[slot] then
        self.arriving[slot] = self.arriving[slot] or {}
        self.arriving[slot][itemID] = true
      end
    end
  end
  self:rememberBefore(snapshot, actions)
  result.actions = actions
  return result
end
