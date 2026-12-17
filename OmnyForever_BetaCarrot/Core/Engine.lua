-- BetaCarrot: decision core (pure Lua, no WoW API).
--
-- Interface:
--   local engine = ns.Engine.new(baseline)
--   local result = engine:Evaluate(snapshot)
--
-- baseline    { [slot] = itemID | false } the Baseline (BetaCarrotDB.baseline;
--             kept up to date in place, so it survives a reload): what the
--             player wears in each Equipment Slot when no Situation decides
--             it. false = empty: nothing comes back there. A slot without an
--             entry is unknown.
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
--               Assignment, Hand Overrides and Baseline items coming back
--               (nil = left as it is)
--   decidedBy   { [slot] = Situation key } the Situation deciding each slot (nil: a Free Slot)
--   actions     ordered list for the adapter to carry out right now:
--                 { kind = "swapSlots", slots = { a, b } }  exchange two partner slots
--                 { kind = "equip", slot = n, itemID = id } equip from the bags
--   waiting     true while a Blizzard Equipment Set is being put on: nothing
--               is issued, compared or forgotten until it has finished
--   loading     true for a loading snapshot: nothing is issued, compared,
--               learned (empty bags or slots there are not real)
--   pending     nil, or { stillEquipped = {ids}, wanted = {ids} } while a
--               Pending Swap waits for combat to end
--   restoring   { [slot] = itemID } Baseline items that come back into Free Slots
--   missing     { [slot] = itemID } Baseline items of Free Slots that are in
--               neither the bags nor the equipment (they stay in the Baseline)
--   handOverrides { [slot] = itemID } items kept by hand (Hand Override);
--               resolved holds them too
--   notices     things to tell the player exactly once:
--                 { kind = "missing", itemID }          item not in the bags
--                 { kind = "pending", stillEquipped, wanted }
--                 { kind = "pendingDone" }
--                 { kind = "handOverride", slot, itemID, situation }
--                 { kind = "baselineMissing", slot, itemID }  Baseline item not there (kept)
--
-- engine:ClearHandOverrides() drops every Hand Override (the configured items
-- come back on the next evaluation); the Baseline stays.
--
-- Free Slot: an Equipment Slot no active Situation decides. BetaCarrot leaves it
-- to the player: what they put on there by hand stays and becomes the slot's
-- Baseline. When a slot becomes free again and holds something else (the
-- Situation's item), its Baseline item comes back. The Baseline learns only
-- from the player (see Engine:learn), never from a Situation's swap.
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

function Engine.new(baseline)
  return setmetatable({
    baseline = baseline or {}, -- [slot] = itemID | false (the Baseline)
    reportedMissing = {}, -- [itemID] = true while the "missing" notice was shown
    reportedBaseline = {}, -- [slot] = itemID while its "baselineMissing" notice was shown
    pendingKey = nil,     -- identity of the current Pending Swap
    issuedKey = nil,      -- identity of the last issued actions (+ equipment)
    issuedAt = nil,       -- snapshot.now when they were issued
    expected = {},        -- [slot] = { [itemID | false] = true } items our issued actions put there (any
                          -- step, false = emptied); only slots the actions change, dropped once done
    expectedFinal = nil,  -- [slot] = itemID | false each changed slot holds when the actions are done
    setWhilePaused = nil, -- true when a Blizzard Equipment Set finished while Paused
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
local function expectedSteps(snapshot, actions)
  local equipped = snapshot.equipped
  local expected, final, now = {}, {}, copySlots(equipped)
  local function note(slot)
    expected[slot] = expected[slot] or {}
    expected[slot][now[slot] or false] = true
  end
  for _, action in ipairs(actions) do
    if action.kind == "swapSlots" then
      local a, b = action.slots[1], action.slots[2]
      now[a], now[b] = now[b], now[a]
      note(a); note(b)
    else
      now[action.slot] = action.itemID
      note(action.slot)
      if action.slot == Slots.MAIN_HAND and isTwoHanded(snapshot, action.itemID) then
        now[Slots.OFF_HAND] = nil -- the server pushes the Off Hand off
        note(Slots.OFF_HAND)
      end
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

-- Did the player take their own Baseline item out of this slot by hand since
-- the last evaluation? (Taking off anything else, such as a fishing pole or a
-- Situation's item, brings the Baseline item back; an Off Hand pushed off by
-- a two-handed Main Hand is not taken off.)
function Engine:emptiedByHand(snapshot, slot)
  local last = self.lastEquipped
  if not (last and last[slot] and snapshot.equipped[slot] == nil) then return false end
  if self.baseline[slot] ~= last[slot] then return false end
  if self.expected[slot] and self.expected[slot][false] then return false end
  return not (slot == Slots.OFF_HAND and isTwoHanded(snapshot, snapshot.equipped[Slots.MAIN_HAND]))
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

-- A slot without a Baseline entry takes this item (false: empty).
function Engine:remember(slot, itemID)
  if self.baseline[slot] == nil then self.baseline[slot] = itemID or false end
end

-- The Fishing Pole rule: a pole put into the Main Hand by hand that an active
-- Situation keeps there replaced the weapons BetaCarrot did not change, so
-- they stay the Baseline (a slot without an entry takes them).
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
-- the set's item becomes the Baseline (decided slots too: the Hand Override
-- keeps the set's item, and once the Situation ends it stays there instead
-- of the item from before). An item our own issued change brought in while
-- the set was running is ours, not the set's; a slot the set left empty
-- keeps its Baseline. (The set's items count as changed by hand anyway: our
-- expected items only cover the slots our actions change.)
-- A fishing pole that an active Situation keeps in the Main Hand is left to
-- the Fishing Pole rule (the weapons from before stay the Baseline).
function Engine:learnFromSet(snapshot, active)
  local last = self.lastEquipped
  if not last then return end
  local keepsPole = false
  for _, key in ipairs(active) do
    if ns.Situations.KeepsFishingPole(snapshot.settings, key) then keepsPole = true end
  end
  for _, slot in ipairs(Slots.ORDER) do
    local itemID = snapshot.equipped[slot]
    local ours = self.expected[slot] and self.expected[slot][itemID]
    local pole = slot == Slots.MAIN_HAND and keepsPole and snapshot.world.fishingPole
    if itemID and itemID ~= last[slot] and not ours and not pole then self.baseline[slot] = itemID end
  end
end

-- The Baseline learns from the player in Free Slots: a slot without an entry
-- takes what it holds; a change by hand becomes the slot's Baseline (taking
-- the Baseline item off by hand: empty). An item moved by hand out of the partner slot's Baseline
-- leaves that slot the item it pushed out (or empty), unless the partner was
-- changed by hand itself.
function Engine:learn(snapshot, decidedBy)
  local equipped, baseline, last = snapshot.equipped, self.baseline, self.lastEquipped
  local changed = {}
  for _, slot in ipairs(Slots.ORDER) do
    if not decidedBy[slot] then
      if self:changedByHand(snapshot, slot) or self:emptiedByHand(snapshot, slot) then
        baseline[slot], changed[slot] = equipped[slot] or false, true
      elseif baseline[slot] == nil then
        baseline[slot] = equipped[slot] or false
      end
    end
  end
  for slot in pairs(changed) do
    local partner, itemID = Slots.PARTNER[slot], baseline[slot]
    if partner and itemID and not changed[partner] and baseline[partner] == itemID then
      local pushedOut = last[slot]
      baseline[partner] = (pushedOut and pushedOut ~= itemID) and pushedOut or false
    end
  end
end

-- Baseline items come back into Free Slots that hold something else: from the
-- bags, or by an exchange with the partner slot when that one gets something
-- else (not into a slot whose partner needs the same item, and no Off Hand
-- next to a two-handed Main Hand). A Baseline item in neither bags nor
-- equipment stays in the Baseline and is reported once (until it is seen again).
function Engine:restore(resolved, decidedBy, snapshot, notices)
  local equipped, bags = snapshot.equipped, snapshot.bags
  local wanted, restoring, missing = {}, {}, {}
  for _, slot in ipairs(Slots.ORDER) do
    local itemID = self.baseline[slot]
    if itemID and not decidedBy[slot] and resolved[slot] == nil and equipped[slot] ~= itemID then
      local partner = Slots.PARTNER[slot]
      if not (partner and resolved[partner] == itemID) then wanted[slot] = itemID end
    end
  end
  for slot, itemID in pairs(wanted) do
    local partner = Slots.PARTNER[slot]
    local nextDoor = partner and equipped[partner] == itemID
    local partnerTakesOther = nextDoor and ((wanted[partner] and wanted[partner] ~= itemID)
      or (resolved[partner] and resolved[partner] ~= itemID))
    if bags[itemID] or partnerTakesOther then
      restoring[slot] = itemID
    elseif not nextDoor and not isEquipped(equipped, itemID) then
      missing[slot] = itemID
    end
  end
  if restoring[Slots.OFF_HAND] and isTwoHanded(snapshot, restoring[Slots.MAIN_HAND] or resolved[Slots.MAIN_HAND] or equipped[Slots.MAIN_HAND]) then
    restoring[Slots.OFF_HAND] = nil
  end
  for slot, itemID in pairs(restoring) do resolved[slot] = itemID end
  for slot, itemID in pairs(self.reportedBaseline) do
    if missing[slot] ~= itemID then self.reportedBaseline[slot] = nil end
  end
  for _, slot in ipairs(Slots.ORDER) do
    local itemID = missing[slot]
    if itemID and self.reportedBaseline[slot] ~= itemID then
      self.reportedBaseline[slot] = itemID
      notices[#notices + 1] = { kind = "baselineMissing", slot = slot, itemID = itemID }
    end
  end
  return restoring, missing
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
  local result = { active = active, resolved = resolved, decidedBy = decidedBy, actions = {}, notices = {},
    handOverrides = {}, restoring = {}, missing = {} }
  if snapshot.loading then
    -- Right after a loading screen the map, the bags and the slots can read
    -- empty: such a snapshot would look like items gone or like a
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
    self:learnFromSet(snapshot, active)
    self.setWhilePaused = nil
  end

  self:updateHandOverrides(snapshot, resolved, decidedBy, result.notices)
  self:rememberFishingPole(snapshot, active)
  self:learn(snapshot, decidedBy)
  self:dropDoneExpected(snapshot.equipped)
  self.lastEquipped = copySlots(snapshot.equipped)
  result.handOverrides = self:applyHandOverrides(resolved)
  result.restoring, result.missing = self:restore(resolved, decidedBy, snapshot, result.notices)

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
  local expected, final = expectedSteps(snapshot, actions)
  -- A slot of the previous issue whose item may still land stays ours: else
  -- a late Situation item would count as put on by hand (and as Baseline).
  if self.expectedFinal and self.issuedAt and now - self.issuedAt < Engine.IN_FLIGHT_SECONDS then
    for slot, itemID in pairs(self.expectedFinal) do
      if final[slot] == nil then expected[slot], final[slot] = self.expected[slot], itemID end
    end
  end
  self.issuedKey, self.issuedAt = key, now
  self.expected, self.expectedFinal = expected, final
  self:rememberBefore(snapshot, actions)
  result.actions = actions
  return result
end
