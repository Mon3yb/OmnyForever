-- GoldDigger: the Source of looted items and money (pure): what a loot
-- window was opened on, read from the GUIDs the client gives per loot slot
-- (GetLootSourceInfo), and which Source a later loot message belongs to.
-- The loot messages (CHAT_MSG_LOOT, CHAT_MSG_MONEY) name no Source and often
-- arrive after the window closed, so each window leaves its slots in the
-- Pending list (Source.Window) and the messages take from it
-- (Source.TakeItem, Source.TakeMoney); a message nothing is pending for
-- comes from Source.OTHER (a roll won in a group, a quest item looted
-- without a window, ...).
local _, ns = ...

local Source = {}
ns.Source = Source

-- How long (seconds) a closed window's slots wait for their loot messages.
Source.MAX_AGE = 10

-- The Source of loot that no loot window explains.
Source.OTHER = { kind = "other" }

-- The Source of the player's share of money that someone else in the group
-- looted ("Your share of the loot is ...", no window of the player's own).
Source.SHARE = { kind = "share" }

-- The Source of a loot window whose slots the client does not say the
-- origin of (secret GUIDs, as in instances).
Source.HIDDEN = { kind = "hidden" }

-- The Source of an item won by a roll in a group (Need / Greed): rolled on
-- (Source.Rolled), then received without a window of the player's own.
Source.ROLL = { kind = "roll" }
-- How long (seconds) an item rolled on waits for its loot message.
Source.ROLL_AGE = 5 * 60

-- Item `id` was rolled on or won at `now` (START_LOOT_ROLL, "You won: ..."):
-- `rolls` (a list) keeps it until its loot message takes it or ROLL_AGE
-- passed. The same item seen again only waits from `now` on.
function Source.Rolled(rolls, id, now)
  if type(rolls) ~= "table" or type(id) ~= "number" then return end
  for _, r in ipairs(rolls) do
    if r.id == id then r.at = now; return end
  end
  rolls[#rolls + 1] = { id = id, at = now }
end

-- Takes the roll of item `id` from `rolls` at `now`; whether there was one.
local function takeRoll(rolls, id, now)
  if type(rolls) ~= "table" then return false end
  local i, found = 1, false
  while rolls[i] do
    local r = rolls[i]
    if now - r.at > Source.ROLL_AGE or (not found and r.id == id) then
      found = found or (r.id == id and now - r.at <= Source.ROLL_AGE)
      table.remove(rolls, i)
    else
      i = i + 1
    end
  end
  return found
end

-- The GUID types whose 6th part is the ID of the NPC or object.
local NPC = { Creature = true, Vehicle = true, Pet = true }

-- The Source of a loot slot from the GUID it came from ("Creature-0-1-2-3-
-- <npcID>-<spawn>", "GameObject-...-<objectID>-...", "Item-..."), as
-- { kind, id, guid }: "mob" (an NPC's corpse), "object" (an herb, an ore
-- vein, a chest, any object in the world), "container" (an item opened from
-- the bags: a clam, a lockbox, a satchel, or disenchanted; Game.ItemOfGUID
-- may name its item ID),
-- "fishing" (`fishing`: the window is fishing loot, IsFishingLoot), "other".
-- `gathered`: the same corpse was looted before in an earlier window, so
-- this window is skinning (or mining, herbalism) it: kind "gather" with the
-- NPC's ID.
function Source.FromGUID(guid, fishing, gathered)
  if fishing then return { kind = "fishing", guid = type(guid) == "string" and guid or nil } end
  if type(guid) ~= "string" then return { kind = "other" } end
  local parts = {}
  for part in (guid .. "-"):gmatch("([^-]*)-") do parts[#parts + 1] = part end
  local kind = parts[1]
  if NPC[kind] then
    return { kind = gathered and "gather" or "mob", id = tonumber(parts[6]), guid = guid }
  end
  if kind == "GameObject" then return { kind = "object", id = tonumber(parts[6]), guid = guid } end
  if kind == "Item" then return { kind = "container", guid = guid } end
  return { kind = "other", guid = guid }
end

-- How long (seconds) a bag item the player used (`used`: { id, at }) can be
-- the item a later loot window came from: Disenchant takes 3 s to cast.
Source.USED_AGE = 15

-- The item a loot window opened from an item ("container": disenchanting,
-- a clam, a lockbox) used up: the item ID its GUID names (`fromGUID`, when
-- the client says), else the bag item used last, when that was at most
-- USED_AGE seconds before `now`; nil when neither says.
function Source.ConsumedItem(fromGUID, used, now)
  if type(fromGUID) == "number" then return fromGUID end
  if type(used) == "table" and type(used.id) == "number" and type(used.at) == "number" and type(now) == "number"
    and now >= used.at and now - used.at <= Source.USED_AGE then return used.id end
end

-- The memory of one load (Main.lua keeps it) of the corpses and objects
-- opened: which were counted as looted (Source.Open) and which were emptied
-- (Source.Closed), which items were found on them (`dropped`, by GUID:
-- Source.TakeItem), which items were counted while they stayed in the corpse
-- (`left`, by GUID: Source.Left; Main.lua keeps it over a /reload), which items were closed with loot left in
-- them, and whether the client reports cleared slots at all.
-- Started afresh when it holds Source.MEMORY_MAX GUIDs.
Source.MEMORY_MAX = 500

function Source.Memory()
  return { counted = {}, emptied = {}, dropped = {}, left = {}, unfinished = {}, size = 0, clears = false }
end

local function note(memory, list, key)
  if memory[list][key] then return end
  if memory.size >= Source.MEMORY_MAX then
    memory.counted, memory.emptied, memory.dropped, memory.size = {}, {}, {}, 0
  end
  memory[list][key], memory.size = true, memory.size + 1
end

-- The kinds whose GUID stands for one corpse or object in the world: each
-- counts as looted once, however often its window opens (a corpse opened
-- again with loot left in it, an ore vein mined in several windows). A
-- container's GUID is the stack's: it counts every window, except the one
-- that goes on with an item closed with loot left in it. Fishing has no
-- corpse and counts every window.
local ONCE = { mob = true, gather = true, object = true }

-- The Source of a loot slot's `guid` in a window (`fishing`: fishing loot),
-- and whether it counts as one more looted now. A corpse emptied in an
-- earlier window is gathered (skinned, mined, herbed): kind "gather"; so is
-- one being `skinned` now (Source.Skinned: someone else emptied it, or it was
-- empty), and one gathered before whose window opens again.
function Source.Open(memory, guid, fishing, skinned)
  local src = Source.FromGUID(guid, fishing, skinned == true
    or type(guid) == "string" and (memory.emptied[guid] or memory.counted["gather:" .. guid]) == true)
  if src.kind == "container" then return src, not memory.unfinished[guid] end
  if not ONCE[src.kind] or type(guid) ~= "string" then return src, true end
  local key = src.kind .. ":" .. guid
  if memory.counted[key] then return src, false end
  note(memory, "counted", key)
  return src, true
end

-- Whether a loot window's `slots` ({ { item, money } }) are nothing but skins
-- and hides (`isLeather(id)`). Some mobs drop such items too (the scales of
-- murlocs and whelps), so this alone does not say that a corpse is skinned.
function Source.OnlyLeather(slots, isLeather)
  for _, slot in ipairs(slots) do
    if slot.money or not slot.item or not isLeather(slot.item) then return false end
  end
  return #slots > 0
end

-- How long (seconds) after the player's Skinning cast its loot window opens at most.
Source.SKIN_AGE = 5

-- Whether a loot window opened at `now` is the skinning of a corpse. `cast`:
-- the player's last cast no window took yet that was Skinning, or may have
-- been ({ at, skinning = true, or nil: the client does not say which spell });
-- `single`: all of the window is from one GUID; `onlyLeather`: Source.OnlyLeather.
function Source.Skinned(cast, now, single, onlyLeather)
  if type(cast) ~= "table" or now - cast.at > Source.SKIN_AGE then return false end
  return onlyLeather == true or cast.skinning == true and single == true
end

-- A Source as stored in a Session (Session.Credit): kind, id and name, no GUID.
function Source.Key(src)
  return { kind = src.kind, id = src.id, name = src.name }
end

-- Adds the slots of a loot window opened at `now` to `pending` (a list,
-- oldest window first) and drops windows older than Source.MAX_AGE. `at`:
-- where the window was opened, { place, group }; the loot taken from it later
-- is credited there, even when the character moved or left the group meanwhile. `slots`:
-- { { item = item ID or nil, money = true for coin, from = { { source, quantity }, ... } } }
-- (quantity: the count of the item, or the copper, from that Source; nil
-- when the client does not say; `link`: the item's link, for Source.Left).
-- `memory` (Source.Memory, optional): an item it counted while it stayed in
-- this corpse (Source.Left) is `counted`, so its loot message is not
-- counted once more.
function Source.Window(pending, slots, now, at, memory)
  Source.Prune(pending, now)
  at = type(at) == "table" and at or {}
  local window = { at = now, place = at.place, group = at.group, items = {}, money = {}, cleared = {}, guids = {}, dropped = {} }
  for _, slot in ipairs(type(slots) == "table" and slots or {}) do
    for _, f in ipairs(type(slot.from) == "table" and slot.from or {}) do
      local q = type(f.quantity) == "number" and f.quantity > 0 and f.quantity or nil
      if type(f.guid) == "string" then
        local list = window.guids[f.guid] or {}
        list[#list + 1] = slot.index
        window.guids[f.guid] = list
      end
      if slot.money then
        window.money[#window.money + 1] = { source = f.source, amount = q, slot = slot.index }
      elseif type(slot.item) == "number" then
        local list = window.items[slot.item] or {}
        local counted = memory and type(f.guid) == "string" and memory.left[f.guid] and memory.left[f.guid][slot.item]
        list[#list + 1] = { source = f.source, left = q or 1, slot = slot.index, guid = f.guid, link = slot.link,
          counted = counted or nil }
        window.items[slot.item] = list
      end
    end
  end
  pending[#pending + 1] = window
end

-- The open (newest) window's slot `index` was looted (LOOT_SLOT_CLEARED).
function Source.Cleared(pending, index)
  local window = pending[#pending]
  if window and type(index) == "number" then window.cleared[index] = true end
end

-- The open (newest) window closed at `now`: its slots wait Source.MAX_AGE
-- from now on. What was left in it (slots never cleared) cannot be what a
-- later loot message is about, so it is dropped; only when the client said
-- of any slot that it was cleared (else nothing is known and all stays).
-- `memory` (Source.Memory, optional) learns which GUIDs were emptied: all
-- their slots cleared, or, on a client that has never reported a cleared
-- slot, every GUID of the window. An item with a slot left is unfinished:
-- its next window is the same clam or lockbox opened again.
function Source.Closed(pending, memory, now)
  local window = pending[#pending]
  if not window or window.closedAt then return end
  window.closedAt = type(now) == "number" and now or window.at
  local reported = next(window.cleared) ~= nil
  if memory then
    if reported then memory.clears = true end
    for guid, slots in pairs(window.guids) do
      local all = true
      if memory.clears then
        for _, i in ipairs(slots) do
          if not window.cleared[i] then all = false end
        end
      end
      if all then note(memory, "emptied", guid) end
      if guid:find("^Item%-") then memory.unfinished[guid] = not all or nil end
    end
  end
  if not reported then return end
  local function kept(e) return e.slot == nil or window.cleared[e.slot] end
  for id, list in pairs(window.items) do
    local left = {}
    for _, e in ipairs(list) do if kept(e) then left[#left + 1] = e end end
    window.items[id] = #left > 0 and left or nil
  end
  local money = {}
  for _, e in ipairs(window.money) do if kept(e) then money[#money + 1] = e end end
  window.money = money
end

-- What stays in the corpse when the open (newest) window closes, to be
-- counted as looted (the game mails it; call before Source.Closed). `left`:
-- the slots InstaYoink left for the mail (its Boss mail), { { slot, id }, ... };
-- it leaves only what lies in a dungeon boss. Returns { { id, link, count, source, drops,
-- place, group }, ... } as Source.TakeItem does, for each that is still in
-- its slot, lies in a corpse whose GUID the client gave, and was not counted
-- before.
-- A window opened in a group gives none: others loot there, too. `memory`
-- (Source.Memory) keeps what was counted, so the same corpse opened again,
-- or the item taken by hand later, does not count it twice.
function Source.Left(pending, memory, left, now)
  local window = pending[#pending]
  local result = {}
  if not window or window.closedAt or window.group == true or type(left) ~= "table" or not memory then return result end
  for _, l in ipairs(left) do
    if type(l) == "table" and type(l.slot) == "number" and not window.cleared[l.slot] then
      for _, e in ipairs(window.items[l.id] or {}) do
        if e.slot == l.slot and e.left > 0 and not e.counted and type(e.guid) == "string" and e.source.kind == "mob" then
          memory.left[e.guid] = memory.left[e.guid] or { at = now }
          memory.left[e.guid][l.id] = true
          memory.dropped[e.guid] = memory.dropped[e.guid] or {}
          local first = not memory.dropped[e.guid][l.id]
          memory.dropped[e.guid][l.id] = true
          result[#result + 1] = { id = l.id, link = e.link, count = e.left, source = e.source, drops = first and 1 or nil,
            place = window.place, group = window.group }
          e.left = 0 -- no later loot message is about it
        end
      end
    end
  end
  return result
end

-- How long (seconds) a corpse is remembered over a /reload.
Source.LEFT_AGE = 86400

-- `left` (memory.left) as saved, junk and corpses older than LEFT_AGE out.
function Source.KeptLeft(left, now)
  local kept = {}
  for guid, e in pairs(type(left) == "table" and left or {}) do
    if type(guid) == "string" and type(e) == "table" and type(e.at) == "number" and now - e.at < Source.LEFT_AGE then
      kept[guid] = e
    end
  end
  return kept
end

-- How many of `count` of item `id` a loot message at `now` would take from
-- what was counted while it stayed in its corpse (Source.Left): the corpse
-- was opened again and the item taken by hand. Takes nothing.
function Source.PeekCounted(pending, id, count, now)
  Source.Prune(pending, now)
  local counted, left = 0, count
  for _, window in ipairs(pending) do
    for _, e in ipairs(window.items[id] or {}) do
      if left <= 0 then break end
      local take = math.min(e.left, left)
      left = left - take
      if e.counted then counted = counted + take end
    end
    if left <= 0 then break end
  end
  return counted
end

-- How long (seconds) a window that never closed (no LOOT_CLOSED seen) waits.
Source.MAX_OPEN = 120

-- Drops the windows of `pending` closed more than Source.MAX_AGE before
-- `now`, and those opened more than Source.MAX_OPEN before it that never
-- closed (a window open for long keeps its slots until it closes).
local function expired(w, now)
  if type(now) ~= "number" then return false end
  if type(w.closedAt) == "number" then return now - w.closedAt > Source.MAX_AGE end
  return type(w.at) == "number" and now - w.at > Source.MAX_OPEN
end

function Source.Prune(pending, now)
  local i = 1
  while i <= #pending do
    if expired(pending[i], now) then
      table.remove(pending, i)
    else
      i = i + 1
    end
  end
end

-- Whose `count` of item `id` a loot message at `now` is: { { source, count,
-- drops, place, group, counted }, ... } (counted: true for what Source.Left
-- counted before; place and group: of the window; drops: 1 when
-- this is the first of the item from that corpse, nil otherwise; with `memory`,
-- Source.Memory, also when its window was closed and opened again), taken from the
-- pending windows, oldest first; what no window holds comes from
-- Source.OTHER (no place and group: the current ones), or Source.ROLL when
-- `rolls` (optional, Source.Rolled) has a roll of it.
function Source.TakeItem(pending, id, count, now, rolls, memory)
  Source.Prune(pending, now)
  local result, left = {}, count
  for _, window in ipairs(pending) do
    local list = window.items[id]
    for _, e in ipairs(list or {}) do
      if left <= 0 then break end
      if e.left > 0 then
        local take = math.min(e.left, left)
        e.left, left = e.left - take, left - take
        local first = false
        if e.guid then
          local seen = memory and ONCE[e.source.kind] and memory.dropped or window.dropped -- a container's GUID is the stack's
          seen[e.guid] = seen[e.guid] or {}
          first = not seen[e.guid][id]
          seen[e.guid][id] = true
        end
        result[#result + 1] = { source = e.source, count = take, drops = first and 1 or nil, place = window.place,
          group = window.group, counted = e.counted }
      end
    end
    if left <= 0 then break end
  end
  if left > 0 then
    result[#result + 1] = { source = takeRoll(rolls, id, now) and Source.ROLL or Source.OTHER, count = left }
  end
  return result
end

-- The Source a loot message of item `id` / of money at `now` would be
-- credited to first (Source.TakeItem / TakeMoney), without taking anything;
-- nil when no window waits for it (it would be "other"). Auto-start asks:
-- loot from a container opened from the bags starts no Session.
function Source.PeekItem(pending, id, now)
  Source.Prune(pending, now)
  for _, window in ipairs(pending) do
    for _, e in ipairs(window.items[id] or {}) do
      if e.left > 0 then return e.source end
    end
  end
end

function Source.PeekMoney(pending, now)
  Source.Prune(pending, now)
  for _, window in ipairs(pending) do
    if window.money[1] then return window.money[1].source end
  end
end

-- Whose `copper` a money message at `now` is: { { source, copper, place,
-- group }, ... }. `fallback`: the Source when no window has coin
-- (Source.OTHER when nil; Source.SHARE for a share of a group's loot).
-- The coin of the oldest pending window that has any, shared by the amounts
-- the client gave per Source (equally when it gave none), whole copper, the
-- rest to the last; that window's coin is then taken. Source.OTHER when no
-- window has coin.
function Source.TakeMoney(pending, copper, now, fallback)
  Source.Prune(pending, now)
  for _, window in ipairs(pending) do
    local list = window.money
    if #list > 0 then
      window.money = {}
      local total = 0
      for _, e in ipairs(list) do total = total + (e.amount or 0) end
      local result, given = {}, 0
      for i, e in ipairs(list) do
        local share
        if i == #list then
          share = copper - given
        elseif total > 0 then
          share = math.floor(copper * (e.amount or 0) / total)
        else
          share = math.floor(copper / #list)
        end
        given = given + share
        if share > 0 then
          result[#result + 1] = { source = e.source, copper = share, place = window.place, group = window.group }
        end
      end
      return result
    end
  end
  return { { source = fallback or Source.OTHER, copper = copper } }
end
