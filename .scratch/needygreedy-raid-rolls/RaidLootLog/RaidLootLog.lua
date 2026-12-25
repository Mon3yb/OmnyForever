-- Raid Loot Log: answers the open points of the NeedyGreedy raid rolls spec without anybody
-- having to remember it. Records by itself inside a raid instance, goes on after a /reload,
-- sends nothing. The text of raid chat is only kept for lines with an item link.

local MAX_EVENTS = 10000 -- per raid, so that the saved file stays loadable
local RESUME_AFTER = 3 * 3600 -- the same raid within this many seconds continues its log
local CHAT = {
  CHAT_MSG_RAID = true, CHAT_MSG_RAID_LEADER = true, CHAT_MSG_RAID_WARNING = true,
  CHAT_MSG_SYSTEM = true, CHAT_MSG_LOOT = true,
}
local EVENTS = {
  "PLAYER_ENTERING_WORLD", "ZONE_CHANGED_NEW_AREA", "PLAYER_LOGOUT",
  "CHAT_MSG_RAID", "CHAT_MSG_RAID_LEADER", "CHAT_MSG_RAID_WARNING", "CHAT_MSG_SYSTEM", "CHAT_MSG_LOOT",
  "ENCOUNTER_START", "ENCOUNTER_END", "ADDON_RESTRICTION_STATE_CHANGED", "PARTY_LOOT_METHOD_CHANGED",
}

local DB, log, lastState
local fight = false
local frame = CreateFrame("Frame")

local function out(msg) print("|cff66ccffRaid Loot Log|r " .. msg) end

-- Any operation on a secret value but handing it on raises, so everything read goes through here.
local function isSecret(v)
  if issecretvalue == nil then return false end
  local ok, res = pcall(issecretvalue, v)
  return ok and res == true
end

local function safe(v)
  if isSecret(v) then return "<secret>" end
  if v == nil or type(v) == "string" or type(v) == "number" or type(v) == "boolean" then return v end
  return "<" .. type(v) .. ">"
end

