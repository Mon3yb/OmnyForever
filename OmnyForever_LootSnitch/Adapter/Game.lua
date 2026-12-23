-- LootSnitch: everything it reads from the client. Every call is guarded: a
-- function may be missing on WoW Forever, it may error, a value may be secret.
local _, ns = ...

local Game = {}
ns.Game = Game

-- The events LootSnitch listens to (Watch registers those the client knows;
-- all are in Forever 1.60.1's event list, GROUP_JOINED/GROUP_LEFT were not
-- on every older client).
Game.EVENTS = { "PLAYER_LOGIN", "PLAYER_ENTERING_WORLD", "GROUP_ROSTER_UPDATE", "PARTY_LOOT_METHOD_CHANGED",
  "GROUP_JOINED", "GROUP_LEFT" }
-- How a secret or missing value is written in /snitch debug.
Game.SECRET, Game.NONE = "<secret>", "<none>"

local function fn(path)
  local v = _G
  for part in path:gmatch("[^%.]+") do
    if type(v) ~= "table" then return nil end
    v = v[part]
  end
  if type(v) == "function" then return v end
end

-- Calls the client function at `path` ("C_PartyInfo.GetLootMethod"): true and
-- all its results, false when it is missing or errors.
local function call(path, ...)
  local f = fn(path)
  if not f then return false end
  return pcall(f, ...)
end

function Game.IsSecret(v)
  local ok, secret = call("issecretvalue", v)
  return ok and secret == true
end

-- v when it is a readable value of type kind, else nil.
local function plain(v, kind)
  if Game.IsSecret(v) or type(v) ~= kind then return nil end
  return v
end

-- Any value as debug text (a secret one is never read).
function Game.Text(v)
  if Game.IsSecret(v) then return Game.SECRET end
  if v == nil then return Game.NONE end
  return tostring(v)
end

function Game.InGroup()
  local ok, inGroup = call("IsInGroup")
  return ok and plain(inGroup, "boolean") == true
end

local function inRaid()
  local ok, raid = call("IsInRaid")
  return ok and plain(raid, "boolean") == true
end

-- Between a first name and its surname, as the game writes both together.
local function separator()
  local c = type(_G.Constants) == "table" and _G.Constants.CharacterNameSeparatorConsts
  return type(c) == "table" and plain(c.CHARACTERNAME_SURNAME_SEPARATOR, "string") or " "
end

-- A unit's full name: first name and surname (WoW Forever has no realms and
-- gives the surname as UnitName's second result). nil when the client hides
-- one of them (half a name would be someone else) and while it has not loaded
-- the name yet (it says "Unknown" then).
local function unitName(unit)
  local ok, name, surname = call("UnitName", unit)
  if not ok or Game.IsSecret(surname) then return nil end
  name, surname = plain(name, "string"), plain(surname, "string")
  if name == nil or name == "" or name == _G.UNKNOWNOBJECT then return nil end
  if surname and surname ~= "" then return name .. separator() .. surname end
  return name
end

-- Which loot method API the client has: "C_PartyInfo.GetLootMethod" (Forever),
-- "GetLootMethod" (older clients) or nil.
function Game.MethodAPI()
  if fn("C_PartyInfo.GetLootMethod") then return "C_PartyInfo.GetLootMethod" end
  if fn("GetLootMethod") then return "GetLootMethod" end
end

-- The raw answer of the loot method API: ok, method, partyID, raidID.
function Game.RawMethod()
  local api = Game.MethodAPI()
  if not api then return false end
  return call(api)
end

local enumKeys
-- The group's Loot Rules { method, master, threshold } (see Core/Rules.lua);
-- nil when the client gives no loot method (no API, an error, a secret value).
function Game.LootRules()
  local ok, method, partyID, raidID = Game.RawMethod()
  if not ok or Game.IsSecret(method) then return nil end
  enumKeys = enumKeys or ns.Rules.EnumKeys(_G.Enum and _G.Enum.LootMethod)
  local key = ns.Rules.MethodKey(method, enumKeys)
  if key == nil then return nil end
  partyID, raidID = plain(partyID, "number"), plain(raidID, "number")
  local master
  if raidID and inRaid() then
    master = unitName("raid" .. raidID)
  elseif partyID then
    master = unitName(partyID == 0 and "player" or ("party" .. partyID))
  end
  local tok, threshold = call("GetLootThreshold")
  return { method = key, master = master, threshold = tok and plain(threshold, "number") or nil }
end

-- The client's name of item quality t ("Uncommon") and its colour as
-- "|cffrrggbb"; the Core Style's colour when the client has none.
function Game.Quality(t)
  local name = plain(_G["ITEM_QUALITY" .. tostring(t) .. "_DESC"], "string")
  local colors = _G.ITEM_QUALITY_COLORS
  local color = type(colors) == "table" and colors[t]
  local hex = type(color) == "table" and plain(color.hex, "string")
  if not hex then
    local q = ns.Style and ns.Style.QUALITY and ns.Style.QUALITY[t]
    if q then hex = string.format("|cff%02x%02x%02x", q[1] * 255, q[2] * 255, q[3] * 255) end
  end
  return name, hex
end

-- The player's full name (for the warning preview).
function Game.PlayerName()
  return unitName("player")
end

-- The Alarm (the raid warning sound) or the soft click of the Join Popup.
function Game.PlaySound(alarm)
  local kit = type(_G.SOUNDKIT) == "table" and _G.SOUNDKIT or {}
  if alarm then
    call("PlaySound", kit.RAID_WARNING or 8959, "Master")
  else
    call("PlaySound", kit.IG_MAINMENU_OPTION_CHECKBOX_ON or 856)
  end
end

-- Runs f after `seconds`.
function Game.After(seconds, f)
  call("C_Timer.After", seconds, f)
end

-- Whether the client knows `event`: C_EventUtils.IsEventValid where it is
-- there (registering an unknown event is an error), else true.
local function known(event)
  local ok, valid = call("C_EventUtils.IsEventValid", event)
  if ok and type(valid) == "boolean" then return valid end
  return true
end

-- Registers EVENTS on frame; returns { [event] = true } for those the client knows.
function Game.Watch(frame)
  local registered = {}
  for _, event in ipairs(Game.EVENTS) do
    if known(event) and pcall(frame.RegisterEvent, frame, event) then registered[event] = true end
  end
  return registered
end
