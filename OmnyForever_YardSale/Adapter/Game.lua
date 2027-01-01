-- YardSale: everything it needs from the client: the bags, the vendor, what
-- the character wears. Every call is guarded: a function may be missing on
-- WoW Forever, it may error, a value may be secret.
local _, ns = ...

local Game = {}
ns.Game = Game

local FIRST_BAG, LAST_BAG = 0, 5 -- 5: the reagent bag, where there is one
local WEAPON, ARMOR, QUEST, ON_EQUIP, QUEST_BOUND = 2, 4, 12, 2, 4
-- Armor and weapons nobody wears to fight: tools (Mining Pick, hammer, spanner,
-- Skinning Knife: weapon subclass 14; fishing poles: 20; the few tools among
-- real weapons by ID), shirts, tabards, and what cannot be worn (Philosopher's
-- Stone). From the client's item data, 1.60.1.
local TOOL_KINDS = { [14] = true, [20] = true }
local TOOLS = { [6206] = true, [13503] = true, [269716] = true, [285280] = true, [285281] = true }
local NO_GEAR = { [""] = true, INVTYPE_NON_EQUIP = true, INVTYPE_NON_EQUIP_IGNORE = true, INVTYPE_BODY = true, INVTYPE_TABARD = true }
local FIRST_WORN, LAST_WORN = 1, 19

function Game.IsSecret(v)
  if type(issecretvalue) ~= "function" then return false end
  local ok, secret = pcall(issecretvalue, v)
  return ok and secret == true
end

local function readable(v, kind)
  if not Game.IsSecret(v) and type(v) == kind then return v end
end

function Game.Number(v) return readable(v, "number") end

-- The results of f(...), nothing when it is missing or fails.
local function call(f, ...)
  if type(f) ~= "function" then return end
  local r = { pcall(f, ...) }
  if r[1] then return unpack(r, 2, 20) end
end

local container = function(name) return C_Container and C_Container[name] end
local items = function(name) return C_Item and C_Item[name] end

function Game.InBags(bag) return type(bag) == "number" and bag >= FIRST_BAG and bag <= LAST_BAG end

-- What the slot itself says: { bag, slot, id, link, count, bound, locked,
-- quality, icon }; nil when it is empty or cannot be read.
function Game.Slot(bag, slot)
  local info = readable(call(container("GetContainerItemInfo"), bag, slot), "table")
  local id, link = info and readable(info.itemID, "number"), info and readable(info.hyperlink, "string")
  if not id or not link then return nil end
  return { bag = bag, slot = slot, id = id, link = link, count = readable(info.stackCount, "number") or 1,
    bound = readable(info.isBound, "boolean"), locked = readable(info.isLocked, "boolean"),
    quality = readable(info.quality, "number"), noValue = info.hasNoValue,
    icon = readable(info.iconFileID, "number") }
end

-- Whether the open vendor takes other currencies than money.
function Game.OtherCurrencies()
  local list = readable(call(C_MerchantFrame and C_MerchantFrame.GetMerchantCurrencies), "table")
  return list ~= nil and next(list) ~= nil
end

local function isGear(id)
  local _, _, _, place, _, class, kind = call(items("GetItemInfoInstant"), id)
  place, class = readable(place, "string"), readable(class, "number")
  if class ~= WEAPON and class ~= ARMOR or not place or NO_GEAR[place] or TOOLS[id] then return false end
  return not (class == WEAPON and TOOL_KINDS[readable(kind, "number") or 14])
end

-- A quest item: of that class, bound as one, or the client says so of the slot
-- (also of an item that starts a quest). Hidden: counts as one.
local function isQuest(item, binding)
  local _, _, _, _, _, class = call(items("GetItemInfoInstant"), item.id)
  if readable(class, "number") == QUEST or binding == QUEST_BOUND then return true end
  local info = call(container("GetContainerItemQuestInfo"), item.bag, item.slot)
  if Game.IsSecret(info) then return true end
  if type(info) ~= "table" then return false end
  return Game.IsSecret(info.isQuestItem) or info.isQuestItem == true or Game.IsSecret(info.questID) or (readable(info.questID, "number") or 0) > 0
end

