-- InstaYoink: the rules of a Yoink (pure). Whether a loot window is Yoinked
-- at all, and which of its slots are Left Behind.
local _, ns = ...

local Rules = {}
ns.Rules = Rules

-- Whether to Yoink a loot window that opens now. Fast Loot must be on. With
-- Own auto-loot off: when the game would auto-loot it (the auto-loot
-- setting, flipped while the auto-loot modifier, Shift by default, is held).
-- With Own auto-loot on (the game's auto-loot is off, InstaYoink loots
-- itself): every window, unless the modifier is held (then the game loots
-- it all by itself, the lists do not count).
function Rules.Gate(fastLoot, autoLootDefault, modifierDown, ownLoot)
  if fastLoot ~= true then return false end
  if ownLoot == true then return modifierDown ~= true end
  return (autoLootDefault == true) ~= (modifierDown == true)
end

-- What to do with the game's auto-loot setting (the autoLootDefault CVar).
-- InstaYoink turns it off while Fast Loot and Own auto-loot are both on (the
-- game's own auto-loot loots everything, past the Never Yoink list and the
-- BoP rule) and puts it back as it was when either goes off. `now` is the
-- setting now (true, false, nil: not readable), `saved` what it was before
-- InstaYoink turned it off (true, or nil: InstaYoink did not). Returns
-- set (true/false: set it to this; nil: leave it) and save (the new saved
-- value; nil: none).
function Rules.AutoLootPlan(fastLoot, ownLoot, now, saved)
  if fastLoot == true and ownLoot == true then
    if now == true then return false, true end
    return nil, saved
  end
  if saved ~= nil then return saved, nil end
  return nil, nil
end

-- GetItemInfo's bind types: Bind on Pickup, and quest items (bound too, but
-- looted like every quest item).
Rules.BIND_ON_PICKUP, Rules.BIND_QUEST = 1, 4

-- Whether an item of bind type `bind` can be sold at the auction house as
-- looted (a Toast's auction price, after GoldDigger's ItemValue.CanTrade):
-- not BoP, not a quest item. An unknown bind type can: only items that were
-- on the auction house have a price there at all.
function Rules.CanSell(bind)
  return bind ~= Rules.BIND_ON_PICKUP and bind ~= Rules.BIND_QUEST
end

-- Whether BoP items are Left Behind now, by the BoP setting ("off",
-- "group": in a party or raid, "always").
local function bopApplies(ctx)
  return ctx.bop == "always" or (ctx.bop == "group" and ctx.inGroup == true)
end

-- Whether an item counts as BoP: its bind type says so, or it is not known
-- yet (GetItemInfo has nothing cached): better left than bound by accident.
local function isBoP(slot)
  return slot.bind == nil or slot.bind == Rules.BIND_ON_PICKUP
end

-- Whether the item in `slot` is on the Always Yoink list (ctx.always, a set
-- { [itemID] = true }): a BoP item the player wants looted anyway.
local function onList(slot, ctx)
  return type(ctx.always) == "table" and slot.id ~= nil and ctx.always[slot.id] == true
end

-- Whether the item in `slot` is on the Never Yoink list (ctx.never, a set
-- { [itemID] = true }): never auto-looted, whatever else says (the player
-- loots it by hand from the loot window, which then shows).
local function onNever(slot, ctx)
  return type(ctx.never) == "table" and slot.id ~= nil and ctx.never[slot.id] == true
end

-- The loot threshold when the client does not say: Uncommon (its default).
Rules.DEFAULT_THRESHOLD = 2

-- The priorities, highest first: a locked slot waits; Never Yoink leaves an
-- item (also a quest item, also one on Always Yoink); Boss mail leaves what the
-- game mails (alone only; not an item on Always Yoink); master loot and full
-- bags leave it; quest items are looted; Always Yoink loots a BoP item; the
-- BoP setting decides the rest.
-- Why `slot` is Left Behind ("locked", "never", "mail", "master", "full", "bop"), nil when it
-- is Yoinked. slot = { kind ("item", "money", "currency", "other"), id (the
-- item ID, nil when not known), quality, quest, bind (GetItemInfo's bind
-- type, nil when not known), locked, mail (Boss mail keeps it: Mail.Keeps) }; ctx = { bop (the BoP setting),
-- inGroup, master (master loot is on), threshold (the loot threshold),
-- bagsFull (the game said so in this window), always (the Always Yoink list,
-- { [itemID] = true }: BoP items on it are looted anyway; nil: none), never
-- (the Never Yoink list, { [itemID] = true }: never looted; nil: none) }.
function Rules.LeftBehind(slot, ctx)
  if slot.locked == true then return "locked" end
  if slot.kind ~= "item" then return nil end
  if onNever(slot, ctx) then return "never" end
  if slot.mail ~= nil and not onList(slot, ctx) then return "mail" end
  -- Master loot: what the Master Looter hands out is never touched.
  if ctx.master == true then
    local threshold = ctx.threshold or Rules.DEFAULT_THRESHOLD
    if slot.quality == nil or slot.quality >= threshold then return "master" end
  end
  if ctx.bagsFull == true then return "full" end
  local quest = slot.quest == true or slot.bind == Rules.BIND_QUEST
  if not quest and isBoP(slot) and bopApplies(ctx) and not onList(slot, ctx) then return "bop" end
  return nil
end

-- Whether `slot` is Yoinked only because it is on the Always Yoink list: it
-- would be Left Behind as BoP without the list (for /yoink debug).
function Rules.AlwaysYoinked(slot, ctx)
  if not onList(slot, ctx) or Rules.LeftBehind(slot, ctx) ~= nil then return false end
  local without = {}
  for k, v in pairs(ctx) do without[k] = v end
  without.always = nil
  return Rules.LeftBehind(slot, without) == "bop"
end

-- Whether `message` (a UI_ERROR_MESSAGE text) is one of the game's texts
-- for full bags (`texts`, read from the client: ERR_INV_FULL and co.).
function Rules.BagFull(message, texts)
  if type(message) ~= "string" then return false end
  for _, text in ipairs(texts) do
    if message == text then return true end
  end
  return false
end
