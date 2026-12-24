-- NeedyGreedy: what a Roll Session needs from the client: the lines of the
-- chat, who is in the group and who leads it, the items in the open loot
-- window, and saying something in the group. During a boss fight the game
-- hides chat lines from AddOns and lets them say nothing (the chat messaging
-- lockdown). Every call is guarded like the loot history's.
local _, ns = ...

local Group = {}
ns.Group = Group

local IsSecret = function(v) return ns.LootHistory.IsSecret(v) end

-- fn(...) guarded; its results, nothing when it is missing or errors.
local function call(fn, ...)
  if type(fn) ~= "function" then return end
  local results = { pcall(fn, ...) }
  if results[1] then return unpack(results, 2, 6) end
end

local function text(v) return not IsSecret(v) and type(v) == "string" and v ~= "" and v or nil end
local function yes(fn, ...)
  local v = call(fn, ...)
  return not IsSecret(v) and v == true
end

-- The chat lines items are linked in: the likely next ones to roll for.
local LINKED = { "CHAT_MSG_RAID_WARNING", "CHAT_MSG_RAID_LEADER", "CHAT_MSG_RAID", "CHAT_MSG_PARTY_LEADER", "CHAT_MSG_PARTY" }
local BLOCKED = { "ADDON_ACTION_BLOCKED", "ADDON_ACTION_FORBIDDEN" }

-- on: { system(text), hidden(), linked(text), changed() (group, loot window or the lockdown) }.
function Group.Watch(on)
  local kinds = { CHAT_MSG_SYSTEM = "system" }
  for _, e in ipairs(LINKED) do kinds[e] = "linked" end
  for _, e in ipairs(BLOCKED) do kinds[e] = "blocked" end
  for _, e in ipairs({ "GROUP_ROSTER_UPDATE", "LOOT_READY", "LOOT_OPENED" }) do kinds[e] = "changed" end
  local frame = CreateFrame("Frame")
  for event in pairs(kinds) do
    local isValid = C_EventUtils and C_EventUtils.IsEventValid
    if type(isValid) ~= "function" or call(isValid, event) == true then pcall(frame.RegisterEvent, frame, event) end
  end
  frame:SetScript("OnEvent", function(_, event, arg, func)
    local kind = kinds[event]
    if kind == "changed" then on.changed()
    elseif kind == "blocked" then
      if (text(arg) or ""):find("^OmnyForever") and (text(func) or ""):find("SendChatMessage", 1, true) then Group.Refused() end
    elseif IsSecret(arg) then
      if kind == "system" then on.hidden() end
    elseif text(arg) then on[kind](arg) end
  end)
end

function Group.RollFormat() return text(RANDOM_ROLL_RESULT) end

function Group.InRaid() return yes(IsInRaid) end
function Group.InGroup() return yes(IsInGroup) or Group.InRaid() end
function Group.Leads() return yes(UnitIsGroupLeader, "player") or yes(UnitIsGroupAssistant, "player") end
-- Whether chat is closed to AddOns right now (a boss fight).
function Group.Locked() return yes(C_ChatInfo and C_ChatInfo.InChatMessagingLockdown) end

local function member(unit)
  local name, surname = call(UnitName, unit)
  local _, class = call(UnitClass, unit)
  name = text(name)
  if not name or IsSecret(surname) then return nil end
  surname = text(surname)
  local names = type(Constants) == "table" and Constants.CharacterNameSeparatorConsts
  local between = type(names) == "table" and names.CHARACTERNAME_SURNAME_SEPARATOR or " "
  return { name = surname and (name .. between .. surname) or name, class = text(class) }
end

-- Everyone in the group with the player ({ { name, class } }), and whether
-- all of them could be read.
function Group.Roster()
  local units = {}
  local count = call(GetNumGroupMembers)
  count = not IsSecret(count) and type(count) == "number" and count or 0
  if Group.InRaid() then
    for i = 1, count do units[i] = "raid" .. i end
  else
    units[1] = "player"
    for i = 1, math.min(4, count - 1) do units[#units + 1] = "party" .. i end
  end
  local list, whole = {}, true
  for _, unit in ipairs(units) do
    local m = member(unit)
    if m then list[#list + 1] = m else whole = false end
  end
  return list, whole and #list > 0
end

-- What the open loot window holds, one entry per slot: { link, from (the
-- corpse), quality }. Uncommon items count in a party, rare ones in a raid;
-- nothing outside a group.
function Group.Loot()
  local slots = {}
  local n = Group.InGroup() and call(GetNumLootItems)
  if not n or IsSecret(n) or type(n) ~= "number" then return slots end
  local least = Group.InRaid() and 3 or 2
  for i = 1, n do
    local link = text((call(GetLootSlotLink, i)))
    local quality = link and ns.Game.Quality(ns.Drop.ItemID(link))
    if link and ns.Drop.ItemID(link) and (not quality or quality >= least) then
      slots[#slots + 1] = { link = link, from = text((call(GetLootSourceInfo, i))) or "?", quality = quality }
    end
  end
  return slots
end

-- The link of the item on the cursor (then dropped from it), or nil.
function Group.CursorItem()
  local kind, id, link = call(GetCursorInfo)
  if IsSecret(kind) or kind ~= "item" then return nil end
  link = text(link)
  if not link and not IsSecret(id) and type(id) == "number" then
    local _, found = call(C_Item and C_Item.GetItemInfo or GetItemInfo, id)
    link = text(found)
  end
  if link then call(ClearCursor) end
  return link
end

-- Saying something ----------------------------------------------------------------------

local refused, last -- the client refused the AddOn's own chat line; the last one

-- "/rw", "/raid" or "/p" and the chat type for it; nil outside a group.
local function channel(warning)
  if Group.InRaid() then
    if warning and Group.Leads() then return "RAID_WARNING", "/rw" end
    return "RAID", "/raid"
  end
  if Group.InGroup() then return "PARTY", "/p" end
end

local function intoChatBox(line)
  local open = ChatFrameUtil and ChatFrameUtil.OpenChat or ChatFrame_OpenChat
  return type(open) == "function" and (pcall(open, line))
end

-- Says a short line that is worth nothing later (the countdown): only when the
-- game lets the AddOn speak, never into the chat box.
function Group.Call(line)
  local kind = channel(true)
  local send = C_ChatInfo and C_ChatInfo.SendChatMessage or SendChatMessage
  if not kind or refused or Group.Locked() or type(send) ~= "function" then return end
  last = nil
  pcall(send, line, kind)
end

-- Says a line in the raid or party, as a raid warning when `warning` and the
-- player may. "sent", "typed" (in the chat box: Enter sends it), or nil and why.
function Group.Say(line, warning)
  local kind, command = channel(warning)
  if not kind then return nil, "You are not in a group." end
  if Group.Locked() then return nil, "Chat is closed to AddOns during a boss fight." end
  last = command .. " " .. line
  local send = C_ChatInfo and C_ChatInfo.SendChatMessage or SendChatMessage
  if not refused and type(send) == "function" and pcall(send, line, kind) then return refused and "typed" or "sent" end
  return intoChatBox(last) and "typed" or nil, "The game did not take the chat line."
end

-- The client refused the line: from now on they go into the chat box, this one too.
function Group.Refused()
  refused = true
  if last then intoChatBox(last) end
end

function Group.ChatRefused() return refused == true end
