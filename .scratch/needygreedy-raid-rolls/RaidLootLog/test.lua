-- luajit test.lua (from this folder): runs the logger against a mock client.
local checks, printed, handler, ticker, clock = 0, {}, nil, nil, 1000
local function eq(got, want, what)
  checks = checks + 1
  if got ~= want then error(what .. ": got " .. tostring(got) .. ", want " .. tostring(want), 2) end
end

-- A secret raises on everything Lua lets us trap; comparing with == can't be trapped, so also count reads.
local function boom() error("touched a secret value") end
local SECRET = setmetatable({}, { __index = boom, __concat = boom, __tostring = boom, __len = boom, __lt = boom, __call = boom })
issecretvalue = function(v) return rawequal(v, SECRET) end

local zone = { "Molten Core", "raid", 9, "40", 40, 0, false, 409 }
local method = { 2, nil, 3 }
local locked, hidden = false, false
local events = {}
print = function(m) printed[#printed + 1] = m end
date = os.date
tostringall = function(...) local t = { ... } for i = 1, select("#", ...) do t[i] = tostring(t[i]) end return unpack(t) end
GetServerTime = function() clock = clock + 1 return clock end
GetBuildInfo = function() return "1.60.1", "71619", "Dec 21 2026", 16001 end
GetInstanceInfo = function() return unpack(zone, 1, 8) end
InCombatLockdown = function() return false end
UnitName = function(u) if hidden then return SECRET, SECRET end local i = u:match("%d+") return "First" .. i, "Sur" .. i end
UnitGUID = function(u) if hidden then return SECRET end local i = tonumber(u:match("%d+")) if i <= 5 then return "Player-" .. i end end
GetRaidRosterInfo = function(i) return "x", i == 1 and 2 or i == 2 and 1 or 0 end
C_ChatInfo = { InChatMessagingLockdown = function() return locked end }
C_RestrictedActions = { GetAddOnRestrictionState = function(k) return (k == 5 and locked) and 2 or 0 end }
C_PartyInfo = { GetLootMethod = function() return method[1], method[2], method[3] end }
C_EventUtils = { IsEventValid = function() return true end }
C_Timer = { NewTicker = function(_, f) ticker = f end }
SlashCmdList = {}
CreateFrame = function()
  return { RegisterEvent = function(_, e) events[e] = true end, UnregisterEvent = function(_, e) events[e] = nil end,
    SetScript = function(_, _, f) handler = f end }
end
local frame = { RegisterEvent = function(_, e) events[e] = true end, UnregisterEvent = function(_, e) events[e] = nil end }
local function fire(e, ...) assert(events[e], e .. " not registered") handler(frame, e, ...) end
local function say(e, text, sender, guid) fire(e, text, sender, "", "", sender, "", 0, 0, "", 0, 1, guid) end
local function load() events = {} dofile("RaidLootLog.lua") fire("ADDON_LOADED", "RaidLootLog") end
local function logs() return RaidLootLogDB.logs end
local function last() local l = logs()[#logs()] return l.events[#l.events] end
local function count(e) local n = 0 for _, l in ipairs(logs()) do for _, r in ipairs(l.events) do if r.e == e then n = n + 1 end end end return n end
local LINK = "|cnIQ4:|Hitem:16963::::|h[Helm of Wrath]|h|r"

-- Outside a raid: nothing.
local raid = zone
zone = { "Stormwind", "none", 0, "", 0, 0, false, 0 }
load()
fire("PLAYER_ENTERING_WORLD", true, false)
say("CHAT_MSG_LOOT", "You receive loot: " .. LINK, "", "")
eq(#logs(), 0, "no log outside")
eq(#printed, 0, "silent outside")
zone = { "The Stockade", "party", 1, "", 5, 0, false, 34 }
fire("PLAYER_ENTERING_WORLD", false, false)
eq(#logs(), 0, "no log in a dungeon")

-- Into the raid: starts by itself with the master looter.
zone = raid
fire("PLAYER_ENTERING_WORLD", false, false)
fire("ZONE_CHANGED_NEW_AREA")
eq(#logs(), 1, "one log")
eq(last().e, "STATE", "state at the start")
eq(last().method, 2, "method") eq(last().mlRaid, 3, "ml index") eq(last().mlName, "First3 Sur3", "ml name")
eq(last().restrictions, "0=0 1=0 2=0 3=0 4=0 5=0", "restrictions")

-- Chat.
say("CHAT_MSG_RAID_WARNING", LINK .. " roll", "First2 Sur2", "Player-2")
eq(last().text, LINK .. " roll", "link kept") eq(last().rank, 1, "assistant") eq(last().unitName, "First2 Sur2", "unit")
say("CHAT_MSG_RAID", "private chatter", "First4", "Player-4")
eq(last().text, "<readable, no item link>", "chatter not kept") eq(last().sender, "First4", "sender")
say("CHAT_MSG_SYSTEM", "First4 Sur4 rolls 57 (1-100)", "", "")
eq(last().text, "First4 Sur4 rolls 57 (1-100)", "roll") eq(last().guid, "none", "no guid") eq(last().raid, nil, "no unit")
say("CHAT_MSG_LOOT", "First4 receives loot: " .. LINK, "First4 Sur4", "Player-4")
eq(last().raid, 4, "receiver found")

-- Boss fight with everything hidden.
locked, hidden = true, true
fire("ENCOUNTER_START", 663, "Lucifron", 9, 40)
eq(last().e, "STATE", "state in the fight") eq(last().lock, true, "locked") eq(last().mlName, "<secret>", "ml hidden")
eq(last().restrictions, "0=0 1=0 2=0 3=0 4=0 5=2", "chat restricted")
say("CHAT_MSG_RAID", SECRET, SECRET, SECRET)
eq(last().text, "<secret>", "secret text") eq(last().sender, "<secret>", "secret sender") eq(last().guid, "secret", "secret guid")
eq(last().fight, true, "in the fight")
say("CHAT_MSG_SYSTEM", SECRET, SECRET, SECRET) eq(last().text, "<secret>", "secret roll")
say("CHAT_MSG_LOOT", "First4 receives loot: " .. LINK, SECRET, "Player-4") eq(last().raid, nil, "units hidden")
locked, hidden = false, false
fire("ENCOUNTER_END", 663, "Lucifron", 9, 40, 1, {})
eq(last().lock, false, "free again")

-- The timer writes changes only.
local before = #logs()[1].events
ticker() eq(#logs()[1].events, before, "no change, no entry")
method = { 2, nil, 1 } ticker()
eq(last().mlName, "First1 Sur1", "new master looter") eq(last().why, "timer", "by the timer")
method = { 3 } fire("PARTY_LOOT_METHOD_CHANGED") eq(last().mlRaid, nil, "group loot")
eq(count("ERROR"), 0, "no errors")

-- A /reload goes on in the same log.
fire("PLAYER_LOGOUT") load() fire("PLAYER_ENTERING_WORLD", false, true)
eq(#logs(), 1, "same log") eq(count("RESUMED"), 1, "resumed")
SlashCmdList.RAIDLOOTLOG("note passed on") eq(last().text, "passed on", "note")
SlashCmdList.RAIDLOOTLOG("clear") eq(#logs(), 1, "no clear while recording")

fire("PLAYER_LOGOUT") printed = {} load() fire("PLAYER_ENTERING_WORLD", true, false)
eq(#printed, 1, "a relog in the raid: no reminder") eq(printed[1]:find("Recording") ~= nil, true, "but recording again")

-- An error inside is logged, not raised.
local real = GetRaidRosterInfo
GetRaidRosterInfo = function() error("broken") end
say("CHAT_MSG_LOOT", "x", "First4", "Player-4") eq(last().e, "ERROR", "error logged")
GetRaidRosterInfo = real

-- Leaving, the reminder at the next login, another evening.
zone = { "Orgrimmar", "none", 0, "", 0, 0, false, 1 }
fire("PLAYER_ENTERING_WORLD", false, false)
eq(last().e, "LEFT", "left") eq(RaidLootLogDB.unread, true, "unread")
printed = {} load() fire("PLAYER_ENTERING_WORLD", true, false) eq(#printed, 1, "reminder")
SlashCmdList.RAIDLOOTLOG("done") printed = {}
load() fire("PLAYER_ENTERING_WORLD", true, false) eq(#printed, 0, "no more reminder")
clock = clock + 4 * 3600 zone = raid
fire("PLAYER_ENTERING_WORLD", false, false) eq(#logs(), 2, "a new evening is a new log")

-- The limit.
for _ = 1, 10050 do say("CHAT_MSG_LOOT", "x", "", "") end
eq(#logs()[2].events, 10000, "limit") eq(logs()[2].truncated, true, "marked")
io.write(checks .. " checks passed\n")