local function add(e, rec)
  if not log then return end
  if #log.events >= MAX_EVENTS then log.truncated = true return end
  rec = rec or {}
  rec.e, rec.at = e, GetServerTime()
  log.events[#log.events + 1] = rec
  log.last = rec.at
end

local function lockdown() return safe(C_ChatInfo.InChatMessagingLockdown()) end

-- "First Surname": UnitName gives the surname as its second result on Forever.
local function unitName(unit)
  local first, second = UnitName(unit)
  if isSecret(first) or isSecret(second) then return "<secret>" end
  if first and second and second ~= "" then return first .. " " .. second end
  return first
end

-- The raid member with this GUID, and their rank (2 leader, 1 assistant, 0 member).
local function memberByGUID(guid)
  if isSecret(guid) or not guid or guid == "" then return end
  for i = 1, 40 do
    local g = UnitGUID("raid" .. i)
    if not isSecret(g) and g == guid then
      local _, rank = GetRaidRosterInfo(i)
      return i, safe(rank)
    end
  end
end

-- Chat lockdown, every restriction type and the loot method; written only when something changed.
local function state(why)
  if not log then return end
  local rec = { why = why, lock = lockdown(), fight = fight }
  local parts = {}
  for kind = 0, 5 do
    local ok, value = pcall(C_RestrictedActions.GetAddOnRestrictionState, kind)
    parts[#parts + 1] = kind .. "=" .. (ok and tostring(safe(value)) or "error")
  end
  rec.restrictions = table.concat(parts, " ")
  local method, party, raid = C_PartyInfo.GetLootMethod()
  rec.method, rec.mlParty, rec.mlRaid = safe(method), safe(party), safe(raid)
  if type(rec.mlRaid) == "number" then
    rec.mlName = unitName("raid" .. rec.mlRaid)
    local _, rank = GetRaidRosterInfo(rec.mlRaid)
    rec.mlRank = safe(rank)
  end
  local sig = table.concat({ tostring(rec.lock), tostring(fight), rec.restrictions, tostring(rec.method),
    tostring(rec.mlParty), tostring(rec.mlRaid), tostring(rec.mlName), tostring(rec.mlRank) }, "|")
  if sig == lastState then return end
  lastState = sig
  add("STATE", rec)
end

local function chat(event, text, sender, _, _, _, _, _, _, _, _, _, guid)
  local rec = { lock = lockdown(), fight = fight, combat = safe(InCombatLockdown()), sender = safe(sender) }
  if isSecret(text) then
    rec.text = "<secret>"
  elseif event == "CHAT_MSG_SYSTEM" or event == "CHAT_MSG_LOOT" or text:find("|Hitem:", 1, true) then
    rec.text = text
  else
    rec.text = "<readable, no item link>"
  end
  rec.guid = isSecret(guid) and "secret" or ((guid and guid ~= "") and "yes" or "none")
  local index, rank = memberByGUID(guid)
  if index then rec.raid, rec.rank, rec.unitName = index, rank, unitName("raid" .. index) end
  add(event, rec)
end

local function stop()
  if not log then return end
  add("LEFT")
  DB.unread = true
  out("Raid left, " .. #log.events .. " entries. They are saved when you log out or /reload. Then tell Claude.")
  log, lastState, fight = nil, nil, false
end

local function start()
  local name, kind, _, _, _, _, _, id = GetInstanceInfo()
  if kind ~= "raid" then return stop() end
  if log and log.instance == id then return end
  stop()
  local prev = DB.logs[#DB.logs]
  if prev and prev.instance == id and GetServerTime() - prev.last < RESUME_AFTER then
    log = prev
    add("RESUMED")
  else
    log = { instance = id, name = name, started = date("%Y-%m-%d %H:%M:%S"),
      client = table.concat({ tostringall(GetBuildInfo()) }, " "), last = GetServerTime(), events = {} }
    DB.logs[#DB.logs + 1] = log
  end
  state("start")
  out("Recording loot in " .. tostring(name) .. ". Nothing to do for you.")
end

local function handle(event, ...)
  if event == "PLAYER_ENTERING_WORLD" then
    start()
    if DB.unread and not log and (...) then
      out("A raid log is waiting. Tell Claude to read it, then type /rll done.")
    end
  elseif event == "ZONE_CHANGED_NEW_AREA" then
    start()
  elseif not log then
    return
  elseif CHAT[event] then
    chat(event, ...)
  elseif event == "PLAYER_LOGOUT" then
    DB.unread = true
  else
    if event == "ENCOUNTER_START" then fight = true elseif event == "ENCOUNTER_END" then fight = false end
    local a, b, c, d, e = ...
    add(event, { a = safe(a), b = safe(b), c = safe(c), d = safe(d), f = safe(e) })
    state(event)
  end
end

-- An error must neither disturb the raid nor go unnoticed: it is written into the log.
local function guarded(event, ...)
  local ok, err = pcall(handle, event, ...)
  if not ok then pcall(add, "ERROR", { during = event, text = safe(err) }) end
end

frame:RegisterEvent("ADDON_LOADED")
frame:SetScript("OnEvent", function(self, event, ...)
  if event ~= "ADDON_LOADED" then return guarded(event, ...) end
  if ... ~= "RaidLootLog" then return end
  self:UnregisterEvent("ADDON_LOADED")
  RaidLootLogDB = RaidLootLogDB or {}
  DB = RaidLootLogDB
  DB.logs = DB.logs or {}
  for _, name in ipairs(EVENTS) do
    if C_EventUtils.IsEventValid(name) then self:RegisterEvent(name) else out("No such event: " .. name) end
  end
  -- Catches a change no event tells about.
  C_Timer.NewTicker(10, function()
    local ok, err = pcall(state, "timer")
    if not ok then pcall(add, "ERROR", { during = "timer", text = safe(err) }) end
  end)
end)

SLASH_RAIDLOOTLOG1 = "/rll"
SlashCmdList.RAIDLOOTLOG = function(msg)
  local cmd, rest = msg:match("^%s*(%S*)%s*(.-)%s*$")
  if cmd == "note" and rest ~= "" then
    if log then add("NOTE", { text = rest }) out("Noted.") else out("Not recording: you are not in a raid.") end
  elseif cmd == "done" then
    DB.unread = nil
    out("No more reminders. The logs stay saved.")
  elseif cmd == "clear" then
    if log then out("Not while recording.") return end
    DB.logs, DB.unread = {}, nil
    out("All logs deleted.")
  else
    out(log and ("Recording, " .. #log.events .. " entries.") or ("Not in a raid. " .. #DB.logs .. " logs saved."))
    out("/rll note <text>, /rll done (stop the reminder), /rll clear (delete the logs)")
  end
end
