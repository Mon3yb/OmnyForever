-- GoldDigger: everything it needs from the client: the clock and the
-- calendar day, the player's character, zone and gold, the loot events
-- with the money and the items in them, and an item's vendor price and bind
-- type (its auction house price: Adapter/Auctionator.lua). Every call
-- is guarded: a function may be missing on WoW Forever, an event may not
-- exist (registering it would error) and a value may be secret
-- (issecretvalue).
local _, ns = ...

local Game = {}
ns.Game = Game

-- The event that carries the player's looted money.
Game.MONEY_EVENT = "CHAT_MSG_MONEY"

-- The event that carries the player's looted items. Unverified on Forever:
-- if it sends them another way, this and Game.LootedItem are what changes.
Game.ITEM_EVENT = "CHAT_MSG_LOOT"

-- The event that says the client now knows an item it was asked about
-- (arguments: item ID, success). Not in Game.EVENTS: it fires for every item
-- any AddOn asks about, and is registered on its own (Game.Register).
Game.ITEM_INFO_EVENT = "GET_ITEM_INFO_RECEIVED"

-- The event that says the player's gold changed (for the Ledger).
Game.GOLD_EVENT = "PLAYER_MONEY"

-- The events that say the player may be at another Place (zone or subzone).
Game.PLACE_EVENTS = { "ZONE_CHANGED", "ZONE_CHANGED_INDOORS", "ZONE_CHANGED_NEW_AREA" }

-- The event that says a unit's flags changed (the player went or came back from Away).
Game.AWAY_EVENT = "PLAYER_FLAGS_CHANGED"

-- The events that say a loot window opened (its slots are read) and closed.
Game.LOOT_OPEN_EVENTS = { LOOT_READY = true, LOOT_OPENED = true }
Game.LOOT_CLOSED_EVENT = "LOOT_CLOSED"
Game.LOOT_CLEARED_EVENT = "LOOT_SLOT_CLEARED" -- a slot of the open window was looted

-- The events that show the player is at the keyboard (the idle time before
-- an AFK flag is taken back from the last of them): moving, a fight
-- beginning or ending, a cast of the player's own. A loot window and the
-- player's own loot count too (Main.lua).
Game.ACTIVITY_EVENTS = { "PLAYER_STARTED_MOVING", "PLAYER_STOPPED_MOVING", "PLAYER_REGEN_DISABLED",
  "PLAYER_REGEN_ENABLED", "UNIT_SPELLCAST_SUCCEEDED" }


-- The events the Module listens to. MONEY_EVENT and ITEM_EVENT are counted
-- and GOLD_EVENT has the Ledger read the gold; the others are only watched
-- for /gd debug, to see in game what the client sends for looted items
-- (existence on Forever not certain for all).
Game.EVENTS = {
  "CHAT_MSG_MONEY", "CHAT_MSG_LOOT", "CHAT_MSG_CURRENCY", "LOOT_READY", "LOOT_OPENED", "LOOT_SLOT_CLEARED",
  "LOOT_CLOSED", "PLAYER_MONEY", "START_LOOT_ROLL",
}

