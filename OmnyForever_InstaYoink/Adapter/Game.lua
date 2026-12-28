-- InstaYoink: everything it reads from and does in the client. Every call is
-- guarded: a function may be missing on WoW Forever, it may error, a value
-- may be secret.
local _, ns = ...

local Game = {}
ns.Game = Game

-- The events InstaYoink listens to (Watch registers those the client knows).
-- LOOT_READY starts a Yoink; LOOT_OPENED does when the client has no
-- LOOT_READY or sends it late (whichever comes first, once per window).
-- The Feed: CHAT_MSG_LOOT and CHAT_MSG_MONEY carry the player's looted items
-- and money, LOOT_SLOT_CLEARED says a slot of the open window was taken (a
-- BoP hint goes), GET_ITEM_INFO_RECEIVED that the client now knows an item
-- (its vendor price is filled in). BAG_UPDATE_DELAYED: the bags changed (the
-- tab's picker shows them). CHAT_MSG_CURRENCY and CURRENCY_DISPLAY_UPDATE:
-- looted currency, the Reals too (Core/Currency.lua: one arrival told twice).
Game.EVENTS = { "PLAYER_LOGIN", "LOOT_READY", "LOOT_OPENED", "LOOT_CLOSED", "UI_ERROR_MESSAGE", "CHAT_MSG_LOOT",
  "CHAT_MSG_MONEY", "LOOT_SLOT_CLEARED", "GET_ITEM_INFO_RECEIVED", "BAG_UPDATE_DELAYED", "CHAT_MSG_CURRENCY",
  "CURRENCY_DISPLAY_UPDATE" }
-- Boss mail (Core/Mail.lua): where the character is, what is in the mailbox,
-- the group finder's dungeons. MAIL_SHOW and MAIL_CLOSED come with
-- the windows below.
for _, event in ipairs({ "PLAYER_ENTERING_WORLD", "MAIL_INBOX_UPDATE", "LFG_LIST_AVAILABILITY_UPDATE" }) do
  Game.EVENTS[#Game.EVENTS + 1] = event
end
-- The windows that hand items over (Core/Feed.lua, Feed.Handover).
for event in pairs(ns.Feed.Handover.EVENTS) do Game.EVENTS[#Game.EVENTS + 1] = event end
-- The bags the picker reads: the backpack and the four bags (not the bank).
local BAGS = { 0, 1, 2, 3, 4 }
-- The client's texts for full bags (UI_ERROR_MESSAGE), by their global names.
local BAG_TEXTS = { "ERR_INV_FULL", "ERR_BAG_FULL", "ERR_ITEM_MAX_COUNT" }
local MASTER_LOOT = "master"

-- The client's texts the Feed reads chat messages with (Core/LootText.lua,
-- Core/MoneyText.lua, after GoldDigger): the global's name and what it says
-- on an English client, used when the client does not have the global.
-- "loot" shows in the Feed, "pushed" (out of an opened box, but also a quest
-- reward or a bought item) unless it was handed over (Feed.Handover),
-- "created" (crafted) is read only so it is told apart.
local ITEM_TEXTS = {
  { "loot", "LOOT_ITEM_SELF", "You receive loot: %s." },
  { "loot", "LOOT_ITEM_SELF_MULTIPLE", "You receive loot: %sx%d." },
  { "pushed", "LOOT_ITEM_PUSHED_SELF", "You receive item: %s." },
  { "pushed", "LOOT_ITEM_PUSHED_SELF_MULTIPLE", "You receive item: %sx%d." },
  { "created", "LOOT_ITEM_CREATED_SELF", "You create: %s." },
  { "created", "LOOT_ITEM_CREATED_SELF_MULTIPLE", "You create: %sx%d." },
}
local OWN_MONEY_TEXTS = {
  { "YOU_LOOT_MONEY", "You loot %s" },
  { "LOOT_MONEY_SPLIT", "Your share of the loot is %s." },
  { "YOU_LOOT_MONEY_GUILD", "You loot %s (%s deposited to guild bank)" },
  { "LOOT_MONEY_SPLIT_GUILD", "Your share of the loot is %s. (%s deposited to guild bank)" },
}
local COIN_TEXTS = {
  gold = { "GOLD_AMOUNT", "%d Gold" }, silver = { "SILVER_AMOUNT", "%d Silver" },
  copper = { "COPPER_AMOUNT", "%d Copper" },
}
-- The client's texts of the player's own currency (CHAT_MSG_CURRENCY).
local CURRENCY_TEXTS = {
  { "CURRENCY_GAINED", "You receive currency: %s." },
  { "CURRENCY_GAINED_MULTIPLE", "You receive currency: %s x%d." },
  { "CURRENCY_GAINED_MULTIPLE_BONUS", "You receive currency: %s x%d. (Bonus Objective)" },
}
local QUESTION_MARK = "Interface\\Icons\\INV_Misc_QuestionMark"

-- Looks up a global path such as "C_CVar.GetCVarBool": the function or nil.
local function lookup(path)
  local v = _G
  for part in path:gmatch("[^%.]+") do
    if type(v) ~= "table" then return nil end
    v = v[part]
  end
  return type(v) == "function" and v or nil
end

-- Calls the first of the paths that exists: true and its results, false
-- when none exists or it errors.
local function call(paths, ...)
  for _, path in ipairs(paths) do
    local fn = lookup(path)
    if fn then return pcall(fn, ...) end
  end
  return false
end

function Game.IsSecret(v)
  local fn = lookup("issecretvalue")
  if not fn then return false end
  local ok, secret = pcall(fn, v)
  return ok and secret == true
end

-- v when it is a readable value of type kind, else nil.
local function plain(v, kind)
  if Game.IsSecret(v) or type(v) ~= kind then return nil end
  return v
end

-- A readable boolean: true or false; nil when missing or secret. A 1/0
-- (old clients) counts as true/false.
local function flag(v)
  if Game.IsSecret(v) then return nil end
  if type(v) == "boolean" then return v end
  if type(v) == "number" then return v ~= 0 end
end

-- Any value as debug text (a secret one is never read).
function Game.Text(v)
  if Game.IsSecret(v) then return "<secret>" end
  if v == nil then return "<none>" end
  return tostring(v)
end

-- The client's clock in seconds (GetTime), nil when not readable.
function Game.Now()
  local ok, now = call({ "GetTime" })
  return ok and plain(now, "number") or nil
end

-- The game's auto-loot setting (the autoLootDefault CVar): true, false, or
-- nil when not readable.
function Game.AutoLootDefault()
  local ok, on = call({ "C_CVar.GetCVarBool", "GetCVarBool" }, "autoLootDefault")
  if ok and flag(on) ~= nil then return flag(on) end
  local okRaw, raw = call({ "C_CVar.GetCVar", "GetCVar" }, "autoLootDefault")
  raw = okRaw and plain(raw, "string")
  if raw then return raw == "1" end
end

-- Sets the game's auto-loot setting (Own auto-loot); whether it worked.
function Game.SetAutoLootDefault(on)
  local ok = call({ "C_CVar.SetCVar", "SetCVar" }, "autoLootDefault", on and "1" or "0")
  return ok == true
end

-- Whether the auto-loot modifier (Shift by default) is held now.
function Game.ModifierDown()
  local ok, down = call({ "IsModifiedClick" }, "AUTOLOOTTOGGLE")
  return ok and flag(down) == true
end

-- The auto-loot modifier's key ("SHIFT", ...), nil when not readable.
function Game.ModifierKey()
  local ok, key = call({ "GetModifiedClick" }, "AUTOLOOTTOGGLE")
  return ok and plain(key, "string") or nil
end

-- Whether the player is in a party or raid (solo in an instance is not).
function Game.InGroup()
  local ok, inGroup = call({ "IsInGroup" })
  if ok and flag(inGroup) ~= nil then return flag(inGroup) end
  for _, name in ipairs({ "GetNumGroupMembers", "GetNumRaidMembers", "GetNumPartyMembers" }) do
    local okN, n = call({ name })
    n = okN and plain(n, "number")
    if n and n > 0 then return true end
  end
  return false
end

-- The group's loot method as the client gives it (a string such as
-- "master", or a number of Enum.LootMethod), nil when it does not say.
function Game.LootMethod()
  local ok, method = call({ "C_PartyInfo.GetLootMethod", "GetLootMethod" })
  if not ok or Game.IsSecret(method) then return nil end
  return method
end

-- Whether master loot is on.
function Game.MasterLoot()
  local method = Game.LootMethod()
  if method == MASTER_LOOT then return true end
  local enum = type(Enum) == "table" and type(Enum.LootMethod) == "table" and Enum.LootMethod
  if type(method) == "number" and enum then
    return method == (enum.Masterlooter or enum.MasterLooter or enum.Master)
  end
  return false
end

-- The group's loot threshold (item quality), nil when not readable.
function Game.LootThreshold()
  local ok, threshold = call({ "GetLootThreshold" })
  return ok and plain(threshold, "number") or nil
end

-- GetItemInfo's bind type of an item (its link or item ID; asking makes the
-- client load it); nil when not known yet.
function Game.BindType(link)
  local ok, name, _, _, _, _, _, _, _, _, _, _, _, _, bind = call({ "C_Item.GetItemInfo", "GetItemInfo" }, link)
  if not ok or not plain(name, "string") then return nil end
  return plain(bind, "number")
