-- Arcade: the AddOn messages (C_ChatInfo) on the client. Whispers to one
-- player, PARTY/RAID for the lobby (never GUILD). A send the client throttles
-- (result 3 AddonMessageThrottle, 8 ChannelThrottle, 9 GeneralError, as
-- LibKeystone reads them on Forever) is tried again a second later, up to 5
-- times; what comes after it waits, so messages arrive in the order they were sent.
-- The tables (Core/Tables.lua) say whole states to the group (Say): one that has not gone
-- out yet is replaced by a newer one of the same key. They keep to what the client is known
-- to let through (BURST at once, then one a second; every message counts), so nothing they
-- send can hold up a Duel's whispers for long.
-- The scores (Core/Others.lua) can wait (Quietly): they go out one at a time when nothing else waits
-- and more than SPARE messages are left, so a running game never notices them.
local _, ns = ...

local Protocol = ns.Protocol

local Comm = {}
ns.Comm = Comm

local RETRY = { [3] = true, [8] = true, [9] = true }
local MAX_TRIES, RETRY_AFTER = 5, 1
local LOG_SIZE = 30

-- For /oa debug: whether the prefix registered, and the last messages.
Comm.registered = nil
Comm.log = {}

local function remember(line)
  line = line:gsub("|", "||") -- shown in chat: keep "|r" and friends as text
  table.insert(Comm.log, 1, line)
  while #Comm.log > LOG_SIZE do table.remove(Comm.log) end
end

-- The sender's name as whispers need it: "Un Ravell" (Forever has no
-- realms, so any "-Realm" is dropped; names hold no hyphen).
function Comm.Short(name)
  if type(name) ~= "string" then return name end
  if type(Ambiguate) == "function" then
    local ok, short = pcall(Ambiguate, name, "none")
    if ok and type(short) == "string" then name = short end
  end
  return name:match("^([^%-]+)") or name
end

-- How many messages may go out at once now, as far as is known (Forever: not measured; these
-- are the numbers of the newer clients).
local BURST = 10
local tokens, tokensAt = BURST, 0
function Comm.Room()
  local now = ns.Game.Now()
  tokens, tokensAt = math.min(BURST, tokens + math.max(0, now - tokensAt)), now
  return tokens
end

-- One try; true when the message should be tried again.
local function try(text, channel, target)
  local api = C_ChatInfo and C_ChatInfo.SendAddonMessage
  if not api then return false end
  tokens = math.max(0, Comm.Room() - 1)
  local ok, result = pcall(api, Protocol.PREFIX, text, channel, target)
  local failed = not ok or result == false or (type(result) == "number" and result ~= 0)
  remember(string.format("out %s%s: %s%s", channel, target and (" " .. target) or "", text,
    failed and (" (result " .. tostring(ok and result or "error") .. ")") or ""))
  if failed then tokens = 0 end
  return failed and (not ok or result == false or RETRY[result]) and true or false
end

local queue, waiting = {}, false -- { text, channel, target, tries }, oldest first

local function pump()
  waiting = false
  while queue[1] do
    local m = queue[1]
    m.tries = m.tries + 1
    if try(m.text, m.channel, m.target) and m.tries < MAX_TRIES and C_Timer then
      waiting = true
      C_Timer.After(RETRY_AFTER, pump)
      return
    end
    table.remove(queue, 1)
  end
end

local function send(text, channel, target)
  queue[#queue + 1] = { text = text, channel = channel, target = target, tries = 0 }
  if not waiting then pump() end
end

function Comm.Whisper(target, text) send(text, "WHISPER", target) end

local function groupChannel()
  return (IsInRaid and IsInRaid()) and "RAID" or (IsInGroup and IsInGroup()) and "PARTY" or nil
end

-- The states for the group waiting to go out: { key, text }, the oldest first.
local states = {}

function Comm.Say(key, text)
  for _, m in ipairs(states) do
    if m.key == key then
      m.text = text
      return
    end
  end
  states[#states + 1] = { key = key, text = text }
end

-- What can wait: { key, target, text, tries }, the oldest first. SPARE: more than a running game uses at
-- once; at rest there are BURST.
local SPARE = 6
local quiet = {}

-- A whisper for when the line is free; an unsent one of the same key is replaced.
function Comm.Quietly(target, key, text)
  for _, m in ipairs(quiet) do
    if m.key == key then
      m.text = text
      return
    end
  end
  quiet[#quiet + 1] = { key = key, target = target, text = text, tries = 0 }
end

local function pumpQuiet()
  local m = quiet[1]
  if not m or waiting or states[1] or Comm.Room() < SPARE + 1 then return end
  m.tries = m.tries + 1
  if try(m.text, "WHISPER", m.target) and m.tries < MAX_TRIES then return end -- throttled: when there is room again
  table.remove(quiet, 1)
end

-- Sends what may go out now: call it often. In no group there is nobody to hear the states.
function Comm.Pump()
  local channel = groupChannel()
  while states[1] do
    if channel and (waiting or Comm.Room() < 1) then return end
    local m = table.remove(states, 1)
    if channel and try(m.text, channel) then
      table.insert(states, 1, m) -- throttled: again when there is room, unless a newer one has come
      return
    end
  end
  pumpQuiet()
end

-- To the raid or party the player is in (nothing when alone). true when sent.
function Comm.Group(text)
  local channel = groupChannel()
  if not channel then return false end
  send(text, channel)
  return true
end

-- Registers the prefix and calls onMessage(channel, sender, text) for every
-- message with Omny Arcade's prefix (sender shortened as Comm.Short).
function Comm.Init(onMessage)
  if C_ChatInfo and C_ChatInfo.RegisterAddonMessagePrefix then
    local ok, result = pcall(C_ChatInfo.RegisterAddonMessagePrefix, Protocol.PREFIX)
    Comm.registered = ok and tostring(result) or ("error: " .. tostring(result))
  else
    Comm.registered = "no C_ChatInfo"
  end
  local frame = CreateFrame("Frame")
  frame:RegisterEvent("CHAT_MSG_ADDON")
  frame:SetScript("OnEvent", function(_, _, prefix, text, channel, sender)
    if prefix ~= Protocol.PREFIX then return end
    local from = Comm.Short(sender)
    remember(string.format("in  %s %s: %s", tostring(channel), tostring(from), tostring(text)))
    onMessage(channel, from, text)
  end)
end