-- The event that says the group rolls on an item (argument: the roll's ID).
Game.ROLL_EVENT = "START_LOOT_ROLL"


-- The client's texts the money message is read with (Core/MoneyText.lua):
-- the global's name and what it says on an English client, used when the
-- client does not have the global.
local OWN_TEXTS = {
  { "YOU_LOOT_MONEY", "You loot %s" },
  { "LOOT_MONEY_SPLIT", "Your share of the loot is %s." },
  { "YOU_LOOT_MONEY_GUILD", "You loot %s (%s deposited to guild bank)" },
  { "LOOT_MONEY_SPLIT_GUILD", "Your share of the loot is %s. (%s deposited to guild bank)" },
}
local COIN_TEXTS = {
  gold = { "GOLD_AMOUNT", "%d Gold" }, silver = { "SILVER_AMOUNT", "%d Silver" },
  copper = { "COPPER_AMOUNT", "%d Copper" },
}

-- The client's texts the item message is read with (Core/LootText.lua):
-- what the text means, the global's name and what it says on an English
-- client. Only "loot" is counted (Main.lua): "pushed" is what the client
-- says for an item handed to the player (a quest reward, a bought item) and
-- "created" for a crafted one, both left out of the Haul; they are read so
-- that /gd debug can say why a message was not counted.
local ITEM_TEXTS = {
  { "loot", "LOOT_ITEM_SELF", "You receive loot: %s." },
  { "loot", "LOOT_ITEM_SELF_MULTIPLE", "You receive loot: %sx%d." },
  { "pushed", "LOOT_ITEM_PUSHED_SELF", "You receive item: %s." },
  { "pushed", "LOOT_ITEM_PUSHED_SELF_MULTIPLE", "You receive item: %sx%d." },
  { "created", "LOOT_ITEM_CREATED_SELF", "You create: %s." },
  { "created", "LOOT_ITEM_CREATED_SELF_MULTIPLE", "You create: %sx%d." },
  -- "won": the player won a roll on the item; the item itself comes with
  -- its own "loot" message (Source.Rolled).
  { "won", "LOOT_ROLL_YOU_WON", "You won: %s" },
}

-- Whether the client hides v from AddOns.
function Game.IsSecret(v)
  if type(issecretvalue) ~= "function" then return false end
  local ok, secret = pcall(issecretvalue, v)
  return ok and secret == true
end

-- v when it is a readable, non-empty text, else nil.
local function text(v)
  if not Game.IsSecret(v) and type(v) == "string" and v ~= "" then return v end
end

-- The first result of the global function `name` as text; nil when it is
-- missing, errors, or gives no readable text.
local function callText(name, ...)
  local fn = _G[name]
  if type(fn) ~= "function" then return nil end
  local ok, v = pcall(fn, ...)
  if ok then return text(v) end
end

-- Seconds since 1970 (time()), the clock of a Session; 0 when the client gives none.
function Game.Now()
  local ok, now = pcall(time)
  if ok and not Game.IsSecret(now) and type(now) == "number" then return now end
  return 0
end

-- The local calendar date as year, month, day (for Ledger.Day); nil when the
-- client gives none.
function Game.Today()
  local ok, t = pcall(date, "*t")
  if not ok or Game.IsSecret(t) or type(t) ~= "table" then return nil end
  local function number(v) return not Game.IsSecret(v) and type(v) == "number" end
  if number(t.year) and number(t.month) and number(t.day) then return t.year, t.month, t.day end
end

-- Calls fn after `seconds`; never, when the client has no timers.
function Game.After(seconds, fn)
  local after = C_Timer and C_Timer.After
  if type(after) == "function" then pcall(after, seconds, fn) end
end

-- The copper in the player's bags (not mail, auctions or a bank); nil and
-- why ("missing", "error", "secret", "no number") when the client gives none.
function Game.Gold()
  if type(GetMoney) ~= "function" then return nil, "missing" end
  local ok, copper = pcall(GetMoney)
  if not ok then return nil, "error" end
  if Game.IsSecret(copper) then return nil, "secret" end
  if type(copper) ~= "number" then return nil, "no number" end
  return copper
end

-- The player's character: first name and surname (WoW Forever has no realms
-- and gives the surname as UnitName's second result, seen in game
-- 2026-12-09); nil when the client gives no name or hides the surname (half
-- a name would be another character). Second result: the first name alone,
-- when there is a surname (what versions up to 0.5.0 kept the character under).
function Game.Character()
  if type(UnitName) ~= "function" then return nil end
  local ok, name, surname = pcall(UnitName, "player")
  if not ok or Game.IsSecret(surname) then return nil end
  name, surname = text(name), text(surname)
  if name and surname then return name .. " " .. surname, name end
  return name
