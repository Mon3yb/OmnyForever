-- Arcade: every other client call, each guarded so a missing API on Forever
-- does not break the Module.
local _, ns = ...

local Names = ns.Names

local Game = {}
ns.Game = Game

-- Whether the client hides v from AddOns: even comparing such a value is an error.
local function isSecret(v) return type(issecretvalue) == "function" and issecretvalue(v) == true end

-- Calls the client function fn (a global that may be missing on this
-- client) protected; its first two results, or nothing when it is missing or errors.
-- A secret result comes back as nil, so callers may compare what they get.
local function call(fn, ...)
  if type(fn) ~= "function" then return end
  local ok, a, b = pcall(fn, ...)
  if not ok then return end
  if isSecret(a) then a = nil end
  if isSecret(b) then b = nil end
  return a, b
end

function Game.Now() return call(GetTime) or 0 end
function Game.Time() return call(time) or 0 end
function Game.Random() return math.random() end
-- The server's clock (seconds since 1970): the same day for everyone, whatever the PC says.
function Game.ServerTime() return call(GetServerTime) or Game.Time() end

-- Milliseconds with fractions, nil when this client has no such clock.
function Game.Clock() return (call(debugprofilestop)) end

-- WoW Forever characters carry a surname: UnitName hands it back as its
-- second value (retail: the realm), and whispers need "First Surname"
-- (Forever has no realms; EllesmereUI reads names the same way).
local function separator()
  local c = Constants and Constants.CharacterNameSeparatorConsts
  return c and c.CHARACTERNAME_SURNAME_SEPARATOR or " "
end

-- Retail: realms instead of surnames (OmnyForever.Flavor), see Core/Names.lua.
local flavor = type(OmnyForever) == "table" and OmnyForever.Flavor
if flavor and flavor.realms then
  Names.realms = true
  local home
  function Names.Home()
    home = home or call(GetNormalizedRealmName) or call(GetRealmName)
    return home
  end
  function Names.Connected()
    local list = call(type(C_AutoComplete) == "table" and C_AutoComplete.GetAutoCompleteRealms or GetAutoCompleteRealms)
    return type(list) == "table" and list or {}
  end
end