-- The same with all Core/Pick.lua asks. An item not loaded yet has no vendor
-- price (asking makes it load: GET_ITEM_INFO_RECEIVED), so it stays.
function Game.Item(bag, slot)
  local item = Game.Slot(bag, slot)
  if not item then return nil end
  local info = { call(items("GetItemInfo"), item.link) }
  item.name = readable(info[1], "string")
  item.quality = item.quality or readable(info[3], "number")
  item.vendor = readable(item.noValue, "boolean") == false and readable(info[11], "number") or nil
  -- The vendor pays nothing for it, for certain (not: not loaded yet).
  item.worthless = readable(item.noValue, "boolean") == true or item.vendor == 0
  item.equipBind = readable(info[14], "number") == ON_EQUIP
  item.gear = isGear(item.id)
  item.quest = isQuest(item, readable(info[14], "number"))
  local inSet = call(container("GetContainerItemEquipmentSetInfo"), bag, slot)
  item.inSet = Game.IsSecret(inSet) or inSet == true
  local bought = readable(call(container("GetContainerItemPurchaseInfo"), bag, slot, false), "table")
  item.refundable = bought ~= nil and (readable(bought.refundSeconds, "number") or 1) > 0
  item.setup = ns.Others.Setup(item.id)
  item.protected = ns.Others.Protected(item.id, item.link)
  return item
end

local function eachSlot(fn)
  for bag = FIRST_BAG, LAST_BAG do
    for slot = 1, readable(call(container("GetContainerNumSlots"), bag), "number") or 0 do fn(bag, slot) end
  end
end

-- Every item in the bags (Game.Item), in bag order.
function Game.Items()
  local out = {}
  eachSlot(function(bag, slot) out[#out + 1] = Game.Item(bag, slot) end)
  return out
end

-- The IDs of the bound gear in the bags, { [id] = true }; nil while the client
-- gives no bags at all.
function Game.BoundGear()
  local out, any = {}, false
  eachSlot(function(bag, slot)
    any = true
    local item = Game.Slot(bag, slot)
    if item and item.bound ~= false and isGear(item.id) then out[item.id] = true end
  end)
  return any and out or nil
end

-- The IDs of what the character wears.
function Game.Worn()
  local out = {}
  for slot = FIRST_WORN, LAST_WORN do
    local id = readable(call(GetInventoryItemID, "player", slot), "number")
    if id then out[id] = true end
  end
  return out
end

-- Whether a right-click on a bag item sells it now. Only then may Game.Sell
-- run: anywhere else the same call wears or uses the item.
function Game.VendorOpen()
  local merchant = Enum and Enum.PlayerInteractionType and Enum.PlayerInteractionType.Merchant
  return call(C_PlayerInteractionManager and C_PlayerInteractionManager.IsInteractingWithNpcOfType, merchant or 5) == true
end

function Game.BuybackShown()
  return type(MerchantFrame) == "table" and MerchantFrame.selectedTab == 2
end

function Game.Sell(item)
  if not Game.VendorOpen() then return end
  call(container("UseContainerItem"), item.bag, item.slot)
end

function Game.InCombat() return call(InCombatLockdown) == true end
-- Whether a call for a bag item may do something else than sell it: an item on
-- the cursor, a spell that waits for a target (Disenchant, a poison: it would
-- be used on the item), the repair hammer.
function Game.CursorBusy()
  return call(CursorHasItem) == true or call(SpellIsTargeting) == true or call(InRepairMode) == true
end

-- Calls fn(item ID) when the player buys an item back.
function Game.OnBuyback(fn)
  if type(hooksecurefunc) ~= "function" or type(BuybackItem) ~= "function" then return false end
  return (pcall(hooksecurefunc, "BuybackItem", function(index)
    local link = readable(call(GetBuybackItemLink, index), "string")
    local id = link and tonumber(link:match("item:(%d+)"))
    if id then fn(id) end
  end))
end

-- The player's character: first name and surname (WoW Forever has no realms).
function Game.Character()
  local name, surname = call(UnitName, "player")
  name, surname = readable(name, "string"), readable(surname, "string")
  if name and surname and surname ~= "" then return name .. " " .. surname end
  return name
end

-- Name (nil until loaded), quality, icon and vendor price of item `id`.
function Game.Describe(id)
  local info = { call(items("GetItemInfo"), id) }
  return readable(info[1], "string"), readable(info[3], "number"), (call(items("GetItemIconByID"), id)), readable(info[11], "number")
end

function Game.Now() return Game.Number(call(GetTime)) or 0 end

function Game.After(seconds, f)
  if C_Timer and C_Timer.After then C_Timer.After(seconds, f) end
end

function Game.Register(frame, event)
  local valid = C_EventUtils and C_EventUtils.IsEventValid
  if type(valid) == "function" and call(valid, event) ~= true then return false end
  return (pcall(frame.RegisterEvent, frame, event))
end