end

-- The zone the player is in, nil when the game names none.
function Game.Zone()
  return callText("GetRealZoneText") or callText("GetZoneText")
end

-- Where the player is: { mapID (C_Map.GetBestMapForUnit), zone, subzone
-- (nil when the game names none) }; nil when the game says neither map nor zone.
function Game.Place()
  local mapID
  local best = C_Map and C_Map.GetBestMapForUnit
  if type(best) == "function" then
    local ok, id = pcall(best, "player")
    if ok and not Game.IsSecret(id) and type(id) == "number" then mapID = id end
  end
  -- A continent or the world (in an instance the client may give Kalimdor):
  -- no map of the Place.
  local info = C_Map and C_Map.GetMapInfo
  if mapID and type(info) == "function" then
    local ok, mi = pcall(info, mapID)
    local zoneType = Enum and Enum.UIMapType and Enum.UIMapType.Zone or 3
    if ok and type(mi) == "table" and not Game.IsSecret(mi.mapType) and type(mi.mapType) == "number"
      and mi.mapType < zoneType then
      mapID = nil
    end
  end
  local zone = Game.Zone()
  if not (mapID or zone) then return nil end
  -- In an instance its subzones (halls, rooms) change all the time: the
  -- instance is one Place.
  local subzone = not Game.InInstance() and callText("GetSubZoneText") or nil
  return { mapID = mapID, zone = zone, subzone = subzone }
end

-- Whether the player is in an instance (dungeon, raid, battleground);
-- false when the client cannot say.
function Game.InInstance()
  if type(IsInInstance) ~= "function" then return false end
  local ok, inside = pcall(IsInInstance)
  return ok and not Game.IsSecret(inside) and (inside == true or inside == 1)
end

-- The event that says the group changed (joined, left, another leader).
Game.GROUP_EVENT = "GROUP_ROSTER_UPDATE"

-- The Dungeon Reset: the events that carry the game's messages (its answer
-- to a reset), and the client's own texts of the answers by the kinds of
-- DungeonReset.Read (a missing one stays nil).
Game.MESSAGE_EVENTS = { "CHAT_MSG_SYSTEM", "UI_ERROR_MESSAGE", "UI_INFO_MESSAGE" }

function Game.ResetTexts()
  return { success = text(_G.INSTANCE_RESET_SUCCESS), inside = text(_G.INSTANCE_RESET_FAILED),
    offline = text(_G.INSTANCE_RESET_FAILED_OFFLINE), zoning = text(_G.INSTANCE_RESET_FAILED_ZONING) }
end

-- The text of a message event: the first readable one of its first two
-- arguments (UI_ERROR_MESSAGE carries a number first).
function Game.MessageText(a, b)
  return text(a) or text(b)
end

-- Where the player is: the instance type ("none" outside, "party" in a
-- dungeon, "raid", "pvp", ...) and the instance's name; nil when the client
-- cannot say.
function Game.Instance()
  if type(GetInstanceInfo) ~= "function" then return nil end
  local ok, name, kind = pcall(GetInstanceInfo)
  if ok then return text(kind), text(name) end
end

-- Whether the player is dead or a ghost; nil when the client cannot say.
function Game.IsGhost()
  if type(UnitIsDeadOrGhost) ~= "function" then return nil end
  local ok, ghost = pcall(UnitIsDeadOrGhost, "player")
  if not ok or Game.IsSecret(ghost) then return nil end
  return ghost == true or ghost == 1
end