-- The full name from a UnitName-like function for unit, nil when unreadable.
local function fullName(fn, unit)
  local first, surname = call(fn, unit)
  if type(first) ~= "string" or first == "" then return nil end
  if Names.realms then return Names.Full(first, surname) end -- the second one is the realm, nil on mine
  if type(surname) == "string" and surname ~= "" then
    local tail = separator() .. surname
    if first:sub(-#tail) ~= tail then first = first .. tail end
  end
  return first
end

-- The player's full name (with the surname, whatever the "show my surname" option says).
function Game.Me() return fullName(UnitNameUnmodified or UnitName, "player") end

-- The player's class token ("PALADIN").
function Game.Class() return (select(2, call(UnitClass, "player"))) end

function Game.InCombat()
  return call(InCombatLockdown) == true or call(UnitAffectingCombat, "player") == true
end

-- Marked as away (/afk); false while the client hides it (UnitIsAFK can be secret).
function Game.Away() return call(UnitIsAFK, "player") == true end

-- fn(what, id) when somebody clicks a link of ours in the chat; false when this client knows none
-- (Blizzard's SetItemRef hands links of the type "addon" on through the EventRegistry).
function Game.OnLink(fn)
  if type(EventRegistry) ~= "table" or type(EventRegistry.RegisterCallback) ~= "function" then return false end
  return (pcall(EventRegistry.RegisterCallback, EventRegistry, "SetItemRef", function(_, link)
    local what, id = tostring(link):match("^addon:OmnyArcade:(%l+):(%d+)")
    if what then fn(what, id) end
  end, Game))
end
function Game.Link(what, id, text) return "|Haddon:OmnyArcade:" .. what .. ":" .. id .. "|h" .. text .. "|h" end

-- In a dungeon, raid, battleground or arena.
function Game.InInstance()
  local inside, kind = call(IsInInstance)
  return inside == true and kind ~= nil and kind ~= "none"
end

-- A unit's name as whispers need it ("Un Ravell").
local function unitName(unit) return fullName(UnitName, unit) end

local function isOtherPlayer(unit)
  if call(UnitExists, unit) ~= true then return false end
  local me = call(UnitIsUnit, unit, "player")
  if me == nil then me = unitName(unit) == Game.Me() end -- hidden: by the name
  return me ~= true
end

-- Whether a whisper of ours does not get to that member of my group: they are of another realm or faction (Retail).
local function isFar(unit, name)
  if not Names.realms then return nil end
  local mine, theirs = call(UnitFactionGroup, "player"), call(UnitFactionGroup, unit)
  return not Names.Whisperable(name) or (mine ~= nil and theirs ~= nil and mine ~= theirs) or nil
end

-- The other members of the party or raid: { name, class, far (isFar) }, sorted by name.
function Game.GroupMembers()
  local list = {}
  local function add(unit)
    if not isOtherPlayer(unit) then return end
    local name = unitName(unit)
    if name then list[#list + 1] = { name = name, class = select(2, call(UnitClass, unit)), far = isFar(unit, name) } end
  end
  if call(IsInRaid) == true then
    for i = 1, (call(GetNumGroupMembers) or 0) do add("raid" .. i) end
  elseif call(IsInGroup) == true then
    for i = 1, 4 do add("party" .. i) end
  end
  table.sort(list, function(a, b) return a.name < b.name end)
  return list
end

-- Friends, the guild, who is ignored ------------------------------------------------------------------

-- "MAGE" for the class as the client writes it ("Mage", "Magierin").
local tokens
local function classToken(word)
  if not tokens then
    tokens = {}
    for _, names in ipairs({ LOCALIZED_CLASS_NAMES_MALE or {}, LOCALIZED_CLASS_NAMES_FEMALE or {} }) do
      for token, name in pairs(names) do tokens[name] = token end
    end
  end
  return type(word) == "string" and tokens[word] or nil
end

local function plain(name)
  if type(name) ~= "string" or isSecret(name) or name == "" then return nil end
  return Names.realms and Names.Full(name) or name:match("^([^%-]+)") or name
end

-- Whether a name has no surname: every character of Forever has one, and a whisper needs it. The client may tell
-- of a friend (above all one by Battle.net) the first name alone. On Retail: whether they are on another realm.
local function unreachable(name)
  if Names.realms then return not Names.Whisperable(name) or nil end
  return not name:find(separator(), 1, true) or nil
end

-- The friends: { name, class, online, unreachable }.
function Game.Friends()
  local list, has = {}, {}
  local function add(name, class, online)
    if name and not has[name:lower()] then
      has[name:lower()] = true
      list[#list + 1] = { name = name, class = class, online = online, unreachable = unreachable(name) }
    end
  end
  local api = C_FriendList
  if type(api) == "table" then
    for i = 1, tonumber((call(api.GetNumFriends))) or 0 do
      local f = call(api.GetFriendInfoByIndex, i)
      if type(f) == "table" then add(plain(f.name), classToken(f.className), f.connected == true) end
    end
  end
  local faction = call(UnitFactionGroup, "player")
  if type(C_BattleNet) == "table" then
    for i = 1, tonumber((call(BNGetNumFriends))) or 0 do
      local f = call(C_BattleNet.GetFriendAccountInfo, i)
      local g = type(f) == "table" and f.gameAccountInfo
      -- Only characters of this game and my faction can be whispered to.
      if type(g) == "table" and g.isOnline == true and (WOW_PROJECT_ID == nil or g.wowProjectID == WOW_PROJECT_ID) and (g.factionName == nil or g.factionName == faction) then
        local name = plain(g.characterName)
        if name and Names.realms then -- without their realm I would take them for somebody on mine
          name = type(g.realmName) == "string" and not isSecret(g.realmName) and g.realmName ~= "" and Names.Full(g.characterName, g.realmName) or nil
        end
        add(name, classToken(g.className), true)
      end
    end
  end
  return list
end

-- The guild's members as the roster has them: read, never spoken to.
function Game.GuildMembers()
  local list = {}
  if call(IsInGuild) ~= true then return list end
  for i = 1, tonumber((call(GetNumGuildMembers))) or 0 do
    local ok, name, _, _, _, _, _, _, _, online, _, class = pcall(GetGuildRosterInfo, i)
    name = ok and plain(name)
    if name then list[#list + 1] = { name = name, class = class, online = online == true, unreachable = unreachable(name) } end
  end
  return list
end

-- Asks the client for a new roster (no message to anybody).
function Game.AskGuildRoster() call(type(C_GuildInfo) == "table" and C_GuildInfo.GuildRoster or GuildRoster) end

function Game.IsIgnored(name)
  local api = C_FriendList
  local ask = type(api) == "table" and api.IsIgnored or IsIgnored
  if call(ask, name) == true then return true end
  -- Retail lists those of my own realm without it.
  local bare, home = name:match("^([^%-]+)%-"), Names.Home()
  return bare ~= nil and home ~= nil and Names.Full(bare):lower() == name:lower() and call(ask, bare) == true
end

-- Whether Alt is held.
function Game.AltHeld() return call(IsAltKeyDown) == true end

-- The name of the target when it is another player, else nil.
function Game.TargetPlayer()
  if not isOtherPlayer("target") or call(UnitIsPlayer, "target") ~= true then return nil end
  return unitName("target")
end

-- Whether the player is in a party or raid (for /oa debug).
function Game.InGroup() return call(IsInGroup) == true end

-- Whether that group is one of the group finder's or a battleground's: Retail has a chat of its own for it.
function Game.InInstanceGroup() return Names.realms and call(IsInGroup, LE_PARTY_CATEGORY_INSTANCE or 2) == true end

-- Puts text into the chat box without sending it: for the raid or party when in one,
-- else for /say. The command goes in front, so a sticky guild chat never gets it. false
-- when this client has no such function.
function Game.OpenChat(text)
  local command = Game.InInstanceGroup() and (SLASH_INSTANCE_CHAT1 or "/i") or call(IsInRaid) == true and (SLASH_RAID1 or "/raid") or Game.InGroup() and (SLASH_PARTY1 or "/p") or (SLASH_SAY1 or "/s")
  local open = ChatFrameUtil and ChatFrameUtil.OpenChat or ChatFrame_OpenChat
  return type(open) == "function" and (pcall(open, command .. " " .. text)) or false
end

-- Whether the left mouse button is held; nil when this client cannot say.
function Game.MouseHeld()
  if type(IsMouseButtonDown) ~= "function" then return nil end
  return call(IsMouseButtonDown, "LeftButton") == true
end

-- The version of this AddOn out of its TOC, "0" when the client does not tell.
function Game.Version()
  return tostring(call(C_AddOns and C_AddOns.GetAddOnMetadata or GetAddOnMetadata, "OmnyForever_Arcade", "Version") or "0")
end

-- "ffRRGGBB" of a class, nil when unknown.
function Game.ClassColor(class)
  local c = RAID_CLASS_COLORS and class and RAID_CLASS_COLORS[class]
  return c and c.colorStr or nil
end

-- The class icon atlas file and its coordinates (left, right, top, bottom), nil when unknown.
Game.CLASS_ICONS = "Interface\\GLUES\\CHARACTERCREATE\\UI-CHARACTERCREATE-CLASSES"
function Game.ClassIconCoords(class)
  local c = CLASS_ICON_TCOORDS and class and CLASS_ICON_TCOORDS[class]
  if c then return c[1], c[2], c[3], c[4] end
end

-- Sounds by SOUNDKIT key, the first key this client has (IG_QUEST_FAILED is
-- missing on Forever; one without any key stays silent, see /oa debug).
Game.SOUNDS = {
  challenge = { "READY_CHECK" }, reveal = { "IG_ABILITY_PAGE_TURN" }, stun = { "RAID_WARNING" },
  win = { "IG_QUEST_LIST_COMPLETE" }, pick = { "IG_MAINMENU_OPTION_CHECKBOX_ON" },
  lock = { "IG_MAINMENU_OPTION_CHECKBOX_OFF", "IG_MAINMENU_OPTION_CHECKBOX_ON" },
  loss = { "IG_QUEST_FAILED", "IG_QUEST_LOG_ABANDON_QUEST", "IG_PLAYER_INVITE_DECLINE", "IG_SPELLBOOK_CLOSE" },
}

-- Sounds of the games by sound kit id: Forever's own from the list its
-- Cooldown Manager offers (CooldownViewerSoundAlertData.lua). An id a client
-- lacks stays silent.
Game.KITS = {
  bonk = 316531, -- Low Thud
  boom = 316768, -- Drum Splash
  clang = 316453, -- Strange Clang
  fall = 316731, -- Whoosh
  splash = 353426, -- Water Drop
  pop = 316434, -- Pop Click
  cow = 316407, chicken = 316406,
  goal = 316436, -- Air Horn
  card = 316434, no = 353425, -- Pop Click, Paper Cup
  mrgl = 416, -- MurlocAggro (in the sound tables of Forever 1.60.1)
}
local KIT_PAUSE = 0.12 -- seconds before the same one plays again
local playedAt = {}

-- The SOUNDKIT key used for what, nil when the client has none of them.
function Game.SoundKey(what)
  if type(SOUNDKIT) ~= "table" then return nil end
  for _, key in ipairs(Game.SOUNDS[what] or {}) do
    if SOUNDKIT[key] then return key end
  end
end

function Game.Sound(what)
  if Game.KITS[what] then
    local now = Game.Now()
    if now - (playedAt[what] or -1) >= KIT_PAUSE then
      playedAt[what] = now
      call(PlaySound, Game.KITS[what])
    end
    return
  end
  local key = Game.SoundKey(what)
  if key then call(PlaySound, SOUNDKIT[key]) end
end

-- An emote token ("CHEER", "BOW"), false when the client refused it.
function Game.Emote(token)
  if type(DoEmote) ~= "function" then return false end
  return (pcall(DoEmote, token))
end

-- Whether emotes can be done (for /oa debug).
function Game.CanEmote() return type(DoEmote) == "function" end

function Game.After(seconds, fn)
  if C_Timer and C_Timer.After then C_Timer.After(seconds, fn) end
end
