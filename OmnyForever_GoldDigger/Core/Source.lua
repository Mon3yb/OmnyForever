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

-- How long (seconds) a window's slots wait for their loot messages.
Source.MAX_AGE = 10

-- The Source of loot that no loot window explains.
Source.OTHER = { kind = "other" }

-- The Source of the player's share of money that someone else in the group
-- looted ("Your share of the loot is ...", no window of the player's own).
Source.SHARE = { kind = "share" }

-- The Source of a loot window whose slots the client does not say the
-- origin of (secret GUIDs, as in instances).
Source.HIDDEN = { kind = "hidden" }

-- The GUID types whose 6th part is the ID of the NPC or object.
local NPC = { Creature = true, Vehicle = true, Pet = true }

-- The Source of a loot slot from the GUID it came from ("Creature-0-1-2-3-
-- <npcID>-<spawn>", "GameObject-...-<objectID>-...", "Item-..."), as
-- { kind, id, guid }: "mob" (an NPC's corpse), "object" (an herb, an ore
-- vein, a chest, any object in the world), "container" (an item opened from
-- the bags: a clam, a lockbox, a satchel; its GUID names no item ID),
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
-- when the client does not say).
function Source.Window(pending, slots, now, at)
  Source.Prune(pending, now)
  at = type(at) == "table" and at or {}
  local window = { at = now, place = at.place, group = at.group, items = {}, money = {}, cleared = {} }
  for _, slot in ipairs(type(slots) == "table" and slots or {}) do
    for _, f in ipairs(type(slot.from) == "table" and slot.from or {}) do
      local q = type(f.quantity) == "number" and f.quantity > 0 and f.quantity or nil
      if slot.money then
        window.money[#window.money + 1] = { source = f.source, amount = q, slot = slot.index }
      elseif type(slot.item) == "number" then
        local list = window.items[slot.item] or {}
        list[#list + 1] = { source = f.source, left = q or 1, slot = slot.index }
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

-- The open (newest) window closed: what was left in it (slots never
-- cleared) cannot be what a later loot message is about, so it is dropped.
-- Only when the client said of any slot that it was cleared (else nothing is
-- known and all stays).
function Source.Closed(pending)
  local window = pending[#pending]
  if not (window and next(window.cleared)) then return end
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

-- Drops the windows of `pending` older than Source.MAX_AGE at `now`.
function Source.Prune(pending, now)
  local i = 1
  while i <= #pending do
    if type(now) == "number" and type(pending[i].at) == "number" and now - pending[i].at > Source.MAX_AGE then
      table.remove(pending, i)
    else
      i = i + 1
    end
  end
end

-- Whose `count` of item `id` a loot message at `now` is: { { source, count,
-- place, group }, ... } (place and group: of the window), taken from the
-- pending windows, oldest first; what no window holds comes from
-- Source.OTHER (no place and group: the current ones).
function Source.TakeItem(pending, id, count, now)
  Source.Prune(pending, now)
  local result, left = {}, count
  for _, window in ipairs(pending) do
    local list = window.items[id]
    for _, e in ipairs(list or {}) do
      if left <= 0 then break end
      if e.left > 0 then
        local take = math.min(e.left, left)
        e.left, left = e.left - take, left - take
        result[#result + 1] = { source = e.source, count = take, place = window.place, group = window.group }
      end
    end
    if left <= 0 then break end
  end
  if left > 0 then result[#result + 1] = { source = Source.OTHER, count = left } end
  return result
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
