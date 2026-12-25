-- DingDong: everything it reads from the client. Guarded: a function may be
-- missing on Forever, may raise an error, and a value may be secret.
local _, ns = ...

local Game = {}
ns.Game = Game

local Places = OmnyForever.Places
ns.SamePlace, ns.PlaceLabel = Places.SameValue, Places.EntryLabel

local function secret(v) return issecretvalue ~= nil and issecretvalue(v) end

-- The first result of the client function at `path`, when it is of type `kind`.
local function get(kind, path, ...)
  local f = _G
  for part in path:gmatch("[^%.]+") do
    if type(f) ~= "table" then return nil end
    f = f[part]
  end
  if type(f) ~= "function" then return nil end
  local ok, v = pcall(f, ...)
  if ok and not secret(v) and type(v) == kind then return v end
end

-- Time ----------------------------------------------------------------------------

function Game.Now() return get("number", "GetServerTime") or time() end

-- Local time minus UTC, in seconds.
function Game.TimeZone()
  local now = time()
  local utc = date("!*t", now)
  utc.isdst = date("*t", now).isdst
  return now - time(utc)
end

function Game.SecondsToReset()
  return get("number", "C_DateAndTime.GetSecondsUntilDailyReset") or get("number", "GetQuestResetTime")
end

-- The daily reset in seconds after UTC midnight, to the minute; nil when the
-- client does not say.
function Game.ResetOffset()
  local left = Game.SecondsToReset()
  if left and left > 0 then return math.floor((Game.Now() + left) / 60 + 0.5) * 60 % 86400 end
end

-- "Wed 08:00"
function Game.Clock(t) return date("%a %H:%M", t) end

-- The world ---------------------------------------------------------------------------

local INSTANCE = { none = "Open world", party = "Dungeon", raid = "Raid", pvp = "Battleground" }

-- Where the player is, as OmnyForever.Places reads it.
function Game.Where()
  local where = {
    zoneText = get("string", "GetRealZoneText"), subZoneText = get("string", "GetSubZoneText"),
    mapID = get("number", "C_Map.GetBestMapForUnit", "player"),
  }
  local ok, _, kind, _, _, _, _, _, id = pcall(GetInstanceInfo)
  if ok and not secret(kind) then where.instanceType = kind end
  if ok and not secret(id) then where.instanceID = id end
  return where
end

-- "First Surname" (Forever gives the surname as the second result).
function Game.Character()
  local ok, name, surname = pcall(UnitName, "player")
  if not ok or secret(name) or type(name) ~= "string" then return "?" end
  if not secret(surname) and type(surname) == "string" and surname ~= "" then return name .. " " .. surname end
  return name
end

-- The world as Core/Due.lua reads it; nil during a loading screen (no zone yet).
function Game.World()
  local where = Game.Where()
  if not where.zoneText or where.zoneText == "" then return nil end
  return {
    where = where,
    instance = INSTANCE[where.instanceType or "none"], -- an arena is none of them
    group = get("boolean", "IsInRaid") and "Raid" or get("boolean", "IsInGroup") and "Party" or "Solo",
    character = Game.Character(),
    combat = get("boolean", "InCombatLockdown") or false,
    At = function(place) return Places.Matches(place, where) end,
  }
end

-- The capital with the player's main auction house, and the faction's cities.
function Game.Cities()
  local ids = get("string", "UnitFactionGroup", "player") == "Horde" and { 1454, 1456, 1458 } or { 1453, 1455, 1457 }
  local cities = {}
  for i, id in ipairs(ids) do cities[i] = Places.ZoneList.Get("zone", id) end
  return cities[1], cities
end

-- Profession cooldowns ------------------------------------------------------------------

local function number(v) if not secret(v) and type(v) == "number" then return v end end

-- Seconds left and the whole duration from a start in GetTime(); nil when it
-- cannot be told (secret, or only the global cooldown).
local function remaining(start, duration)
  start, duration = number(start), number(duration)
  local t = get("number", "GetTime")
  if not (start and duration and t) then return nil end
  if duration == 0 then return 0, 0 end
  if duration < 60 then return nil end
  if start > t + 2 ^ 31 / 1000 then start = start - 2 ^ 32 / 1000 end -- the client's clock ran over
  return math.max(0, start + duration - t), duration
end