-- Whether the player may reset instances: alone or leading the group (as in
-- the game's own menu); false when the client cannot say.
function Game.MayReset()
  if type(IsInGroup) ~= "function" then return false end
  local ok, grouped = pcall(IsInGroup)
  if not ok or Game.IsSecret(grouped) then return false end
  if grouped ~= true then return true end
  if type(UnitIsGroupLeader) ~= "function" then return false end
  local okLead, leads = pcall(UnitIsGroupLeader, "player")
  return okLead and not Game.IsSecret(leads) and leads == true
end

-- Resets all of the player's instances. It needs no click on Forever (tried
-- in game 2026-12-23); its answer comes as a message (Game.ResetTexts).
function Game.ResetInstances()
  if type(ResetInstances) == "function" then pcall(ResetInstances) end
end

-- The events after which a unit's name can be read for the name book
-- (Main.lua): the target changed, the mouse went over a unit.
Game.NAME_EVENTS = { PLAYER_TARGET_CHANGED = "target", UPDATE_MOUSEOVER_UNIT = "mouseover" }

-- Whether a player controls `unit` (a player, a pet, a totem: its name may be
-- one the player gave it); true too when the client hides it.
local function playerControlled(unit)
  if type(UnitPlayerControlled) ~= "function" then return false end
  local ok, controlled = pcall(UnitPlayerControlled, unit)
  return ok and (Game.IsSecret(controlled) or controlled == true or controlled == 1)
end

-- The NPC ID and name of `unit` when it is an NPC (Creature, Vehicle,
-- Pet GUID) no player controls and the client says both; nil else.
function Game.UnitNPC(unit)
  if type(UnitGUID) ~= "function" or type(UnitName) ~= "function" then return nil end
  local ok, guid = pcall(UnitGUID, unit)
  if not ok or Game.IsSecret(guid) or type(guid) ~= "string" then return nil end
  local src = ns.Source.FromGUID(guid)
  if src.kind ~= "mob" or not src.id or playerControlled(unit) then return nil end
  local okName, name = pcall(UnitName, unit)
  name = okName and text(name)
  if name then return src.id, name end
end

-- Whether the player is flagged Away (AFK); nil when the client cannot say.
function Game.IsAway()
  if type(UnitIsAFK) ~= "function" then return nil end
  local ok, afk = pcall(UnitIsAFK, "player")
  if not ok or Game.IsSecret(afk) then return nil end
  return afk == true or afk == 1
end

-- Whether the player is in a group (loot is shared); false when the client cannot say.
function Game.InGroup()
  if type(IsInGroup) ~= "function" then return false end
  local ok, inGroup = pcall(IsInGroup)
  return ok and not Game.IsSecret(inGroup) and inGroup == true
end

-- The name of the unit with `guid` when it is the target or under the mouse; nil else.
function Game.NameOf(guid)
  if type(UnitGUID) ~= "function" or type(UnitName) ~= "function" then return nil end
  for _, unit in ipairs({ "target", "mouseover" }) do
    local ok, g = pcall(UnitGUID, unit)
    if ok and not Game.IsSecret(g) and g == guid then
      local okName, name = pcall(UnitName, unit)
      if okName then return text(name) end
    end
  end
end

