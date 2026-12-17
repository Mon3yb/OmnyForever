-- InstaYoink: everything it reads from and does in the client. Every call is
-- guarded: a function may be missing on WoW Forever, it may error, a value
-- may be secret.
local _, ns = ...

local Game = {}
ns.Game = Game

-- The events InstaYoink listens to (Watch registers those the client knows).
-- LOOT_READY starts a Yoink; LOOT_OPENED does when the client has no
-- LOOT_READY or sends it late (whichever comes first, once per window).
Game.EVENTS = { "PLAYER_LOGIN", "LOOT_READY", "LOOT_OPENED", "LOOT_CLOSED", "UI_ERROR_MESSAGE" }
-- The client's texts for full bags (UI_ERROR_MESSAGE), by their global names.
local BAG_TEXTS = { "ERR_INV_FULL", "ERR_BAG_FULL", "ERR_ITEM_MAX_COUNT" }
local MASTER_LOOT = "master"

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

-- GetItemInfo's bind type of an item link (asking makes the client load
-- it); nil when not known yet.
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
-- link, name, quality, quest, bind, locked } (Core/Pass.lua; bind nil when
-- not known). Empty when the client cannot say; a slot it errors on is
-- left out (the window shows when the re-checks end, Main.lua).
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
        quality = plain(info[6], "number"), locked = flag(info[7]) == true,
        quest = flag(info[8]) == true or (questID ~= nil and questID > 0),
      }
      if s.kind == "item" and link then s.bind = Game.BindType(link) end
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