local function readSpell(id)
  local known = get("boolean", "IsPlayerSpell", id) or get("boolean", "C_SpellBook.IsSpellKnown", id)
  local sure = known == true
  if not known then -- a recipe the spellbook may not list; its own window knows it
    local info = get("table", "C_TradeSkillUI.GetRecipeInfo", id)
    if not (info and not secret(info.learned) and info.learned == true) then return { has = false } end
  end
  local info = get("table", "C_Spell.GetSpellCooldown", id)
  local left, duration
  if info then left, duration = remaining(info.startTime, info.duration) end
  -- What Blizzard's recipe window asks: the seconds left, nothing when ready.
  if not left or left == 0 then left = get("number", "C_TradeSkillUI.GetRecipeCooldown", id) or left end
  return { has = true, sure = sure, left = left, duration = left ~= 0 and duration ~= 0 and duration or nil }
end

-- What the client says about one of Cooldowns.LIST, as Cooldowns.Learn takes it.
function Game.ReadCooldown(def)
  if def.item then
    local count = get("number", "C_Item.GetItemCount", def.item, true) -- the bank as well
    if not count then return nil end
    if count == 0 then return { has = false } end
    local f = type(C_Container) == "table" and C_Container.GetItemCooldown
    if type(f) ~= "function" then return { has = true, sure = true } end
    local ok, start, duration = pcall(f, def.item)
    local left, whole
    if ok then left, whole = remaining(start, duration) end
    return { has = true, sure = true, left = left, duration = whole }
  end
  -- Recipes that share a cooldown: the longest one counts, and only when every
  -- known one could be read.
  local all = { has = false }
  for _, id in ipairs(def.spells) do
    local one = readSpell(id)
    if one.has then
      if not all.has then all = one
      else
        all.sure = all.sure or one.sure
        if not (all.left and one.left) then all.left = nil
        elseif one.left > all.left then all.left, all.duration = one.left, one.duration end
      end
    end
  end
  return all
end

-- What the player did ---------------------------------------------------------------------

-- Event -> what it ticks off (Book.DONE).
Game.EVENTS = { AUCTION_HOUSE_SHOW = "ahopen", MAIL_SHOW = "mail", BANKFRAME_OPENED = "bank" }

-- Something about cooldowns changed: look again.
Game.COOLDOWN_EVENTS = { SPELL_UPDATE_COOLDOWN = true, BAG_UPDATE_COOLDOWN = true }

local function known(event)
  local valid = get("boolean", "C_EventUtils.IsEventValid", event)
  return valid == nil or valid
end

-- Registers both on `frame`; returns the ones the client does not know.
function Game.Watch(frame)
  local missing = {}
  for _, events in ipairs({ Game.EVENTS, Game.COOLDOWN_EVENTS }) do
    for event in pairs(events) do
      if not (known(event) and pcall(frame.RegisterEvent, frame, event)) then missing[#missing + 1] = event end
    end
  end
  table.sort(missing)
  return missing
end

-- Calls fn(event) after every full scan. Auctionator's public
-- RegisterForDBUpdate also fires after each plain search, so this listens to
-- its own two scan events (get-all and browsing). Returns how many it found:
-- 0 means a scan cannot tick a Reminder off.
function Game.OnScan(fn)
  local a = Auctionator
  if type(a) ~= "table" or type(a.EventBus) ~= "table" then return 0 end
  local events = {}
  for _, key in ipairs({ "FullScan", "IncrementalScan" }) do
    local e = type(a[key]) == "table" and type(a[key].Events) == "table" and a[key].Events.ScanComplete
    if e then events[#events + 1] = e end
  end
  if #events == 0 then return 0 end
  local ok = pcall(a.EventBus.Register, a.EventBus, { ReceiveEvent = function(_, event) fn(event) end }, events)
  return ok and #events or 0
end

-- "soft" or "alarm" (the raid warning); "off" is silent.
function Game.Sound(kind)
  local kit = type(SOUNDKIT) == "table" and SOUNDKIT or {}
  if kind == "alarm" then pcall(PlaySound, kit.RAID_WARNING or 8959, "Master")
  elseif kind == "soft" then pcall(PlaySound, kit.TELL_MESSAGE or 3081) end
end

-- The arrow cross as the mouse cursor, or the usual one again. Call it on every
-- frame while it should stay: the client changes the cursor by itself.
local crossed = false
function Game.MoveCursor(on)
  if on then
    crossed = true
    if get("boolean", "SetCursor", "UI_MOVE_CURSOR") == false then
      get("boolean", "SetCursor", "Interface\\CURSOR\\UI-Cursor-Move")
    end
  elseif crossed then
    crossed = false
    get("boolean", "SetCursor", nil)
  end
end