-- The name of the target when it is a dead NPC whose GUID the client hides
-- (inside an instance: target GUIDs are secret, the loot window's are not),
-- so NameOf cannot match it to a corpse; nil else. Second result, for /gd
-- debug: what the target gave ("named", "GUID readable", "alive", ...).
function Game.HiddenDeadTarget()
  for _, fn in ipairs({ "UnitGUID", "UnitName", "UnitIsDead" }) do
    if type(_G[fn]) ~= "function" then return nil, "no " .. fn end
  end
  local ok, guid = pcall(UnitGUID, "target")
  if not ok then return nil, "no target" end
  if not Game.IsSecret(guid) then return nil, guid == nil and "no target" or "GUID readable" end
  local okDead, dead = pcall(UnitIsDead, "target")
  if not okDead or Game.IsSecret(dead) then return nil, "death secret" end
  if dead ~= true and dead ~= 1 then return nil, "alive" end
  if type(UnitIsPlayer) == "function" then
    local okPlayer, player = pcall(UnitIsPlayer, "target")
    if okPlayer and not Game.IsSecret(player) and (player == true or player == 1) then return nil, "a player" end
  end
  if playerControlled("target") then return nil, "a player's" end
  local okName, name = pcall(UnitName, "target")
  if okName and Game.IsSecret(name) then return nil, "name secret" end
  name = okName and text(name)
  if not name then return nil, "no name" end
  return name, "named"
end

-- The language of the client ("enUS", "deDE", ...); nil when it does not say.
function Game.Locale()
  return callText("GetLocale")
end

-- Whether the client can be asked for the names of NPCs now: outside
-- instances (inside it hides every answer; tried in game 2026-12-25) and out
-- of combat.
function Game.MayAskNames()
  if Game.Instance() ~= "none" then return false end
  if type(InCombatLockdown) ~= "function" then return true end
  local ok, combat = pcall(InCombatLockdown)
  return ok and not Game.IsSecret(combat) and not combat
end

-- The client's own name for the NPC `id`: the first line of the tooltip of a
-- creature link. Nil and why ("nothing", "secret", "error", "missing") when it
-- gives none: "nothing" is usual at first, it then asks the server and has
-- the name moments later.
function Game.AskNPCName(id)
  local ask = C_TooltipInfo and C_TooltipInfo.GetHyperlink
  if type(ask) ~= "function" then return nil, "missing" end
  local ok, data = pcall(ask, "unit:Creature-0-0-0-0-" .. id .. "-0000000000")
  if not ok then return nil, "error" end
  if Game.IsSecret(data) then return nil, "secret" end
  local lines = type(data) == "table" and data.lines
  if Game.IsSecret(lines) then return nil, "secret" end
  local line = type(lines) == "table" and lines[1]
  if Game.IsSecret(line) then return nil, "secret" end
  local name = type(line) == "table" and line.leftText
  if Game.IsSecret(name) then return nil, "secret" end
  name = text(name)
  if not name or name == UNKNOWNOBJECT or name == UNKNOWN or name == RETRIEVING_DATA then return nil, "nothing" end
  return name
end

-- The item ID of the roll `rollID`; nil when the client does not say.
function Game.RollItem(rollID)
  if type(GetLootRollItemLink) ~= "function" or Game.IsSecret(rollID) then return nil end
  local ok, link = pcall(GetLootRollItemLink, rollID)
  link = ok and text(link)
  return link and tonumber(link:match("item:(%d+)"))
end

-- QuestieDB (Questie's database AddOn, optional): its public API at the
-- contract it was written against. For an NPC neither the shipped list nor
-- the client has named yet.
local QUESTIE_CONTRACT, ADDON_NAME = 6, "OmnyForever_GoldDigger"

local function questieDB()
  if type(GetLibQuestieDB) ~= "function" then return nil end
  local ok, lib = pcall(GetLibQuestieDB, QUESTIE_CONTRACT, ADDON_NAME)
  if ok and type(lib) == "table" and type(lib.Npc) == "table" and type(lib.Npc.Get) == "function" then return lib end
end

-- The name QuestieDB has for the NPC `id`; nil without QuestieDB or a name.
function Game.KnownNPCName(id)
  local lib = type(id) == "number" and questieDB()
  if not lib then return nil end
  local ok, name = pcall(lib.Npc.Get, id, "name")
  if ok then return text(name) end
end

-- Whether QuestieDB names NPCs (for /gd debug).
function Game.HasNPCNames()
  return questieDB() ~= nil
end

-- The slots of the open loot window for Core/Source.lua: { { item (item ID)
-- or money (true), from = { { guid, quantity }, ... } } }, and whether it is
-- fishing loot. Empty when the client cannot say; a secret value leaves its
-- slot or GUID out.
function Game.LootSlots()
  local slots = {}
  if type(GetNumLootItems) ~= "function" or type(GetLootSourceInfo) ~= "function" then return slots, false end
  local okFishing, fishing = false, false
  if type(IsFishingLoot) == "function" then okFishing, fishing = pcall(IsFishingLoot) end
  fishing = okFishing and not Game.IsSecret(fishing) and fishing == true
  local okN, n = pcall(GetNumLootItems)
  if not okN or Game.IsSecret(n) or type(n) ~= "number" then return slots, fishing end
  local coin = Enum and Enum.LootSlotType and Enum.LootSlotType.Money or 2
  for i = 1, n do
    local slot = { from = {}, index = i }
    local okType, slotType = false, nil
    if type(GetLootSlotType) == "function" then okType, slotType = pcall(GetLootSlotType, i) end
    if okType and not Game.IsSecret(slotType) and slotType == coin then
      slot.money = true
    elseif type(GetLootSlotLink) == "function" then
      local okLink, link = pcall(GetLootSlotLink, i)
      link = okLink and text(link)
      slot.item = link and tonumber(link:match("item:(%d+)"))
    end
    local results = { pcall(GetLootSourceInfo, i) }
    if results[1] then
      for j = 2, #results, 2 do
        local guid, quantity = results[j], results[j + 1]
        quantity = not Game.IsSecret(quantity) and type(quantity) == "number" and quantity or nil
        if not Game.IsSecret(guid) and type(guid) == "string" then
          slot.from[#slot.from + 1] = { guid = guid, quantity = quantity }
        elseif Game.IsSecret(guid) then
          -- In an instance the client hides who the loot came from.
          slot.from[#slot.from + 1] = { hidden = true, quantity = quantity }
        end
      end
    end
    if #slot.from == 0 then slot.from[1] = { hidden = true } end
    if (slot.money or slot.item) and #slot.from > 0 then slots[#slots + 1] = slot end
  end
  return slots, fishing
end

-- Whether item `id` is a skin, a hide or a scale (trade goods, leather: what
-- skinning gives); false when the client does not say.
function Game.IsLeather(id)
  if not C_Item or type(C_Item.GetItemInfoInstant) ~= "function" then return false end
  local ok, _, _, _, _, _, class, subclass = pcall(C_Item.GetItemInfoInstant, id)
  if not ok or Game.IsSecret(class) or Game.IsSecret(subclass) then return false end
  return class == 7 and subclass == 6
end

-- The item ID the item GUID `guid` ("Item-...") names, while the item still
-- exists; nil when the client cannot say (Consumed, Core/Source.lua).
function Game.ItemOfGUID(guid)
  if type(guid) ~= "string" or not guid:find("^Item%-") or not C_Item then return nil end
  if type(C_Item.GetItemIDByGUID) == "function" then
    local ok, id = pcall(C_Item.GetItemIDByGUID, guid)
    if ok and not Game.IsSecret(id) and type(id) == "number" then return id end
  end
  if type(C_Item.GetItemLinkByGUID) == "function" then
    local ok, link = pcall(C_Item.GetItemLinkByGUID, guid)
    link = ok and text(link)
    return link and tonumber(link:match("item:(%d+)")) or nil
  end
end

-- The spell Disenchant (Enchanting), and whether `spellID` is it: by its ID,
-- or by its name when the client knows the spell under another ID.
Game.DISENCHANT = 13262

local function spellName(id)
  local ok, a = false, nil
  if C_Spell and type(C_Spell.GetSpellName) == "function" then ok, a = pcall(C_Spell.GetSpellName, id)
  elseif type(GetSpellInfo) == "function" then ok, a = pcall(GetSpellInfo, id) end
  return ok and not Game.IsSecret(a) and text(a) or nil
end

function Game.IsDisenchant(spellID)
  if type(spellID) ~= "number" then return false end
  if spellID == Game.DISENCHANT then return true end
  local name = spellName(Game.DISENCHANT)
  return name ~= nil and spellName(spellID) == name
end

-- Calls `fn(itemID)` after every use of a bag item (a click on it, also to
-- aim Disenchant at it, or /use bag slot): C_Container.UseContainerItem or
-- the global UseContainerItem, hooked. Returns whether it could hook.
function Game.OnBagItemUsed(fn)
  if type(hooksecurefunc) ~= "function" then return false end
  local idOf = (C_Container and C_Container.GetContainerItemID) or GetContainerItemID
  local function used(bag, slot)
    if type(idOf) ~= "function" then return end
    local ok, id = pcall(idOf, bag, slot)
    if ok and not Game.IsSecret(id) and type(id) == "number" then fn(id) end
  end
  local hooked = false
  if C_Container and type(C_Container.UseContainerItem) == "function" then
    hooksecurefunc(C_Container, "UseContainerItem", used); hooked = true
  end
  if type(UseContainerItem) == "function" and UseContainerItem ~= (C_Container and C_Container.UseContainerItem) then
    hooksecurefunc("UseContainerItem", used); hooked = true
  end
  return hooked
end

-- Registers `event` on `frame` when this client knows it; returns whether it did.
function Game.Register(frame, event)
  local isValid = C_EventUtils and C_EventUtils.IsEventValid
  if type(isValid) == "function" then
    local ok, valid = pcall(isValid, event)
    if ok and valid ~= true then return false end
  end
  return (pcall(frame.RegisterEvent, frame, event))
end

-- Registers every event of Game.EVENTS this client knows on `frame`; returns
-- { [event] = true } for those registered.
function Game.Watch(frame)
  local registered = {}
  for _, event in ipairs(Game.EVENTS) do
    if Game.Register(frame, event) then registered[event] = true end
  end
  return registered
end

-- The texts the money message is read with, in the client's language (the
-- guild bank ones for a client that has them).
function Game.MoneyTexts()
  local texts = { own = {} }
  for i, t in ipairs(OWN_TEXTS) do texts.own[i] = text(_G[t[1]]) or t[2] end
  for coin, t in pairs(COIN_TEXTS) do texts[coin] = text(_G[t[1]]) or t[2] end
  return texts
end

-- The own texts that say the money is the player's share of a group's loot
-- (LOOT_MONEY_SPLIT, LOOT_MONEY_SPLIT_GUILD): their places in OWN_TEXTS.
local SHARE_TEXTS = { [2] = true, [4] = true }

-- The copper of the player's own looted money in a MONEY_EVENT message; nil
-- when the message is secret or not about the player's own money. Second
-- result: whether it is the player's share of a group's loot ("Your share
-- of the loot is %s.").
function Game.LootedMoney(message)
  local m = text(message)
  if not m then return nil end
  local texts = Game.MoneyTexts()
  local copper, format = ns.MoneyText.Copper(m, texts)
  local share = false
  for i, t in ipairs(texts.own) do
    if t == format and SHARE_TEXTS[i] then share = true end
  end
  return copper, share
end

-- The texts the item message is read with, in the client's language:
-- { { kind, text }, ... } (Core/LootText.lua).
function Game.LootTexts()
  local texts = {}
  for i, t in ipairs(ITEM_TEXTS) do texts[i] = { kind = t[1], text = text(_G[t[2]]) or t[3] } end
  return texts
end

-- What an ITEM_EVENT message says of the player's own item: { kind, link,
-- id, count } (Core/LootText.lua); nil when the message is secret or not
-- about an item of the player's own.
function Game.LootedItem(message)
  local m = text(message)
  if m then return ns.LootText.Read(m, Game.LootTexts()) end
end

-- What the client knows of item `id` for Core/ItemValue.lua: { vendor = what
-- a vendor pays for one, in copper, bind = its bind type (0 none, 1 when
-- picked up, 2 when equipped, 3 when used, 4 quest; nil when the client
-- does not say) }; without `vendor` when the client has no way to say or
-- gives no price ("missing", "no number"): no vendor price for good. nil when
-- it may say later: it does not know the item yet (asking makes it load;
-- ITEM_INFO_EVENT says when), the call failed or the price is secret ("not
-- loaded", "error", "secret"). Second result: that reason.
function Game.ItemPrices(id)
  local info = (C_Item and C_Item.GetItemInfo) or GetItemInfo
  if type(info) ~= "function" then return {}, "missing" end
  local results = { pcall(info, id) }
  if not results[1] then return nil, "error" end
  local name, vendor, bind = results[2], results[12], results[15] -- GetItemInfo's 1st, 11th and 14th result
  if not Game.IsSecret(name) and name == nil then return nil, "not loaded" end
  if Game.IsSecret(vendor) then return nil, "secret" end
  if Game.IsSecret(bind) or type(bind) ~= "number" then bind = nil end
  if type(vendor) ~= "number" then return { bind = bind }, "no number" end
  return { vendor = vendor, bind = bind }
end

-- The time `t` (seconds since 1970) as local date and time, "2026-12-09
-- 21:14"; nil when the client cannot say.
function Game.DateText(t)
  if type(t) ~= "number" then return nil end
  local ok, v = pcall(date, "%Y-%m-%d %H:%M", t)
  if ok then return text(v) end
end

-- The time `t` (seconds since 1970) as local { year, month, day, hour, min }
-- (Format.ShortDate); nil when the client cannot say.
function Game.DateParts(t)
  if type(t) ~= "number" then return nil end
  local ok, v = pcall(date, "*t", t)
  if not ok or Game.IsSecret(v) or type(v) ~= "table" then return nil end
  for _, field in ipairs({ "year", "month", "day", "hour", "min" }) do
    if Game.IsSecret(v[field]) or type(v[field]) ~= "number" then return nil end
  end
  return { year = v.year, month = v.month, day = v.day, hour = v.hour, min = v.min }
end

-- The icon of item `id` (the client knows it before the item is loaded); a
-- question mark when it gives none.
local QUESTION_MARK = "Interface\\Icons\\INV_Misc_QuestionMark"
function Game.ItemIcon(id)
  if type(id) ~= "number" then return QUESTION_MARK end
  -- WoW Forever has it under C_Item, older clients as a global.
  for _, fn in ipairs({ C_Item and C_Item.GetItemIconByID or false, GetItemIcon or false }) do
    if type(fn) == "function" then
      local ok, icon = pcall(fn, id)
      if ok and icon ~= nil and not Game.IsSecret(icon) then return icon end
    end
  end
  return QUESTION_MARK
end

-- Shows the game's tooltip of the item `link` at `owner`, `lines` (optional)
-- below it; nothing when the client cannot.
function Game.ShowItemTooltip(owner, link, lines)
  if type(link) ~= "string" or type(GameTooltip) ~= "table" then return end
  pcall(function()
    GameTooltip:SetOwner(owner, "ANCHOR_RIGHT")
    GameTooltip:SetHyperlink(link)
    for _, line in ipairs(lines or {}) do GameTooltip:AddLine(line, 0.8, 0.82, 0.85) end
    GameTooltip:Show()
  end)
end

-- Shows the game's tooltip at `owner` with `title` and below it `lines`
-- (texts); nothing when the client cannot.
function Game.ShowTextTooltip(owner, title, lines)
  if type(GameTooltip) ~= "table" then return end
  pcall(function()
    GameTooltip:SetOwner(owner, "ANCHOR_RIGHT")
    GameTooltip:SetText(title, 1, 1, 1)
    for _, line in ipairs(lines) do GameTooltip:AddLine(line, 0.8, 0.82, 0.85) end
    GameTooltip:Show()
  end)
end

-- Hides the game's tooltip again.
function Game.HideTooltip()
  if type(GameTooltip) == "table" then pcall(function() GameTooltip:Hide() end) end
end
