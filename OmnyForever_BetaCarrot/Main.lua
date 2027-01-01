-- BetaCarrot: wiring. Events -> snapshot -> Engine:Evaluate -> actions/notices.
local addonName, ns = ...

local App = {
  db = nil,          -- BetaCarrotDB (SavedVariablesPerCharacter)
  engine = nil,      -- the Engine, made at login with the saved Baseline
  result = nil,      -- last Engine result (for tooltip, window, debug)
  lastSwap = nil,    -- { at, actions, confirmed } for /carrot debug
  lastSetSwap = nil, -- { at, by, finished } the last Blizzard Equipment Set, for /carrot debug
  lastMounted = nil, -- mount state seen by the UNIT_AURA fallback
}
ns.App = App

App.Print = OmnyForever.Printer("BetaCarrot", "ff9933")

-- A Loaded Module of Omny Forever: its Module Tab in the Hub and its section
-- in the Minimap Button tooltip.
OmnyForever.RegisterModule({
  status = "Situational gear swaps   /carrot",
  key = "BetaCarrot", name = "BetaCarrot", accent = ns.UI.Style.COLOR.accent,
  tab = ns.UI.BuildTab, tooltip = ns.UI.TooltipSection,
})

local function itemList(ids)
  local names = {}
  for _, itemID in ipairs(ids) do names[#names + 1] = ns.WoW.ItemName(itemID) end
  return table.concat(names, ", ")
end

local function showNotice(notice)
  if notice.kind == "missing" then
    App.Print(ns.WoW.ItemName(notice.itemID, true) .. " is not in your bags - Equipment Slot left unchanged.")
  elseif notice.kind == "pending" then
    -- The on-screen notice (UI/PendingNotice.lua) stays up until combat ends.
    App.Print(ns.UI.PendingText(notice) .. " - swapping after combat.")
  elseif notice.kind == "pendingDone" then
    App.Print("Combat over - carrying out the Pending Swap.")
  elseif notice.kind == "handOverride" then
    local situation = ns.Situations.Labels({ notice.situation }, App.db)[1]
    App.Print("Keeping " .. ns.WoW.ItemName(notice.itemID, true) .. " in " .. ns.Slots.LABEL[notice.slot] ..
      " (put on by hand) while " .. situation .. " decides it. /carrot reset undoes it.")
  elseif notice.kind == "baselineMissing" then
    App.Print(ns.WoW.ItemName(notice.itemID, true) .. " (Baseline of " .. ns.Slots.LABEL[notice.slot] ..
      ") is not in your bags - the slot keeps what it has until it is back.")
  end
end

-- While Loading, look again every second until the state is readable.
local loadingRecheck = false
local function recheckWhileLoading()
  if loadingRecheck then return end
  loadingRecheck = true
  C_Timer.After(1, function()
    loadingRecheck = false
    App.Evaluate()
  end)
end

-- Coalesces bursts of events into one evaluation.
local scheduled = false
function App.Schedule(delay)
  if scheduled then return end
  scheduled = true
  C_Timer.After(delay or 0.1, function()
    scheduled = false
    App.Evaluate()
  end)
end

function App.Evaluate()
  if not App.db then return end
  local snapshot = ns.WoW.Snapshot(App.db)
  local result = App.engine:Evaluate(snapshot)
  App.result = result
  for _, notice in ipairs(result.notices) do showNotice(notice) end
  if #result.actions > 0 then
    local done = ns.WoW.Execute(result.actions)
    App.lastSwap = { at = GetTime(), actions = done, confirmed = false }
    -- Re-check once the in-flight grace period has passed (also picks up the
    -- remaining actions after a slot exchange).
    C_Timer.After(ns.Engine.IN_FLIGHT_SECONDS + 0.2, App.Evaluate)
  elseif snapshot.loading then
    recheckWhileLoading()
  elseif snapshot.busy then
    App.Schedule(0.5) -- cursor busy or Equipment Slots locked: try again shortly
  end
  if ns.UI then ns.UI.Refresh() end
end

-- A gathering mouseover: act at once (before the click) and look again when
-- the Gathering Hold is over.
function App.OnGathering(kind)
  local first = not (ns.WoW.gathering and ns.WoW.gathering.kind == kind
    and GetTime() - ns.WoW.gathering.at < ns.Situations.GATHERING_HOLD)
  ns.WoW.gathering = { kind = kind, at = GetTime() }
  if first then App.Evaluate() end
  C_Timer.After(ns.Situations.GATHERING_HOLD + 0.2, App.Evaluate)
end

-- Hand Override: back to the Assignments at once (the Baseline stays).
function App.ResetHandOverrides()
  App.engine:ClearHandOverrides()
  App.Print("Hand Overrides cleared - back to your Assignments.")
  App.Evaluate()
end

-- Paused: BetaCarrot stays loaded but swaps nothing; takes effect at once.
function App.SetPaused(paused)
  App.db.paused = paused
  App.Print(paused and "Paused - nothing is swapped until you resume (/carrot on)." or "Resumed.")
  App.Evaluate()
end

-- BetaCarrot's public face for other Modules (YardSale keeps such items).
-- Side-effect free and never errors. Only the character that is logged in.
OmnyForever_BetaCarrot = {
  -- SituationsOf(itemID): the names of the Situations whose Assignment holds the
  -- item, in Priority order, and whether it is a Baseline item; nil when neither.
  -- Paused or not makes no difference.
  SituationsOf = function(itemID)
    local db = App.db
    if not db or type(itemID) ~= "number" then return nil end
    local keys, baseline = {}, false
    for _, key in ipairs(db.order) do
      for _, assigned in pairs(db.assignments[key] or {}) do
        if assigned == itemID then keys[#keys + 1] = key break end
      end
    end
    for _, worn in pairs(db.baseline) do baseline = baseline or worn == itemID end
    if #keys == 0 and not baseline then return nil end
    return ns.Situations.Labels(keys, db), baseline
  end,
}

-- Events ---------------------------------------------------------------------

local frame = CreateFrame("Frame")
local REEVALUATE_ON = {
  "PLAYER_LEAVING_WORLD", "PLAYER_ENTERING_WORLD", "PLAYER_REGEN_ENABLED", "PLAYER_REGEN_DISABLED",
  "PLAYER_EQUIPMENT_CHANGED", "BAG_UPDATE_DELAYED", "EQUIPMENT_SWAP_PENDING", "EQUIPMENT_SWAP_FINISHED",
}
for _, e in ipairs(OmnyForever.WORLD_EVENTS) do REEVALUATE_ON[#REEVALUATE_ON + 1] = e end

-- A Blizzard Equipment Set is being put on: wait for it, then take it as the
-- player's change by hand.
-- App.lastSetSwap for /carrot debug: by = which signal started it, finished =
-- whether EQUIPMENT_SWAP_FINISHED ended it (else the timeout).
function App.OnSetSwap(by)
  if not (ns.WoW.setSwap and not ns.WoW.setSwap.finished) then
    ns.WoW.SetSwapStarted()
    App.lastSetSwap = { at = GetTime(), by = type(by) == "string" and by or "UseEquipmentSet", finished = false }
  end
  C_Timer.After(ns.WoW.SET_SWAP_SECONDS + 0.1, App.Evaluate)
end

frame:SetScript("OnEvent", function(_, event, arg1)
  if event == "PLAYER_LOGIN" then
    -- What is equipped now: the migration to version 5 remembers the Open
    -- World items a Situation has replaced.
    BetaCarrotDB = ns.Settings.Load(BetaCarrotDB, ns.WoW.Equipped())
    App.db = BetaCarrotDB
    App.engine = ns.Engine.new(App.db.baseline)
    ns.WoW.WatchGatheringTooltip(App.OnGathering)
    ns.WoW.WatchEquipmentSets(App.OnSetSwap)
    for _, e in ipairs(REEVALUATE_ON) do pcall(frame.RegisterEvent, frame, e) end
    frame:RegisterEvent("UNIT_AURA") -- fallback mount detection
    ns.UI.Init()
    App.Schedule(0.5)
    return
  end
  if event == "UNIT_AURA" then
    -- Only interesting as a fallback when the mount state flipped.
    if arg1 ~= "player" then return end
    local mounted = ns.WoW.IsMounted()
    if mounted == App.lastMounted then return end
    App.lastMounted = mounted
  end
  if event == "EQUIPMENT_SWAP_PENDING" then App.OnSetSwap(event)
  elseif event == "EQUIPMENT_SWAP_FINISHED" then
    ns.WoW.SetSwapFinished()
    if App.lastSetSwap then App.lastSetSwap.finished = true end
  end
  -- Loading screen: nothing is decided until the game state has settled.
  if event == "PLAYER_LEAVING_WORLD" then ns.WoW.LeavingWorld()
  elseif event == "PLAYER_ENTERING_WORLD" then
    ns.WoW.EnteringWorld()
    C_Timer.After(ns.WoW.LOADING_SETTLE_SECONDS + 0.2, App.Evaluate)
  end
  if event == "PLAYER_EQUIPMENT_CHANGED" and App.lastSwap then
    App.lastSwap.confirmed = true
  end
  -- Instance info can lag behind the zone events; look again a moment later.
  if event == "PLAYER_ENTERING_WORLD" or event == "ZONE_CHANGED_NEW_AREA" then
    C_Timer.After(2, App.Evaluate)
  end
  App.Schedule()
end)
frame:RegisterEvent("PLAYER_LOGIN")

-- Slash commands --------------------------------------------------------------

local function debugLines(print)
  App.Evaluate() -- a normal evaluation, so notices and swaps are not lost
  local result = App.result
  print("  " .. (App.db.paused and "Paused" or "running"))
  local active = ns.Situations.Labels(result.active, App.db)
  print("  Active Situations: " .. (#active > 0 and table.concat(active, " > ") or "none"))
  -- What a Place Condition is matched against.
  local world = ns.WoW.World()
  print(string.format("  Place: map ID %s, instance ID %s, zone %s, subzone %s", tostring(world.mapID),
    tostring(world.instanceID), tostring(world.zoneText), tostring(world.subZoneText)))
  print("  " .. ns.ZoneList.Describe(world))
  print(string.format("  Talents: %s | group: %s | resting: %s", tostring(world.talents), world.group, tostring(world.resting)))
  local equipped = ns.WoW.Equipped()
  for _, slot in ipairs(ns.Slots.ORDER) do
    print(string.format("  %s: resolved %s | equipped %s", ns.Slots.LABEL[slot],
      ns.WoW.AssignmentText(result.resolved[slot]),
      equipped[slot] and ns.WoW.ItemName(equipped[slot]) or "-"))
  end
  for slot, itemID in pairs(result.handOverrides or {}) do
    print("  Hand Override: " .. ns.Slots.LABEL[slot] .. " keeps " .. ns.WoW.ItemName(itemID))
  end
  for _, slot in ipairs(ns.Slots.ORDER) do
    local itemID = App.db.baseline[slot]
    if itemID ~= nil then
      print("  Baseline: " .. ns.Slots.LABEL[slot] .. " = " .. (itemID and ns.WoW.ItemName(itemID) or "empty") ..
        (result.restoring[slot] and " (coming back)" or "") .. ((result.missing or {})[slot] and " (missing)" or ""))
    end
  end
  if result.pending then
    print("  Pending Swap: still equipped " .. itemList(result.pending.stillEquipped) ..
      " | wanted " .. itemList(result.pending.wanted))
  end
  for _, row in ipairs(ns.WoW.DebugInfo()) do print("  " .. row[1] .. " = " .. row[2]) end
  if App.lastSwap then
    local parts = {}
    for _, a in ipairs(App.lastSwap.actions) do
      parts[#parts + 1] = a.kind == "swapSlots"
        and ("exchange " .. ns.Slots.LABEL[a.slots[1]] .. " / " .. ns.Slots.LABEL[a.slots[2]])
        or ("equip " .. ns.WoW.ItemName(a.itemID) .. " -> " .. ns.Slots.LABEL[a.slot])
    end
    print(string.format("  Last swap %.0fs ago: %s - %s", GetTime() - App.lastSwap.at,
      table.concat(parts, ", "),
      App.lastSwap.confirmed and "|cff00ff00confirmed by PLAYER_EQUIPMENT_CHANGED|r"
        or "|cffff0000not confirmed (no equipment change seen)|r"))
  else
    print("  Last swap: none yet")
  end
  local set = App.lastSetSwap
  print(set and string.format("  Last equipment set: %.0fs ago, noticed by %s, %s", GetTime() - set.at, set.by,
    set.finished and "ended by EQUIPMENT_SWAP_FINISHED" or "ended by the timeout") or "  Last equipment set: none yet")
end

local function debugDump() OmnyForever.Debug("BetaCarrot", "OmnyForever_BetaCarrot", App.Print, debugLines) end

SLASH_BETACARROT1 = "/carrot"
SlashCmdList.BETACARROT = function(msg)
  if not App.db then return end
  local cmd = (msg or ""):lower():match("^%s*(%S*)")
  if cmd == "on" then App.SetPaused(false)
  elseif cmd == "off" then App.SetPaused(true)
  elseif cmd == "reset" then App.ResetHandOverrides()
  elseif cmd == "debug" then debugDump()
  elseif cmd == "" then OmnyForever.OpenHub("BetaCarrot")
  else App.Print("/carrot - the BetaCarrot tab in the Omny Forever Hub, /carrot on|off - resume/pause, /carrot reset - drop Hand Overrides, /carrot debug") end
end
