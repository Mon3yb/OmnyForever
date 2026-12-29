-- Arcade: the AddOn messages (C_ChatInfo) on the client: whispers to one player, PARTY/RAID for the
-- lobby and the game night (never GUILD). What goes out when, to whom again and what waits is Core/Line.lua's;
-- here are the client's functions behind it, each guarded, for Forever may lack any of them:
--   SendAddonMessage and its result; InChatMessagingLockdown and ADDON_RESTRICTION_STATE_CHANGED (messages are
--   locked in a boss fight); the chat's "No player named ... is currently playing.", which says that a whisper of
--   ours reached nobody: noticed, and hidden when it is about one of ours.
-- Retail: a whisper does not get to another realm or faction. A member of my group there gets it over the group's
-- channel, under a prefix of their own (Comm.PrefixOf): only they have registered it, so only their client hands
-- it on, and it counts as a whisper.
local _, ns = ...

local Line, Protocol, Names = ns.Line, ns.Protocol, ns.Names

local Comm = {}
ns.Comm = Comm

local LOG_SIZE = 30
local OURS = 10 -- seconds the client's "No player named ..." may take after a whisper of ours

-- For /oa debug: whether the prefix registered, and the last messages.
Comm.registered = nil
Comm.log = {}

local function remember(line)
  line = line:gsub("|", "||") -- shown in chat: keep "|r" and friends as text
  table.insert(Comm.log, 1, line)
  while #Comm.log > LOG_SIZE do table.remove(Comm.log) end
end

-- The sender's name as whispers need it: "Un Ravell" (Forever has no
-- realms, so any "-Realm" is dropped; names hold no hyphen). Retail: "Bob-Realm", also from my own.
function Comm.Short(name)
  if type(name) ~= "string" then return name end
  if Names.realms then return Names.Full(name) end
  if type(Ambiguate) == "function" then
    local ok, short = pcall(Ambiguate, name, "none")
    if ok and type(short) == "string" then name = short end
  end
  return name:match("^([^%-]+)") or name
end

local function groupChannel()
  if Names.realms and ns.Game.InInstanceGroup() then return "INSTANCE_CHAT" end
  return (IsInRaid and IsInRaid()) and "RAID" or (IsInGroup and IsInGroup()) and "PARTY" or nil
end

-- The prefix under which only the player of that name listens (a prefix has at most 16 bytes).
function Comm.PrefixOf(name) return "OA" .. ns.Hash.Of(name:lower()):sub(1, 14) end

-- Whether name is in my group and no whisper gets to them.
local function isFar(name)
  if not Names.realms then return false end
  for _, member in ipairs(ns.App and ns.App.Members and ns.App.Members() or {}) do
    if member.far and ns.Session.SameName(member.name, name) then return true end
  end
  return false
end

local whispered = {} -- [name in small letters] = when I last did

-- One message to the client; its result, "error" when it threw one.
local function post(text, channel, target)
  local api = C_ChatInfo and C_ChatInfo.SendAddonMessage
  if not api then return 1 end
  local prefix = Protocol.PREFIX
  if target and isFar(target) then
    local far = groupChannel()
    if far then prefix, channel, target = Comm.PrefixOf(target), far, nil end
  end
  if target then
    local now = ns.Game.Now()
    for name, at in pairs(whispered) do if now - at > OURS then whispered[name] = nil end end
    whispered[target:lower()] = now
  end
  local ok, result = pcall(api, prefix, text, channel, target)
  if not ok then result = "error" end
  local failed = result == "error" or result == false or (type(result) == "number" and result ~= 0)
  remember(string.format("out %s%s: %s%s", channel, target and (" " .. target) or "", text, failed and " (result " .. tostring(result) .. ")" or ""))
  return result
end

local function locked()
  local ask = C_ChatInfo and C_ChatInfo.InChatMessagingLockdown
  if type(ask) ~= "function" then return false end
  local ok, on = pcall(ask)
  return ok and on == true
end

local function group()
  local channel, members = groupChannel(), {}
  if not channel then return nil end
  for _, member in ipairs(ns.App and ns.App.Members and ns.App.Members() or {}) do members[member.name] = true end
  return channel, members
end

-- The Line everything goes over. Later parts of Arcade use it directly: Line:Cast, Forget, State ...
Comm.line = Line.New({ now = function() return ns.Game.Now() end, post = post, locked = locked,
  inInstance = function() return ns.Game.InInstance() end, group = group,
  state = function(name, state) if Comm.onState then Comm.onState(name, state) end end })
local line = Comm.line

-- A text for one player that goes out once, in order.
function Comm.Whisper(target, text) line:Send(target, text) end