end

-- What kind slot holds: "item", "money", "currency" or "other".
local function slotKind(slot, link, currencyID)
  local ok, kind = call({ "GetLootSlotType" }, slot)
  kind = ok and plain(kind, "number")
  local enum = type(Enum) == "table" and type(Enum.LootSlotType) == "table" and Enum.LootSlotType or {}
  if kind then
    if kind == (enum.Item or 1) then return "item" end
    if kind == (enum.Money or 2) then return "money" end
    if kind == (enum.Currency or 3) then return "currency" end
  end
  if link then return "item" end
  if currencyID then return "currency" end
  local okCoin, coin = call({ "LootSlotIsCoin" }, slot)
  if okCoin and flag(coin) then return "money" end
  return "other"
end

-- The open loot window's slots that hold something, each { slot, kind,
-- link, id (the item ID from the link), name, quality, quest, bind, locked }
-- (Core/Pass.lua; id and bind nil when not known). Empty when the client
-- cannot say; a slot it errors on is left out (the window shows when the
-- re-checks end, Main.lua).
function Game.Slots()
  local slots = {}
  local okN, n = call({ "GetNumLootItems" })
  n = okN and plain(n, "number") or 0
  for i = 1, n do
    -- An emptied slot has no texture (Blizzard's LootFrame goes by it too).
    local info = { call({ "GetLootSlotInfo" }, i) }
    if info[1] and info[2] ~= nil then
      local okLink, link = call({ "GetLootSlotLink" }, i)
      link = okLink and plain(link, "string") or nil
      local currencyID = plain(info[5], "number")
      local questID = plain(info[9], "number")
      local s = {
        slot = i, kind = slotKind(i, link, currencyID), link = link, name = plain(info[3], "string"),
        count = plain(info[4], "number") or 1,
        quality = plain(info[6], "number"), locked = flag(info[7]) == true,
        quest = flag(info[8]) == true or (questID ~= nil and questID > 0),
      }
      if s.kind == "item" and link then
        s.id = tonumber(link:match("item:(%d+)"))
        s.bind = Game.BindType(link)
      end
      slots[#slots + 1] = s
    end
  end
  return slots
end

-- Loots slot i (a BoP item in a group asks the player to confirm: that
-- popup is the game's, InstaYoink never confirms for them).
function Game.LootSlot(i)
  return (call({ "LootSlot" }, i))
end

-- Boss mail -------------------------------------------------------------------------------

-- The corpses (GUIDs) the item in loot slot i comes from; nil when there is
-- none or one of them is hidden.
function Game.LootSources(i)
  local results = { call({ "GetLootSourceInfo" }, i) }
  if not results[1] then return nil end
  local guids = {}
  for j = 2, #results, 2 do -- GUID, quantity, GUID, quantity, ...
    local guid = plain(results[j], "string")
    if not guid then return nil end
    guids[#guids + 1] = guid
  end
  return #guids > 0 and guids or nil
end

-- Closes the loot window as its x does.
function Game.CloseLoot() return (call({ "CloseLoot" })) end

-- The wall clock (seconds since 1970): what is saved outlives a session.
function Game.Time()
  local ok, now = call({ "time" })
  return ok and plain(now, "number") or nil
end

-- The character's GUID (its mailbox is its own); nil when not readable.
function Game.Character()
  local ok, guid = call({ "UnitGUID" }, "player")
  return ok and plain(guid, "string") or nil
end

-- Where the character is: { name, kind ("none": outside, "party": a dungeon,
-- "raid", ...), map (the instance's map ID) }, nil when not readable.
function Game.Place()
  local ok, name, kind, _, _, _, _, _, map = call({ "GetInstanceInfo" })
  kind, map = ok and plain(kind, "string"), plain(map, "number")
  if not kind then return nil end
  return { name = plain(name, "string"), kind = kind, map = map }
end

-- The client's name of the instance with map ID `map`, nil for none.
function Game.MapName(map)
  local ok, name = call({ "GetRealZoneText" }, map)
  name = ok and plain(name, "string")
  return name and name ~= "" and name or nil
end

local DUNGEONS = 2 -- the group finder's category of dungeons
local askedFinder

-- The group finder's dungeons: { { map, name }, ... }, one per wing; empty
-- until the client has them (LFG_LIST_AVAILABILITY_UPDATE).
function Game.FinderDungeons()
  if not askedFinder then
    askedFinder = true
    call({ "C_LFGList.RequestAvailableActivities" })
  end
  local ok, ids = call({ "C_LFGList.GetAvailableActivities" }, DUNGEONS)
  local list = {}
  for _, id in ipairs(ok and type(ids) == "table" and ids or {}) do
    local okInfo, info = call({ "C_LFGList.GetActivityInfoTable" }, id)
    if okInfo and type(info) == "table" then
      local map, name = plain(info.mapID, "number"), plain(info.fullName, "string")
      if map and map > 0 and name and name ~= "" then list[#list + 1] = { map = map, name = name } end
    end
  end
  return list
end

-- The mails in the open mailbox no player sent, without cash on delivery,
-- that hold items: { { daysLeft, items = { { id, count }, ... } }, ... }.
-- Second result: whether that is the whole mailbox (the client shows 50
-- mails at most) and every item in it could be read.
function Game.Inbox()
  local ok, shown, total = call({ "GetInboxNumItems" })
  shown = ok and plain(shown, "number")
  if not shown then return {}, false end
  total = plain(total, "number")
  local mails, whole = {}, total == nil or total <= shown
  for i = 1, shown do
    local h = { call({ "GetInboxHeaderInfo" }, i) } -- ok, then the header's values
    local cod, daysLeft = plain(h[7], "number") or 0, plain(h[8], "number")
    if h[1] and daysLeft and cod == 0 and flag(h[13]) ~= true then
      local items, held = {}, plain(h[9], "number") or 0
      for j = 1, held > 0 and (plain(_G.ATTACHMENTS_MAX_RECEIVE, "number") or 16) or 0 do
        local okItem, name, id, _, count = call({ "GetInboxItem" }, i, j)
        id = okItem and plain(id, "number")
        if id then items[#items + 1] = { id = id, count = plain(count, "number") or 1 }
        elseif okItem and name ~= nil then whole = false end
      end
      if #items < held then whole = false end
      if #items > 0 then mails[#mails + 1] = { daysLeft = daysLeft, items = items } end
    elseif not h[1] or not daysLeft then
      whole = false
    end
  end
  return mails, whole
end

-- The client's texts for full bags (Rules.BagFull).
function Game.BagTexts()
  local texts = {}
  for _, name in ipairs(BAG_TEXTS) do
    local text = plain(_G[name], "string")
    if text then texts[#texts + 1] = text end
  end
  return texts
end

-- The text of a message event: the first readable text among its first two
-- arguments (UI_ERROR_MESSAGE carries a number first on newer clients).
function Game.MessageText(...)
  for i = 1, 2 do
    local text = plain((select(i, ...)), "string")
    if text then return text end
  end
end

-- Whether the AddOn `name` is loaded.
function Game.Loaded(name)
  local ok, loaded = call({ "C_AddOns.IsAddOnLoaded", "IsAddOnLoaded" }, name)
  return ok and flag(loaded) == true
end

-- Registers EVENTS on frame; returns { [event] = true } for those the client
-- knows (registering an unknown event is an error).
function Game.Watch(frame)
  local registered = {}
  for _, event in ipairs(Game.EVENTS) do
    if pcall(frame.RegisterEvent, frame, event) then registered[event] = true end
  end
  return registered
end

-- The Feed ------------------------------------------------------------------------------

-- A client text: the global `name` when it is readable text, else `english`.
local function clientText(name, english)
  local v = plain(_G[name], "string")
  if v and v ~= "" then return v end
  return english
end

-- What a CHAT_MSG_LOOT message says of an item the player looted or was
-- pushed: { kind ("loot", "pushed"), link, id, count }; nil for anything
-- else (another player's loot, a created item, a secret message).
function Game.LootedItem(message)
  local m = plain(message, "string")
  if not m then return nil end
  local formats = {}
  for i, t in ipairs(ITEM_TEXTS) do formats[i] = { kind = t[1], text = clientText(t[2], t[3]) } end
  local read = ns.LootText.Read(m, formats)
  if read and (read.kind == "loot" or read.kind == "pushed") then return read end
end

-- The copper of the player's own looted money (or share) in a CHAT_MSG_MONEY
-- message; nil for anything else.
function Game.LootedMoney(message)
  local m = plain(message, "string")
  if not m then return nil end
  local texts = { own = {} }
  for i, t in ipairs(OWN_MONEY_TEXTS) do texts.own[i] = clientText(t[1], t[2]) end
  for coin, t in pairs(COIN_TEXTS) do texts[coin] = clientText(t[1], t[2]) end
  return (ns.MoneyText.Copper(m, texts))
end

-- What a CHAT_MSG_CURRENCY message says of currency the player got: { id,
-- link, count }; nil for anything else (a secret message, no currency link).
function Game.LootedCurrency(message)
  local m = plain(message, "string")
  if not m then return nil end
  local formats = {}
  for i, t in ipairs(CURRENCY_TEXTS) do formats[i] = clientText(t[1], t[2]) end
  return ns.Currency.Read(m, formats)
end

-- What the client knows of currency `id`: { name, icon, quality, quantity
-- (how much the player has), link }, each nil when not readable; nil when
-- it knows nothing.
function Game.CurrencyInfo(id)
  if type(id) ~= "number" or Game.IsSecret(id) then return nil end
  local info = {}
  local ok, t = call({ "C_CurrencyInfo.GetCurrencyInfo" }, id)
  if ok and type(t) == "table" then
    info.name, info.quantity = plain(t.name, "string"), plain(t.quantity, "number")
    info.quality = plain(t.quality, "number")
    info.icon = plain(t.iconFileID, "number") or plain(t.icon, "string") or plain(t.iconFileID, "string")
  else
    local okOld, name, amount, icon, _, _, _, _, quality = call({ "GetCurrencyInfo" }, id)
    if okOld then
      info.name, info.quantity = plain(name, "string"), plain(amount, "number")
      info.icon, info.quality = icon ~= nil and not Game.IsSecret(icon) and icon or nil, plain(quality, "number")
    end
  end
  local okLink, link = call({ "C_CurrencyInfo.GetCurrencyLink", "GetCurrencyLink" }, id, 0)
  info.link = okLink and plain(link, "string") or nil
  if next(info) == nil then return nil end
  return info
end

-- What the client knows of an item (link or ID): its quality and vendor
-- price for one (sellPrice, copper); each nil when not known yet (asking
-- makes the client load it: GET_ITEM_INFO_RECEIVED).
function Game.ItemInfo(item)
  local ok, name, _, quality, _, _, _, _, _, _, _, vendor = call({ "C_Item.GetItemInfo", "GetItemInfo" }, item)
  if not ok or not plain(name, "string") then return nil, nil end
  return plain(quality, "number"), plain(vendor, "number")
end

-- What the client knows of item `item` (link, ID or name) to show it: its
-- name, quality and link; each nil when not known yet (asking makes the
-- client load it: GET_ITEM_INFO_RECEIVED). A name only finds an item the
-- client has seen (cached).
function Game.ItemDisplay(item)
  if item == nil or Game.IsSecret(item) then return nil end
  local ok, name, link, quality = call({ "C_Item.GetItemInfo", "GetItemInfo" }, item)
  if not ok or not plain(name, "string") then return nil end
  return name, plain(quality, "number"), plain(link, "string")
end

-- The item ID of the item named `name` (only one the client has cached).
function Game.ItemByName(name)
  local _, _, link = Game.ItemDisplay(name)
  return link and tonumber(link:match("item:(%d+)")) or nil
end

-- The item ID of the item on the cursor (dragged), nil for none.
function Game.CursorItem()
  local ok, kind, id = call({ "GetCursorInfo" })
  if ok and plain(kind, "string") == "item" then return plain(id, "number") end
end

function Game.ClearCursor() call({ "ClearCursor" }) end

-- What is in the bags, slot by slot in bag order: { id, bind } (the item ID
-- and its bind type, nil while the client has not loaded the item; asking
-- makes it load: GET_ITEM_INFO_RECEIVED). Empty when the client cannot say.
function Game.BagItems()
  local items, binds = {}, {}
  for _, bag in ipairs(BAGS) do
    local ok, slots = call({ "C_Container.GetContainerNumSlots", "GetContainerNumSlots" }, bag)
    slots = ok and plain(slots, "number") or 0
    for slot = 1, slots do
      local okID, id = call({ "C_Container.GetContainerItemID", "GetContainerItemID" }, bag, slot)
      id = okID and plain(id, "number")
      if id then
        if binds[id] == nil then binds[id] = Game.BindType(id) or false end
        items[#items + 1] = { id = id, bind = binds[id] or nil }
      end
    end
  end
  return items
end

-- The icon of item `id` (the client knows it before the item is loaded); a
-- question mark when it gives none.
function Game.ItemIcon(id)
  if type(id) == "number" then
    local ok, icon = call({ "C_Item.GetItemIconByID", "GetItemIcon" }, id)
    if ok and icon ~= nil and not Game.IsSecret(icon) then return icon end
  end
  return QUESTION_MARK
end

-- Shows the game's tooltip of the item `link` at `owner`, with `note` (what
-- a click does) as its last line; nothing when the client cannot.
function Game.ShowItemTooltip(owner, link, note, lines)
  if type(link) ~= "string" or type(GameTooltip) ~= "table" then return end
  pcall(function()
    GameTooltip:SetOwner(owner, "ANCHOR_LEFT")
    GameTooltip:SetHyperlink(link)
    for i, line in ipairs(type(lines) == "table" and lines or {}) do
      if i == 1 then GameTooltip:AddLine(" ") end
      local c = i == 1 and 1 or 0.7 -- the first is their heading
      if line[2] and line[2] ~= "" and GameTooltip.AddDoubleLine then
        GameTooltip:AddDoubleLine(line[1], line[2], c, c, c, 0.7, 0.7, 0.7)
      else
        GameTooltip:AddLine(line[1] .. (line[2] and line[2] ~= "" and ("  " .. line[2]) or ""), c, c, c)
      end
    end
    if note then GameTooltip:AddLine(note, 0.486, 0.549, 1) end
    GameTooltip:Show()
  end)
end

function Game.HideTooltip()
  if type(GameTooltip) == "table" then pcall(GameTooltip.Hide, GameTooltip) end
end