-- The same to the raid or party the player is in. false when there is none.
function Comm.Group(text) return line:Send(Line.GROUP, text) end

local function saying(text) return function() return text end end

-- The newest state of key for the players of these names, wherever they are; public: my group may hear it, all: the
-- whole group shall. And how many such messages may go out at once now.
function Comm.Reach(key, text, names, public, all) line:Reach(names, key, saying(text), public, all) end
function Comm.RoomFor(names, public) return line:RoomFor(names, public) end

local QUIET = { quiet = true }
-- A whisper for when the line is free; an unsent one of the same key is replaced.
function Comm.Quietly(target, key, text) line:Cast({ target }, key, saying(text), QUIET) end

-- Whether messages are locked now (a boss fight).
function Comm.Locked() return line.closedAt ~= nil or locked() end

-- Comm.onState(name, state) is called when a player becomes "here", "maybe", "locked" or "offline" (Line:State).

function Comm.Room() return line:Room() end
function Comm.Pump() line:Tick() end
function Comm.Flush() line:Flush() end

-- "No player named ..." ----------------------------------------------------------------------------

local missing -- a pattern of that line with the name in it, false: this client has no such text
local function nobodyNamed(text)
  if missing == nil then
    local words = ERR_CHAT_PLAYER_NOT_FOUND_S
    missing = type(words) == "string" and words:find("%s", 1, true)
      and "^" .. words:gsub("[%^%$%(%)%.%[%]%*%+%-%?]", "%%%0"):gsub("%%s", "(.-)") .. "$" or false
  end
  if type(issecretvalue) == "function" and issecretvalue(text) then return nil end
  local name = missing and type(text) == "string" and text:match(missing)
  local at = name and whispered[Comm.Short(name):lower()]
  return at and ns.Game.Now() - at <= OURS and Comm.Short(name) or nil
end

local function hideOurs(_, _, text)
  local ok, name = pcall(nobodyNamed, text)
  return ok and name ~= nil
end

-- Registers the prefix and calls onMessage(channel, sender, text) for every
-- message with Omny Arcade's prefix (sender shortened as Comm.Short).
function Comm.Init(onMessage)
  if C_ChatInfo and C_ChatInfo.RegisterAddonMessagePrefix then
    local ok, result = pcall(C_ChatInfo.RegisterAddonMessagePrefix, Protocol.PREFIX)
    Comm.registered = ok and tostring(result) or ("error: " .. tostring(result))
    local me = Names.realms and ns.Game.Me()
    if me then
      Comm.mine = Comm.PrefixOf(me)
      pcall(C_ChatInfo.RegisterAddonMessagePrefix, Comm.mine)
    end
  else
    Comm.registered = "no C_ChatInfo"
  end
  local frame = CreateFrame("Frame")
  frame:RegisterEvent("CHAT_MSG_ADDON")
  Comm.watching = pcall(frame.RegisterEvent, frame, "CHAT_MSG_SYSTEM")
  Comm.restrictions = pcall(frame.RegisterEvent, frame, "ADDON_RESTRICTION_STATE_CHANGED") -- else the Line asks once a second
  local secret = type(issecretvalue) == "function" and issecretvalue or function() return false end
  frame:SetScript("OnEvent", function(_, event, prefix, text, channel, sender)
    if event == "ADDON_RESTRICTION_STATE_CHANGED" then
      line:Gate()
    elseif event == "CHAT_MSG_SYSTEM" then
      local ok, name = pcall(nobodyNamed, prefix)
      if ok and name then line:Offline(name) end
    elseif secret(prefix) or secret(text) or secret(sender) then return
    elseif prefix == Protocol.PREFIX or prefix == Comm.mine then
      if prefix == Comm.mine then channel = "WHISPER" end -- to me alone
      local from = Comm.Short(sender)
      remember(string.format("in  %s %s: %s", tostring(channel), tostring(from), tostring(text)))
      if type(from) == "string" then line:Heard(from) end
      onMessage(channel, from, text)
    end
  end)
  local filter = type(ChatFrameUtil) == "table" and ChatFrameUtil.AddMessageEventFilter or ChatFrame_AddMessageEventFilter
  if type(filter) == "function" then pcall(filter, "CHAT_MSG_SYSTEM", hideOurs) end
end

-- For /oa debug.
function Comm.Describe()
  return string.format("messages %s, %d waiting, room for %.1f, %.2f a second; lockdown known = %s, its event = %s, system lines = %s, fault = %s",
    line.closedAt and "locked" or "open", line:Waiting(), line:Room(), line.shared.rate, tostring(C_ChatInfo ~= nil and C_ChatInfo.InChatMessagingLockdown ~= nil),
    tostring(Comm.restrictions), tostring(Comm.watching), tostring(line.fault))
end
